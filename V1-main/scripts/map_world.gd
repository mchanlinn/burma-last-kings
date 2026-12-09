class_name BLKMapWorld
extends Node2D
## Procedural 200x200 isometric terrain foundation.
## Visual-only V1: gameplay occupancy and navigation are kept in BLKMapData consumers.

const HALF_TILE := Vector2(BLKMapData.TILE_WIDTH * 0.5, BLKMapData.TILE_HEIGHT * 0.5)
const MAP_SEED := 271828
const GRASS_COLORS := [Color("#647d42"), Color("#6d8748"), Color("#718b4c"), Color("#5e783e")]
const FOREST_COLOR := Color("#355438")
const ROCK_COLOR := Color("#777565")
const WATER_COLOR := Color("#426f83")
const SHALLOW_COLOR := Color("#6d9b9a")
const MOUNTAIN_COLOR := Color("#69675d")

var terrain_grid: PackedInt32Array = PackedInt32Array()
var _noise := FastNoiseLite.new()

func _ready() -> void:
    _noise.seed = MAP_SEED
    _noise.frequency = 0.035
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _generate_terrain()
    queue_redraw()

func _generate_terrain() -> void:
    terrain_grid.resize(BLKMapData.MAP_WIDTH * BLKMapData.MAP_HEIGHT)
    for y in range(BLKMapData.MAP_HEIGHT):
        for x in range(BLKMapData.MAP_WIDTH):
            var n := _noise.get_noise_2d(float(x), float(y))
            var terrain := BLKMapData.Terrain.GRASS
            # Keep both starting areas and their approach corridors mostly open.
            var p1 := Vector2(x, y).distance_to(Vector2(6, 193))
            var p2 := Vector2(x, y).distance_to(Vector2(193, 6))
            var safe_start := p1 < 17.0 or p2 < 17.0
            if not safe_start:
                if n < -0.52:
                    terrain = BLKMapData.Terrain.WATER
                elif n < -0.43:
                    terrain = BLKMapData.Terrain.SHALLOW_WATER
                elif n > 0.58:
                    terrain = BLKMapData.Terrain.FOREST
                elif n > 0.43:
                    terrain = BLKMapData.Terrain.ROCK
                elif n > 0.30:
                    terrain = BLKMapData.Terrain.MOUNTAIN
            terrain_grid[y * BLKMapData.MAP_WIDTH + x] = terrain

func get_terrain(tile: Vector2i) -> int:
    if not BLKMapData.is_inside(tile):
        return BLKMapData.Terrain.MOUNTAIN
    return terrain_grid[tile.y * BLKMapData.MAP_WIDTH + tile.x]

func _draw() -> void:
    # Diamond tile rendering; only the map's own draw layer is rendered here.
    for y in range(BLKMapData.MAP_HEIGHT):
        for x in range(BLKMapData.MAP_WIDTH):
            var tile := Vector2i(x, y)
            var center := BLKMapData.tile_to_world(tile)
            var terrain := get_terrain(tile)
            var color := _terrain_color(terrain, x, y)
            var points := PackedVector2Array([
                center + Vector2(0, -HALF_TILE.y),
                center + Vector2(HALF_TILE.x, 0),
                center + Vector2(0, HALF_TILE.y),
                center + Vector2(-HALF_TILE.x, 0)
            ])
            draw_colored_polygon(points, color)
            draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), color.darkened(0.12), 0.55, true)

func _terrain_color(terrain: int, x: int, y: int) -> Color:
    var variation := posmod(x * 17 + y * 31, GRASS_COLORS.size())
    match terrain:
        BLKMapData.Terrain.FOREST:
            return FOREST_COLOR.lightened(float(variation) * 0.025)
        BLKMapData.Terrain.ROCK:
            return ROCK_COLOR.lightened(float(variation) * 0.025)
        BLKMapData.Terrain.WATER:
            return WATER_COLOR.lightened(float(variation) * 0.02)
        BLKMapData.Terrain.SHALLOW_WATER:
            return SHALLOW_COLOR.lightened(float(variation) * 0.02)
        BLKMapData.Terrain.MOUNTAIN:
            return MOUNTAIN_COLOR.lightened(float(variation) * 0.02)
        BLKMapData.Terrain.FARM:
            return Color("#9b864b")
        _:
            return GRASS_COLORS[variation]

func get_spawn_world_positions() -> Array[Vector2]:
    var result: Array[Vector2] = []
    for tile in BLKMapData.get_spawn_tiles():
        result.append(BLKMapData.tile_to_world(tile))
    return result
