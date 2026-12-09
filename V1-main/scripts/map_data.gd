class_name BLKMapData
extends RefCounted

const MAP_WIDTH := 200
const MAP_HEIGHT := 200
const TILE_WIDTH := 32.0
const TILE_HEIGHT := 16.0
const SPAWN_MARGIN_TILES := 6

## Supported skirmish map presets. Dimensions are tile counts, not pixels.
const MAP_SIZE_PRESETS := {
    "tiny": {"label": "Tiny", "width": 120, "height": 120, "players": 2},
    "small": {"label": "Small", "width": 144, "height": 144, "players": 3},
    "medium": {"label": "Medium", "width": 168, "height": 168, "players": 4},
    "normal": {"label": "Normal", "width": 200, "height": 200, "players": 6},
    "large": {"label": "Large", "width": 220, "height": 220, "players": 8},
    "giant": {"label": "Giant", "width": 240, "height": 240, "players": 8},
    "ludicrous": {"label": "Ludicrous", "width": 480, "height": 480, "players": 8}
}

static func get_map_size_preset(preset_id: String) -> Dictionary:
    return MAP_SIZE_PRESETS.get(preset_id.to_lower(), MAP_SIZE_PRESETS["normal"]).duplicate(true)

enum Terrain { GRASS, FOREST, ROCK, WATER, SHALLOW_WATER, FARM, MOUNTAIN }

static func tile_to_world(tile: Vector2i) -> Vector2:
    return Vector2((tile.x - tile.y) * TILE_WIDTH * 0.5, (tile.x + tile.y) * TILE_HEIGHT * 0.5)

static func world_to_tile(world: Vector2) -> Vector2i:
    var half_w := TILE_WIDTH * 0.5
    var half_h := TILE_HEIGHT * 0.5
    var tx := int(floor(world.x / half_w + world.y / half_h) * 0.5)
    var ty := int(floor(world.y / half_h - world.x / half_w) * 0.5)
    return Vector2i(tx, ty)

static func get_spawn_tiles() -> Array[Vector2i]:
    # Two opposing corner starts, kept six tiles inside the map boundary.
    return [
        Vector2i(SPAWN_MARGIN_TILES, MAP_HEIGHT - SPAWN_MARGIN_TILES - 1),
        Vector2i(MAP_WIDTH - SPAWN_MARGIN_TILES - 1, SPAWN_MARGIN_TILES)
    ]

static func is_inside(tile: Vector2i) -> bool:
    return tile.x >= 0 and tile.y >= 0 and tile.x < MAP_WIDTH and tile.y < MAP_HEIGHT

static func is_walkable(terrain: int) -> bool:
    return terrain not in [Terrain.WATER, Terrain.MOUNTAIN]

static func is_buildable(terrain: int) -> bool:
    return terrain in [Terrain.GRASS, Terrain.FARM]
