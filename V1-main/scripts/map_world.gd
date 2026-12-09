class_name BLKMapWorld
extends Node2D
## Procedural 200x200 isometric terrain foundation.
## Terrain is split into independent CanvasItems so Godot can cull off-screen chunks.
## Gameplay occupancy and navigation remain in BLKMapData consumers.

const CHUNK_SIZE := 16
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
var _chunks: Array[Node2D] = []

class TerrainChunk extends Node2D:
    var grid: PackedInt32Array
    var start_x := 0
    var start_y := 0
    var end_x := 0
    var end_y := 0
    var map_width := 200

    func _draw() -> void:
        for y in range(start_y, end_y):
            for x in range(start_x, end_x):
                var terrain := grid[y * map_width + x]
                var center := BLKMapData.tile_to_world(Vector2i(x, y)) - position
                var variation := posmod(x * 17 + y * 31, 4)
                var color := _color_for(terrain, variation)
                var points := PackedVector2Array([
                    center + Vector2(0, -8),
                    center + Vector2(16, 0),
                    center + Vector2(0, 8),
                    center + Vector2(-16, 0)
                ])
                draw_colored_polygon(points, color)
                draw_polyline(
                    PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]),
                    color.darkened(0.12), 0.55, true
                )

    func _color_for(terrain: int, variation: int) -> Color:
        match terrain:
            BLKMapData.Terrain.FOREST:
                return Color("#355438").lightened(float(variation) * 0.025)
            BLKMapData.Terrain.ROCK:
                return Color("#777565").lightened(float(variation) * 0.025)
            BLKMapData.Terrain.WATER:
                return Color("#426f83").lightened(float(variation) * 0.02)
            BLKMapData.Terrain.SHALLOW_WATER:
                return Color("#6d9b9a").lightened(float(variation) * 0.02)
            BLKMapData.Terrain.MOUNTAIN:
                return Color("#69675d").lightened(float(variation) * 0.02)
            BLKMapData.Terrain.FARM:
                return Color("#9b864b")
            _:
                var grass := [
                    Color("#647d42"), Color("#6d8748"),
                    Color("#718b4c"), Color("#5e783e")
                ]
                return grass[variation]

func _ready() -> void:
    _noise.seed = MAP_SEED
    _noise.frequency = 0.035
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _generate_terrain()
    _build_chunks()

func _generate_terrain() -> void:
    terrain_grid.resize(BLKMapData.MAP_WIDTH * BLKMapData.MAP_HEIGHT)
    for y in range(BLKMapData.MAP_HEIGHT):
        for x in range(BLKMapData.MAP_WIDTH):
            var n := _noise.get_noise_2d(float(x), float(y))
            var terrain := BLKMapData.Terrain.GRASS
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

func _build_chunks() -> void:
    for child in get_children():
        child.queue_free()
    _chunks.clear()

    for start_y in range(0, BLKMapData.MAP_HEIGHT, CHUNK_SIZE):
        for start_x in range(0, BLKMapData.MAP_WIDTH, CHUNK_SIZE):
            var chunk := TerrainChunk.new()
            chunk.name = "TerrainChunk_%d_%d" % [start_x / CHUNK_SIZE, start_y / CHUNK_SIZE]
            chunk.grid = terrain_grid
            chunk.start_x = start_x
            chunk.start_y = start_y
            chunk.end_x = mini(start_x + CHUNK_SIZE, BLKMapData.MAP_WIDTH)
            chunk.end_y = mini(start_y + CHUNK_SIZE, BLKMapData.MAP_HEIGHT)
            chunk.map_width = BLKMapData.MAP_WIDTH
            chunk.position = BLKMapData.tile_to_world(Vector2i(start_x, start_y))
            add_child(chunk)
            _chunks.append(chunk)

func get_terrain(tile: Vector2i) -> int:
    if not BLKMapData.is_inside(tile):
        return BLKMapData.Terrain.MOUNTAIN
    return terrain_grid[tile.y * BLKMapData.MAP_WIDTH + tile.x]

func get_spawn_world_positions() -> Array[Vector2]:
    var result: Array[Vector2] = []
    for tile in BLKMapData.get_spawn_tiles():
        result.append(BLKMapData.tile_to_world(tile))
    return result

func get_chunk_count() -> int:
    return _chunks.size()
