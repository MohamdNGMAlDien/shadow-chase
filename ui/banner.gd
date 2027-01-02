extends HBoxContainer
# لافتة أنيقة لنصوص المباراة: بطاقة شبه شفافة في الوسط، بعنوان ونص تحته

const Style = preload("res://ui/style.gd")

var _title: Label
var _body: Label


func _init(accent: Color = Style.LAMP, title_size: int = 30, body_size: int = 23) -> void:
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var look: StyleBoxFlat = Style.box(Color(Style.NIGHT, 0.82), 20, Color(accent, 0.65), 2, 10)
	look.content_margin_left = 30
	look.content_margin_right = 30
	look.shadow_color = Color(0, 0, 0, 0.35)
	look.shadow_size = 8
	card.add_theme_stylebox_override("panel", look)
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	_title = Style.label("", title_size, accent, true)
	column.add_child(_title)
	_body = Style.label("", body_size)
	column.add_child(_body)
	visible = false


func set_text(title: String, body: String = "") -> void:
	_title.text = title
	_body.text = body
	_body.visible = body != ""
