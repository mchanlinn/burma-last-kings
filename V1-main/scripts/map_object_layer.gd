class_name BLKMapObjectLayer
extends Node2D
## Shared painter-sorted layer for terrain props, buildings, and later units.
## Every record uses an isometric tile anchor; draw order follows tile.x + tile.y.

var _atlas: Texture2D
var _objects: Array[Dictionary] = []
var _selected_object_id := ""

func set_atlas(texture: Texture2D) -> void:
    _atlas = texture
    queue_redraw()

func set_selected_object(object_id: String) -> void:
    _selected_object_id = object_id
    queue_redraw()

func set_objects(records: Array[Dictionary]) -> void:
    _objects = records.duplicate(true)
    _sort_objects()
    queue_redraw()

func add_object(object_id: String, kind: String, tile: Vector2i) -> void:
    remove_object(object_id, false)
    _objects.append({
        "id": object_id,
        "kind": kind,
        "tile": tile,
        "world_position": BLKMapData.tile_to_world(tile),
        "depth": float(tile.x + tile.y)
    })
    _sort_objects()
    queue_redraw()

func update_object_world_position(object_id: String, world_position: Vector2) -> void:
    for i in range(_objects.size()):
        if str(_objects[i].get("id", "")) == object_id:
            _objects[i]["world_position"] = world_position
            _objects[i]["depth"] = world_position.y / (BLKMapData.TILE_HEIGHT * 0.5)
            _sort_objects()
            queue_redraw()
            return

func add_object_at_world(object_id: String, kind: String, world_position: Vector2) -> void:
    remove_object(object_id, false)
    _objects.append({
        "id": object_id,
        "kind": kind,
        "tile": BLKMapData.world_to_tile(world_position),
        "world_position": world_position,
        "depth": world_position.y / (BLKMapData.TILE_HEIGHT * 0.5)
    })
    _sort_objects()
    queue_redraw()

func remove_object(object_id: String, redraw: bool = true) -> void:
    for i in range(_objects.size() - 1, -1, -1):
        if str(_objects[i].get("id", "")) == object_id:
            _objects.remove_at(i)
    if redraw:
        queue_redraw()

func _sort_objects() -> void:
    _objects.sort_custom(_is_in_front_of)

func _is_in_front_of(a: Dictionary, b: Dictionary) -> bool:
    var depth_a := float(a.get("depth", 0.0))
    var depth_b := float(b.get("depth", 0.0))
    if depth_a == depth_b:
        var tile_a: Vector2i = a.get("tile", Vector2i.ZERO)
        var tile_b: Vector2i = b.get("tile", Vector2i.ZERO)
        return tile_a.x < tile_b.x
    return depth_a < depth_b

func _draw() -> void:
    if _atlas == null:
        return

    var visible_world := _get_visible_world_rect()
    for record in _objects:
        var tile: Vector2i = record.get("tile", Vector2i.ZERO)
        var center: Vector2 = record.get("world_position", BLKMapData.tile_to_world(tile))
        var kind := str(record.get("kind", "tree"))
        var variation := posmod(tile.x * 13 + tile.y * 29, 3)
        var region_index := BLKTerrainAtlas.OBJECT_TREE
        var destination := Rect2(center + Vector2(-13, -30), Vector2(26, 34))

        match kind:
            "rock":
                region_index = BLKTerrainAtlas.OBJECT_ROCK
                var offset := Vector2(float(variation) - 1.0, float((variation + 1) % 3) - 1.0)
                destination = Rect2(center + offset + Vector2(-11, -10), Vector2(22, 20))
            "mountain":
                region_index = BLKTerrainAtlas.OBJECT_MOUNTAIN
                destination = Rect2(center + Vector2(-19, -30), Vector2(38, 34))
            "gold_mine":
                region_index = BLKTerrainAtlas.OBJECT_GOLD_MINE
                destination = Rect2(center + Vector2(-32, -60), Vector2(64, 64))
            "barracks":
                region_index = BLKTerrainAtlas.OBJECT_BARRACKS
                destination = Rect2(center + Vector2(-32, -60), Vector2(64, 64))
            "house":
                region_index = BLKTerrainAtlas.OBJECT_HOUSE
                destination = Rect2(center + Vector2(-32, -60), Vector2(64, 64))
            "pagoda":
                region_index = BLKTerrainAtlas.OBJECT_PAGODA
                destination = Rect2(center + Vector2(-32, -60), Vector2(64, 64))
            "worker", "infantry":
                if visible_world.has_point(center):
                    _draw_unit_token(center, kind)
                    if str(record.get("id", "")) == _selected_object_id:
                        _draw_selection_ring(center, kind)
                continue
            _:
                continue

        if not visible_world.intersects(destination):
            continue

        draw_texture_rect_region(
            _atlas,
            destination,
            BLKTerrainAtlas.get_object_region(region_index),
            Color.WHITE,
            false,
            true
        )
        if str(record.get("id", "")) == _selected_object_id:
            _draw_selection_ring(center, kind)


func get_object_count() -> int:
    return _objects.size()

func _draw_unit_token(center: Vector2, kind: String) -> void:
    var body_color := Color("#d5c18e") if kind == "worker" else Color("#a94b3b")
    draw_circle(center + Vector2(0, -2), 5.0, Color(0.08, 0.09, 0.07, 0.55))
    draw_circle(center + Vector2(0, -10), 3.2, Color("#d6ad7c"))
    draw_rect(Rect2(center + Vector2(-3.5, -8), Vector2(7, 8)), body_color)
    draw_line(center + Vector2(-2, 0), center + Vector2(-3, 4), Color("#40352c"), 1.5)
    draw_line(center + Vector2(2, 0), center + Vector2(3, 4), Color("#40352c"), 1.5)
    if kind == "infantry":
        draw_line(center + Vector2(-5, -7), center + Vector2(5, -7), Color("#d5b36a"), 1.5)

func _draw_selection_ring(center: Vector2, kind: String) -> void:
    var radius := Vector2(17, 8)
    if kind in ["gold_mine", "barracks", "house", "pagoda"]:
        radius = Vector2(25, 12)
    var points := PackedVector2Array()
    for i in range(33):
        var angle := TAU * float(i) / 32.0
        points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
    for i in range(points.size() - 1):
        draw_line(points[i], points[i + 1], Color("#ffe08a"), 1.7, true)

func _get_visible_world_rect() -> Rect2:
    var inverse := get_global_transform_with_canvas().affine_inverse()
    var screen := get_viewport_rect()
    var p1 := inverse * screen.position
    var p2 := inverse * (screen.position + Vector2(screen.size.x, 0))
    var p3 := inverse * (screen.position + Vector2(0, screen.size.y))
    var p4 := inverse * screen.end
    var min_x := minf(minf(p1.x, p2.x), minf(p3.x, p4.x)) - 80.0
    var min_y := minf(minf(p1.y, p2.y), minf(p3.y, p4.y)) - 80.0
    var max_x := maxf(maxf(p1.x, p2.x), maxf(p3.x, p4.x)) + 80.0
    var max_y := maxf(maxf(p1.y, p2.y), maxf(p3.y, p4.y)) + 80.0
    return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))
