class_name BLKMapObjectLayer
extends Node2D
## Shared painter-sorted layer for terrain props, buildings, and later units.
## Every record uses an isometric tile anchor; draw order follows tile.x + tile.y.

var _atlas: Texture2D
var _objects: Array[Dictionary] = []

func set_atlas(texture: Texture2D) -> void:
    _atlas = texture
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
        "depth": tile.x + tile.y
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
    var depth_a := int(a.get("depth", 0))
    var depth_b := int(b.get("depth", 0))
    if depth_a == depth_b:
        var tile_a: Vector2i = a.get("tile", Vector2i.ZERO)
        var tile_b: Vector2i = b.get("tile", Vector2i.ZERO)
        return tile_a.x < tile_b.x
    return depth_a < depth_b

func _draw() -> void:
    if _atlas == null:
        return

    for record in _objects:
        var tile: Vector2i = record.get("tile", Vector2i.ZERO)
        var center := BLKMapData.tile_to_world(tile)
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
            _:
                continue

        draw_texture_rect_region(
            _atlas,
            destination,
            BLKTerrainAtlas.get_object_region(region_index),
            Color.WHITE,
            false,
            true
        )

func get_object_count() -> int:
    return _objects.size()
