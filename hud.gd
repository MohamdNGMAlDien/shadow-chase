extends CanvasLayer
# غرفة الانتظار، وشرح الدور في أول الجولة، وقائمة اللعب والإعدادات

const Settings = preload("res://settings.gd")
const HUNTER_HELP: String = "أنت الصياد\nاقبض على الضحايا قبل وصولهم إلى مناطقهم الآمنة\nاقترب ثم «أمسكه»، و«فحص» للمخابئ\n«أنصت» يكشف على الخريطة من ليس في مخبأ"
const VICTIM_HELP: String = "أنت الضحية\nاختبئ الآن، وحين تظهر المفاتيح التقط واحداً\nثم اذهب إلى الضوء الأخضر لتنجو\nانحنِ لتمشي بصمت، واضغط «تم كشفك!» فور ظهوره"

var main
var lobby: Label
var help: Label
var menu_button: Button
var overlay: ColorRect
var exit_item: Button
var _sensitivity: Button
var _sound: Button
var _vibration: Button


func _ready() -> void:
	layer = 4
	Settings.load_data()
	get_tree().set_quit_on_go_back(false)   # زر الرجوع يفتح القائمة أثناء اللعب

	lobby = _label(30)
	help = _label(30)

	menu_button = Button.new()
	menu_button.text = "القائمة"
	menu_button.position = Vector2(30, 8)
	menu_button.custom_minimum_size = Vector2(180, 70)
	menu_button.add_theme_font_size_override("font_size", 28)
	menu_button.pressed.connect(open.bind(true))
	add_child(menu_button)

	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.85)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	_item(box, "متابعة").pressed.connect(open.bind(false))
	_sensitivity = _item(box, "")
	_sensitivity.pressed.connect(func() -> void:
		Settings.sensitivity = (Settings.sensitivity + 1) % Settings.SENSITIVITY.size()
		_changed())
	_sound = _item(box, "")
	_sound.pressed.connect(func() -> void:
		Settings.sound = (Settings.sound + 1) % Settings.SOUND.size()
		_changed())
	_vibration = _item(box, "")
	_vibration.pressed.connect(func() -> void:
		Settings.vibration = not Settings.vibration
		Settings.vibrate(60)
		_changed())
	exit_item = _item(box, "خروج من اللعبة")
	exit_item.pressed.connect(func() -> void: main._leave_game())
	_refresh()


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 12)
	label.visible = false
	add_child(label)
	return label


func _item(box: VBoxContainer, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 90)
	button.add_theme_font_size_override("font_size", 34)
	box.add_child(button)
	return button


func _changed() -> void:
	Settings.apply()
	Settings.save_data()
	_refresh()


func _refresh() -> void:
	_sensitivity.text = "حساسية الكاميرا: " + Settings.SENSITIVITY[Settings.sensitivity][0]
	_sound.text = "الصوت: " + Settings.SOUND[Settings.sound][0]
	_vibration.text = "الاهتزاز: " + ("يعمل" if Settings.vibration else "مغلق")


# اللعبة الجماعية لا تتوقف، وإنما تُحجب عصا التحكم
func open(value: bool) -> void:
	overlay.visible = value
	exit_item.visible = main.touch.visible
	main.touch.set_blocked(value)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if overlay.visible:
			open(false)
		elif main.touch.visible:
			open(true)
		else:
			get_tree().quit()


func _process(_delta: float) -> void:
	var game = main.game
	var playing: bool = main.touch.visible

	# غرفة الانتظار: من انضم قبل بدء المطاردة
	lobby.visible = playing and not game.active
	if lobby.visible:
		var lines: Array = []
		for player in main.players.get_children():
			var id: int = int(str(player.name))
			var line: String = main.name_of(id)
			if id == 1:
				line += " (المضيف)"
			if id == multiplayer.get_unique_id():
				line += " — أنت"
			lines.append(line)
		var total: int = lines.size()
		lines.push_front("غرفة الانتظار: " + str(total) + " من " + str(main.MAX_CLIENTS + 1))
		if total < 2:
			lines.append("بانتظار انضمام لاعب آخر...")
		elif not multiplayer.is_server():
			lines.append("بانتظار المضيف ليبدأ المطاردة")
		lobby.text = "\n".join(lines)
		lobby.offset_top = 80

	help.visible = playing and game.active and not game.over and game.wait_left > 0.0
	if help.visible:
		var hunting: bool = multiplayer.get_unique_id() == game.hunter_id
		help.text = HUNTER_HELP if hunting else VICTIM_HELP
		help.offset_top = 230 if hunting else 70
