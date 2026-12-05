# CATCH A METEOR

Roblox simulator prototype using Luau and Rojo.

## Included systems
- Four connected biome zones: Green Valley, Scorched Desert, Frozen Peaks, Cosmic Wasteland.
- Mine meteors with ProximityPrompts (works with Roblox mobile touch prompt controls).
- Carry one meteor; a zone monster chases the carrier.
- Return across the yellow safe-zone line to deliver it to your base.
- Delivered meteors generate money every second.
- Eight meteor slots per floor, four floors maximum (32 slots).
- Floor unlock prices: free, $100M, $100B, $100T.
- Individual meteor upgrades: 1.0x, 1.1x, 1.2x, etc.
- Sell meteors from your base.
- Buy speed upgrades.
- Periodic DataStore saving.
- Developer Product receipt handler scaffold for paid meteor stealing.

## Required Roblox setup
1. Open this repository with Rojo and sync it into Roblox Studio on a computer.
2. Publish the experience and enable API Services for DataStore testing.
3. Create a Developer Product priced at 39 Robux in Creator Dashboard.
4. Put its numeric product ID into src/shared/Config.lua.
5. Test the purchase and all gameplay in a private test server before release.

## Important limitations
The 39 Robux steal flow is disabled until a real Developer Product ID is configured. The current receipt target is kept in server memory, so production release needs durable pending-purchase/receipt records and careful retry handling. The prototype needs Studio playtesting and balancing. Roblox Studio is not officially available on Android; the repository can be edited on a phone, but full building/testing/publishing requires a computer.
