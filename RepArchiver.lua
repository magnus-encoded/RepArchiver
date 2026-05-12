-- RepArchiver
--
-- Two behaviors:
--   1. Set the faction whose reputation just changed as the watched (XP-bar) faction.
--      Gains take priority over losses within the same event burst.
--   2. Whenever the reputation pane opens, push every Exalted faction back to Inactive.
--      The game re-activates factions on interaction even at capped rep, so this is
--      unconditional rather than diff-based. Iterates backwards: setting a row inactive
--      shifts the sort order, and a forward walk would skip the row after each change.
--
-- Uses the legacy global reputation API (GetFactionInfo / SetWatchedFactionIndex /
-- SetFactionInactive) rather than C_Reputation, because parts of C_Reputation are
-- Mainline-only and return nil on Classic Anniversary.

local EXALTED = 8

local dispatcher = CreateFrame("Frame")

-- ─── Localized chat-text patterns ────────────────────────────────────────────
-- FACTION_STANDING_INCREASED / _DECREASED look like:
--   "Reputation with %s increased by %d."
-- Convert the format string into a Lua pattern with the faction name captured.

local function formatToPattern(fmt)
    local escaped = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    escaped = escaped:gsub("%%%%s", "(.+)")
    escaped = escaped:gsub("%%%%d", "%%d+")
    return escaped
end

local GAIN_PATTERN = formatToPattern(FACTION_STANDING_INCREASED)
local LOSS_PATTERN = formatToPattern(FACTION_STANDING_DECREASED)

-- ─── Faction lookup ──────────────────────────────────────────────────────────
-- Sort indices shift whenever headers expand/collapse or factions move between
-- Active/Inactive, so we re-walk on demand rather than caching.

local function findFactionIndex(name)
    for i = 1, GetNumFactions() do
        local rowName, _, _, _, _, _, _, _, isHeader = GetFactionInfo(i)
        if not isHeader and rowName == name then
            return i
        end
    end
    return nil
end

-- ─── Feature 1: auto-watch on rep change ─────────────────────────────────────
-- A single rep-change action can fire multiple chat events (gain Aldor / lose
-- Scryers). We coalesce them across one frame and let gains beat losses
-- regardless of arrival order.

local pendingName, pendingIsGain, applyScheduled, lastWatchedName

local function applyWatched()
    applyScheduled = false
    local name = pendingName
    pendingName, pendingIsGain = nil, nil
    if not name or name == lastWatchedName then return end
    local index = findFactionIndex(name)
    if index then
        SetWatchedFactionIndex(index)
        lastWatchedName = name
    end
end

local function queueWatched(name, isGain)
    if isGain or not pendingIsGain then
        pendingName, pendingIsGain = name, isGain
    end
    if not applyScheduled then
        applyScheduled = true
        C_Timer.After(0, applyWatched)
    end
end

local function onFactionMessage(text)
    local name = text:match(GAIN_PATTERN)
    if name then return queueWatched(name, true) end
    name = text:match(LOSS_PATTERN)
    if name then return queueWatched(name, false) end
end

-- ─── Feature 2: archive Exalted factions on rep pane open ────────────────────

local function archiveExalted()
    for i = GetNumFactions(), 1, -1 do
        local _, _, standingID, _, _, _, _, _, isHeader = GetFactionInfo(i)
        if not isHeader and standingID == EXALTED then
            SetFactionInactive(i)
        end
    end
end

-- ─── Wiring ──────────────────────────────────────────────────────────────────

dispatcher:RegisterEvent("PLAYER_LOGIN")
dispatcher:RegisterEvent("CHAT_MSG_COMBAT_FACTION_CHANGE")
dispatcher:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_COMBAT_FACTION_CHANGE" then
        onFactionMessage((...))
    elseif event == "PLAYER_LOGIN" then
        if ReputationFrame then
            ReputationFrame:HookScript("OnShow", archiveExalted)
        end
    end
end)
