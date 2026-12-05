extends RefCounted
## Shared royal red and gold visual theme.

const BG := Color("17110e")
const PANEL := Color("2a1b16")
const RED := Color("8f1718")
const GOLD := Color("e5b84f")
const GOLD_DIM := Color("9b7130")
const TEXT := Color("f6e7c2")
const MUTED := Color("c4ad83")

static func panel_style(color: Color = PANEL) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.border_color = GOLD_DIM
    s.set_border_width_all(2)
    s.set_corner_radius_all(9)
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

static func style_button(b: Button, font_size: int = 19) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = RED
    normal.border_color = GOLD_DIM
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(9)
    normal.content_margin_left = 14
    normal.content_margin_right = 14
    normal.content_margin_top = 9
    normal.content_margin_bottom = 9
    var hover := normal.duplicate()
    hover.bg_color = Color("b52b22")
    hover.border_color = GOLD
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", normal)
    b.add_theme_color_override("font_color", TEXT)
    b.add_theme_font_size_override("font_size", font_size)
    b.custom_minimum_size.y = 48

static func style_label(l: Label, size: int = 20, color: Color = TEXT) -> void:
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
