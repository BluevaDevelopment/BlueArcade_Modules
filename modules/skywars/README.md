# BlueArcade - SkyWars

This resource is a **BlueArcade 3 module** and requires the core plugin to run.
Get BlueArcade 3 here: https://blueva.net/store/blue-arcade

## Description
Spawn on floating islands, loot chests, and be the last team standing.

## Game type notes
This is a **Minigame**: it is designed for standalone arenas, but it can also be used inside party rotations. Minigames usually provide longer, feature-rich rounds.

## What you get with BlueArcade 3 + this module
- Party system (lobbies, queues, and shared party flow).
- Store-ready menu integration and vote menus.
- Victory effects and end-game celebrations.
- Scoreboards, timers, and game lifecycle management.
- Player stats tracking and placeholders.
- XP system, leaderboards, and achievements.
- Arena management tools and setup commands.

## Features
- Team size and team count configuration.
- Storm/zone mechanics for late-game pressure.
- Refillable loot chests with configurable loot tables.
- Votes to choose the type of chests, number of hearts, time, and weather.
- Store with kits and cage-skin selection, fully wired to the shared StoreAPI.

## Arena setup
### Common steps
Use these steps to register the arena and attach the module:

- `/baa create <id> <standalone|party>` — Create a new arena in standalone or party mode.
- `/baa arena <id> setname <name>` — Give the arena a friendly display name.
- `/baa arena <id> setlobby` — Set the lobby spawn for the arena.
- `/baa arena <id> minplayers <amount>` — Define the minimum players required to start.
- `/baa arena <id> maxplayers <amount>` — Define the maximum players allowed.
- `/baa game <id> add mini skywars` — Attach this module to the arena.

While editing the game, or after selecting it with `/baa game select skywars`, the short forms below apply. The long form `/baa game <id> skywars ...` still works; there `time` is in minutes.

- `/baa stick` — Get the setup tool to select regions.
- `/baa game bounds set` — Save the game bounds for this arena.
- ~~`/baa game spawn add`~~ — Not used in SkyWars.
  Use **`/baa game team spawn add`** and **`/baa game team spawn set <team_id>`** to configure team spawns.
- `/baa game time <seconds>` — Set the match duration.

### Module-specific steps
Finish the setup with the commands below:
- `/baa game team count <value>` — Set the number of teams.
- `/baa game team size <value>` — Set the players per team.
- `/baa game team spawn add` — Add a spawn point to the next free slot (run once per team).
- `/baa game team spawn set <team_id>` — Overwrite the spawn point for a specific team (1, 2, ..., N).
- `/baa game team spawn remove <team_id>` — Remove the spawn point for a specific team (1, 2, ..., N).
- `/baa game region set` — Select and save the regeneration region.

## Vote permissions
Voting requires permissions for each category and option. Use the following format:

`bluearcade.skywars.votes.<category>.<option>`

### Chest loot
- `bluearcade.skywars.votes.chests.basic`
- `bluearcade.skywars.votes.chests.normal`
- `bluearcade.skywars.votes.chests.op`
- `bluearcade.skywars.votes.chests.*`

The overpowered tier uses the option name `op` in its permission node. The legacy singular form
(`bluearcade.skywars.votes.chest.*`) is still accepted as a fallback for compatibility.

### Hearts
- `bluearcade.skywars.votes.hearts.10`
- `bluearcade.skywars.votes.hearts.20`
- `bluearcade.skywars.votes.hearts.30`
- `bluearcade.skywars.votes.hearts.*`

### Time
- `bluearcade.skywars.votes.time.day`
- `bluearcade.skywars.votes.time.night`
- `bluearcade.skywars.votes.time.sunset`
- `bluearcade.skywars.votes.time.sunrise`
- `bluearcade.skywars.votes.time.*`

### Weather
- `bluearcade.skywars.votes.weather.sunny`
- `bluearcade.skywars.votes.weather.rainy`
- `bluearcade.skywars.votes.weather.*`

### Global wildcard
- `bluearcade.skywars.votes.*`

## Technical details
- **Minigame ID:** `skywars`
- **Version:** `1.0.0`
- **Module Type:** `MINIGAME`

## Links & Support
- Website: https://www.blueva.net
- Documentation: https://docs.blueva.net/books/blue-arcade
- Support: https://discord.com/invite/CRFJ32NdcK
