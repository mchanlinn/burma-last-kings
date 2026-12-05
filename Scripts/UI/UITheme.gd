extends RefCounted
## Shared visual language: Bagan royal red, lacquer black and antique gold.

const BG := Color("#100b09")
const PANEL := Color("#21130f")
const PANEL_ALT := Color("#2d1a14")
const RED := Color("#8d1717")
const RED_LIGHT := Color("#b62b20")
const GOLD := Color("#e7bd55")
const GOLD_DARK := Color("#9c702b")
const TEXT := Color("#f7e9c8")
const MUTED := Color("#c5ad83")
const GREEN := Color("#3d8b38")

static func panel_style(color: Color = PANEL, radius: int = 8) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.border_color = GOLD_DARK
    s.set_border_width_all(2)
    s.set_corner_radius_all(radius)
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

static func style_button(b: Button, font_size: int = 17, compact: bool = false) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = RED
    normal.border_color = GOLD_DARK
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(7)
    normal.content_margin_left = 12
    normal.content_margin_right = 12
    normal.content_margin_top = 7
    normal.content_margin_bottom = 7
    var hover := normal.duplicate()
    hover.bg_color = RED_LIGHT
    hover.border_color = GOLD
    var pressed := normal.duplicate()
    pressed.bg_color = Color("#651010")
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("disabled", panel_style(Color("#292321"), 7))
    b.add_theme_color_override("font_color", TEXT)
    b.add_theme_color_override("font_hover_color", GOLD)
    b.add_theme_color_override("font_disabled_color", MUTED)
    b.add_theme_font_size_override("font_size", font_size)
    b.custom_minimum_size.y = 38 if compact else 46

static func style_option(o: OptionButton) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#191513")
    normal.border_color = Color("#88724f")
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(5)
    normal.content_margin_left = 8
    normal.content_margin_right = 8
    normal.content_margin_top = 5
    normal.content_margin_bottom = 5
    var hover := normal.duplicate()
    hover.bg_color = Color("#38221a")
    hover.border_color = GOLD
    o.add_theme_stylebox_override("normal", normal)
    o.add_theme_stylebox_override("hover", hover)
    o.add_theme_stylebox_override("pressed", hover)
    o.add_theme_color_override("font_color", TEXT)
    o.add_theme_font_size_override("font_size", 15)

static func style_label(l: Label, size: int = 18, color: Color = TEXT) -> void:
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
