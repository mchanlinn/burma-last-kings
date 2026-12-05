extends Control
## Stage 1: mobile-friendly menu navigation and UI prototypes.

const T = preload("res://Scripts/UI/UITheme.gd")
var host: Control

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var bg := ColorRect.new()
    bg.color = T.BG
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    var header := Label.new()
    header.text = "⚜  BURMA: LAST KINGS"
    header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    T.style_label(header, 27, T.GOLD)
    root.add_child(header)
    host = Control.new()
    host.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(host)
    var footer := Label.new()
    footer.text = "BAGAN ROYAL  •  ANDROID FIRST  •  GODOT 4"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    T.style_label(footer, 12, T.MUTED)
    root.add_child(footer)
    SceneManager.register_host(host)
    _main_menu()

func _screen(title: String) -> VBoxContainer:
    var box := VBoxContainer.new()
    box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    box.add_theme_constant_override("separation", 12)
    var heading := Label.new()
    heading.text = title
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    T.style_label(heading, 27, T.GOLD)
    box.add_child(heading)
    return box

func _button(parent: Container, label: String, callback: Callable) -> void:
    var b := Button.new()
    b.text = label
    b.custom_minimum_size = Vector2(260, 52)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    T.style_button(b)
    b.pressed.connect(callback)
    parent.add_child(b)

func _main_menu() -> void:
    SceneManager.show_screen("MainMenu", func():
        var s := _screen("THE LAST KINGS OF BURMA")
        var tagline := Label.new()
        tagline.text = "Defend the kingdom. Shape the history."
        tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(tagline, 16, T.MUTED)
        s.add_child(tagline)
        _button(s, "SINGLE PLAYER", _single_player)
        _button(s, "MULTIPLAYER", _not_ready.bind("Multiplayer"))
        _button(s, "SETTINGS", _settings)
        _button(s, "MODS", _not_ready.bind("Mods"))
        _button(s, "ABOUT", _about)
        return s
    )

func _single_player() -> void:
    SceneManager.show_screen("SinglePlayer", func():
        var s := _screen("SINGLE PLAYER")
        _button(s, "CAMPAIGN", _not_ready.bind("Campaign"))
        _button(s, "SKIRMISH", _skirmish)
        _button(s, "BACK", _main_menu)
        return s
    )

func _settings() -> void:
    SceneManager.show_screen("Settings", func():
        var s := _screen("SETTINGS")
        var scroll := ScrollContainer.new()
        scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
        s.add_child(scroll)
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
        _button(s, "SAVE SETTINGS", func():
            var e = SettingsManager.save_settings()
            _notice("Settings saved." if e == OK else "Settings save failed.")
        )
        _button(s, "OPEN MAP EDITOR", _map_editor)
        _button(s, "MAIN MENU", _main_menu)
        return s
    )

func _slider(parent: Container, caption: String, key: String) -> void:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var label := Label.new()
    label.text = caption
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    T.style_label(label, 15)
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.value = float(SettingsManager.get_value(key, 0.5))
    slider.custom_minimum_size.x = 150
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
    T.style_label(label, 15)
    row.add_child(label)
    var select := OptionButton.new()
    for item in opts:
        select.add_item(item)
    var current := str(SettingsManager.get_value(key, opts[0]))
    var index := opts.find(current)
    select.select(maxi(index, 0))
    select.item_selected.connect(func(i):
        SettingsManager.set_value(key, int(opts[i]) if key == "fps_limit" else opts[i])
    )
    row.add_child(select)

func _skirmish() -> void:
    SceneManager.show_screen("SkirmishLobby", func():
        var s := _screen("SKIRMISH LOBBY")
        var scroll := ScrollContainer.new()
        scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
        s.add_child(scroll)
        var rows := VBoxContainer.new()
        rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(rows)
        for i in range(8):
            var row := HBoxContainer.new()
            rows.add_child(row)
            var n := Label.new()
            n.text = "P%d" % (i + 1)
            T.style_label(n, 15, T.GOLD)
            row.add_child(n)
            _row_choice(row, ["Human", "Computer", "Open", "Closed"], 0 if i == 0 else (1 if i == 1 else 2))
            _row_choice(row, ["Burma", "Random"], 0 if i == 0 else 1)
            _row_choice(row, ["Team 1", "Team 2", "None"], 0 if i == 0 else (1 if i == 1 else 2))
        _button(s, "PLAY GAME (PROTOTYPE)", _loading)
        _button(s, "BACK", _single_player)
        return s
    )

func _row_choice(parent: Container, opts: Array, selected: int) -> void:
    var o := OptionButton.new()
    o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for item in opts:
        o.add_item(item)
    o.select(selected)
    parent.add_child(o)

func _loading() -> void:
    SceneManager.show_screen("Loading", func():
        var s := _screen("PREPARING THE KINGDOM")
        var l := Label.new()
        l.text = "Stage 1 is a UI foundation. RTS simulation is not implemented yet."
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(l, 16, T.MUTED)
        s.add_child(l)
        _button(s, "RETURN TO LOBBY", _skirmish)
        return s
    )

func _map_editor() -> void:
    SceneManager.show_screen("MapEditorFoundation", func():
        var s := _screen("MAP EDITOR — FOUNDATION")
        var info := Label.new()
        info.text = "Map sizes: 64² • 96² • 128² • 192²\nTerrain: Grass, Dirt, Sand, Stone, Roads, Hills, Mountains, Rivers, Water, Forests, Rice Fields, Walls\n\nStage 2 will implement editable 3D terrain, brush tools, undo/redo and map data."
        info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        info.size_flags_vertical = Control.SIZE_EXPAND_FILL
        T.style_label(info, 17, T.MUTED)
        s.add_child(info)
        _button(s, "BACK TO SETTINGS", _settings)
        return s
    )

func _about() -> void:
    SceneManager.show_screen("About", func():
        var s := _screen("ABOUT")
        var l := Label.new()
        l.text = "An original ancient Burmese kingdom RTS.\nBuilt with Godot 4 and GDScript.\nStage 1 — UI Foundation."
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        T.style_label(l, 17, T.MUTED)
        s.add_child(l)
        _button(s, "BACK", _main_menu)
        return s
    )

func _not_ready(feature: String) -> void:
    _notice(feature + " is planned for a later stage.")

func _notice(message: String) -> void:
    var d := AcceptDialog.new()
    d.dialog_text = message
    add_child(d)
    d.popup_centered()

