extends PanelContainer
# شريط أعلى الشاشة: الوقت ونقاط الضحايا الباقين، أو رسالة قصيرة

const Style = preload("res://ui/style.gd")

var _clock: Label
var _dots: Control
var _text: Label
var _left: int = 0
var _total: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.box(Style.PANEL, 34, Style.BORDER, 2, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	# من اليسار: النص، ثم النقاط، ثم الوقت في أقصى اليمين
	_text = Style.label("", 22)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_spacer())
	row.add_child(_text)
	_dots = Control.new()
	_dots.draw.connect(_draw_dots)
	row.add_child(_dots)
	_clock = Style.label("", 34, Style.LAMP, true)
	row.add_child(_clock)
	row.add_child(_spacer())
	visible = false


func _spacer() -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(4, 0)
	return node


func show_message(text: String) -> void:
	_clock.visible = false
	_dots.visible = false
	_text.text = text
	visible = text != ""


func show_round(seconds: int, left: int, total: int, note: String) -> void:
	visible = true
	_clock.visible = true
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60]
	_dots.visible = true
	_text.text = note
	if left != _left or total != _total:
		_left = left
		_total = total
		_dots.custom_minimum_size = Vector2(total * 24, 30)
		_dots.queue_redraw()


# دائرة خضراء لمن بقي، وحلقة حمراء لمن قُبض عليه
func _draw_dots() -> void:
	for i in _total:
		var center := Vector2(12 + i * 24, _dots.size.y / 2.0)
		if i < _left:
			_dots.draw_circle(center, 9.0, Style.SAFE)
		else:
			_dots.draw_arc(center, 7.0, 0.0, TAU, 16, Style.DANGER, 3.0)
