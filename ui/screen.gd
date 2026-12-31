extends CanvasLayer
# طبقة الشاشة: المخبأ من الداخل، والعتمة، والخريطة، والتحكم، والقائمة، والنتائج

signal exit_pressed
signal rematch_pressed
signal start_pressed

const Texts = preload("res://config/texts.gd")
const TouchScript = preload("res://ui/touch.gd")
const PeekScript = preload("res://ui/peek.gd")
const MapScript = preload("res://ui/minimap.gd")
const MainMenu = preload("res://ui/main_menu.gd")

var main
var peek: Control
var blindfold: ColorRect
var touch: Control
var status: Label
var menu: VBoxContainer
var results: Label
var exit_button: Button
var rematch_button: Button
var start_button: Button


func _ready() -> void:
	peek = PeekScript.new()
	_full(peek)

	blindfold = ColorRect.new()
	blindfold.color = Color.BLACK
	blindfold.visible = false
	_full(blindfold)

	var minimap: Control = MapScript.new()
	minimap.main = main
	minimap.visible = false
	_full(minimap)

	touch = TouchScript.new()
	touch.visible = false
	_full(touch)

	status = Label.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	status.offset_top = 20
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 28)
	add_child(status)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	menu = MainMenu.new()
	center.add_child(menu)
	menu.build_profile(self)

	results = Label.new()
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	results.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results.offset_bottom = -140
	results.add_theme_color_override("font_outline_color", Color.BLACK)
	results.add_theme_constant_override("outline_size", 14)
	results.visible = false
	add_child(results)

	exit_button = _corner_button(Texts.EXIT)
	exit_button.pressed.connect(func() -> void: exit_pressed.emit())

	rematch_button = Button.new()
	rematch_button.text = Texts.REMATCH
	rematch_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	rematch_button.offset_left = -280
	rematch_button.offset_right = 280
	rematch_button.offset_top = -130
	rematch_button.offset_bottom = -40
	rematch_button.add_theme_font_size_override("font_size", 34)
	rematch_button.visible = false
	rematch_button.pressed.connect(func() -> void: rematch_pressed.emit())
	add_child(rematch_button)

	start_button = _corner_button(Texts.START)
	start_button.pressed.connect(func() -> void: start_pressed.emit())


func new_round(can_exit: bool) -> void:
	peek.show_kind("")
	results.visible = false
	rematch_button.visible = false
	exit_button.visible = can_exit


# خط أصغر كلما طالت لوحة اللاعبين
func show_results(text: String, player_total: int) -> void:
	results.add_theme_font_size_override("font_size", 32 if player_total <= 4 else 25)
	results.text = text
	results.visible = true


func _full(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)


func _corner_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.position = Vector2(30, 90)
	button.custom_minimum_size = Vector2(260, 80)
	button.add_theme_font_size_override("font_size", 32)
	button.visible = false
	add_child(button)
	return button
