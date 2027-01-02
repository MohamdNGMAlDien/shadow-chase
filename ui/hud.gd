extends CanvasLayer
# غرفة الانتظار، وشرح الدور في أول الجولة، وقائمة اللعب والإعدادات

const Settings = preload("res://data/settings.gd")
const Texts = preload("res://config/texts.gd")
const Balance = preload("res://config/balance.gd")
const Style = preload("res://ui/style.gd")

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
	Style.button(menu_button, "card", 24)
	menu_button.pressed.connect(open.bind(true))
	menu_button.draw.connect(_draw_menu_icon)
	add_child(menu_button)

	overlay = ColorRect.new()
	overlay.color = Color(Style.NIGHT, 0.95)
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

	_item(box, Texts.RESUME).pressed.connect(open.bind(false))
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
	exit_item = _item(box, Texts.LEAVE_GAME)
	exit_item.pressed.connect(func() -> void: main._leave_game())
	_refresh()


# على القائمة الرئيسية زر «الإعدادات» أسفل اليسار، وفي اللعب أيقونة أعلى اليسار
func _place_menu_button() -> void:
	var playing: bool = main.touch.visible
	menu_button.text = "" if playing else Texts.SETTINGS
	var wanted := Vector2(68, 68) if playing else Vector2(180, 60)
	menu_button.size = wanted
	menu_button.position = Vector2(24, 16) if playing else Vector2(30, main.get_viewport().get_visible_rect().size.y - 70.0)
	menu_button.queue_redraw()


func _draw_menu_icon() -> void:
	if not main.touch.visible:
		return
	for y in [23.0, 34.0, 45.0]:
		menu_button.draw_rect(Rect2(19, y - 2, 30, 4), Style.TEXT)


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
	Style.button(button, "card", 32)
	box.add_child(button)
	return button


func _changed() -> void:
	Settings.apply()
	Settings.save_data()
	_refresh()


func _refresh() -> void:
	_sensitivity.text = Texts.SENSITIVITY % Texts.SENSITIVITY_LEVELS[Settings.sensitivity]
	_sound.text = Texts.SOUND % Texts.SOUND_LEVELS[Settings.sound]
	_vibration.text = Texts.VIBRATION % (Texts.ON if Settings.vibration else Texts.OFF)


# اللعبة الجماعية لا تتوقف، وإنما تُحجب عصا التحكم
func open(value: bool) -> void:
	overlay.visible = value
	exit_item.visible = main.touch.visible
	# ينبّه قبل الضغط أن الخروج وسط الجولة له ثمن
	exit_item.text = Texts.LEAVE_PENALTY % Balance.QUIT_PENALTY if main.presence.quit_costs() else Texts.LEAVE_GAME
	menu_button.visible = not value
	main.touch.set_blocked(value)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if main.menu.close_page() or main.tutorial.close() or main.menu.back():
			return
		if overlay.visible:
			open(false)
		elif main.touch.visible:
			open(true)
		else:
			get_tree().quit()


func _process(_delta: float) -> void:
	var game = main.game
	var playing: bool = main.touch.visible
	_place_menu_button()

	# غرفة الانتظار: من انضم قبل بدء المطاردة
	lobby.visible = playing and not game.active
	if lobby.visible:
		var lines: Array = []
		for player in main.players.get_children():
			var id: int = int(str(player.name))
			var line: String = main.name_of(id)
			if id == 1:
				line += Texts.LOBBY_HOST
			if id == multiplayer.get_unique_id():
				line += Texts.LOBBY_YOU
			lines.append(line)
		var total: int = lines.size()
		lines.push_front(Texts.LOBBY_TITLE % [total, Balance.MAX_VICTIMS + 1])
		if total < 2:
			lines.append(Texts.LOBBY_NEED_PLAYER)
		elif not multiplayer.is_server():
			lines.append(Texts.LOBBY_WAIT_HOST)
		lobby.text = "\n".join(lines)
		lobby.offset_top = 80

	help.visible = playing and game.active and not game.over and game.wait_left > 0.0
	if help.visible:
		var hunting: bool = multiplayer.get_unique_id() == game.hunter_id
		help.text = Texts.HUNTER_HELP if hunting else Texts.VICTIM_HELP
		if not game.mission.is_empty():
			help.text = "\n".join(game.mission["goals"].map(func(entry): return Texts.goal(entry, false)))
		help.offset_top = 230 if hunting else 70
