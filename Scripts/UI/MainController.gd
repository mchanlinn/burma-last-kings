extends Control
## Stage 1 UI — responsive royal-themed menus and a functional skirmish lobby.

const T = preload("res://Scripts/UI/UITheme.gd")
const CIVILIZATIONS := ["Random", "Burma - Bagan Kingdom", "China - Song Dynasty", "Japan - Sengoku Period", "Rome - Roman Empire"]
const PLAYER_COLORS := ["Blue", "Red", "Green", "Yellow", "Cyan", "Purple", "Orange", "Gray"]
const COLOR_HEX := ["#3478df", "#d94136", "#338a50", "#d5b72f", "#2caaa5", "#8b59bd", "#d98532", "#8d9298"]
const MAPS := ["Irrawaddy Plains (4)", "Bagan Riverlands (4)", "Shwebo Basin (6)", "Mandalay Frontier (8)"]

var host: Control
var slot_data: Array[Dictionary] = []
var selected_map := 0
var starting_rice := 500
var game_speed := "Normal (1.0x)"

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_shell()
    _main_menu()

func _build_shell() -> void:
    var bg := ColorRect.new()
    bg.color = T.BG
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var backdrop := Control.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.draw.connect(func():
        var size := backdrop.size
        backdrop.draw_rect(Rect2(Vector2.ZERO, size), Color("#160d0a"))
        for i in range(9):
            var x := size.x * float(i) / 8.0
            backdrop.draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.45, 0.29, 0.12, 0.08), 1.0)
        backdrop.draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color.TRANSPARENT, false, 3.0)
        backdrop.draw_rect(Rect2(Vector2(12, 12), size - Vector2(24, 24)), T.GOLD_DARK, false, 1.0)
    )
    add_child(backdrop)
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 4)
    root.add_theme_constant_override("margin_left", 22)
    root.add_theme_constant_override("margin_right", 22)
    root.add_theme_constant_override("margin_top", 18)
    root.add_theme_constant_override("margin_bottom", 14)
    add_child(root)
    var brand := Label.new()
    brand.text = "⚜  BURMA: LAST KINGS  ⚜"
    brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    T.style_label(brand, 18, T.GOLD)
    root.add_child(brand)
    host = Control.new()
    host.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(host)
    var footer := Label.new()
    footer.text = "BAGAN ROYAL  •  ANDROID FIRST  •  GODOT 4"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    T.style_label(footer, 10, T.MUTED)
    root.add_child(footer)
    SceneManager.register_host(host)

func _panel(parent: Control, color: Color = T.PANEL) -> PanelContainer:
    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", T.panel_style(color))
    parent.add_child(p)
    return p

func _heading(parent: Container, text: String, size: int = 25) -> void:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    T.style_label(l, size, T.GOLD)
    parent.add_child(l)

func _button(parent: Container, text: String, callback: Callable, compact := false) -> Button:
    var b := Button.new()
    b.text = text
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    T.style_button(b, 16, compact)
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func _option(parent: Container, values: Array, selected: int = 0) -> OptionButton:
    var o := OptionButton.new()
    o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for value in values:
        o.add_item(str(value))
    o.select(clampi(selected, 0, values.size() - 1))
    T.style_option(o)
    parent.add_child(o)
    return o

func _main_menu() -> void:
    SceneManager.show_screen("MainMenu", func():
        var outer := CenterContainer.new()
        outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(outer)
        p.custom_minimum_size = Vector2(420, 0)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 12)
        p.add_child(col)
        _heading(col, "BURMA", 38)
        _heading(col, "THE LAST KINGS", 19)
        var subtitle := Label.new()
        subtitle.text = "Defend the kingdom. Shape the history."
        subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(subtitle, 14, T.MUTED)
        col.add_child(subtitle)
        _button(col, "⚔  SINGLE PLAYER", _single_player)
        _button(col, "◎  MULTIPLAYER", _not_ready.bind("Multiplayer"))
        _button(col, "⚙  SETTINGS", _settings)
        _button(col, "✣  MODS", _not_ready.bind("Mods"))
        _button(col, "ⓘ  ABOUT", _about)
        return outer
    )

func _single_player() -> void:
    SceneManager.show_screen("SinglePlayer", func():
        var outer := CenterContainer.new()
        outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(outer)
        p.custom_minimum_size = Vector2(430, 0)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 14)
        p.add_child(col)
        _heading(col, "SINGLE PLAYER")
        _button(col, "▤  CAMPAIGN", _not_ready.bind("Campaign"))
        _button(col, "⚔  SKIRMISH", _skirmish)
        _button(col, "←  BACK", _main_menu)
        return outer
    )

func _skirmish() -> void:
    slot_data.clear()
    for i in range(8):
        var status := "Human" if i == 0 else ("Computer" if i == 1 else ("Open" if i < 4 else "Closed"))
        slot_data.append({"status": status, "color": PLAYER_COLORS[i], "civilization": CIVILIZATIONS[1] if i == 0 else "Random", "team": "Team 1" if i == 0 else ("Team 2" if i == 1 else "No Team")})
    SceneManager.show_screen("SkirmishLobby", func():
        var root := Control.new()
        root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(root, Color("#1d100d"))
        p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        p.offset_left = 24
        p.offset_top = 12
        p.offset_right = -24
        p.offset_bottom = -10
        var layout := VBoxContainer.new()
        layout.add_theme_constant_override("separation", 8)
        p.add_child(layout)
        _heading(layout, "SKIRMISH", 27)
        var columns := HBoxContainer.new()
        columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
        columns.add_theme_constant_override("separation", 14)
        layout.add_child(columns)
        var players_panel := _panel(columns, Color("#251611"))
        players_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        players_panel.size_flags_stretch_ratio = 2.35
        var players := VBoxContainer.new()
        players.add_theme_constant_override("separation", 5)
        players_panel.add_child(players)
        var header := HBoxContainer.new()
        players.add_child(header)
        _column_header(header, "Players", 1.0)
        _column_header(header, "Color", 0.9)
        _column_header(header, "Civilization", 1.65)
        _column_header(header, "Team", 0.9)
        for i in range(8):
            var row := HBoxContainer.new()
            row.add_theme_constant_override("separation", 5)
            players.add_child(row)
            var player_name := Label.new()
            player_name.text = "Player 1 (You)" if i == 0 else "Player %d" % (i + 1)
            player_name.custom_minimum_size.x = 100
            player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            T.style_label(player_name, 12, T.GOLD if i == 0 else T.TEXT)
            row.add_child(player_name)
            var status_values := ["Human", "Computer", "Open", "Closed"]
            var status_index := status_values.find(slot_data[i].status)
            var status := _option(row, status_values, status_index)
            status.custom_minimum_size.x = 105
            status.item_selected.connect(func(index): _on_slot_changed(i, "status", status_values[index]))
            var color_values := PLAYER_COLORS
            var color_select := _option(row, color_values, i)
            color_select.custom_minimum_size.x = 94
            color_select.item_selected.connect(func(index): _on_slot_changed(i, "color", color_values[index]))
            var civ_select := _option(row, CIVILIZATIONS, CIVILIZATIONS.find(slot_data[i].civilization))
            civ_select.custom_minimum_size.x = 174
            civ_select.item_selected.connect(func(index): _on_slot_changed(i, "civilization", CIVILIZATIONS[index]))
            var team_values := ["Team 1", "Team 2", "No Team"]
            var team_select := _option(row, team_values, team_values.find(slot_data[i].team))
            team_select.custom_minimum_size.x = 100
            team_select.item_selected.connect(func(index): _on_slot_changed(i, "team", team_values[index]))
        var map_panel := _panel(columns, Color("#251611"))
        map_panel.custom_minimum_size.x = 255
        map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
        var map_col := VBoxContainer.new()
        map_col.add_theme_constant_override("separation", 8)
        map_panel.add_child(map_col)
        _column_header(map_col, "Map", 1.0)
        var map_select := _option(map_col, MAPS, selected_map)
        map_select.item_selected.connect(func(index): selected_map = index; _refresh_map_preview(map_col))
        var preview := _map_preview()
        preview.name = "MapPreview"
        preview.custom_minimum_size = Vector2(220, 205)
        map_col.add_child(preview)
        var map_info := Label.new()
        map_info.name = "MapInfo"
        map_info.text = "96×96 tiles  •  up to 4 players"
        map_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(map_info, 12, T.MUTED)
        map_col.add_child(map_info)
        var bottom := HBoxContainer.new()
        bottom.add_theme_constant_override("separation", 12)
        layout.add_child(bottom)
        var rice_label := Label.new()
        rice_label.text = "Starting Rice"
        T.style_label(rice_label, 14, T.GOLD)
        bottom.add_child(rice_label)
        var rice_select := _option(bottom, ["200", "500", "1000", "2000"], 1)
        rice_select.custom_minimum_size.x = 110
        rice_select.item_selected.connect(func(index): starting_rice = [200, 500, 1000, 2000][index])
        var speed_label := Label.new()
        speed_label.text = "Game Speed"
        T.style_label(speed_label, 14, T.GOLD)
        bottom.add_child(speed_label)
        var speed_select := _option(bottom, ["Slow (0.75x)", "Normal (1.0x)", "Fast (1.5x)", "Very Fast (2.0x)"], 1)
        speed_select.custom_minimum_size.x = 170
        speed_select.item_selected.connect(func(index): game_speed = ["Slow (0.75x)", "Normal (1.0x)", "Fast (1.5x)", "Very Fast (2.0x)"][index])
        var spacer := Control.new()
        spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        bottom.add_child(spacer)
        _button(bottom, "PLAY GAME", _loading, true)
        _button(bottom, "MAIN MENU", _main_menu, true)
        return root
    )

func _column_header(parent: Container, text: String, ratio: float = 1.0) -> void:
    var l := Label.new()
    l.text = text
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    l.size_flags_stretch_ratio = ratio
    T.style_label(l, 14, T.GOLD)
    parent.add_child(l)

func _on_slot_changed(index: int, key: String, value: String) -> void:
    slot_data[index][key] = value

func _map_preview() -> Control:
    var preview := Control.new()
    preview.draw.connect(func():
        var r := Rect2(Vector2.ZERO, preview.size)
        preview.draw_rect(r, Color("#49613c"))
        for x in range(0, int(preview.size.x), 24):
            preview.draw_line(Vector2(x, 0), Vector2(x, preview.size.y), Color(0.8, 0.8, 0.65, 0.13), 1.0)
        for y in range(0, int(preview.size.y), 24):
            preview.draw_line(Vector2(0, y), Vector2(preview.size.x, y), Color(0.8, 0.8, 0.65, 0.13), 1.0)
        preview.draw_polyline(PackedVector2Array([Vector2(0, preview.size.y * 0.68), Vector2(preview.size.x * 0.38, preview.size.y * 0.45), Vector2(preview.size.x * 0.55, preview.size.y * 0.56), Vector2(preview.size.x, preview.size.y * 0.18)]), Color("#75a7b0"), 13.0)
        var spots := [Vector2(0.5, 0.15), Vector2(0.83, 0.48), Vector2(0.5, 0.82), Vector2(0.16, 0.48)]
        for i in range(4):
            var pos: Vector2 = spots[i] * preview.size
            preview.draw_circle(pos, 13, Color(COLOR_HEX[i]))
            preview.draw_circle(pos, 13, Color("#17110e"), false, 2.0)
            preview.draw_string(ThemeDB.fallback_font, pos + Vector2(-4, 5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
        preview.draw_rect(r, T.GOLD_DARK, false, 2.0)
    )
    return preview

func _refresh_map_preview(parent: Node) -> void:
    var preview := parent.get_node_or_null("MapPreview")
    if preview:
        preview.queue_redraw()
    var info := parent.get_node_or_null("MapInfo") as Label
    if info:
        var player_count := 4 if selected_map < 2 else (6 if selected_map == 2 else 8)
        var map_size := "96×96" if selected_map < 2 else ("128×128" if selected_map == 2 else "192×192")
        info.text = "%s tiles  •  up to %d players" % [map_size, player_count]

func _settings() -> void:
    SceneManager.show_screen("Settings", func():
        var root := Control.new()
        root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(root)
        p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        p.offset_left = 90
        p.offset_top = 30
        p.offset_right = -90
        p.offset_bottom = -20
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 8)
        p.add_child(col)
        _heading(col, "SETTINGS")
        var scroll := ScrollContainer.new()
        scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
        col.add_child(scroll)
        var list := VBoxContainer.new()
        list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(list)
        _slider(list, "Master Volume", "master_volume")
        _slider(list, "Music Volume", "music_volume")
        _slider(list, "Touch Camera Scroll Speed", "touch_scroll_speed")
        _toggle(list, "Show Health Bars", "show_health_bars")
        _toggle(list, "Auto Save", "auto_save")
        _toggle(list, "Battery Saver", "battery_saver")
        _choice(list, "Frame Rate", "fps_limit", ["30", "60"])
        _choice(list, "Graphics", "graphics", ["Low", "Medium", "High"])
        _toggle(list, "Reduced Shadows", "reduced_shadows")
        _toggle(list, "Object Instancing", "object_instancing")
        _toggle(list, "Level of Detail", "level_of_detail")
        _button(col, "SAVE SETTINGS", func():
            var result := SettingsManager.save_settings()
            _notice("Settings saved." if result == OK else "Unable to save settings.")
        , true)
        _button(col, "OPEN MAP EDITOR", _map_editor, true)
        _button(col, "MAIN MENU", _main_menu, true)
        return root
    )

func _slider(parent: Container, caption: String, key: String) -> void:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var label := Label.new()
    label.text = caption
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    T.style_label(label, 14, T.TEXT)
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.value = float(SettingsManager.get_value(key, 0.5))
    slider.custom_minimum_size.x = 180
    slider.value_changed.connect(func(v): SettingsManager.set_value(key, v))
    row.add_child(slider)

func _toggle(parent: Container, caption: String, key: String) -> void:
    var c := CheckButton.new()
    c.text = caption
    c.button_pressed = bool(SettingsManager.get_value(key, false))
    c.toggled.connect(func(v): SettingsManager.set_value(key, v))
    parent.add_child(c)

func _choice(parent: Container, caption: String, key: String, opts: Array) -> void:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var label := Label.new()
    label.text = caption
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    T.style_label(label, 14)
    row.add_child(label)
    var select := _option(row, opts, opts.find(str(SettingsManager.get_value(key, opts[0]))))
    select.item_selected.connect(func(i): SettingsManager.set_value(key, int(opts[i]) if key == "fps_limit" else opts[i]))

func _map_editor() -> void:
    SceneManager.show_screen("MapEditorFoundation", func():
        var root := CenterContainer.new()
        root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(root)
        p.custom_minimum_size = Vector2(650, 0)
        var col := VBoxContainer.new()
        p.add_child(col)
        _heading(col, "MAP EDITOR")
        var info := Label.new()
        info.text = "MAP SIZES   64×64  •  96×96  •  128×128  •  192×192\n\nTERRAIN   Grass  •  Tall Grass  •  Dirt  •  Sand  •  Stone  •  Roads\nHills  •  Mountains  •  Rivers  •  Shallow Water  •  Deep Water\nLakes  •  Forests  •  Rice Fields  •  Walls\n\nStage 2 will add 3D terrain painting, object placement, height tools, Undo and Redo."
        info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        T.style_label(info, 15, T.MUTED)
        col.add_child(info)
        _button(col, "BACK TO SETTINGS", _settings)
        return root
    )

func _loading() -> void:
    SceneManager.show_screen("Loading", func():
        var root := CenterContainer.new()
        root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(root)
        var col := VBoxContainer.new()
        p.add_child(col)
        _heading(col, "PREPARING THE KINGDOM")
        var label := Label.new()
        label.text = "Skirmish configuration captured.\nThe RTS simulation and 3D battlefield are planned for a later stage."
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(label, 15, T.MUTED)
        col.add_child(label)
        _button(col, "RETURN TO LOBBY", _skirmish)
        return root
    )

func _about() -> void:
    SceneManager.show_screen("About", func():
        var root := CenterContainer.new()
        root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var p := _panel(root)
        var col := VBoxContainer.new()
        p.add_child(col)
        _heading(col, "ABOUT")
        var label := Label.new()
        label.text = "An original ancient Burmese kingdom RTS.\nBuilt with Godot 4 and GDScript.\nStage 1 — Royal UI Foundation."
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(label, 15, T.MUTED)
        col.add_child(label)
        _button(col, "BACK", _main_menu)
        return root
    )

func _not_ready(feature: String) -> void:
    _notice(feature + " is planned for a later stage.")

func _notice(message: String) -> void:
    var d := AcceptDialog.new()
    d.dialog_text = message
    add_child(d)
    d.popup_centered()
