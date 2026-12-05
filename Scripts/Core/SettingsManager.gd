extends Node
## Local settings persistence.

signal settings_changed
const SAVE_PATH := "user://settings.cfg"
const DEFAULTS := {
    "master_volume": 0.8, "music_volume": 0.7, "touch_scroll_speed": 0.5,
    "show_health_bars": true, "auto_save": true, "battery_saver": false,
    "performance": "Medium", "fps_limit": 30, "graphics": "Medium",
    "reduced_shadows": true, "object_instancing": true, "level_of_detail": true
}
var values: Dictionary = {}

func _ready() -> void:
    load_settings()
    apply_runtime_settings()

func get_value(key: String, fallback: Variant = null) -> Variant:
    return values.get(key, DEFAULTS.get(key, fallback))

func set_value(key: String, value: Variant) -> void:
    values[key] = value
    apply_runtime_settings()
    settings_changed.emit()

func load_settings() -> void:
    values = DEFAULTS.duplicate(true)
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        for key in DEFAULTS:
            values[key] = cfg.get_value("settings", key, DEFAULTS[key])

func save_settings() -> Error:
    var cfg := ConfigFile.new()
    for key in values:
        cfg.set_value("settings", key, values[key])
    return cfg.save(SAVE_PATH)

func reset_settings() -> void:
    values = DEFAULTS.duplicate(true)
    apply_runtime_settings()
    settings_changed.emit()

func apply_runtime_settings() -> void:
    var bus := AudioServer.get_bus_index("Master")
    if bus >= 0:
        AudioServer.set_bus_volume_linear(bus, float(values.get("master_volume", 0.8)))
    var fps := 30 if bool(values.get("battery_saver", false)) else int(values.get("fps_limit", 30))
    Engine.max_fps = clampi(fps, 15, 60)
