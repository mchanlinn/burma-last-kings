# Burma: Last Kings — Project Build Roadmap

## Product Target

Build a mobile-first historical 1 vs 1 RTS with broad battlefield readability and stronghold-style settlement, resource, wall, and siege gameplay. The visual direction is original isometric 2D art inspired by historical strategy games; do not copy another game's proprietary assets.

## Match and Map Baseline

- Match type: 1 vs 1 (human player vs AI).
- Initial battlefield target: 200 x 200 isometric tiles.
- Player and AI spawn in opposing map regions with safe starting clearings.
- Terrain families: grassland, dense forest, rocky ground, water, shallow water, farms, mountains, and shorelines.
- Mobile-first camera: drag pan, pinch zoom, bounded zoom, and minimap navigation.
- Keep map data, rendering, navigation, and gameplay occupancy as separate systems.

## Map Manager

Map Manager has two top-level collections:

1. **Official Maps** — shipped with the game and treated as read-only content.
2. **Unofficial Maps** — user-created, community, and imported maps. Map Editor saves and external imports always enter this collection.

### Interchange and Runtime Format

- Support Tiled TMX/TSX as an interchange/import format.
- Consider Tiled JSON (.tmj) as an additional import path.
- Do not make TMX the game runtime's internal representation.
- Import pipeline: TMX/TSX or TMJ + referenced assets -> parser -> validation -> internal map schema -> map runtime.
- Imported files and dependencies must be copied into a managed user-data directory; do not keep arbitrary external file paths as live runtime dependencies.
- Validate dimensions, tile size, isometric orientation, layer names/types, tileset references, spawn points, terrain IDs, resource placements, and bounds before a map becomes playable.
- Support rename, delete, export, and map preview for Unofficial Maps.

## Mod Manager

Mod Manager organizes content into Buildings, Units, Scripts, and Assets.

### Data and Behavior Contract

- JSON defines mod metadata, content IDs, stats, costs, requirements, asset references, and script references.
- Lua implements permitted behavior, abilities, and event callbacks.
- PNG/audio and other approved files are stored as mod assets.
- Mod packages must not require modders to edit Godot scenes, GDScript, native engine files, or internal resource paths.
- All Lua-to-game interaction goes through a documented, versioned BLK Mod API and a game adapter layer.

### Security and Compatibility

- Validate JSON against schemas and reject duplicate/conflicting IDs.
- Run Lua in a restricted sandbox; do not expose unrestricted filesystem, OS, debug, package, native-library loading, or direct Godot engine access.
- Apply execution-time, memory, and API permission limits.
- Isolate script errors so a faulty mod cannot crash the core game.
- Track API versions, dependencies, load order, and conflicts.
- A sandbox reduces risk but is not a guarantee that arbitrary code is safe; review the selected Lua runtime and extension maintenance before adoption.

## Android Performance Targets

These are engineering targets, not verified benchmark results:

- Primary target device class: Android devices with 5 GB RAM.
- Aim for stable 30 FPS as the baseline; allow 60 FPS on devices that sustain it.
- Avoid creating one detailed scene node per terrain tile.
- Render terrain in chunks and rely on viewport culling.
- Use sprite atlases, visibility culling, and object pooling for units/effects.
- Reduce update frequency for distant or inactive AI entities where gameplay permits.
- Cap particles, shadows, and expensive animation on lower-performance settings.
- Avoid unnecessary per-frame allocations and repeated texture decoding.
- Profile memory, frame time, thermal behavior, and battery use on real Android hardware during long-session tests.

Battery use cannot be eliminated. The goal is to reduce unnecessary CPU/GPU work and prevent sustained thermal throttling.

## Build Order

1. Map foundation and chunk renderer.
2. Integrate the new map into gameplay without breaking existing economy/building flows.
3. Terrain atlas and original isometric environment assets.
4. Unit selection, movement, pathfinding, combat, and AI.
5. Stronghold-style walls, towers, settlement, and siege systems.
6. Map Manager and map import/editor pipeline.
7. Mod Manager, JSON schemas, Lua runtime, and stable Mod API.
8. Android profiling, optimization, and long-session validation.

## Current Implementation Status

- scripts/map_data.gd: initial 200 x 200 map constants, terrain IDs, coordinate helpers, and opposing spawn positions.
- scripts/map_world.gd: procedural terrain generation with 16 x 16 chunk CanvasItems.
- scenes/map_world.tscn: standalone map-world scene.
- The chunk renderer is not yet connected to gameplay.gd. Current gameplay still uses the legacy PNG map preview and its UV-based marker placement.
- Godot runtime parsing, visual validation, Android FPS/RAM, thermal, and battery tests have not yet been performed.