extends Control

const GOLD_MINE_COST := 800
const MAX_GOLD_MINES := 2
const DEMOLITION_REFUND := 400
const MINE_CAPACITY := 10000
const WORKERS_PER_MINE := 3
const GOLD_PER_WORKER_PER_SECOND := 1.0
const MIN_MINE_SPACING_PIXELS := 58.0
const GOLD_MINE_SCRIPT: Script = preload("res://scripts/gold_mine.gd")
const GOLD := Color("#e2b65e")
const CREAM := Color("#f0dfbd")

var gold_label: Label
var info_label: Label
var mine_label: Label
var selected_label: Label
var mine_progress: ProgressBar
var delete_btn: Button
var add_worker_btn: Button
var remove_worker_btn: Button
var build_mine_btn: Button
var cancel_build_btn: Button
var match_clock_label: Label
var match_elapsed := 0.0
var side_panel: PanelContainer
var menu_reopen_btn: Button
var minimap_preview: TextureRect
var cached_map_image: Image
var side_collapsed := false
var map_texture: TextureRect
var map_view: Control
var map_world: BLKMapWorld
var use_isometric_world := false
var map_zoom := 1.0
var map_pan := Vector2.ZERO
var map_dragging := false
var map_drag_origin := Vector2.ZERO
var map_pan_origin := Vector2.ZERO
var active_touches: Dictionary = {}
var last_pinch_distance: float = 0.0
const MAP_ZOOM_MIN := 1.0
const MAP_ZOOM_MAX := 3.0
const MAP_ZOOM_STEP := 0.2
const WORKER_MOVE_SPEED := 150.0
const INFANTRY_MOVE_SPEED := 210.0
const DEFAULT_MOVE_SPEED := 180.0
var player_index := 0
var match_settings: Dictionary = {}
var map_data: Dictionary = {}
var placement_mode := false
var placement_preview: Button
var placement_cancel_overlay: Button
var placement_candidate_set := false
var placement_candidate_position := Vector2.ZERO
var mine_records: Array[Dictionary] = []
var next_mine_id := 1
var selected_mine_id := -1
const BARRACKS_COST := 1200
const WORKER_TRAIN_COST := 200
const INFANTRY_TRAIN_COST := 300
const WORKER_TRAIN_TIME := 4.0
const INFANTRY_TRAIN_TIME := 5.0
var placement_kind := "mine"
var barracks_built := false
var barracks_marker: Button
var build_barracks_btn: Button
var barracks_uv := Vector2.ZERO
var training_queue: Array[Dictionary] = []
var training_time_left := 0.0
var training_status_label: Label
var train_worker_btn: Button
var train_infantry_btn: Button
var produced_units: Array[Dictionary] = []
var next_unit_id := 1
var selected_unit_ids: Array[int] = []
var multi_select_mode := false
var multi_select_btn: Button
var selected_units_label: Label
var map_pointer_down := false
var map_pointer_start := Vector2.ZERO
var map_pointer_moved := false
var unit_move_tweens: Dictionary = {}
const UNIT_SELECT_DRAG_THRESHOLD := 12.0

func _process(delta: float) -> void:
    var speed := float(match_settings.get("game_speed", 1.0))
    match_elapsed += delta * speed
    if is_instance_valid(match_clock_label):
        var total_seconds := int(match_elapsed)
        match_clock_label.text = "%02d:%02d:%02d" % [int(total_seconds / 3600), int(total_seconds / 60) % 60, total_seconds % 60]
    if not training_queue.is_empty():
        training_time_left -= delta * speed
        if training_time_left <= 0.0:
            _complete_training_unit()
        _refresh_training_status()

func _ready() -> void:
    match_settings = MapSession.get_meta("skirmish_settings", {})
    var players: Array = match_settings.get("players", [])
    if players.is_empty():
        get_tree().change_scene_to_file("res://scenes/skirmish.tscn")
        return
    _build_interface()
    call_deferred("_apply_map_transform")
    if not EconomyManager.player_gold_changed.is_connected(_on_gold_changed):
        EconomyManager.player_gold_changed.connect(_on_gold_changed)
    _refresh_gold()
    _refresh_mines()
    _refresh_selection()

func _build_interface() -> void:
    var bg := ColorRect.new()
    bg.color = Color("#10100d")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    # Full-screen battlefield layer with independent HUD overlays.
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 10)
    top.anchor_left = 0.0
    top.anchor_right = 1.0
    top.anchor_top = 0.0
    top.anchor_bottom = 0.0
    top.offset_left = 10
    top.offset_right = -10
    top.offset_top = 8
    top.offset_bottom = 48
    top.z_index = 20
    root.add_child(top)
    var faction_title := Label.new()
    var players_for_title: Array = match_settings.get("players", [])
    var faction_name := "BURMA"
    if not players_for_title.is_empty() and players_for_title[0] is Dictionary:
        faction_name = str(players_for_title[0].get("faction", players_for_title[0].get("nation", "BURMA")))
    faction_title.text = "♛  %s" % faction_name.to_upper()
    faction_title.add_theme_color_override("font_color", GOLD)
    faction_title.add_theme_font_size_override("font_size", 18)
    faction_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(faction_title)
    match_clock_label = Label.new()
    match_clock_label.text = "00:00:00"
    match_clock_label.add_theme_color_override("font_color", Color("#a8df45"))
    match_clock_label.add_theme_font_size_override("font_size", 19)
    top.add_child(match_clock_label)
    gold_label = Label.new()
    gold_label.add_theme_color_override("font_color", GOLD)
    gold_label.add_theme_font_size_override("font_size", 17)
    top.add_child(gold_label)
    _make_button(top, "MENU", _go_menu)

    # A plain Control avoids PanelContainer's theme background/margins painting
    # a dark rectangle over the full-screen battlefield.
    var map_panel := Control.new()
    map_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_panel.clip_contents = true
    map_panel.z_index = 0
    root.add_child(map_panel)
    map_view = Control.new()
    map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_view.clip_contents = true
    map_view.offset_top = 56
    map_view.offset_bottom = -48
    map_panel.add_child(map_view)

    var map_backdrop := ColorRect.new()
    map_backdrop.name = "BattlefieldBackdrop"
    map_backdrop.color = Color("#171b14")
    map_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_view.add_child(map_backdrop)

    map_texture = TextureRect.new()
    map_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    map_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    map_texture.mouse_filter = Control.MOUSE_FILTER_STOP
    map_texture.gui_input.connect(_on_map_gui_input)
    map_texture.resized.connect(_on_map_texture_resized)
    map_view.add_child(map_texture)
    placement_cancel_overlay = Button.new()
    placement_cancel_overlay.text = "✕  CANCEL BUILD"
    placement_cancel_overlay.custom_minimum_size = Vector2(142, 42)
    placement_cancel_overlay.anchor_left = 0.0
    placement_cancel_overlay.anchor_right = 0.0
    placement_cancel_overlay.anchor_top = 0.0
    placement_cancel_overlay.anchor_bottom = 0.0
    placement_cancel_overlay.offset_left = 10
    placement_cancel_overlay.offset_top = 58
    placement_cancel_overlay.offset_right = 152
    placement_cancel_overlay.offset_bottom = 100
    placement_cancel_overlay.visible = false
    placement_cancel_overlay.z_index = 20
    placement_cancel_overlay.pressed.connect(_cancel_placement_from_button)
    map_view.add_child(placement_cancel_overlay)
    _load_battlefield_preview()

    side_panel = PanelContainer.new()
    side_panel.custom_minimum_size.x = clampf(get_viewport_rect().size.x * 0.19, 142.0, 174.0)
    side_panel.anchor_left = 1.0
    side_panel.anchor_right = 1.0
    side_panel.anchor_top = 0.0
    side_panel.anchor_bottom = 1.0
    side_panel.offset_left = -clampf(get_viewport_rect().size.x * 0.30, 190.0, 250.0)
    side_panel.offset_right = -8
    side_panel.offset_top = 58
    side_panel.offset_bottom = -48
    side_panel.z_index = 15
    root.add_child(side_panel)
    _update_map_viewport_layout()
    var side_scroll := ScrollContainer.new()
    side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    side_panel.add_child(side_scroll)
    var side_box := VBoxContainer.new()
    side_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side_box.add_theme_constant_override("separation", 4)
    side_scroll.add_child(side_box)

    var minimap_title := Label.new()
    minimap_title.text = "MINIMAP"
    minimap_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(minimap_title)
    minimap_preview = TextureRect.new()
    minimap_preview.name = "MiniMapPreview"
    minimap_preview.custom_minimum_size = Vector2(0, 76)
    minimap_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    minimap_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    minimap_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    minimap_preview.texture = map_texture.texture
    side_box.add_child(minimap_preview)
    side_box.add_child(HSeparator.new())

    var economy_title := Label.new()
    economy_title.text = "STATUS"
    economy_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(economy_title)
    info_label = Label.new()
    info_label.text = "Player 1  •  Burma\nStarting resources loaded."
    info_label.add_theme_color_override("font_color", CREAM)
    info_label.add_theme_font_size_override("font_size", 12)
    info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    side_box.add_child(info_label)

    var mine_title := Label.new()
    mine_title.text = "GOLD MINES"
    mine_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(mine_title)
    mine_label = Label.new()
    mine_label.add_theme_color_override("font_color", CREAM)
    side_box.add_child(mine_label)

    build_mine_btn = Button.new()
    build_mine_btn.text = "BUILD GOLD MINE  •  800 G"
    build_mine_btn.custom_minimum_size = Vector2(0, 40)
    build_mine_btn.pressed.connect(_build_gold_mine)
    side_box.add_child(build_mine_btn)
    cancel_build_btn = Button.new()
    cancel_build_btn.text = "CANCEL PLACEMENT"
    cancel_build_btn.custom_minimum_size = Vector2(0, 38)
    cancel_build_btn.visible = false
    cancel_build_btn.pressed.connect(_cancel_placement_from_button)
    side_box.add_child(cancel_build_btn)

    var barracks_title := Label.new()
    barracks_title.text = "BARRACKS"
    barracks_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(barracks_title)
    build_barracks_btn = Button.new()
    build_barracks_btn.text = "BUILD BARRACKS  •  1,200 G"
    build_barracks_btn.custom_minimum_size = Vector2(0, 38)
    build_barracks_btn.pressed.connect(_build_barracks)
    side_box.add_child(build_barracks_btn)
    var units_title := Label.new()
    units_title.text = "UNIT TRAINING"
    units_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(units_title)
    train_worker_btn = Button.new()
    train_worker_btn.text = "TRAIN WORKER  •  200 G / 4s"
    train_worker_btn.custom_minimum_size = Vector2(0, 36)
    train_worker_btn.disabled = true
    train_worker_btn.pressed.connect(_queue_unit.bind("worker"))
    side_box.add_child(train_worker_btn)
    train_infantry_btn = Button.new()
    train_infantry_btn.text = "TRAIN INFANTRY  •  300 G / 5s"
    train_infantry_btn.custom_minimum_size = Vector2(0, 36)
    train_infantry_btn.disabled = true
    train_infantry_btn.pressed.connect(_queue_unit.bind("infantry"))
    side_box.add_child(train_infantry_btn)
    training_status_label = Label.new()
    training_status_label.text = "Build a Barracks to train units."
    training_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    training_status_label.add_theme_font_size_override("font_size", 11)
    training_status_label.add_theme_color_override("font_color", CREAM)
    side_box.add_child(training_status_label)

    var unit_selection_title := Label.new()
    unit_selection_title.text = "UNIT CONTROL"
    unit_selection_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(unit_selection_title)
    selected_units_label = Label.new()
    selected_units_label.text = "No units selected."
    selected_units_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    selected_units_label.add_theme_font_size_override("font_size", 11)
    selected_units_label.add_theme_color_override("font_color", CREAM)
    side_box.add_child(selected_units_label)
    multi_select_btn = Button.new()
    multi_select_btn.text = "MULTI-SELECT: OFF"
    multi_select_btn.custom_minimum_size = Vector2(0, 36)
    multi_select_btn.pressed.connect(_toggle_multi_select_mode)
    side_box.add_child(multi_select_btn)

    side_box.add_child(HSeparator.new())
    var navigation_title := Label.new()
    navigation_title.text = "MAP NAVIGATION"
    navigation_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(navigation_title)
    var zoom_row := HBoxContainer.new()
    side_box.add_child(zoom_row)
    var zoom_out_btn := Button.new()
    zoom_out_btn.text = "−"
    zoom_out_btn.custom_minimum_size.y = 36
    zoom_out_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    zoom_out_btn.pressed.connect(_zoom_out)
    zoom_row.add_child(zoom_out_btn)
    var zoom_in_btn := Button.new()
    zoom_in_btn.text = "+"
    zoom_in_btn.custom_minimum_size.y = 36
    zoom_in_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    zoom_in_btn.pressed.connect(_zoom_in)
    zoom_row.add_child(zoom_in_btn)
    var reset_map_btn := Button.new()
    reset_map_btn.text = "RESET"
    reset_map_btn.custom_minimum_size.y = 36
    reset_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_map_btn.pressed.connect(_reset_map_view)
    zoom_row.add_child(reset_map_btn)
    var navigation_hint := Label.new()
    navigation_hint.text = "Two fingers: pinch to zoom  •  One finger: drag map"
    navigation_hint.add_theme_font_size_override("font_size", 11)
    navigation_hint.add_theme_color_override("font_color", Color("#c7b89b"))
    navigation_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    side_box.add_child(navigation_hint)

    var selected_title := Label.new()
    selected_title.text = "SELECTED MINE"
    selected_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(selected_title)
    selected_label = Label.new()
    selected_label.text = "No mine selected.\nTap a mine marker on the map."
    selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    selected_label.add_theme_color_override("font_color", CREAM)
    side_box.add_child(selected_label)
    var worker_controls := HBoxContainer.new()
    worker_controls.add_theme_constant_override("separation", 4)
    side_box.add_child(worker_controls)
    remove_worker_btn = Button.new()
    remove_worker_btn.text = "− WORKER"
    remove_worker_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    remove_worker_btn.custom_minimum_size.y = 34
    remove_worker_btn.disabled = true
    remove_worker_btn.pressed.connect(_remove_selected_worker)
    worker_controls.add_child(remove_worker_btn)
    add_worker_btn = Button.new()
    add_worker_btn.text = "+ WORKER"
    add_worker_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_worker_btn.custom_minimum_size.y = 34
    add_worker_btn.disabled = true
    add_worker_btn.pressed.connect(_add_selected_worker)
    worker_controls.add_child(add_worker_btn)
    mine_progress = ProgressBar.new()
    mine_progress.min_value = 0
    mine_progress.max_value = 100
    mine_progress.value = 100
    mine_progress.show_percentage = true
    mine_progress.custom_minimum_size.y = 18
    side_box.add_child(mine_progress)

    delete_btn = Button.new()
    delete_btn.text = "DEMOLISH MINE  •  REFUND 400 G"
    delete_btn.disabled = true
    delete_btn.custom_minimum_size.y = 36
    delete_btn.pressed.connect(_demolish_selected_mine)
    side_box.add_child(delete_btn)

    var hint := Label.new()
    hint.text = "Build: choose a clear spot. Select: tap a mine marker. Mines must be spaced apart. Demolition refunds 400 G."
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", 11)
    hint.add_theme_color_override("font_color", Color("#c7b89b"))
    side_box.add_child(hint)
    var groups_title := Label.new()
    groups_title.text = "CONTROL GROUPS"
    groups_title.add_theme_color_override("font_color", GOLD)
    side_box.add_child(groups_title)
    var groups_row := HBoxContainer.new()
    side_box.add_child(groups_row)
    for group_index in range(1, 6):
        var group_btn := Button.new()
        group_btn.text = str(group_index)
        group_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        group_btn.custom_minimum_size.y = 34
        group_btn.tooltip_text = "Control Group %d (unit grouping coming soon)" % group_index
        group_btn.disabled = true
        groups_row.add_child(group_btn)
    side_box.add_spacer(false)

    var bottom := Label.new()
    bottom.text = "Battle session started  •  Game speed: %sx" % str(match_settings.get("game_speed", 1.0))
    bottom.add_theme_color_override("font_color", Color("#d0b47b"))
    bottom.anchor_left = 0.0
    bottom.anchor_right = 1.0
    bottom.anchor_top = 1.0
    bottom.anchor_bottom = 1.0
    bottom.offset_left = 10
    bottom.offset_right = -10
    bottom.offset_top = -28
    bottom.offset_bottom = -6
    bottom.z_index = 20
    root.add_child(bottom)

    # One edge tab stays vertically centered and moves to the panel edge.
    menu_reopen_btn = Button.new()
    menu_reopen_btn.text = "‹"
    menu_reopen_btn.custom_minimum_size = Vector2(40, 64)
    menu_reopen_btn.anchor_left = 1.0
    menu_reopen_btn.anchor_right = 1.0
    menu_reopen_btn.anchor_top = 0.5
    menu_reopen_btn.anchor_bottom = 0.5
    menu_reopen_btn.offset_top = -32
    menu_reopen_btn.offset_bottom = 32
    menu_reopen_btn.z_index = 30
    menu_reopen_btn.focus_mode = Control.FOCUS_NONE
    menu_reopen_btn.add_theme_font_size_override("font_size", 28)
    menu_reopen_btn.add_theme_color_override("font_color", GOLD)
    menu_reopen_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
    menu_reopen_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
    menu_reopen_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
    menu_reopen_btn.pressed.connect(_toggle_command_menu)
    root.add_child(menu_reopen_btn)
    _position_menu_toggle()

func _cancel_placement_from_button() -> void:
    _cancel_placement()
    info_label.text = "Mine placement cancelled."

func _position_menu_toggle() -> void:
    if not is_instance_valid(menu_reopen_btn):
        return
    if side_collapsed:
        menu_reopen_btn.text = "›"
        menu_reopen_btn.offset_left = -44
        menu_reopen_btn.offset_right = -4
    else:
        menu_reopen_btn.text = "‹"
        var panel_width := clampf(get_viewport_rect().size.x * 0.30, 190.0, 250.0)
        menu_reopen_btn.offset_left = -panel_width - 20
        menu_reopen_btn.offset_right = -panel_width + 20

func _toggle_command_menu() -> void:
    side_collapsed = not side_collapsed
    if is_instance_valid(side_panel):
        side_panel.visible = not side_collapsed
    _update_map_viewport_layout()
    _position_menu_toggle()

## Reserve a dedicated battlefield viewport beside the command panel.
## This prevents the map center from sitting underneath the HUD.
func _update_map_viewport_layout() -> void:
    if not is_instance_valid(map_view):
        return
    map_view.offset_top = 56
    map_view.offset_bottom = -48
    if side_collapsed:
        map_view.offset_right = 0.0
    else:
        var panel_width := clampf(get_viewport_rect().size.x * 0.30, 190.0, 250.0)
        map_view.offset_right = -panel_width - 14.0
    _fit_map_world()
    _apply_map_transform()

func _load_battlefield_preview() -> void:
    var path := MapSession.selected_path
    var selected_map_id := str(MapSession.selected_map_id)
    map_data.clear()

    if selected_map_id == "frontier_stronghold":
        # This official map is generated by the isometric world renderer.
        use_isometric_world = true
    else:
        if path != "" and FileAccess.file_exists(path):
            var file := FileAccess.open(path, FileAccess.READ)
            if file:
                var parsed = JSON.parse_string(file.get_as_text())
                if parsed is Dictionary:
                    map_data = parsed
        elif not MapSession.selected_map_data.is_empty():
            map_data = MapSession.selected_map_data.duplicate(true)

        use_isometric_world = false

    if use_isometric_world:
        map_texture.texture = null
        cached_map_image = null
        map_world = BLKMapWorld.new()
        map_world.name = "IsometricMapWorld"
        map_texture.add_child(map_world)
        _fit_map_world()
        return

    if map_data.is_empty():
        var official := "res://assets/official_frontier_map.png"
        if ResourceLoader.exists(official):
            map_texture.texture = load(official)
    else:
        var preview_path := str(map_data.get("preview", ""))
        if preview_path.begins_with("res://") and ResourceLoader.exists(preview_path):
            map_texture.texture = load(preview_path)
    if map_texture.texture is Texture2D:
        cached_map_image = map_texture.texture.get_image()
    if map_texture.texture == null:
        var fallback := ColorRect.new()
        fallback.color = Color("#465b38")
        fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        map_texture.add_child(fallback)

func _on_map_texture_resized() -> void:
    _fit_map_world()
    _apply_map_transform()

func _fit_map_world() -> void:
    if not use_isometric_world or not is_instance_valid(map_world) or not is_instance_valid(map_texture):
        return
    var map_size := map_texture.size
    if map_size.x <= 0.0 or map_size.y <= 0.0:
        return
    # True 2:1 dimetric geometry: do not apply a second Y-axis pitch scale.
    # The projected square map occupies a diamond with these full extents.
    var world_width := float(BLKMapData.MAP_WIDTH + BLKMapData.MAP_HEIGHT) * BLKMapData.TILE_WIDTH * 0.5
    var world_height := float(BLKMapData.MAP_WIDTH + BLKMapData.MAP_HEIGHT) * BLKMapData.TILE_HEIGHT * 0.5
    # Cover the viewport rather than shrinking the diamond to fit inside it.
    # This lets terrain reach the visible edges; the true map boundary is
    # encountered by panning, not displayed as a tiny centered diamond.
    var fit_scale := maxf(map_size.x / world_width, map_size.y / world_height)
    map_world.scale = Vector2.ONE * fit_scale
    var world_center := Vector2(
        float(BLKMapData.MAP_WIDTH - BLKMapData.MAP_HEIGHT) * BLKMapData.TILE_WIDTH * 0.25,
        float(BLKMapData.MAP_WIDTH + BLKMapData.MAP_HEIGHT - 2) * BLKMapData.TILE_HEIGHT * 0.25
    )
    map_world.position = map_size * 0.5 - world_center * fit_scale

func _map_local_to_tile(local_position: Vector2) -> Vector2i:
    if not is_instance_valid(map_world) or map_world.scale.x <= 0.0 or map_world.scale.y <= 0.0:
        return Vector2i(-1, -1)
    var local_delta := local_position - map_world.position
    var world_position := Vector2(local_delta.x / map_world.scale.x, local_delta.y / map_world.scale.y)
    return BLKMapData.world_to_tile(world_position)

func _snap_to_isometric_tile(local_position: Vector2) -> Vector2:
    var tile := _map_local_to_tile(local_position)
    if not BLKMapData.is_inside(tile):
        return local_position
    var world_position := BLKMapData.tile_to_world(tile)
    return map_world.position + world_position * map_world.scale.x

func _build_gold_mine() -> void:
    if mine_records.size() >= MAX_GOLD_MINES:
        _cancel_placement()
        info_label.text = "Maximum reached: only 2 Gold Mines are allowed."
        return
    if placement_mode:
        _cancel_placement()
        info_label.text = "Mine placement cancelled."
        return
    if not EconomyManager.can_afford(player_index, GOLD_MINE_COST):
        info_label.text = "Not enough gold. A Gold Mine costs 800."
        return
    placement_mode = true
    placement_kind = "mine"
    placement_candidate_set = false
    if is_instance_valid(placement_cancel_overlay):
        placement_cancel_overlay.visible = true
    if is_instance_valid(cancel_build_btn):
        cancel_build_btn.visible = true
    _create_placement_preview()
    info_label.text = "BUILD MODE: tap a clear map location to place your mine. Tap CANCEL BUILD to exit. Pinch to zoom; drag to move."

func _build_barracks() -> void:
    if barracks_built:
        info_label.text = "Only one Barracks is allowed."
        return
    if placement_mode:
        _cancel_placement()
        info_label.text = "Previous placement cancelled."
        return
    if not EconomyManager.can_afford(player_index, BARRACKS_COST):
        info_label.text = "Not enough gold. A Barracks costs 1,200."
        return
    placement_mode = true
    placement_kind = "barracks"
    placement_candidate_set = false
    if is_instance_valid(placement_cancel_overlay):
        placement_cancel_overlay.visible = true
    if is_instance_valid(cancel_build_btn):
        cancel_build_btn.visible = true
    _create_placement_preview()
    info_label.text = "BARRACKS BUILD MODE: tap a clear land location twice to confirm. CANCEL BUILD to exit."

func _on_map_gui_input(event: InputEvent) -> void:
    # Desktop mouse support.
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            _set_map_zoom(map_zoom + MAP_ZOOM_STEP)
            map_texture.accept_event()
            return
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            _set_map_zoom(map_zoom - MAP_ZOOM_STEP)
            map_texture.accept_event()
            return
        if placement_mode and event.pressed:
            if event.button_index == MOUSE_BUTTON_RIGHT:
                _cancel_placement()
                info_label.text = "Mine placement cancelled."
                map_texture.accept_event()
                return
            elif event.button_index == MOUSE_BUTTON_LEFT:
                _try_place_mine_at(event.position)
                map_texture.accept_event()
                return
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                map_dragging = true
                map_drag_origin = event.global_position
                map_pan_origin = map_pan
                map_pointer_down = true
                map_pointer_start = event.position
                map_pointer_moved = false
            else:
                if map_pointer_down and not map_pointer_moved and not placement_mode:
                    _handle_unit_move_tap(event.position)
                map_pointer_down = false
                map_dragging = false
            map_texture.accept_event()
    elif event is InputEventMouseMotion and placement_mode:
        _update_placement_preview(event.position)
        map_texture.accept_event()
    elif event is InputEventMouseMotion and map_dragging and not placement_mode:
        if map_pointer_down and event.position.distance_to(map_pointer_start) > UNIT_SELECT_DRAG_THRESHOLD:
            map_pointer_moved = true
        if map_pointer_moved:
            var mouse_delta: Vector2 = event.global_position - map_drag_origin
            map_pan = map_pan_origin + mouse_delta
            _apply_map_transform()
        map_texture.accept_event()

    # Native touchscreen support for Android/iOS.
    elif event is InputEventScreenTouch:
        if event.pressed:
            active_touches[event.index] = event.position
            if active_touches.size() == 1:
                map_pointer_down = true
                map_pointer_start = event.position
                map_pointer_moved = false
            if active_touches.size() >= 2:
                map_pointer_moved = true
                last_pinch_distance = _get_touch_distance()
            elif placement_mode:
                map_pointer_moved = true
                if not placement_candidate_set:
                    placement_candidate_position = event.position
                    placement_candidate_set = true
                    _update_placement_preview(event.position)
                    info_label.text = "Preview shown. Tap the map again to confirm, or CANCEL BUILD."
                else:
                    _try_place_mine_at(event.position)
            else:
                map_dragging = true
                map_drag_origin = event.position
                map_pan_origin = map_pan
        else:
            if active_touches.size() == 1 and map_pointer_down and not map_pointer_moved and not placement_mode:
                _handle_unit_move_tap(event.position)
            active_touches.erase(event.index)
            if active_touches.size() < 2:
                last_pinch_distance = 0.0
            if active_touches.is_empty():
                map_dragging = false
                map_pointer_down = false
        map_texture.accept_event()
    elif event is InputEventScreenDrag:
        active_touches[event.index] = event.position
        if active_touches.size() >= 2:
            map_pointer_moved = true
            var current_distance: float = _get_touch_distance()
            if last_pinch_distance > 0.0 and current_distance > 0.0:
                var pinch_factor: float = current_distance / last_pinch_distance
                _set_map_zoom(map_zoom * pinch_factor)
            last_pinch_distance = current_distance
        elif placement_mode:
            placement_candidate_position = event.position
            placement_candidate_set = true
            _update_placement_preview(event.position)
        else:
            if map_pointer_down and event.position.distance_to(map_pointer_start) > UNIT_SELECT_DRAG_THRESHOLD:
                map_pointer_moved = true
            if map_pointer_moved:
                var touch_delta: Vector2 = event.position - map_drag_origin
                map_pan = map_pan_origin + touch_delta
                _apply_map_transform()
        map_texture.accept_event()

func _get_touch_distance() -> float:
    if active_touches.size() < 2:
        return 0.0
    var touch_ids: Array = active_touches.keys()
    var first_position: Vector2 = active_touches[touch_ids[0]]
    var second_position: Vector2 = active_touches[touch_ids[1]]
    return first_position.distance_to(second_position)

func _try_place_mine_at(local_position: Vector2) -> void:
    if not placement_mode:
        return
    if use_isometric_world:
        local_position = _snap_to_isometric_tile(local_position)
    if placement_kind == "barracks":
        _try_place_barracks_at(local_position)
        return
    if mine_records.size() >= MAX_GOLD_MINES:
        _cancel_placement()
        info_label.text = "Maximum reached: only 2 Gold Mines are allowed."
        return
    var display_rect := _get_map_display_rect()
    if not display_rect.has_point(local_position):
        info_label.text = "Choose a point inside the visible map."
        return
    if not _is_valid_mine_location(local_position, display_rect):
        info_label.text = "That location is too close to another mine. Choose a clearer spot."
        _update_placement_preview(local_position)
        return
    if not EconomyManager.spend_gold(player_index, GOLD_MINE_COST):
        _cancel_placement()
        info_label.text = "Not enough gold. A Gold Mine costs 800."
        return
    _place_gold_mine(local_position, display_rect)
    _cancel_placement()

func _try_place_barracks_at(local_position: Vector2) -> void:
    if use_isometric_world:
        local_position = _snap_to_isometric_tile(local_position)
    if barracks_built:
        _cancel_placement()
        info_label.text = "Only one Barracks is allowed."
        return
    var display_rect := _get_map_display_rect()
    if not display_rect.has_point(local_position) or not _is_valid_mine_location(local_position, display_rect):
        info_label.text = "Choose clear land away from other buildings."
        _update_placement_preview(local_position)
        return
    if not EconomyManager.spend_gold(player_index, BARRACKS_COST):
        _cancel_placement()
        info_label.text = "Not enough gold. A Barracks costs 1,200."
        return
    barracks_uv = (local_position - display_rect.position) / display_rect.size
    if use_isometric_world and is_instance_valid(map_world):
        var barracks_tile := _map_local_to_tile(local_position)
        if not map_world.reserve_building_footprint("building_barracks", barracks_tile):
            EconomyManager.add_gold(player_index, BARRACKS_COST)
            info_label.text = "Barracks footprint is blocked. Choose another tile."
            return
        map_world.add_world_object("building_barracks", "barracks", barracks_tile)
    barracks_built = true
    if is_instance_valid(build_barracks_btn):
        build_barracks_btn.disabled = true
        build_barracks_btn.text = "BARRACKS BUILT"
    barracks_marker = Button.new()
    barracks_marker.name = "BarracksMarker"
    barracks_marker.text = ""
    barracks_marker.custom_minimum_size = Vector2(64, 64)
    barracks_marker.size = Vector2(64, 64)
    barracks_marker.focus_mode = Control.FOCUS_NONE
    var barracks_style := StyleBoxFlat.new()
    barracks_style.bg_color = Color(0, 0, 0, 0)
    barracks_style.border_color = Color(0, 0, 0, 0)
    barracks_style.set_border_width_all(0)
    barracks_style.set_corner_radius_all(0)
    barracks_marker.add_theme_stylebox_override("normal", barracks_style)
    barracks_marker.add_theme_stylebox_override("hover", barracks_style)
    barracks_marker.add_theme_stylebox_override("pressed", barracks_style)
    barracks_marker.pressed.connect(_select_barracks)
    map_texture.add_child(barracks_marker)
    _reposition_mine_markers()
    _cancel_placement()
    info_label.text = "Barracks constructed. You can now train Workers and Infantry."
    _refresh_training_status()

func _toggle_multi_select_mode() -> void:
    multi_select_mode = not multi_select_mode
    if is_instance_valid(multi_select_btn):
        multi_select_btn.text = "MULTI-SELECT: ON" if multi_select_mode else "MULTI-SELECT: OFF"
    info_label.text = "Multi-select enabled. Tap units to add/remove them." if multi_select_mode else "Single-unit selection enabled."
    _refresh_unit_selection()

func _select_unit(unit_id: int) -> void:
    if placement_mode:
        return
    if multi_select_mode:
        if selected_unit_ids.has(unit_id):
            selected_unit_ids.erase(unit_id)
        else:
            selected_unit_ids.append(unit_id)
    else:
        selected_unit_ids.clear()
        selected_unit_ids.append(unit_id)
    info_label.text = "%d unit(s) selected. Tap open ground to move." % selected_unit_ids.size()
    _refresh_unit_selection()

func _refresh_unit_selection() -> void:
    if is_instance_valid(selected_units_label):
        if selected_unit_ids.is_empty():
            selected_units_label.text = "No units selected."
        else:
            var selected_types: Array[String] = []
            for unit_id in selected_unit_ids:
                for unit in produced_units:
                    if int(unit.get("id", -1)) == unit_id:
                        selected_types.append(str(unit.get("type", "unit")).capitalize())
                        break
            selected_units_label.text = "Selected: %d\n%s\nTap open ground to move." % [selected_unit_ids.size(), ", ".join(selected_types)]
    for unit in produced_units:
        var marker: Button = unit.get("marker")
        if not is_instance_valid(marker):
            continue
        var style := StyleBoxFlat.new()
        style.bg_color = Color(0, 0, 0, 0)
        style.border_color = Color(0, 0, 0, 0)
        style.set_border_width_all(0)
        style.set_corner_radius_all(0)
        marker.add_theme_stylebox_override("normal", style)
        marker.add_theme_stylebox_override("hover", style)
        marker.add_theme_stylebox_override("pressed", style)

func _get_new_unit_spawn_uv(unit_id: int) -> Vector2:
    var display_rect := _get_map_display_rect()
    if display_rect.size.x <= 0.0 or display_rect.size.y <= 0.0:
        return barracks_uv
    var unit_index := maxi(unit_id - 1, 0)
    var offset := Vector2(42.0 + float(unit_index % 4) * 28.0, 24.0 + float(int(unit_index / 4)) * 28.0)
    return Vector2(clampf(barracks_uv.x + offset.x / display_rect.size.x, 0.02, 0.98), clampf(barracks_uv.y + offset.y / display_rect.size.y, 0.02, 0.98))

func _handle_unit_move_tap(local_position: Vector2) -> void:
    if selected_unit_ids.is_empty() or placement_mode:
        return
    var display_rect := _get_map_display_rect()
    if not display_rect.has_point(local_position):
        return
    if use_isometric_world:
        var destination_tile := _map_local_to_tile(local_position)
        if not BLKMapData.is_inside(destination_tile):
            info_label.text = "Move order rejected: destination is outside the battlefield."
            return
        if not BLKMapData.is_walkable(map_world.get_terrain(destination_tile)):
            info_label.text = "Move order rejected: destination is blocked terrain."
            return
    var destination_uv := (local_position - display_rect.position) / display_rect.size
    var destination_marker := Label.new()
    destination_marker.text = "✦"
    destination_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    destination_marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    destination_marker.add_theme_font_size_override("font_size", 28)
    destination_marker.add_theme_color_override("font_color", Color("#ffe28a"))
    destination_marker.custom_minimum_size = Vector2(34, 34)
    destination_marker.size = Vector2(34, 34)
    destination_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    destination_marker.position = local_position - destination_marker.size * 0.5
    map_texture.add_child(destination_marker)
    var marker_tween := create_tween()
    marker_tween.tween_property(destination_marker, "modulate:a", 0.0, 0.65)
    marker_tween.tween_callback(Callable(destination_marker, "queue_free"))

    var selected_count := selected_unit_ids.size()
    for i in range(selected_count):
        var unit_id := selected_unit_ids[i]
        for unit in produced_units:
            if int(unit.get("id", -1)) != unit_id:
                continue
            var start_uv: Vector2 = unit.get("uv", barracks_uv)
            var row_start := int(i / 3) * 3
            var row_count := mini(3, selected_count - row_start)
            var column := i % 3
            var formation_offset := Vector2((float(column) - float(row_count - 1) * 0.5) * 22.0 / display_rect.size.x, float(int(i / 3)) * 22.0 / display_rect.size.y)
            var target_uv := Vector2(clampf(destination_uv.x + formation_offset.x, 0.02, 0.98), clampf(destination_uv.y + formation_offset.y, 0.02, 0.98))
            if use_isometric_world:
                var target_local := display_rect.position + target_uv * display_rect.size
                var target_tile := _map_local_to_tile(target_local)
                if not BLKMapData.is_inside(target_tile) or not BLKMapData.is_walkable(map_world.get_terrain(target_tile)):
                    target_uv = destination_uv
            if unit_move_tweens.has(unit_id):
                var old_tween: Tween = unit_move_tweens[unit_id]
                if is_instance_valid(old_tween) and old_tween.is_running():
                    old_tween.kill()
            var unit_type := str(unit.get("type", "unit"))
            var move_speed := WORKER_MOVE_SPEED if unit_type == "worker" else INFANTRY_MOVE_SPEED if unit_type == "infantry" else DEFAULT_MOVE_SPEED
            var start_local := display_rect.position + start_uv * display_rect.size
            var target_local := display_rect.position + target_uv * display_rect.size
            var start_tile := _map_local_to_tile(start_local)
            var target_tile := _map_local_to_tile(target_local)
            var move_tween: Tween
            if use_isometric_world and is_instance_valid(map_world):
                var route: Array[Vector2i] = map_world.find_path(start_tile, target_tile)
                if route.is_empty():
                    info_label.text = "Move order rejected: no walkable route to destination."
                    continue
                move_tween = _create_unit_path_tween(unit_id, route, start_uv, target_uv, move_speed, display_rect)
            else:
                var distance := start_uv.distance_to(target_uv) * maxf(display_rect.size.x, display_rect.size.y)
                var duration := clampf(distance / maxf(move_speed, 1.0), 0.2, 12.0)
                move_tween = create_tween()
                var mover := move_tween.tween_method(Callable(self, "_set_unit_uv").bind(unit_id), start_uv, target_uv, duration)
                mover.set_trans(Tween.TRANS_LINEAR)
                mover.set_ease(Tween.EASE_IN_OUT)
            if move_tween != null:
                unit_move_tweens[unit_id] = move_tween
            break
    info_label.text = "Move order issued to %d unit(s)." % selected_count


func _create_unit_path_tween(
    unit_id: int,
    route: Array[Vector2i],
    start_uv: Vector2,
    target_uv: Vector2,
    move_speed: float,
    display_rect: Rect2
) -> Tween:
    if route.is_empty() or not is_instance_valid(map_world):
        return null
    var move_tween := create_tween()
    var current_uv := start_uv
    var screen_scale := maxf(display_rect.size.x, display_rect.size.y)
    for route_index in range(1, route.size()):
        var world_position := BLKMapData.tile_to_world(route[route_index])
        var local_position := map_world.position + Vector2(
            world_position.x * map_world.scale.x,
            world_position.y * map_world.scale.y
        )
        var waypoint_uv := (local_position - display_rect.position) / display_rect.size
        var segment_distance := current_uv.distance_to(waypoint_uv) * screen_scale
        var segment_duration := clampf(segment_distance / maxf(move_speed, 1.0), 0.08, 12.0)
        var segment := move_tween.tween_method(
            Callable(self, "_set_unit_uv").bind(unit_id),
            current_uv,
            waypoint_uv,
            segment_duration
        )
        segment.set_trans(Tween.TRANS_LINEAR)
        segment.set_ease(Tween.EASE_IN_OUT)
        current_uv = waypoint_uv
    var final_distance := current_uv.distance_to(target_uv) * screen_scale
    if final_distance > 1.0:
        var final_duration := clampf(final_distance / maxf(move_speed, 1.0), 0.08, 12.0)
        var final_segment := move_tween.tween_method(
            Callable(self, "_set_unit_uv").bind(unit_id),
            current_uv,
            target_uv,
            final_duration
        )
        final_segment.set_trans(Tween.TRANS_LINEAR)
        final_segment.set_ease(Tween.EASE_IN_OUT)
    return move_tween

func _set_unit_uv(unit_uv: Vector2, unit_id: int) -> void:
    for unit in produced_units:
        if int(unit.get("id", -1)) == unit_id:
            unit["uv"] = unit_uv
            if use_isometric_world and is_instance_valid(map_world):
                var display_rect := _get_map_display_rect()
                var local_position := display_rect.position + unit_uv * display_rect.size
                var scale_x := maxf(map_world.scale.x, 0.001)
                var scale_y := maxf(map_world.scale.y, 0.001)
                var local_delta := local_position - map_world.position
                var world_position := Vector2(local_delta.x / scale_x, local_delta.y / scale_y)
                map_world.update_world_object_position("unit_%d" % unit_id, world_position)
            _reposition_mine_markers()
            return

func _select_barracks() -> void:
    info_label.text = "Barracks selected. Use UNIT TRAINING to produce troops."
    _refresh_training_status()

func _queue_unit(unit_type: String) -> void:
    if not barracks_built:
        info_label.text = "Build a Barracks first."
        return
    var cost := WORKER_TRAIN_COST if unit_type == "worker" else INFANTRY_TRAIN_COST
    if not EconomyManager.spend_gold(player_index, cost):
        info_label.text = "Not enough gold to train %s." % unit_type.capitalize()
        return
    var duration := WORKER_TRAIN_TIME if unit_type == "worker" else INFANTRY_TRAIN_TIME
    training_queue.append({"type": unit_type, "duration": duration, "cost": cost})
    if training_queue.size() == 1:
        training_time_left = duration
    info_label.text = "%s added to training queue." % unit_type.capitalize()
    _refresh_training_status()

func _complete_training_unit() -> void:
    if training_queue.is_empty():
        return
    var order: Dictionary = training_queue.pop_front()
    var unit_type := str(order.get("type", "worker"))
    var unit_marker := Button.new()
    unit_marker.name = "Unit%d" % next_unit_id
    unit_marker.text = ""
    unit_marker.custom_minimum_size = Vector2(26, 30)
    unit_marker.size = Vector2(26, 30)
    unit_marker.focus_mode = Control.FOCUS_NONE
    unit_marker.mouse_filter = Control.MOUSE_FILTER_STOP
    unit_marker.pressed.connect(_select_unit.bind(next_unit_id))
    var unit_style := StyleBoxFlat.new()
    unit_style.bg_color = Color(0, 0, 0, 0)
    unit_style.border_color = Color(0, 0, 0, 0)
    unit_style.set_border_width_all(0)
    unit_style.set_corner_radius_all(0)
    unit_marker.add_theme_stylebox_override("normal", unit_style)
    unit_marker.add_theme_stylebox_override("hover", unit_style)
    unit_marker.add_theme_stylebox_override("pressed", unit_style)
    map_texture.add_child(unit_marker)
    var new_unit_id := next_unit_id
    var spawn_uv := _get_new_unit_spawn_uv(new_unit_id)
    produced_units.append({"id": new_unit_id, "type": unit_type, "marker": unit_marker, "uv": spawn_uv})
    if use_isometric_world and is_instance_valid(map_world):
        var spawn_local := _get_map_display_rect().position + spawn_uv * _get_map_display_rect().size
        var spawn_delta := spawn_local - map_world.position
        var spawn_world := Vector2(
            spawn_delta.x / maxf(map_world.scale.x, 0.001),
            spawn_delta.y / maxf(map_world.scale.y, 0.001)
        )
        var spawn_tile := BLKMapData.world_to_tile(spawn_world)
        if BLKMapData.is_inside(spawn_tile):
            map_world.add_world_object_at_position("unit_%d" % new_unit_id, unit_type, spawn_world)
    next_unit_id += 1
    _refresh_unit_selection()
    if not training_queue.is_empty():
        training_time_left = float(training_queue[0].get("duration", WORKER_TRAIN_TIME))
    info_label.text = "%s trained. Tap the unit to select it, then tap open ground to move." % unit_type.capitalize()
    _reposition_mine_markers()
    _refresh_training_status()

func _refresh_training_status() -> void:
    if is_instance_valid(train_worker_btn):
        train_worker_btn.disabled = not barracks_built
    if is_instance_valid(train_infantry_btn):
        train_infantry_btn.disabled = not barracks_built
    if not is_instance_valid(training_status_label):
        return
    if not barracks_built:
        training_status_label.text = "Build a Barracks to unlock unit training."
    elif training_queue.is_empty():
        training_status_label.text = "Queue empty. Trained units: %d" % produced_units.size()
    else:
        var current := str(training_queue[0].get("type", "worker")).capitalize()
        training_status_label.text = "Training: %s  •  %.1fs left\nQueue: %d  •  Units ready: %d" % [
            current, maxf(training_time_left, 0.0), training_queue.size(), produced_units.size()
        ]

func _create_placement_preview() -> void:
    if is_instance_valid(placement_preview):
        placement_preview.queue_free()
    placement_preview = Button.new()
    placement_preview.name = "GoldMinePlacementPreview"
    placement_preview.text = "BARRACKS" if placement_kind == "barracks" else "MINE"
    placement_preview.custom_minimum_size = Vector2(64, 48)
    placement_preview.size = Vector2(64, 48)
    placement_preview.focus_mode = Control.FOCUS_NONE
    placement_preview.disabled = true
    placement_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    placement_preview.modulate = Color(1, 1, 1, 0.72)
    placement_preview.add_theme_font_size_override("font_size", 11)
    map_texture.add_child(placement_preview)
    _set_placement_preview_valid(false)
    placement_preview.visible = false

func _set_placement_preview_valid(is_valid: bool) -> void:
    if not is_instance_valid(placement_preview):
        return
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#286b3c") if is_valid else Color("#8b3028")
    style.border_color = Color("#a7f0ad") if is_valid else Color("#ffaaa0")
    style.set_border_width_all(3)
    style.set_corner_radius_all(8)
    placement_preview.add_theme_stylebox_override("disabled", style)
    placement_preview.add_theme_color_override("font_color", Color.WHITE)
    placement_preview.add_theme_color_override("font_disabled_color", Color.WHITE)

func _update_placement_preview(local_position: Vector2) -> void:
    if not is_instance_valid(placement_preview):
        return
    if use_isometric_world:
        local_position = _snap_to_isometric_tile(local_position)
    var display_rect := _get_map_display_rect()
    var inside_map := display_rect.has_point(local_position)
    var valid_location := inside_map and _is_valid_mine_location(local_position, display_rect)
    placement_preview.position = local_position - placement_preview.size * 0.5
    placement_preview.visible = inside_map
    _set_placement_preview_valid(valid_location)

func _cancel_placement() -> void:
    placement_mode = false
    placement_kind = "mine"
    placement_candidate_set = false
    if is_instance_valid(placement_cancel_overlay):
        placement_cancel_overlay.visible = false
    if is_instance_valid(cancel_build_btn):
        cancel_build_btn.visible = false
    if is_instance_valid(placement_preview):
        placement_preview.queue_free()
    placement_preview = null

func _set_map_zoom(value: float) -> void:
    map_zoom = clampf(value, MAP_ZOOM_MIN, MAP_ZOOM_MAX)
    _apply_map_transform()

func _zoom_in() -> void:
    _set_map_zoom(map_zoom + MAP_ZOOM_STEP)

func _zoom_out() -> void:
    _set_map_zoom(map_zoom - MAP_ZOOM_STEP)

func _reset_map_view() -> void:
    map_zoom = 1.0
    map_pan = Vector2.ZERO
    _apply_map_transform()

## Keep the transformed battlefield inside its fixed screen viewport.
## At 1x the map cannot drift; at higher zoom levels it can pan only as far
## as the scaled map edges allow, preventing empty space from entering view.
func _clamp_map_pan() -> void:
    if not is_instance_valid(map_texture):
        map_pan = Vector2.ZERO
        return

    var viewport_size := map_texture.size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        map_pan = Vector2.ZERO
        return

    if use_isometric_world and is_instance_valid(map_world):
        # Exact outer corner bounds of the current dimetric map.
        var half_x := float(BLKMapData.MAP_HEIGHT - 1) * BLKMapData.TILE_WIDTH * 0.5
        var right_x := float(BLKMapData.MAP_WIDTH - 1) * BLKMapData.TILE_WIDTH * 0.5
        var bottom_y := float(BLKMapData.MAP_WIDTH + BLKMapData.MAP_HEIGHT - 2) * BLKMapData.TILE_HEIGHT * 0.5
        var world_left := Vector2(-half_x - BLKMapData.TILE_WIDTH * 0.5, -BLKMapData.TILE_HEIGHT * 0.5)
        var world_right := Vector2(right_x + BLKMapData.TILE_WIDTH * 0.5, bottom_y + BLKMapData.TILE_HEIGHT * 0.5)
        var bounds_position := map_world.position + Vector2(
            world_left.x * map_world.scale.x,
            world_left.y * map_world.scale.y
        )
        var bounds_end := map_world.position + Vector2(
            world_right.x * map_world.scale.x,
            world_right.y * map_world.scale.y
        )
        var center := viewport_size * 0.5
        var transformed_position := center + map_pan + (bounds_position - center) * map_zoom
        var transformed_end := center + map_pan + (bounds_end - center) * map_zoom
        var transformed_size := transformed_end - transformed_position

        if transformed_size.x >= viewport_size.x:
            map_pan.x = clampf(
                map_pan.x,
                viewport_size.x - transformed_end.x,
                -transformed_position.x
            )
        else:
            map_pan.x = viewport_size.x * 0.5 - (transformed_position.x + transformed_end.x) * 0.5

        if transformed_size.y >= viewport_size.y:
            map_pan.y = clampf(
                map_pan.y,
                viewport_size.y - transformed_end.y,
                -transformed_position.y
            )
        else:
            map_pan.y = viewport_size.y * 0.5 - (transformed_position.y + transformed_end.y) * 0.5
        return

    var max_pan := viewport_size * maxf(map_zoom - 1.0, 0.0) * 0.5
    map_pan.x = clampf(map_pan.x, -max_pan.x, max_pan.x)
    map_pan.y = clampf(map_pan.y, -max_pan.y, max_pan.y)

func _apply_map_transform() -> void:
    if not is_instance_valid(map_texture):
        return
    map_zoom = clampf(map_zoom, MAP_ZOOM_MIN, MAP_ZOOM_MAX)
    _clamp_map_pan()
    map_texture.pivot_offset = map_texture.size * 0.5
    map_texture.scale = Vector2.ONE * map_zoom
    map_texture.position = map_pan
    _reposition_mine_markers()

func _unhandled_input(event: InputEvent) -> void:
    if placement_mode and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        _cancel_placement()
        info_label.text = "Mine placement cancelled."
        get_viewport().set_input_as_handled()

func _get_map_display_rect() -> Rect2:
    if map_texture.texture == null:
        return Rect2(Vector2.ZERO, map_texture.size)
    var image_size := map_texture.texture.get_size()
    if image_size.x <= 0.0 or image_size.y <= 0.0:
        return Rect2(Vector2.ZERO, map_texture.size)
    # Match KEEP_ASPECT_COVERED: crop the image at the long edges so the
    # battlefield fills the screen instead of leaving black side bars.
    var scale_factor := maxf(map_texture.size.x / image_size.x, map_texture.size.y / image_size.y)
    var drawn_size := image_size * scale_factor
    return Rect2((map_texture.size - drawn_size) * 0.5, drawn_size)

func _is_valid_mine_location(click_position: Vector2, display_rect: Rect2) -> bool:
    if use_isometric_world:
        var tile := _map_local_to_tile(click_position)
        if not BLKMapData.is_inside(tile):
            return false
        if not BLKMapData.is_buildable(map_world.get_terrain(tile)):
            return false
        if not map_world.can_place_building(tile):
            return false
    # Keep the complete legacy-image building footprint inside its map bounds.
    var edge_margin := 38.0
    if use_isometric_world:
        edge_margin = 0.0
    if click_position.x < display_rect.position.x + edge_margin or click_position.y < display_rect.position.y + edge_margin:
        return false
    if click_position.x > display_rect.end.x - edge_margin or click_position.y > display_rect.end.y - edge_margin:
        return false

    if cached_map_image != null and not cached_map_image.is_empty():
        var uv := (click_position - display_rect.position) / display_rect.size
        var center_px := Vector2i(
            clampi(int(uv.x * cached_map_image.get_width()), 0, cached_map_image.get_width() - 1),
            clampi(int(uv.y * cached_map_image.get_height()), 0, cached_map_image.get_height() - 1)
        )
        var buildable_samples := 0
        var total_samples := 0
        for oy in range(-3, 4):
            for ox in range(-3, 4):
                var px := clampi(center_px.x + ox * 5, 0, cached_map_image.get_width() - 1)
                var py := clampi(center_px.y + oy * 5, 0, cached_map_image.get_height() - 1)
                var c := cached_map_image.get_pixel(px, py)
                var max_channel := maxf(c.r, maxf(c.g, c.b))
                var min_channel := minf(c.r, minf(c.g, c.b))
                var saturation := max_channel - min_channel
                var is_water := c.b > c.r * 1.18 and c.b > c.g * 1.04 and c.b > 0.24
                var is_rock := saturation < 0.105 and max_channel < 0.78
                var is_dense_forest := c.g > c.r * 1.08 and c.g > c.b * 1.15 and c.g < 0.34
                if not is_water and not is_rock and not is_dense_forest:
                    buildable_samples += 1
                total_samples += 1
        if total_samples == 0 or float(buildable_samples) / float(total_samples) < 0.72:
            return false

    for record in mine_records:
        var uv: Vector2 = record.get("uv", Vector2.ZERO)
        var existing_position := display_rect.position + uv * display_rect.size
        if existing_position.distance_to(click_position) < MIN_MINE_SPACING_PIXELS:
            return false
    if barracks_built:
        var barracks_position := display_rect.position + barracks_uv * display_rect.size
        if barracks_position.distance_to(click_position) < 76.0:
            return false
    return true

func _place_gold_mine(click_position: Vector2, display_rect: Rect2) -> void:
    var uv := Vector2(
        (click_position.x - display_rect.position.x) / display_rect.size.x,
        (click_position.y - display_rect.position.y) / display_rect.size.y
    )
    var mine_id := next_mine_id
    next_mine_id += 1
    var mine_tile := _map_local_to_tile(click_position) if use_isometric_world else Vector2i(-1, -1)
    if use_isometric_world and is_instance_valid(map_world):
        var mine_key := "building_mine_%d" % mine_id
        if not map_world.reserve_building_footprint(mine_key, mine_tile):
            EconomyManager.add_gold(player_index, GOLD_MINE_COST)
            info_label.text = "Gold Mine footprint is blocked. Choose another tile."
            return
        map_world.add_world_object(mine_key, "gold_mine", mine_tile)

    var marker := Button.new()
    marker.name = "GoldMineMarker%d" % mine_id
    marker.text = ""
    marker.custom_minimum_size = Vector2(64, 64)
    marker.size = Vector2(64, 64)
    marker.focus_mode = Control.FOCUS_NONE
    marker.mouse_filter = Control.MOUSE_FILTER_STOP
    var marker_style := StyleBoxFlat.new()
    marker_style.bg_color = Color(0, 0, 0, 0)
    marker_style.border_color = Color(0, 0, 0, 0)
    marker_style.set_border_width_all(0)
    marker.add_theme_stylebox_override("normal", marker_style)
    marker.add_theme_stylebox_override("hover", marker_style)
    marker.add_theme_stylebox_override("pressed", marker_style)
    marker.pressed.connect(_select_mine.bind(mine_id))
    map_texture.add_child(marker)

    # Three compact worker badges stay attached to this mine's map position.
    var worker_badges: Array[Label] = []
    for worker_index in range(WORKERS_PER_MINE):
        var badge := Label.new()
        badge.text = "W"
        badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        badge.add_theme_font_size_override("font_size", 10)
        badge.add_theme_color_override("font_color", Color("#fff4d6"))
        var badge_style := StyleBoxFlat.new()
        badge_style.bg_color = Color("#315b38")
        badge_style.border_color = Color("#d9c28b")
        badge_style.set_border_width_all(1)
        badge_style.set_corner_radius_all(9)
        badge.add_theme_stylebox_override("normal", badge_style)
        badge.custom_minimum_size = Vector2(18, 18)
        badge.size = Vector2(18, 18)
        map_texture.add_child(badge)
        worker_badges.append(badge)

    var mine: Node = GOLD_MINE_SCRIPT.new()
    mine.owner_player_index = player_index
    mine.max_gold = MINE_CAPACITY
    mine.gold_per_worker_per_second = GOLD_PER_WORKER_PER_SECOND * float(match_settings.get("game_speed", 1.0))
    add_child(mine)
    mine.assign_workers(WORKERS_PER_MINE)
    mine.mine_gold_changed.connect(_on_mine_gold_changed)
    mine.mine_depleted.connect(_on_mine_depleted)

    mine_records.append({"id": mine_id, "uv": uv, "tile": mine_tile, "marker": marker, "mine": mine, "workers": worker_badges})
    _reposition_mine_markers()
    selected_mine_id = mine_id
    placement_mode = false
    info_label.text = "Gold Mine M%d built. 3 workers assigned. Production: %.1f Gold/sec." % [
        mine_id, GOLD_PER_WORKER_PER_SECOND * WORKERS_PER_MINE * float(match_settings.get("game_speed", 1.0))
    ]
    _refresh_mines()
    _refresh_selection()

func _select_mine(mine_id: int) -> void:
    if placement_mode:
        return
    selected_mine_id = mine_id
    if use_isometric_world and is_instance_valid(map_world):
        map_world.set_selected_world_object("building_mine_%d" % mine_id)
    info_label.text = "Gold Mine M%d selected." % mine_id
    _refresh_selection()

func _get_selected_record() -> Dictionary:
    for record in mine_records:
        if int(record.get("id", -1)) == selected_mine_id:
            return record
    return {}

func _demolish_selected_mine() -> void:
    var record := _get_selected_record()
    if record.is_empty():
        return
    var mine: Node = record.get("mine")
    var marker: Control = record.get("marker")
    if is_instance_valid(mine):
        mine.queue_free()
    if is_instance_valid(marker):
        marker.queue_free()
    if use_isometric_world and is_instance_valid(map_world):
        var mine_key := "building_mine_%d" % int(record.get("id", 0))
        map_world.remove_world_object(mine_key)
        map_world.release_building_footprint(mine_key)
    var worker_badges: Array = record.get("workers", [])
    for badge in worker_badges:
        if is_instance_valid(badge):
            badge.queue_free()
    mine_records.erase(record)
    EconomyManager.add_gold(player_index, DEMOLITION_REFUND)
    selected_mine_id = -1
    info_label.text = "Gold Mine M%d demolished. 400 Gold refunded." % int(record.get("id", 0))
    _refresh_mines()
    _refresh_selection()

func _reposition_mine_markers() -> void:
    if not is_instance_valid(map_texture):
        return
    var display_rect := _get_map_display_rect()
    if is_instance_valid(barracks_marker):
        var barracks_center := display_rect.position + barracks_uv * display_rect.size
        barracks_marker.position = barracks_center - barracks_marker.size * 0.5
    if is_instance_valid(barracks_marker):
        for unit in produced_units:
            var unit_marker: Control = unit.get("marker")
            if is_instance_valid(unit_marker):
                var unit_uv: Vector2 = unit.get("uv", barracks_uv)
                var unit_center := display_rect.position + unit_uv * display_rect.size
                unit_marker.position = unit_center - unit_marker.size * 0.5
    for record in mine_records:
        var marker: Control = record.get("marker")
        var uv: Vector2 = record.get("uv", Vector2.ZERO)
        if is_instance_valid(marker):
            var center := display_rect.position + uv * display_rect.size
            marker.position = center - marker.size * 0.5
            var worker_badges: Array = record.get("workers", [])
            var offsets := [Vector2(-24, -23), Vector2(0, -31), Vector2(24, -23)]
            for i in range(worker_badges.size()):
                var badge: Control = worker_badges[i]
                if is_instance_valid(badge):
                    badge.position = center + offsets[i] - badge.size * 0.5

func _refresh_mines() -> void:
    var stored_gold := 0
    var workers := 0
    var production := 0.0
    for record in mine_records:
        var mine: Node = record.get("mine")
        if is_instance_valid(mine):
            stored_gold += int(mine.remaining_gold)
            workers += int(mine.assigned_workers)
            production += float(mine.assigned_workers) * GOLD_PER_WORKER_PER_SECOND * float(match_settings.get("game_speed", 1.0))
    mine_label.text = "Mines: %d\nWorkers assigned: %d\nRemaining deposit: %s / %s\nProduction: %.1f Gold/sec" % [
        mine_records.size(), workers, _format_number(stored_gold),
        _format_number(mine_records.size() * MINE_CAPACITY), production
    ]
    build_mine_btn.disabled = mine_records.size() >= MAX_GOLD_MINES
    if build_mine_btn.disabled:
        build_mine_btn.text = "MAX MINES REACHED  •  2 / 2"
    else:
        build_mine_btn.text = "BUILD GOLD MINE  •  800 G"

func _add_selected_worker() -> void:
    var record := _get_selected_record()
    if record.is_empty():
        return
    var mine: Node = record.get("mine")
    if not is_instance_valid(mine) or int(mine.remaining_gold) <= 0:
        return
    mine.add_workers(1)
    _refresh_mines()
    _refresh_selection()

func _remove_selected_worker() -> void:
    var record := _get_selected_record()
    if record.is_empty():
        return
    var mine: Node = record.get("mine")
    if not is_instance_valid(mine):
        return
    mine.remove_workers(1)
    _refresh_mines()
    _refresh_selection()

func _refresh_selection() -> void:
    var record := _get_selected_record()
    if use_isometric_world and is_instance_valid(map_world):
        var selected_key := "building_mine_%d" % selected_mine_id if selected_mine_id >= 0 else ""
        map_world.set_selected_world_object(selected_key)
    delete_btn.disabled = record.is_empty()
    if record.is_empty():
        add_worker_btn.disabled = true
        remove_worker_btn.disabled = true
        selected_label.text = "No mine selected.\nTap a mine marker on the map."
        mine_progress.value = 0
    else:
        var mine: Node = record.get("mine")
        var remaining := int(mine.remaining_gold) if is_instance_valid(mine) else 0
        var workers := int(mine.assigned_workers) if is_instance_valid(mine) else 0
        var depleted := remaining <= 0
        selected_label.text = "Mine M%d  •  %s\nWorkers: %d / 3\nRemaining deposit: %s / %s\nProduction: %.1f Gold/sec" % [
            int(record.get("id", 0)), "DEPLETED" if depleted else ("IDLE" if workers <= 0 else "WORKING"),
            workers, _format_number(remaining), _format_number(MINE_CAPACITY),
            float(workers) * GOLD_PER_WORKER_PER_SECOND * float(match_settings.get("game_speed", 1.0))
        ]
        mine_progress.value = float(remaining) / float(MINE_CAPACITY) * 100.0
        add_worker_btn.disabled = depleted or workers >= WORKERS_PER_MINE
        remove_worker_btn.disabled = depleted or workers <= 0
    for item in mine_records:
        var marker: Button = item.get("marker")
        if is_instance_valid(marker):
            var mine: Node = item.get("mine")
            var is_depleted := not is_instance_valid(mine) or int(mine.remaining_gold) <= 0
            var style := StyleBoxFlat.new()
            # The world layer draws the actual mine sprite. This button is only
            # an invisible hit target so it does not cover the building art.
            style.bg_color = Color(0, 0, 0, 0)
            style.border_color = Color(0, 0, 0, 0)
            style.set_border_width_all(0)
            style.set_corner_radius_all(0)
            marker.add_theme_stylebox_override("normal", style)
            marker.add_theme_stylebox_override("hover", style)
            marker.add_theme_stylebox_override("pressed", style)
            var worker_badges: Array = item.get("workers", [])
            for badge in worker_badges:
                if is_instance_valid(badge):
                    badge.visible = not is_depleted and worker_badges.find(badge) < int(mine.assigned_workers)
            if is_depleted:
                marker.text = ""

func _on_mine_gold_changed(_remaining_gold: int) -> void:
    _refresh_mines()
    _refresh_selection()

func _on_mine_depleted() -> void:
    info_label.text = "A Gold Mine is depleted. Its workers have stopped production."
    _refresh_mines()
    _refresh_selection()

func _refresh_gold() -> void:
    gold_label.text = "GOLD  %s" % _format_number(EconomyManager.get_gold(player_index))

func _on_gold_changed(changed_player: int, _amount: int, _delta: int) -> void:
    if changed_player == player_index:
        _refresh_gold()

func _format_number(value: int) -> String:
    var raw := str(value)
    var out := ""
    for i in range(raw.length()):
        if i > 0 and (raw.length() - i) % 3 == 0:
            out += ","
        out += raw.substr(i, 1)
    return out

func _make_button(parent: Node, text_value: String, callback: Callable) -> void:
    var b := Button.new()
    b.text = text_value
    b.custom_minimum_size = Vector2(115, 38)
    b.pressed.connect(callback)
    parent.add_child(b)

func _go_menu() -> void:
    EconomyManager.reset()
    get_tree().change_scene_to_file("res://scenes/main.tscn")
