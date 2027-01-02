extends CanvasLayer
# غرفة الانتظار، وشرح الدور في أول الجولة، وقائمة اللعب والإعدادات

const Settings = preload("res://data/settings.gd")
const Texts = preload("res://config/texts.gd")
const Balance = preload("res://config/balance.gd")
const Style = preload("res://ui/style.gd")
const Banner = preload("res://ui/banner.gd")

var main
var lobby: Banner
var help: Banner
var menu_button: Button
var overlay: ColorRect
var exit_item: Button
var _sensitivity: Button
var _sound: Button
var _vibration: Button
var _music: Button


func _ready() -> void:
	layer = 4
	Settings.load_data()
	get_tree().set_quit_on_go_back(false)   # زر الرجوع يفتح القائمة أثناء اللعب

	lobby = Banner.new()
	add_child(lobby)
	help = Banner.new()
	add_child(help)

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
	box.add_theme_constant_override("separation", 12)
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
	_music = _item(box, "")
	_music.pressed.connect(func() -> void:
		Settings.music = not Settings.music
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


func _item(box: VBoxContainer, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 82)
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
	_music.text = Texts.MUSIC % (Texts.ON if Settings.music else Texts.OFF)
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
		if total < 2:
			lines.append(Texts.LOBBY_NEED_PLAYER)
		elif not multiplayer.is_server():
			lines.append(Texts.LOBBY_WAIT_HOST)
		lobby.set_text(Texts.LOBBY_TITLE % [total, Balance.MAX_VICTIMS + 1], "\n".join(lines))
		lobby.offset_top = 80

	help.visible = playing and game.active and not game.over and game.wait_left > 0.0
	if help.visible:
		var hunting: bool = multiplayer.get_unique_id() == game.hunter_id
		var body: String = Texts.HUNTER_HELP if hunting else Texts.VICTIM_HELP
		if game.devices.used():
			body = Texts.HUNTER_HELP_GEN if hunting else Texts.VICTIM_HELP_GEN
		if not game.mission.is_empty():
			body = "\n".join(game.mission["goals"].map(func(entry): return "•  " + Texts.goal(entry)))
		help.set_text(Texts.YOU_HUNTER if hunting else Texts.YOU_VICTIM, body)
		help.offset_top = 230 if hunting else 84
