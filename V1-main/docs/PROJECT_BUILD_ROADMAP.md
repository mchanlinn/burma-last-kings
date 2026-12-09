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

- scripts/map_data.gd: 200 x 200 map constants, terrain IDs, isometric coordinate conversion, opposing spawn positions, walkability, and buildable-terrain rules.
- scripts/map_preview.gd: creates a deterministic top-down map-select thumbnail and 2-player spawn metadata for the generated Frontier Stronghold battlefield.
- scripts/skirmish.gd: the map selector now lists Frontier Stronghold (200 x 200, 2 spawn slots, isometric 1 vs 1) alongside River Crown Valley; it is selected by default and displays its generated preview.
- scripts/map_manager.gd: the Official Maps library also lists Frontier Stronghold with a generated preview thumbnail.
- scripts/map_world.gd: procedural terrain generation split into 16 x 16 chunk CanvasItems (169 chunks for a 200 x 200 map).
- scenes/map_world.tscn: standalone map-world scene retained for isolated testing.
- scripts/gameplay.gd: selecting Frontier Stronghold is now carried through MapSession by map ID and map metadata; gameplay creates the isometric map world for that ID. Other official/custom selections retain the legacy image-preview path until their map data is converted to the shared runtime.
- Building placement on the default isometric map snaps to tile centers and rejects out-of-bounds or non-buildable terrain.
- Custom/unofficial image-preview maps still use the legacy image path; the shared map-schema importer and runtime conversion are not connected yet.
- Existing mine/barracks/unit markers still use screen-normalized UV coordinates. A later gameplay migration must move these entities to persistent tile/world coordinates before adding robust pathfinding and collision.
- scripts/map_terrain_atlas.gd: creates a compact 28-cell (7 terrain types x 4 variants) isometric terrain atlas once at map startup. The generated atlas uses transparent diamond edges and deterministic pixel variation; it is a replaceable procedural placeholder, not final hand-painted art.
- scripts/map_world.gd: chunk renderer draws terrain and small grass, farm, water, and shoreline details. Tree, rock, and mountain props are generated into a separate shared object layer so their painter order is no longer reset at each 16 x 16 chunk boundary.
- scripts/map_lighting.gd: adds one-time atlas color grading for brightness, contrast, saturation, and warm/cool balance. The initial Classic RTS profile is deliberately subdued; no real-time lights, bloom, glow, or per-frame image processing are used. `BLKMapWorld.set_lighting()` exposes runtime adjustment parameters for a future Settings panel. Visual tuning still requires Godot runtime validation.
- scripts/map_visual_settings.gd: centralizes Classic RTS, Overcast, and Warm Daylight visual profiles and exposes runtime brightness/contrast/saturation/warmth adjustments through the `MapVisualSettings` autoload. The battlefield renderer listens for changes and rebuilds only the small shared atlases.
- scripts/map_terrain_atlas.gd: expands the terrain atlas to four deterministic variants per terrain type, with restrained pixel texture and directional tile-edge shading. This remains procedural placeholder art; final authored assets and visual QA are still required.
- Godot runtime parsing and visual validation of the Terrain Graphics, Terrain Atlas, Object Sprite, and Map Select integration passes have not yet been performed. Android FPS/RAM, thermal, and battery tests also remain outstanding.

- scripts/map_object_layer.gd: draws environmental props, placed buildings, workers, and infantry in one isometric painter-sorted layer. Moving units update their world positions so they can pass behind or in front of trees/buildings according to depth.
- scripts/map_terrain_atlas.gd: adds procedural placeholder sprites for Gold Mine, Barracks, House, and Pagoda to the shared object atlas. These are original code-generated placeholders, not final hand-painted PNG assets.
- Gameplay mine/barracks placement now registers a tile-anchored building sprite in the world layer; demolishing a mine removes its sprite. Worker/infantry visuals are registered and follow the existing movement tween using continuous world positions. Transparent UI hit targets are retained for current selection controls.
- Remaining: robust building footprints/occupancy, proper unit sprite sheets and animations, selection rings rendered in-world, viewport-aware object culling, and Godot/Android runtime validation.

## Building Footprints, Selection, and Visibility Pass

- `map_world.gd` now tracks occupied building tiles and validates a default 2x2 footprint against map bounds, buildable terrain, and existing structures.
- Mine and Barracks placement reserve their footprints; mine demolition releases its occupied cells. Placement previews use the same occupancy validation.
- `map_object_layer.gd` draws a world-space selection ring for selected buildings and units.
- The shared object renderer calculates the visible world rectangle from the viewport transform and skips props/units outside the visible area plus a small margin.
- Remaining: proper 2x2 footprint artwork/alignment tuning, building health/damage states, robust unit hit-testing and selection, sprite-sheet animation, and Godot/Android runtime profiling.


## Stronghold Camera, Pitch & Battlefield Bounds (v1)
- Added a configurable vertical pitch compression for the isometric battlefield to create a more oblique, Stronghold-like view.
- Updated world-to-screen inverse mapping so tile picking and unit sprite positions account for the non-uniform camera scale.
- Unit move orders now reject out-of-map and non-walkable destinations on the procedural isometric map.
- Worker and Infantry movement speeds are independently configurable in gameplay constants.
- Camera viewport remains clipped; zoom and pan remain constrained by the existing map viewport clamp.
- Validation still required in Godot 4.7.2 on-device: camera framing at all zoom levels, pinch gestures, tile picking, building placement, and unit movement at map edges.

## Unit Pathfinding & Terrain Navigation (v1)
- Added a reusable AStarGrid2D navigation grid for the 200 x 200 isometric map.
- Water and mountain terrain are marked non-traversable; orthogonal routes prevent diagonal corner-cutting.
- Building footprints become navigation obstacles when reserved and are restored to terrain walkability when released.
- Unit move orders request a tile route and animate through route waypoints rather than travelling in a straight line through blocked terrain.
- Worker and Infantry retain separate movement-speed constants; route segments use linear interpolation.
- Remaining: dynamic unit-to-unit avoidance, crowd separation, route recalculation when obstacles change during movement, and Godot/Android runtime profiling.

## Battlefield Framing & Boundary (v1)
- Dedicated battlefield viewport reserves the command-panel width and top/bottom HUD bands instead of centering the map underneath them.
- Collapsing the command panel expands the battlefield viewport; reopening it restores the reserved side area.
- Added a subtle perimeter outline around the isometric diamond so playable map edges are immediately readable.
- Camera pan clamping now uses the actual isometric map bounds rather than the full TextureRect, reducing exposed outside-map space.
- Added a dark neutral battlefield backdrop behind transparent map areas.
- Remaining: verify touch pan/pinch behavior after viewport resizing, test all screen aspect ratios, and tune default zoom on Android hardware.

## Dimetric Projection & Map Size Standards (v1)
- The terrain grid uses a fixed 2:1 tile ratio (32 x 16 world pixels); the extra gameplay Y-axis pitch compression was removed.
- Camera orientation remains fixed; no camera rotation input is exposed. Zoom and pan remain supported.
- Camera fitting now uses the full projected diamond extents and a cover scale so the battlefield is not reduced to a small centered diamond inside the viewport.
- Pan bounds are calculated from map dimensions and tile geometry rather than fixed 200 x 200 pixel literals.
- Added a central map-size preset catalogue: Tiny 120, Small 144, Medium 168, Normal 200, Large 220, Giant 240, Ludicrous 480.
- Important: the preset catalogue is currently a shared specification/API foundation. Runtime map resizing, spawn-count generation, map-picker controls, and 480 x 480 profiling are not yet wired; current generated Frontier Stronghold remains 200 x 200 until that integration pass.
- Validation still required in Godot 4.7.2: projection/picking alignment, map-edge pan clamp, zoom, and all aspect ratios.
