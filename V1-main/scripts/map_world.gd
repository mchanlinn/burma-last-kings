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
var _object_texture: Texture2D
var _chunks: Array[Node2D] = []
var _object_layer: BLKMapObjectLayer
var _occupied_building_tiles: Dictionary = {}
var _navigation_grid: AStarGrid2D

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
            BLKMapData.Terrain.WATER, BLKMapData.Terrain.SHALLOW_WATER:
                _draw_water_detail(center, variation)
            BLKMapData.Terrain.FARM:
                _draw_farm(center, variation)

    func _draw_grass(center: Vector2, x: int, y: int, variation: int) -> void:
        if _hash(x, y, 3) != 0:
            return
        var seed_value := _hash(x * 3 + 1, y * 5 + 2, 97)
        var tuft := center + Vector2(float(seed_value % 15) - 7.0, float((seed_value / 7) % 5) - 1.0)
        var blade_color := Color("#b0b878").darkened(float(variation) * 0.035)
        draw_line(tuft, tuft + Vector2(-1.2, -2.0), blade_color, 0.65, true)
        draw_line(tuft + Vector2(1, 0), tuft + Vector2(2, -2.2), blade_color, 0.65, true)
        if seed_value % 3 == 0:
            draw_circle(center + Vector2(-7, 2), 0.65, Color("#c1b77a"))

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
    queue_redraw()
    _noise.frequency = 0.035
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _generate_terrain()
    _build_navigation_grid()
    MapVisualSettings.settings_changed.connect(_on_visual_settings_changed)
    _apply_visual_profile()
    _build_chunks()
    _build_object_layer()

func _apply_visual_profile() -> void:
    var profile: Dictionary = MapVisualSettings.get_profile()
    set_lighting(
        float(profile.get("brightness", 0.94)),
        float(profile.get("contrast", 1.06)),
        float(profile.get("saturation", 0.86)),
        float(profile.get("warmth", 0.012))
    )

func _on_visual_settings_changed(
    brightness: float,
    contrast: float,
    saturation: float,
    warmth: float
) -> void:
    set_lighting(brightness, contrast, saturation, warmth)

## Adjust battlefield brightness, contrast, saturation, and warm/cool balance.
## Regrading happens only when settings change, never every frame.
func set_lighting(brightness: float, contrast: float, saturation: float, warmth: float = 0.012) -> void:
    _atlas_texture = BLKMapLighting.grade_texture(
        BLKTerrainAtlas.create_texture(), brightness, contrast, saturation, warmth
    )
    _object_texture = BLKMapLighting.grade_texture(
        BLKTerrainAtlas.create_object_texture(), brightness, contrast, saturation, warmth
    )

    # A subtle warm-neutral tint also affects vector-drawn terrain details.
    modulate = Color(0.98, 0.97, 0.94, 1.0)

    for chunk in _chunks:
        chunk.atlas_texture = _atlas_texture
        chunk.queue_redraw()
    if is_instance_valid(_object_layer):
        _object_layer.set_atlas(_object_texture)

func _build_object_layer() -> void:
    _object_layer = BLKMapObjectLayer.new()
    _object_layer.name = "DepthSortedObjects"
    _object_layer.set_atlas(_object_texture)
    var records: Array[Dictionary] = []
    for y in range(BLKMapData.MAP_HEIGHT):
        for x in range(BLKMapData.MAP_WIDTH):
            var terrain := get_terrain(Vector2i(x, y))
            var seed_value := posmod(x * 73856093 + y * 19349663 + 83492791, 97)
            if terrain == BLKMapData.Terrain.FOREST and seed_value % 5 == 0:
                records.append({"kind": "tree", "tile": Vector2i(x, y), "depth": x + y})
            elif terrain == BLKMapData.Terrain.ROCK and seed_value % 3 == 0:
                records.append({"kind": "rock", "tile": Vector2i(x, y), "depth": x + y})
            elif terrain == BLKMapData.Terrain.MOUNTAIN and seed_value % 5 == 0:
                records.append({"kind": "mountain", "tile": Vector2i(x, y), "depth": x + y})
            elif terrain == BLKMapData.Terrain.GRASS and posmod(x * 19 + y * 23 + 31, 37) == 0:
                records.append({"kind": "tree", "tile": Vector2i(x, y), "depth": x + y})
    _object_layer.set_objects(records)
    add_child(_object_layer)

    # Draw the boundary above terrain and props so it remains readable.
    var boundary := Line2D.new()
    boundary.name = "BattlefieldBoundary"
    boundary.points = PackedVector2Array([
        Vector2(0.0, -8.0),
        Vector2(3200.0, 1592.0),
        Vector2(0.0, 3192.0),
        Vector2(-3200.0, 1592.0),
        Vector2(0.0, -8.0)
    ])
    boundary.width = 2.2
    boundary.default_color = Color("#c6a56a", 0.92)
    boundary.antialiased = true
    boundary.z_index = 100
    add_child(boundary)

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


## Build one reusable navigation grid; update only cells affected by buildings.
func _build_navigation_grid() -> void:
    _navigation_grid = AStarGrid2D.new()
    _navigation_grid.region = Rect2i(0, 0, BLKMapData.MAP_WIDTH, BLKMapData.MAP_HEIGHT)
    _navigation_grid.cell_size = Vector2.ONE
    _navigation_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    _navigation_grid.update()
    for y in range(BLKMapData.MAP_HEIGHT):
        for x in range(BLKMapData.MAP_WIDTH):
            var tile := Vector2i(x, y)
            _navigation_grid.set_point_solid(tile, not BLKMapData.is_walkable(get_terrain(tile)))

## Find an orthogonal route; an empty array means no valid route exists.
func find_path(start_tile: Vector2i, destination_tile: Vector2i) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    if _navigation_grid == null:
        return result
    if not BLKMapData.is_inside(start_tile) or not BLKMapData.is_inside(destination_tile):
        return result
    if not BLKMapData.is_walkable(get_terrain(start_tile)):
        return result
    if not BLKMapData.is_walkable(get_terrain(destination_tile)):
        return result
    if _occupied_building_tiles.has(destination_tile):
        return result
    var raw_path: Array[Vector2i] = _navigation_grid.get_id_path(start_tile, destination_tile)
    for tile in raw_path:
        result.append(tile)
    return result

func can_place_building(tile: Vector2i, footprint: Vector2i = Vector2i(2, 2)) -> bool:
    for y in range(footprint.y):
        for x in range(footprint.x):
            var cell := tile + Vector2i(x, y)
            if not BLKMapData.is_inside(cell):
                return false
            if not BLKMapData.is_buildable(get_terrain(cell)):
                return false
            if _occupied_building_tiles.has(cell):
                return false
    return true

func reserve_building_footprint(object_id: String, tile: Vector2i, footprint: Vector2i = Vector2i(2, 2)) -> bool:
    if not can_place_building(tile, footprint):
        return false
    for y in range(footprint.y):
        for x in range(footprint.x):
            var cell := tile + Vector2i(x, y)
            _occupied_building_tiles[cell] = object_id
            if _navigation_grid != null:
                _navigation_grid.set_point_solid(cell, true)
    return true

func release_building_footprint(object_id: String) -> void:
    var cells: Array = _occupied_building_tiles.keys()
    for cell in cells:
        if str(_occupied_building_tiles[cell]) == object_id:
            _occupied_building_tiles.erase(cell)
            if _navigation_grid != null:
                _navigation_grid.set_point_solid(cell, not BLKMapData.is_walkable(get_terrain(cell)))

func set_selected_world_object(object_id: String) -> void:
    if is_instance_valid(_object_layer):
        _object_layer.set_selected_object(object_id)

func add_world_object(object_id: String, kind: String, tile: Vector2i) -> bool:
    if not BLKMapData.is_inside(tile) or not is_instance_valid(_object_layer):
        return false
    _object_layer.add_object(object_id, kind, tile)
    return true

func add_world_object_at_position(object_id: String, kind: String, world_position: Vector2) -> void:
    if is_instance_valid(_object_layer):
        _object_layer.add_object_at_world(object_id, kind, world_position)

func update_world_object_position(object_id: String, world_position: Vector2) -> void:
    if is_instance_valid(_object_layer):
        _object_layer.update_object_world_position(object_id, world_position)

func remove_world_object(object_id: String) -> void:
    if is_instance_valid(_object_layer):
        _object_layer.remove_object(object_id)

func get_world_object_count() -> int:
    if not is_instance_valid(_object_layer):
        return 0
    return _object_layer.get_object_count()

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
