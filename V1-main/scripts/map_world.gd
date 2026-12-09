class_name BLKMapWorld
extends Node2D
## Procedural 200x200 isometric battlefield.
## Terrain and environmental dressing are drawn by chunk CanvasItems to avoid
## creating one scene node per tile or prop.

const CHUNK_SIZE := 16
const MAP_SEED := 271828

const GRASS_COLORS := [
    Color("#718b4c"), Color("#789451"), Color("#6c8546"), Color("#668044")
]
const FOREST_COLORS := [
    Color("#496b43"), Color("#42633e"), Color("#527349")
]
const ROCK_COLORS := [
    Color("#918b78"), Color("#817c6d"), Color("#a19a85")
]
const WATER_COLORS := [
    Color("#477f91"), Color("#4b8798"), Color("#42778c")
]
const SHALLOW_COLOR := Color("#83aaa0")
const MOUNTAIN_COLOR := Color("#777566")
const FARM_COLOR := Color("#a58e53")
const SHORE_COLOR := Color("#b5b083")

var terrain_grid: PackedInt32Array = PackedInt32Array()
var _noise := FastNoiseLite.new()
var _atlas_texture: Texture2D
var _chunks: Array[Node2D] = []

class TerrainChunk extends Node2D:
    var grid: PackedInt32Array
    var atlas_texture: Texture2D
    var start_x := 0
    var start_y := 0
    var end_x := 0
    var end_y := 0
    var map_width := 200
    var map_height := 200

    func _draw() -> void:
        # Pass 1: draw every terrain diamond from the shared atlas.
        for y in range(start_y, end_y):
            for x in range(start_x, end_x):
                var terrain := grid[y * map_width + x]
                var center := BLKMapData.tile_to_world(Vector2i(x, y)) - position
                var variation := _hash(x, y, 4)
                var destination := Rect2(center - Vector2(16, 8), Vector2(32, 16))
                draw_texture_rect_region(
                    atlas_texture,
                    destination,
                    BLKTerrainAtlas.get_region(terrain, variation),
                    Color.WHITE,
                    false,
                    true
                )

        # Pass 2: draw lightweight environment sprites/details above the ground.
        for y in range(start_y, end_y):
            for x in range(start_x, end_x):
                var terrain := grid[y * map_width + x]
                var center := BLKMapData.tile_to_world(Vector2i(x, y)) - position
                var variation := _hash(x, y, 4)
                _draw_terrain_detail(terrain, center, x, y, variation)
                _draw_shoreline(center, x, y)

    func _diamond(center: Vector2) -> PackedVector2Array:
        return PackedVector2Array([
            center + Vector2(0, -8),
            center + Vector2(16, 0),
            center + Vector2(0, 8),
            center + Vector2(-16, 0)
        ])

    func _base_color(terrain: int, variation: int) -> Color:
        match terrain:
            BLKMapData.Terrain.FOREST:
                return FOREST_COLORS[variation % FOREST_COLORS.size()]
            BLKMapData.Terrain.ROCK:
                return ROCK_COLORS[variation % ROCK_COLORS.size()]
            BLKMapData.Terrain.WATER:
                return WATER_COLORS[variation % WATER_COLORS.size()]
            BLKMapData.Terrain.SHALLOW_WATER:
                return SHALLOW_COLOR
            BLKMapData.Terrain.MOUNTAIN:
                return MOUNTAIN_COLOR.lightened(float(variation) * 0.025)
            BLKMapData.Terrain.FARM:
                return FARM_COLOR
            _:
                return GRASS_COLORS[variation % GRASS_COLORS.size()]

    func _draw_terrain_detail(terrain: int, center: Vector2, x: int, y: int, variation: int) -> void:
        match terrain:
            BLKMapData.Terrain.GRASS:
                _draw_grass(center, x, y, variation)
            BLKMapData.Terrain.FOREST:
                if _hash(x, y, 3) == 0:
                    _draw_tree(center + Vector2(_offset(x, y, 7), _offset(y, x, 3)), variation)
            BLKMapData.Terrain.ROCK:
                _draw_rock(center, variation)
            BLKMapData.Terrain.MOUNTAIN:
                _draw_mountain(center, variation)
            BLKMapData.Terrain.WATER, BLKMapData.Terrain.SHALLOW_WATER:
                _draw_water_detail(center, variation)
            BLKMapData.Terrain.FARM:
                _draw_farm(center, variation)

        # Sparse decorative trees on open grass break up large empty fields.
        if terrain == BLKMapData.Terrain.GRASS and _hash(x + 19, y + 7, 31) == 0:
            _draw_tree(center + Vector2(0, -1), variation)

    func _draw_grass(center: Vector2, x: int, y: int, variation: int) -> void:
        if _hash(x, y, 2) != 0:
            return
        var seed_value := _hash(x * 3 + 1, y * 5 + 2, 97)
        var tuft := center + Vector2(float(seed_value % 15) - 7.0, float((seed_value / 7) % 5) - 1.0)
        var blade_color := Color("#b0b878").darkened(float(variation) * 0.035)
        draw_line(tuft, tuft + Vector2(-1.2, -2.0), blade_color, 0.65, true)
        draw_line(tuft + Vector2(1, 0), tuft + Vector2(2, -2.2), blade_color, 0.65, true)
        if seed_value % 3 == 0:
            draw_circle(center + Vector2(-7, 2), 0.65, Color("#c1b77a"))

    func _draw_tree(center: Vector2, variation: int) -> void:
        var trunk := center + Vector2(0, 1)
        draw_line(trunk, trunk + Vector2(0, 4), Color("#60452d"), 1.7, true)
        draw_circle(center + Vector2(0, -2), 5.0, Color("#294a32"))
        draw_circle(center + Vector2(-2.5, -3.2), 3.7, Color("#3e6840"))
        draw_circle(center + Vector2(2.5, -3.0), 3.5, Color("#527a46"))
        draw_circle(center + Vector2(-1, -5.0), 2.1, Color("#6e8b4d").darkened(float(variation) * 0.025))

    func _draw_rock(center: Vector2, variation: int) -> void:
        var offset := Vector2(float(variation % 3) - 1.0, float((variation + 1) % 3) - 1.0)
        var p := center + offset
        draw_colored_polygon(PackedVector2Array([
            p + Vector2(-5, 2), p + Vector2(-3, -2),
            p + Vector2(1, -4), p + Vector2(5, -1),
            p + Vector2(4, 3), p + Vector2(-2, 4)
        ]), Color("#625f55"))
        draw_line(p + Vector2(-2, -1), p + Vector2(1, -3), Color("#c0b69a"), 0.8, true)
        draw_circle(p + Vector2(7, 3), 1.2, Color("#aaa28e"))

    func _draw_mountain(center: Vector2, variation: int) -> void:
        var peak_height := 7.0 + float(variation)
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(-10, 4), center + Vector2(-4, -peak_height),
            center + Vector2(2, -2), center + Vector2(7, -5),
            center + Vector2(12, 4)
        ]), Color("#55584f"))
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(-4, -peak_height),
            center + Vector2(0, -peak_height + 5),
            center + Vector2(2, -2),
            center + Vector2(-1, -1)
        ]), Color("#b6ad91"))

    func _draw_water_detail(center: Vector2, variation: int) -> void:
        var y_offset := float(variation % 3) - 1.0
        draw_line(center + Vector2(-6, y_offset), center + Vector2(-1, y_offset - 0.5), Color("#a4c4bb"), 0.7, true)
        draw_line(center + Vector2(2, y_offset + 2), center + Vector2(7, y_offset + 1.5), Color("#a4c4bb").darkened(0.12), 0.7, true)

    func _draw_farm(center: Vector2, variation: int) -> void:
        var furrow := Color("#6f633d")
        for row in range(3):
            var y := -3.0 + float(row) * 2.5
            draw_line(center + Vector2(-8, y), center + Vector2(8, y), furrow, 0.65, true)
        draw_line(center + Vector2(-5, -4), center + Vector2(5, -4), Color("#c1a66a"), 0.55, true)

    func _draw_shoreline(center: Vector2, x: int, y: int) -> void:
        var top := center + Vector2(0, -8)
        var right := center + Vector2(16, 0)
        var bottom := center + Vector2(0, 8)
        var left := center + Vector2(-16, 0)
        var shore := SHORE_COLOR

        if _terrain_at(x + 1, y) == BLKMapData.Terrain.WATER or _terrain_at(x + 1, y) == BLKMapData.Terrain.SHALLOW_WATER:
            draw_line(right, bottom, shore, 1.0, true)
        if _terrain_at(x - 1, y) == BLKMapData.Terrain.WATER or _terrain_at(x - 1, y) == BLKMapData.Terrain.SHALLOW_WATER:
            draw_line(left, top, shore, 1.0, true)
        if _terrain_at(x, y + 1) == BLKMapData.Terrain.WATER or _terrain_at(x, y + 1) == BLKMapData.Terrain.SHALLOW_WATER:
            draw_line(left, bottom, shore, 1.0, true)
        if _terrain_at(x, y - 1) == BLKMapData.Terrain.WATER or _terrain_at(x, y - 1) == BLKMapData.Terrain.SHALLOW_WATER:
            draw_line(top, right, shore, 1.0, true)

    func _terrain_at(x: int, y: int) -> int:
        if x < 0 or y < 0 or x >= map_width or y >= map_height:
            return BLKMapData.Terrain.MOUNTAIN
        return grid[y * map_width + x]

    func _hash(x: int, y: int, modulus: int) -> int:
        return posmod(x * 73856093 + y * 19349663 + 83492791, modulus)

    func _offset(x: int, y: int, modulus: int) -> float:
        return float(_hash(x, y, modulus)) - float(modulus - 1) * 0.5

func _ready() -> void:
    _noise.seed = MAP_SEED
    _noise.frequency = 0.035
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _generate_terrain()
    _atlas_texture = BLKTerrainAtlas.create_texture()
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
            chunk.atlas_texture = _atlas_texture
            chunk.start_x = start_x
            chunk.start_y = start_y
            chunk.end_x = mini(start_x + CHUNK_SIZE, BLKMapData.MAP_WIDTH)
            chunk.end_y = mini(start_y + CHUNK_SIZE, BLKMapData.MAP_HEIGHT)
            chunk.map_width = BLKMapData.MAP_WIDTH
            chunk.map_height = BLKMapData.MAP_HEIGHT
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
