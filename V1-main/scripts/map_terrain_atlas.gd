class_name BLKTerrainAtlas
extends RefCounted
## Builds a compact nearest-filtered terrain atlas once at map startup.
## This is a procedural placeholder atlas; authored PNG atlases can replace it
## without changing the map renderer's tile-to-atlas contract.

const TILE_SIZE := Vector2i(32, 16)
const VARIANTS_PER_TERRAIN := 2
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
            var pattern := posmod(px * 13 + py * 29 + terrain * 17 + variant * 7, 23)
            if pattern == 0:
                pixel_color = base.lightened(0.13)
            elif pattern == 1:
                pixel_color = base.darkened(0.10)
            elif terrain == BLKMapData.Terrain.WATER and pattern < 5:
                pixel_color = Color("#8eb8bb")
            elif terrain == BLKMapData.Terrain.FARM and py % 4 == 0:
                pixel_color = Color("#75623e")
            elif terrain == BLKMapData.Terrain.ROCK and pattern < 4:
                pixel_color = Color("#b1a78f")

            if diamond_distance > 0.91:
                pixel_color = pixel_color.darkened(0.12)
            image.set_pixel(origin_x + px, py, pixel_color)

static func _base_color(terrain: int, variant: int) -> Color:
    match terrain:
        BLKMapData.Terrain.FOREST:
            return Color("#496b43") if variant == 0 else Color("#42633e")
        BLKMapData.Terrain.ROCK:
            return Color("#918b78") if variant == 0 else Color("#817c6d")
        BLKMapData.Terrain.WATER:
            return Color("#477f91") if variant == 0 else Color("#4b8798")
        BLKMapData.Terrain.SHALLOW_WATER:
            return Color("#83aaa0")
        BLKMapData.Terrain.FARM:
            return Color("#a58e53")
        BLKMapData.Terrain.MOUNTAIN:
            return Color("#777566") if variant == 0 else Color("#817d6c")
        _:
            return Color("#718b4c") if variant == 0 else Color("#668044")
