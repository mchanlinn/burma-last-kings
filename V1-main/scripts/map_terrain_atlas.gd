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


const OBJECT_CELL_SIZE := Vector2i(64, 64)
const OBJECT_COUNT := 7
const OBJECT_TREE := 0
const OBJECT_ROCK := 1
const OBJECT_MOUNTAIN := 2
const OBJECT_GOLD_MINE := 3
const OBJECT_BARRACKS := 4
const OBJECT_HOUSE := 5
const OBJECT_PAGODA := 6

static func create_object_texture() -> ImageTexture:
    var image := Image.create(OBJECT_CELL_SIZE.x * OBJECT_COUNT, OBJECT_CELL_SIZE.y, false, Image.FORMAT_RGBA8)
    _paint_tree(image, 0)
    _paint_rock(image, OBJECT_CELL_SIZE.x)
    _paint_mountain(image, OBJECT_CELL_SIZE.x * 2)
    _paint_gold_mine(image, OBJECT_CELL_SIZE.x * 3)
    _paint_barracks(image, OBJECT_CELL_SIZE.x * 4)
    _paint_house(image, OBJECT_CELL_SIZE.x * 5)
    _paint_pagoda(image, OBJECT_CELL_SIZE.x * 6)
    return ImageTexture.create_from_image(image)

static func get_object_region(object_index: int) -> Rect2:
    var cell_x := posmod(object_index, OBJECT_COUNT) * OBJECT_CELL_SIZE.x
    if object_index < 3:
        return Rect2(cell_x, 0, 32, 32)
    return Rect2(cell_x, 0, OBJECT_CELL_SIZE.x, OBJECT_CELL_SIZE.y)

static func _paint_gold_mine(image: Image, ox: int) -> void:
    _paint_shadow(image, ox, 33, 49, 15, 4)
    _fill_rect(image, ox, Rect2i(17, 25, 30, 22), Color("#796044"))
    _fill_rect(image, ox, Rect2i(20, 28, 24, 17), Color("#a27c4e"))
    _fill_rect(image, ox, Rect2i(24, 32, 16, 13), Color("#4a392d"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(12, 28), Vector2(31, 12), Vector2(52, 28)]), Color("#8b6840"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(17, 27), Vector2(31, 17), Vector2(46, 27)]), Color("#c39b59"))
    _fill_rect(image, ox, Rect2i(29, 35, 5, 12), Color("#332b25"))
    _fill_rect(image, ox, Rect2i(18, 45, 28, 3), Color("#59432f"))

static func _paint_barracks(image: Image, ox: int) -> void:
    _paint_shadow(image, ox, 32, 51, 19, 4)
    _fill_rect(image, ox, Rect2i(12, 27, 40, 24), Color("#755039"))
    _fill_rect(image, ox, Rect2i(17, 31, 30, 17), Color("#b18455"))
    _fill_rect(image, ox, Rect2i(27, 37, 10, 14), Color("#382a24"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(8, 29), Vector2(32, 10), Vector2(56, 29)]), Color("#71372d"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(12, 27), Vector2(32, 14), Vector2(52, 27)]), Color("#a64c36"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(12, 27), Vector2(32, 31), Vector2(52, 27), Vector2(32, 23)]), Color("#5b3028"))
    _fill_rect(image, ox, Rect2i(14, 47, 36, 3), Color("#d0aa67"))

static func _paint_house(image: Image, ox: int) -> void:
    _paint_shadow(image, ox, 32, 51, 15, 4)
    _fill_rect(image, ox, Rect2i(17, 29, 30, 21), Color("#a8784b"))
    _fill_rect(image, ox, Rect2i(21, 34, 22, 14), Color("#d2ae78"))
    _fill_rect(image, ox, Rect2i(29, 39, 8, 11), Color("#4b3528"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(12, 30), Vector2(32, 15), Vector2(52, 30)]), Color("#65402f"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(16, 28), Vector2(32, 19), Vector2(48, 28)]), Color("#9a6240"))
    _fill_rect(image, ox, Rect2i(17, 47, 30, 3), Color("#67452f"))

static func _paint_pagoda(image: Image, ox: int) -> void:
    _paint_shadow(image, ox, 32, 54, 17, 4)
    _fill_rect(image, ox, Rect2i(20, 39, 24, 12), Color("#c49a55"))
    _fill_rect(image, ox, Rect2i(24, 31, 16, 10), Color("#e0bd70"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(13, 34), Vector2(32, 24), Vector2(51, 34), Vector2(32, 39)]), Color("#a94b32"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(17, 27), Vector2(32, 18), Vector2(47, 27), Vector2(32, 32)]), Color("#c65a38"))
    _fill_polygon(image, ox, PackedVector2Array([Vector2(22, 19), Vector2(32, 11), Vector2(42, 19), Vector2(32, 23)]), Color("#d5a84f"))
    _fill_rect(image, ox, Rect2i(30, 7, 4, 7), Color("#f0d27b"))
    _fill_rect(image, ox, Rect2i(18, 35, 28, 2), Color("#f0d27b"))

static func _paint_shadow(image: Image, ox: int, cx: int, cy: int, rx: int, ry: int) -> void:
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            var dx := float(x - cx) / float(rx)
            var dy := float(y - cy) / float(ry)
            if dx * dx + dy * dy <= 1.0:
                image.set_pixel(ox + x, y, Color(0.10, 0.12, 0.09, 0.58))

static func _fill_rect(image: Image, ox: int, rect: Rect2i, color: Color) -> void:
    for y in range(rect.position.y, rect.end.y):
        for x in range(rect.position.x, rect.end.x):
            image.set_pixel(ox + x, y, color)

static func _fill_polygon(image: Image, ox: int, points: PackedVector2Array, color: Color) -> void:
    var min_x := 64
    var min_y := 64
    var max_x := 0
    var max_y := 0
    for point in points:
        min_x = mini(min_x, int(point.x))
        min_y = mini(min_y, int(point.y))
        max_x = maxi(max_x, int(point.x))
        max_y = maxi(max_y, int(point.y))
    for y in range(min_y, max_y + 1):
        for x in range(min_x, max_x + 1):
            if Geometry2D.is_point_in_polygon(Vector2(x, y), points):
                image.set_pixel(ox + x, y, color)

static func _paint_tree(image: Image, origin_x: int) -> void:
    # Ground shadow.
    for y in range(25, 31):
        for x in range(4, 29):
            var dx := (float(x) - 16.0) / 12.0
            var dy := (float(y) - 28.0) / 3.0
            if dx * dx + dy * dy <= 1.0:
                image.set_pixel(origin_x + x, y, Color(0.12, 0.18, 0.10, 0.58))

    # Trunk is painted first so the canopy naturally covers its upper end.
    for y in range(17, 30):
        for x in range(13, 19):
            if x >= 14 and x <= 16:
                image.set_pixel(origin_x + x, y, Color("#98683d"))
            else:
                image.set_pixel(origin_x + x, y, Color("#62442e"))

    # Three overlapping canopy masses create a fuller, readable RTS tree.
    for y in range(3, 26):
        for x in range(3, 29):
            var left := pow((float(x) - 10.5) / 7.5, 2.0) + pow((float(y) - 15.0) / 8.5, 2.0) <= 1.0
            var crown := pow((float(x) - 16.0) / 9.5, 2.0) + pow((float(y) - 11.0) / 9.0, 2.0) <= 1.0
            var right := pow((float(x) - 22.0) / 7.0, 2.0) + pow((float(y) - 16.0) / 8.0, 2.0) <= 1.0
            if not left and not crown and not right:
                continue

            var edge := false
            if x > 3 and y > 3:
                var left_inner := pow((float(x) - 10.5) / 6.7, 2.0) + pow((float(y) - 15.0) / 7.7, 2.0) <= 1.0
                var crown_inner := pow((float(x) - 16.0) / 8.7, 2.0) + pow((float(y) - 11.0) / 8.2, 2.0) <= 1.0
                var right_inner := pow((float(x) - 22.0) / 6.2, 2.0) + pow((float(y) - 16.0) / 7.2, 2.0) <= 1.0
                edge = not left_inner and not crown_inner and not right_inner

            var pattern := posmod(x * 7 + y * 11, 11)
            var leaf_color := Color("#456d3e")
            if edge or pattern == 0:
                leaf_color = Color("#2f5134")
            elif pattern == 1 or pattern == 2 or (x < 14 and y < 12):
                leaf_color = Color("#72934f")
            elif pattern == 4 or pattern == 7:
                leaf_color = Color("#557d42")
            image.set_pixel(origin_x + x, y, leaf_color)

    # Small pixel highlights keep the canopy legible at mobile zoom.
    image.set_pixel(origin_x + 10, 8, Color("#91aa61"))
    image.set_pixel(origin_x + 15, 5, Color("#88a85a"))
    image.set_pixel(origin_x + 20, 10, Color("#789b50"))

static func _paint_rock(image: Image, origin_x: int) -> void:
    # Compact shadow anchors the rock to the terrain tile.
    for y in range(23, 29):
        for x in range(4, 29):
            var dx := (float(x) - 16.0) / 12.0
            var dy := (float(y) - 26.0) / 3.0
            if dx * dx + dy * dy <= 1.0:
                image.set_pixel(origin_x + x, y, Color(0.12, 0.15, 0.13, 0.55))

    for y in range(9, 26):
        for x in range(5, 28):
            var nx := (float(x) - 16.0) / 11.0
            var ny := (float(y) - 18.0) / 9.0
            if nx * nx + ny * ny > 1.0:
                continue

            var color := Color("#777568")
            if y < 15 and x < 17:
                color = Color("#c0b79e")
            elif x < 13 and y < 20:
                color = Color("#a49d89")
            elif x > 20 or y > 21:
                color = Color("#5d5c53")
            elif posmod(x * 3 + y * 5, 7) == 0:
                color = Color("#918b79")
            image.set_pixel(origin_x + x, y, color)

    # A narrow highlight ridge suggests a faceted stone surface.
    for point in [Vector2i(10, 13), Vector2i(11, 12), Vector2i(12, 11), Vector2i(13, 12)]:
        image.set_pixel(origin_x + point.x, point.y, Color("#d0c6aa"))

static func _paint_mountain(image: Image, origin_x: int) -> void:
    # Broad base shadow.
    for y in range(25, 31):
        for x in range(2, 30):
            var dx := (float(x) - 16.0) / 14.0
            var dy := (float(y) - 28.0) / 3.0
            if dx * dx + dy * dy <= 1.0:
                image.set_pixel(origin_x + x, y, Color(0.10, 0.13, 0.12, 0.62))

    # Twin ridges form a more natural rocky silhouette than a single triangle.
    for y in range(4, 28):
        var t := float(y - 4) / 24.0
        var left_edge := 16.0 - t * 13.0
        var right_edge := 16.0 + t * 13.0
        var peak_left := 7.0 + t * 3.0
        var peak_right := 23.0 - t * 4.0
        for x in range(3, 30):
            var left_slope := float(x) >= left_edge and float(x) <= peak_left + (float(y) - 4.0) * 0.78
            var right_slope := float(x) >= peak_right - (float(y) - 4.0) * 0.72 and float(x) <= right_edge
            var main_mass := float(x) >= left_edge and float(x) <= right_edge
            if not main_mass:
                continue

            var color := Color("#69695e")
            if x < 15:
                color = Color("#999482")
            if y < 11 and (x < 13 or x > 21):
                color = Color("#c7c0a9")
            elif x > 20:
                color = Color("#55584f")
            if left_slope and x < 14:
                color = Color("#b4ad98")
            if right_slope and x > 18:
                color = Color("#5b5d54")
            if y > 22:
                color = color.darkened(0.12)
            image.set_pixel(origin_x + x, y, color)

    # Broken light pixels on the upper ridge read as exposed stone.
    for point in [Vector2i(8, 8), Vector2i(9, 7), Vector2i(10, 8), Vector2i(22, 9), Vector2i(23, 8)]:
        image.set_pixel(origin_x + point.x, point.y, Color("#d4ccb5"))
