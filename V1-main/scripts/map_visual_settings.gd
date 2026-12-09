extends Node
## Central visual profile for the battlefield. Settings are cheap to change:
## only the small shared atlases are color-graded when a value changes.

signal settings_changed(brightness: float, contrast: float, saturation: float, warmth: float)

const PRESETS := {
    "classic_rts": {
        "name": "Classic RTS",
        "brightness": 0.94,
        "contrast": 1.06,
        "saturation": 0.86,
        "warmth": 0.012
    },
    "overcast": {
        "name": "Overcast",
        "brightness": 0.88,
        "contrast": 1.02,
        "saturation": 0.72,
        "warmth": -0.006
    },
    "warm_daylight": {
        "name": "Warm Daylight",
        "brightness": 0.98,
        "contrast": 1.04,
        "saturation": 0.90,
        "warmth": 0.026
    }
}

var active_preset := "classic_rts"
var brightness := 0.94
var contrast := 1.06
var saturation := 0.86
var warmth := 0.012

func _ready() -> void:
    apply_preset(active_preset, false)

func get_profile() -> Dictionary:
    return {
        "brightness": brightness,
        "contrast": contrast,
        "saturation": saturation,
        "warmth": warmth,
        "preset": active_preset
    }

func get_presets() -> Array[String]:
    var result: Array[String] = []
    for preset_id in PRESETS.keys():
        result.append(str(preset_id))
    return result

func apply_preset(preset_id: String, notify: bool = true) -> bool:
    if not PRESETS.has(preset_id):
        return false
    var preset: Dictionary = PRESETS[preset_id]
    active_preset = preset_id
    brightness = float(preset["brightness"])
    contrast = float(preset["contrast"])
    saturation = float(preset["saturation"])
    warmth = float(preset["warmth"])
    if notify:
        _emit_changed()
    return true

func set_adjustments(
    new_brightness: float,
    new_contrast: float,
    new_saturation: float,
    new_warmth: float = 0.012
) -> void:
    brightness = clampf(new_brightness, 0.70, 1.20)
    contrast = clampf(new_contrast, 0.80, 1.30)
    saturation = clampf(new_saturation, 0.0, 1.25)
    warmth = clampf(new_warmth, -0.08, 0.08)
    active_preset = "custom"
    _emit_changed()

func _emit_changed() -> void:
    settings_changed.emit(brightness, contrast, saturation, warmth)
