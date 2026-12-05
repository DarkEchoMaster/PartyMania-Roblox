# PARTY MANIA

A multiplayer Roblox home-design and party-hosting game.

## First playable foundation
- Eight beachfront neighborhood plots with starter homes.
- Sandy beaches, shallow turquoise water, deeper ocean, palm trees, beach rocks, grassy headlands, and layered cliffs.
- Shared resort hub with a coastal boardwalk, ocean pier, lit pier posts, beach club pavilion, DJ stage, community pool, loungers, palms, and public dance floor.
- Individual beach access paths from each plot.
- Player plot assignment and spawn placement.
- Home furnishing placement with server-side plot bounds and coin checks.
- Furniture, decor, party equipment, pools, and hot tubs.
- Party start flow with autonomous AI guests that wander around the property and sometimes dance.
- AI guest traffic: block-built cars drive along the neighborhood lane and park in the host driveway; a cruiser and jet ski arrive through the ocean lane.
- Party traffic is scoped to the host's active party and is cleaned up when the party ends or the host leaves.
- A continuous neighborhood road links the plot driveways.
- Coins and popularity leaderstats.
- DataStore persistence for player currency, popularity, inventory, daily reward claim, and placed-item records.

## Project structure
- `src/shared/GameConfig.lua` — economy, plot settings, and build catalog.
- `src/server/Game.server.lua` — plots, homes, placement validation, parties, guests, and persistence.
- `src/client/Interface.client.lua` — build menu, placement controls, party button, and notifications.
- `default.project.json` — Rojo mapping.

## Build
Install Rojo 7.4.4 and run:
```sh
mkdir -p build
rojo build -o build/PartyMania.rbxlx
```

Open `build/PartyMania.rbxlx` in Roblox Studio.

## Studio setup
1. Publish the experience under your Roblox account.
2. Enable Game Settings → Security → Enable Studio Access to API Services for DataStore testing.
3. Use Test → Start with at least two players to test plot assignment and multiplayer parties.

## Prototype notes
This is an initial code foundation. The placement interface currently uses mouse targeting and needs a mobile touch placement pass. Saved placed-item records are loaded as player data but restoration into the world is a next implementation step. Shop purchases and daily reward claims are included in the saved player data. The game has not yet been runtime-tested or published.