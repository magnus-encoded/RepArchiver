# RepArchiver

A small WoW Classic Anniversary addon that keeps your reputation list tidy.

## What it does

- **Auto-watches** the faction whose reputation just changed, so the XP bar always reflects what you're currently grinding. Gains take priority over losses within the same event burst.
- **Archives Exalted factions** by setting them to Inactive every time you open the reputation pane. The game re-activates them on interaction even at capped rep, so the sweep runs each time.

## Install

Drop the `RepArchiver` folder into:

```
World of Warcraft/_anniversary_/Interface/AddOns/
```

Then `/reload` or restart the client.

## Disable

There's no UI or slash command. Disable in the in-game AddOns list if you want manual control over your watched faction or Inactive list.
