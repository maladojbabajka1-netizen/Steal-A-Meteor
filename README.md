# CATCH A METEOR

A Roblox simulator game built with Luau and Rojo.

## Core loop
1. Buy speed upgrades with earned cash.
2. Travel through connected biome zones and mine meteors.
3. Carry a meteor back while the zone monster chases you.
4. Place meteors in your base to earn cash every second.
5. Upgrade individual meteors, sell them, and unlock more base floors.
6. Players may purchase a one-meteor steal for 39 Robux.

## Progression rules
- 8 meteor slots per floor.
- 4 floors maximum (32 slots total).
- Floor 1 is free.
- Floor 2: $100M.
- Floor 3: $100B.
- Floor 4: $100T.
- Each meteor starts at 1.0x; each upgrade adds 0.1x.

## Development
This repository uses a Rojo-style layout. Open the project in Roblox Studio on a computer with Rojo installed to sync the source into a place. Roblox Studio is required to build, test, and publish the experience; this repository alone does not publish a game.

## Important configuration
- Set the Developer Product price to 39 Robux in Creator Dashboard.
- Add the product's numeric ID to `src/shared/Config.lua` before enabling paid stealing.
- The server must validate every purchase and transfer; never trust the client for currency or ownership.
- DataStore saving, mining, monster AI, zone progression, and full base placement are planned follow-up systems.
