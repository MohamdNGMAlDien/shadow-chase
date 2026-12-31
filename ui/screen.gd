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
const StatusPill = preload("res://ui/status_pill.gd")
const ResultsPanel = preload("res://ui/results_panel.gd")
const Style = preload("res://ui/style.gd")

var main
var peek: Control
var blindfold: ColorRect
var touch: Control
var status: PanelContainer
var menu: Control
var results: ColorRect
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

	menu = MainMenu.new()
	add_child(menu)

	status = StatusPill.new()
	add_child(status)

	results = ResultsPanel.new()
	_full(results)
	results.mouse_filter = Control.MOUSE_FILTER_IGNORE

	exit_button = _corner_button(Texts.EXIT)
	exit_button.pressed.connect(func() -> void: exit_pressed.emit())

	rematch_button = Button.new()
	rematch_button.text = Texts.REMATCH
	rematch_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	rematch_button.offset_left = -280
	rematch_button.offset_right = 280
	rematch_button.offset_top = -116
	rematch_button.offset_bottom = -30
	Style.button(rematch_button, "primary", 32)
	rematch_button.visible = false
	rematch_button.pressed.connect(func() -> void: rematch_pressed.emit())
	add_child(rematch_button)

	start_button = _corner_button(Texts.START)
	Style.button(start_button, "primary", 28)
	start_button.pressed.connect(func() -> void: start_pressed.emit())


func new_round(can_exit: bool) -> void:
	peek.show_kind("")
	results.visible = false
	rematch_button.visible = false
	exit_button.visible = can_exit


# الشريط في الأعلى أثناء اللعب، وفي الأسفل على القائمة
func _process(_delta: float) -> void:
	status.size = status.get_combined_minimum_size()
	var y: float = 16.0
	if menu.visible:
		y = main.get_viewport().get_visible_rect().size.y - status.size.y - 12.0
	status.position = Vector2((main.get_viewport().get_visible_rect().size.x - status.size.x) / 2.0, y)
	# أثناء اللعب يكون الخروج من القائمة، ومع النتائج يظهر زره في الأسفل
	exit_button.visible = results.visible
	var view: Vector2 = main.get_viewport().get_visible_rect().size
	if results.visible:
		var beside: float = 540.0 if rematch_button.visible else 140.0
		exit_button.position = Vector2(view.x / 2.0 - beside, view.y - 116.0)
		exit_button.size = Vector2(240, 86)


func show_results(data: Dictionary) -> void:
	results.present(data)


func _full(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)


func _corner_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.offset_left = 24
	button.offset_top = 100
	button.custom_minimum_size = Vector2(200, 72)
	Style.button(button, "card", 28)
	button.visible = false
	add_child(button)
	return button
