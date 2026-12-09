class_name BLKTerrainAtlas
extends RefCounted
## Builds a compact nearest-filtered terrain atlas once at map startup.
## This is a procedural placeholder atlas; authored PNG atlases can replace it
## without changing the map renderer's tile-to-atlas contract.

const TILE_SIZE := Vector2i(32, 16)
const VARIANTS_PER_TERRAIN := 4
const TERRAIN_COUNT := 7

static func create_texture() -> ImageTexture:
    var image := Image.create(TILE_SIZE.x * TERRAIN_COUNT * VARIANTS_PER_TERRAIN, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
    for terrain in range(TERRAIN_COUNT):
        for variant in range(VARIANTS_PER_TERRAIN):
            _paint_tile(image, terrain, variant)
    return ImageTexture.create_from_image(image)

static func get_region(terrain: int, variant: int) -> Rect2:
    var atlas_index := terrain * VARIANTS_PER_TERRAIN + posmod(variant, VARIANTS_PER_TERRAIN)
    return Rect2(atlas_index * TILE_SIZE.x, 0, TILE_SIZE.x, TILE_SIZE.y)

static func _paint_tile(image: Image, terrain: int, variant: int) -> void:
    var index := terrain * VARIANTS_PER_TERRAIN + variant
    var origin_x := index * TILE_SIZE.x
    var base := _base_color(terrain, variant)
    for py in range(TILE_SIZE.y):
        for px in range(TILE_SIZE.x):
            var diamond_distance := absf(float(px) - 15.5) / 16.0 + absf(float(py) - 7.5) / 8.0
            if diamond_distance > 1.0:
                image.set_pixel(origin_x + px, py, Color(0, 0, 0, 0))
                continue

            var pixel_color := base
            var pattern := posmod(px * 13 + py * 29 + terrain * 17 + variant * 7, 29)
            if pattern == 0:
                pixel_color = base.lightened(0.15)
            elif pattern == 1 or pattern == 2:
                pixel_color = base.darkened(0.09)
            elif terrain == BLKMapData.Terrain.WATER and pattern < 7:
                pixel_color = Color("#8eb8bb")
            elif terrain == BLKMapData.Terrain.FARM and (py + variant) % 4 == 0:
                pixel_color = Color("#75623e")
            elif terrain == BLKMapData.Terrain.ROCK and pattern < 6:
                pixel_color = Color("#b1a78f")
            elif terrain == BLKMapData.Terrain.GRASS and pattern < 5:
                pixel_color = Color("#87975a") if pattern == 3 else Color("#667d43")
            elif terrain == BLKMapData.Terrain.FOREST and pattern < 5:
                pixel_color = Color("#5c7947") if pattern == 3 else Color("#3b5d39")

            # Subtle upper-left light and lower-right shade give the diamond
            # a tactile RTS tile bevel without using real-time 2D lights.
            if px + py < 13 and diamond_distance < 0.82:
                pixel_color = pixel_color.lightened(0.035)
            elif px + py > 33 and diamond_distance < 0.82:
                pixel_color = pixel_color.darkened(0.045)
            if diamond_distance > 0.91:
                pixel_color = pixel_color.darkened(0.10)
            image.set_pixel(origin_x + px, py, pixel_color)

static func _base_color(terrain: int, variant: int) -> Color:
    var base: Color
    match terrain:
        BLKMapData.Terrain.FOREST:
            base = Color("#496b43")
        BLKMapData.Terrain.ROCK:
            base = Color("#918b78")
        BLKMapData.Terrain.WATER:
            base = Color("#477f91")
        BLKMapData.Terrain.SHALLOW_WATER:
            base = Color("#83aaa0")
        BLKMapData.Terrain.FARM:
            base = Color("#a58e53")
        BLKMapData.Terrain.MOUNTAIN:
            base = Color("#777566")
        _:
            base = Color("#718b4c")

    match variant:
        1:
            return base.lightened(0.045)
        2:
            return base.darkened(0.045)
        3:
            return base.lerp(Color("#8a8964"), 0.07)
        _:
            return base


const OBJECT_CELL_SIZE := Vector2i(32, 32)
const OBJECT_COUNT := 3

static func create_object_texture() -> ImageTexture:
    var image := Image.create(OBJECT_CELL_SIZE.x * OBJECT_COUNT, OBJECT_CELL_SIZE.y, false, Image.FORMAT_RGBA8)
    _paint_tree(image, 0)
    _paint_rock(image, OBJECT_CELL_SIZE.x)
    _paint_mountain(image, OBJECT_CELL_SIZE.x * 2)
    return ImageTexture.create_from_image(image)

static func get_object_region(object_index: int) -> Rect2:
    return Rect2(posmod(object_index, OBJECT_COUNT) * OBJECT_CELL_SIZE.x, 0, OBJECT_CELL_SIZE.x, OBJECT_CELL_SIZE.y)

static func _paint_tree(image: Image, origin_x: int) -> void:
    for y in range(8, 30):
        for x in range(5, 27):
            var dx := float(x) - 16.0
            var dy := float(y) - 15.0
            var canopy := (dx * dx) / 100.0 + (dy * dy) / 64.0 <= 1.0
            if canopy:
                var shade := posmod(x * 7 + y * 11, 5)
                var color := Color("#345b38")
                if shade == 0:
                    color = Color("#66874b")
                elif shade == 1:
                    color = Color("#4e7542")
                image.set_pixel(origin_x + x, y, color)
    for y in range(20, 30):
        for x in range(14, 18):
            image.set_pixel(origin_x + x, y, Color("#765033"))
    image.set_pixel(origin_x + 12, 10, Color("#83a35a"))
    image.set_pixel(origin_x + 19, 13, Color("#789750"))

static func _paint_rock(image: Image, origin_x: int) -> void:
    for y in range(13, 27):
        for x in range(5, 28):
            var dx := (float(x) - 16.0) / 11.0
            var dy := (float(y) - 20.0) / 7.0
            if dx * dx + dy * dy <= 1.0:
                var color := Color("#777568")
                if y < 19 and x < 18:
                    color = Color("#aaa28d")
                elif posmod(x + y, 4) == 0:
                    color = Color("#625f55")
                image.set_pixel(origin_x + x, y, color)

static func _paint_mountain(image: Image, origin_x: int) -> void:
    for y in range(5, 29):
        var half_width := int(float(y - 5) * 0.52)
        for x in range(16 - half_width, 17 + half_width):
            var color := Color("#626257")
            if y < 12 and x < 16:
                color = Color("#c8c1a8")
            elif x < 16:
                color = Color("#8b8777")
            image.set_pixel(origin_x + x, y, color)
