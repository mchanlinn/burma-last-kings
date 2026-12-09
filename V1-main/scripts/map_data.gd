class_name BLKMapData
extends RefCounted

const MAP_WIDTH := 200
const MAP_HEIGHT := 200
const TILE_WIDTH := 32.0
const TILE_HEIGHT := 16.0
const SPAWN_MARGIN_TILES := 6

enum Terrain { GRASS, FOREST, ROCK, WATER, SHALLOW_WATER, FARM, MOUNTAIN }

static func tile_to_world(tile: Vector2i) -> Vector2:
    return Vector2((tile.x - tile.y) * TILE_WIDTH * 0.5, (tile.x + tile.y) * TILE_HEIGHT * 0.5)

static func world_to_tile(world: Vector2) -> Vector2i:
    var half_w := TILE_WIDTH * 0.5
    var half_h := TILE_HEIGHT * 0.5
    var tx := int(floor(world.x / half_w + world.y / half_h) * 0.5)
    var ty := int(floor(world.y / half_h - world.x / half_w) * 0.5)
    return Vector2i(clampi(tx, 0, MAP_WIDTH - 1), clampi(ty, 0, MAP_HEIGHT - 1))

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
