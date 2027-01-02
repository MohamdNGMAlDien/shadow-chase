extends RefCounted
# هوية «ليل غامض»: الألوان وشكل اللوحات والأزرار في مكان واحد

const NIGHT := Color("0b1026")
const PANEL := Color("151d3d")
const PANEL_SOFT := Color("1d2750")
const BORDER := Color("2c376b")
const RING := Color("5563a0")
const LAMP := Color("ffc857")
const LAMP_LIGHT := Color("ffe2a3")
const TEXT := Color("eef0fa")
const MUTED := Color("a7b0d6")
const SAFE := Color("4fd18b")
const DANGER := Color("e5533d")

# خط Cairo (رخصة OFL)، متغير الوزن. وخط النصوص الافتراضي نفسه في fonts/cairo_ui.tres
const FONT: FontFile = preload("res://fonts/Cairo.ttf")
const WEIGHT: int = 0x77676874   # محور الوزن wght


static func font(heavy: bool = false) -> Font:
	var variation := FontVariation.new()
	variation.base_font = FONT
	variation.variation_opentype = {WEIGHT: 800 if heavy else 600}
	variation.spacing_top = -4
	variation.spacing_bottom = -4
	return variation


static func box(color: Color, radius: int, border: Color = Color.TRANSPARENT, width: int = 0, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	return style


# kind: primary للفعل الأهم، outline للثاني، card للعادي، soft للخيارات
static func button(node: Button, kind: String, font_size: int) -> void:
	var fill: Color = PANEL
	var text: Color = TEXT
	var border: Color = BORDER
	var width: int = 2
	if kind == "primary":
		fill = LAMP
		text = NIGHT
		width = 0
	elif kind == "outline":
		border = LAMP
	elif kind == "soft":
		fill = PANEL_SOFT
		text = MUTED
		width = 0
	node.add_theme_stylebox_override("normal", box(fill, 20, border, width, 8))
	node.add_theme_stylebox_override("hover", box(fill, 20, border, width, 8))
	node.add_theme_stylebox_override("pressed", box(fill.darkened(0.2), 20, border, width, 8))
	node.add_theme_stylebox_override("disabled", box(PANEL_SOFT, 20, BORDER, 2, 8))
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(state, text)
	node.add_theme_font_override("font", font(kind == "primary"))
	node.add_theme_font_size_override("font_size", font_size)


static func input(node: LineEdit, font_size: int) -> void:
	node.add_theme_stylebox_override("normal", box(NIGHT, 14, BORDER, 2, 10))
	node.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 14, LAMP, 2, 10))
	node.add_theme_color_override("font_color", TEXT)
	node.add_theme_color_override("font_placeholder_color", RING)
	node.add_theme_font_override("font", font())
	node.add_theme_font_size_override("font_size", font_size)


static func label(text: String, font_size: int, color: Color = TEXT, heavy: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_override("font", font(heavy))
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	return node
