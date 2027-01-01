extends CanvasLayer
# تعلّم اللعب: جولة خاصة ضد روبوت ساكن، خطوة واحدة في كل مرة
# لا تنتقل الخطوة إلا بعد تنفيذها، ولا تُحسب في الإحصاءات

const Texts = preload("res://config/texts.gd")
const Balance = preload("res://config/balance.gd")
const Style = preload("res://ui/style.gd")
const Profile = preload("res://data/profile.gd")

const BOT: int = 2
const OTHER_BOT: int = 3

static var queued: String = ""      # تدريب يبدأ بعد إعادة تحميل اللعبة

var main
var role: String = ""               # "victim" أو "hunter"
var step: int = -1
var target = null                   # المكان المطلوب: يظهر بسهم وعلى الخريطة المصغرة
var _time: float = 0.0              # الزمن منذ بداية الخطوة
var _walked: float = 0.0
var _last := Vector3.ZERO
var _spot: int = -1
var _missed: bool = false
var _revealed: bool = false
var _box: PanelContainer
var _text: Label
var _skip: Button
var _overlay: ColorRect
var _choices: VBoxContainer
var _arrow: MeshInstance3D


func _ready() -> void:
	layer = 5
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", Style.box(Style.PANEL, 22, Style.LAMP, 2, 14))
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_box.offset_left = -380
	_box.offset_right = 380
	_box.offset_top = 16
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_text = Style.label("", 28, Style.TEXT, true)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 720
	_box.add_child(_text)
	_skip = _button(Texts.SKIP_TRAINING, "card")
	_skip.offset_left = 24
	_skip.offset_top = 110
	_skip.pressed.connect(func() -> void: main._leave_game())
	add_child(_skip)

	_overlay = ColorRect.new()
	_overlay.color = Color(Style.NIGHT, 0.88)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 20)
	center.add_child(_choices)

	_box.visible = false
	_skip.visible = false
	_overlay.visible = false
	if queued != "":
		var next: String = queued
		queued = ""
		start.call_deferred(next)


func _button(text: String, kind: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(440, 82) if kind != "card" else Vector2(220, 66)
	Style.button(button, kind, 30 if kind != "card" else 24)
	return button


# قائمة اختيار: العنوان ثم الأزرار [النص، النوع، الدالة]
func _ask(title: String, entries: Array) -> void:
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_choices.add_child(Style.label(title, 44, Style.LAMP, true))
	for entry in entries:
		var button := _button(entry[0], entry[1])
		button.pressed.connect(entry[2])
		_choices.add_child(button)
	_overlay.visible = true


func open() -> void:
	_ask(Texts.LEARN, [[Texts.LEARN_VICTIM, "primary", start.bind("victim")],
		[Texts.LEARN_HUNTER, "primary", start.bind("hunter")],
		[Texts.BACK, "outline", close]])


func close() -> bool:
	if not _overlay.visible or step >= 0:
		return false
	_overlay.visible = false
	return true


func start(chosen: String) -> void:
	role = chosen
	_overlay.visible = false
	_skip.visible = true
	_box.visible = true
	var hunting: bool = role == "hunter"
	main.begin_training([BOT, OTHER_BOT] if hunting else [BOT], 1 if hunting else BOT)
	_arrow = _make_arrow()
	main.add_child(_arrow)
	if hunting:
		_place(BOT, Vector3(14.5, 0, 12))
		_place(OTHER_BOT, Vector3(8, 0, 11))
	else:
		_place(BOT, Vector3(21, 0, 21))
	_go(0)


func _player(id: int):
	return main.players.get_node_or_null(str(id))


func _place(id: int, pos: Vector3) -> void:
	var player = _player(id)
	player.position = pos + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO


func _go(next: int) -> void:
	step = next
	_time = 0.0
	_walked = 0.0
	target = null
	_missed = false
	_revealed = false
	_last = _player(1).position
	var game = main.game
	var lines: Array = Texts.HUNTER_STEPS if role == "hunter" else Texts.VICTIM_STEPS
	if step >= lines.size():
		_complete()
		return
	_text.text = "%d/%d  %s" % [step + 1, lines.size(), lines[step]]
	if role == "hunter":
		match step:
			1:
				game.listen_cooldown = 0.0
			3:
				_spot = _nearest_spot()
				main.hideouts.set_occupant.rpc(_spot, OTHER_BOT)
	elif step == 5:
		game.keys_spawned = true
		game.items_spawned = true
		game._spawn_keys.rpc([_near_point(main.world.data["key_points"], 3.0)])


func _nearest_spot() -> int:
	var me = _player(1)
	var best: int = 0
	for i in main.hideouts.spots.size():
		var spot = main.hideouts.spots[i]
		if me.position.distance_to(spot.entry_point) < me.position.distance_to(main.hideouts.spots[best].entry_point):
			best = i
	return best


# أقرب نقطة تبعد عن اللاعب مسافة كافية
func _near_point(points: Array, minimum: float) -> Vector3:
	var me = _player(1)
	var best: Vector3 = points[0]
	var distance: float = 1000.0
	for point in points:
		var d: float = me.position.distance_to(point)
		if d >= minimum and d < distance:
			distance = d
			best = point
	return best


func _process(delta: float) -> void:
	if step < 0 or _player(1) == null:
		return
	var game = main.game
	var me = _player(1)
	_time += delta
	var moved: float = Vector2(me.position.x - _last.x, me.position.z - _last.z).length()
	_last = me.position
	var done: bool = false
	if role == "hunter":
		var bot = _player(BOT)
		match step:
			0:
				target = bot.position
				done = me.position.distance_to(bot.position) < 6.0 and game.sees(me, bot)
			1:
				_revealed = _revealed or game.reveal_left > 0.0
				done = _revealed and game.reveal_left <= 0.0
			2:
				target = bot.position
				done = game.caught.has(BOT)
			3:
				target = main.hideouts.spots[_spot].entry_point
				done = game.caught.has(OTHER_BOT)
	else:
		game.bot_ai.dodge_in = -1.0
		match step:
			0:
				_walked += moved
				done = _walked > 4.0
			1:
				if me.is_crouching:
					_walked += moved
				done = _walked > 1.5
			2:
				target = main.hideouts.spots[_nearest_spot()].entry_point
				done = main.hideouts.spot_of(1) != -1
				if done:
					target = null
			3:
				done = main.hideouts.spot_of(1) == -1 and _time > 0.5
			4:
				done = game.escaped.has(1)
				if done:
					_place(BOT, Vector3(21, 0, 21))
				elif _time > (2.5 if not _missed else 1.5) and game.pending_victim == 0 and me.hidden_in == null and not me.is_frozen():
					_lunge(me)
			5:
				target = game.keys[0].position if game.keys.size() > 0 and game.keys[0] != null else null
				done = game.key_holders.has(1)
			6:
				target = game.my_zone.position if game.my_zone != null else null
				done = game.safe.has(1)
	_arrow.visible = target != null
	if target != null:
		_arrow.position = target + Vector3(0, 1.9 + sin(_time * 5.0) * 0.15, 0)
	if done:
		_go(step + 1)


# الصياد الروبوت يظهر بجانب اللاعب وينقضّ
func _lunge(me) -> void:
	var pos: Vector3 = me.position + Vector3(0, 0, 1.2)
	for offset in [Vector3(0, 0, -1.2), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2)]:
		var there: Vector3 = me.position + offset
		if main.world._is_floor(int(floor(there.x)), int(floor(there.z))):
			pos = there
			break
	_place(BOT, pos)
	var facing: Vector3 = me.position - pos
	_player(BOT).model.rotation.y = atan2(-facing.x, -facing.z)
	_time = 0.0
	main.game._begin_catch(1)


# فاتت مهلة الإفلات: لا خسارة في التدريب، بل محاولة جديدة
func missed() -> void:
	_missed = true
	_time = 0.0
	_text.text = Texts.TRY_AGAIN
	_place(BOT, Vector3(21, 0, 21))


func _complete() -> void:
	step = -1
	target = null
	_arrow.visible = false
	var data: Dictionary = Profile.load_data()
	var reward: bool = not data["training_done"].has(role)
	if reward:
		data["training_done"].append(role)
		data["coins"] += Balance.TRAINING_REWARD
		Profile.save_data(data)
	# نمهل اللاعب ليرى حركة النصر
	_text.text = Texts.WELL_DONE
	await get_tree().create_timer(2.8).timeout
	_box.visible = false
	_skip.visible = false
	var other: String = "victim" if role == "hunter" else "hunter"
	var title: String = Texts.TRAINING_REWARD % Balance.TRAINING_REWARD if reward else Texts.WELL_DONE
	_ask(title, [[Texts.LEARN_HUNTER if other == "hunter" else Texts.LEARN_VICTIM, "primary", func() -> void:
			queued = other
			main._leave_game()],
		[Texts.TO_MENU, "outline", func() -> void: main._leave_game()]])


func _make_arrow() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.28
	cone.bottom_radius = 0.0
	cone.height = 0.5
	cone.radial_segments = 10
	var material := StandardMaterial3D.new()
	material.albedo_color = Style.LAMP
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true        # يُرى من خلف الجدران
	cone.material = material
	node.mesh = cone
	node.visible = false
	return node
