extends Node3D
# المشهد الرئيسي: الممر، القائمة، والاتصال المحلي

const PORT: int = 7777
const MAX_CLIENTS: int = 8
const PlayerScript = preload("res://player.gd")
const TouchScript = preload("res://touch.gd")
const WorldScript = preload("res://world.gd")
const SpotScript = preload("res://hiding_spot.gd")
const PeekScript = preload("res://peek.gd")
const Profile = preload("res://profile.gd")
const MapScript = preload("res://minimap.gd")
const Maps = preload("res://maps.gd")
const SensesScript = preload("res://senses.gd")
const SpectateScript = preload("res://spectate.gd")
const DiscoveryScript = preload("res://discovery.gd")
const HudScript = preload("res://hud.gd")
const RoundScript = preload("res://round.gd")
const FIRST_BOT_ID: int = 2
const ROUND_CHOICES: Array = [0, 1, 3, 5]   # 0: كل لاعب صياد مرة
const REACH: float = 1.3

var spots: Array = []
var victim_count: int = 4            # للتجربة الفردية
var round_choice: int = 0
var names: Dictionary = {}           # أسماء اللاعبين حسب رقمهم
var peek: Control
var world: Node3D
var game: Node
var senses: CanvasLayer
var spectator: Node3D
var discovery: Node
var hud: CanvasLayer
var profile_box: VBoxContainer
var profile_label: Label
var name_input: LineEdit
var results: Label
var blindfold: ColorRect
var exit_button: Button
var start_button: Button
var rematch_button: Button

var players: Node3D
var touch: Control
var menu: VBoxContainer
var status: Label
var ip_input: LineEdit
var host_button: Button
var join_button: Button


func _ready() -> void:
	_build_world()
	rebuild_world(0, 0, 1)
	players = Node3D.new()
	players.name = "Players"
	add_child(players)
	_build_ui()
	game = RoundScript.new()
	game.name = "Round"
	game.main = self
	add_child(game)
	senses = SensesScript.new()
	senses.main = self
	add_child(senses)
	spectator = SpectateScript.new()
	spectator.main = self
	add_child(spectator)
	discovery = DiscoveryScript.new()
	discovery.main = self
	add_child(discovery)
	var lobby := CanvasLayer.new()
	add_child(lobby)
	discovery.build(lobby)
	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	multiplayer.peer_connected.connect(_on_peer_joined)
	multiplayer.peer_disconnected.connect(_despawn)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_left)


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.45, 0.7)
	env.ambient_light_energy = 0.45
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	world = WorldScript.new()
	add_child(world)
	world.environment = env


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	peek = PeekScript.new()
	peek.set_anchors_preset(Control.PRESET_FULL_RECT)
	peek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(peek)

	blindfold = ColorRect.new()
	blindfold.color = Color.BLACK
	blindfold.set_anchors_preset(Control.PRESET_FULL_RECT)
	blindfold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blindfold.visible = false
	layer.add_child(blindfold)

	var minimap: Control = MapScript.new()
	minimap.main = self
	minimap.set_anchors_preset(Control.PRESET_FULL_RECT)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.visible = false
	layer.add_child(minimap)

	touch = TouchScript.new()
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch.visible = false
	layer.add_child(touch)
	touch.action_pressed.connect(_on_action)
	touch.crouch_pressed.connect(_on_crouch)

	status = Label.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	status.offset_top = 20
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 28)
	layer.add_child(status)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	menu = VBoxContainer.new()
	menu.custom_minimum_size = Vector2(520, 0)
	menu.add_theme_constant_override("separation", 14)
	center.add_child(menu)

	host_button = _button("إنشاء غرفة")
	host_button.pressed.connect(_host)

	ip_input = LineEdit.new()
	ip_input.placeholder_text = "عنوان المضيف مثل 192.168.43.1"
	ip_input.custom_minimum_size = Vector2(0, 80)
	ip_input.add_theme_font_size_override("font_size", 32)
	menu.add_child(ip_input)

	join_button = _button("انضمام")
	join_button.pressed.connect(_join)

	var options := HBoxContainer.new()
	menu.add_child(options)
	var victims_button := _option_button(options)
	victims_button.pressed.connect(func() -> void:
		victim_count = victim_count % 8 + 1
		victims_button.text = "ضحايا التجربة: " + str(victim_count))
	victims_button.text = "ضحايا التجربة: " + str(victim_count)
	var rounds_button := _option_button(options)
	rounds_button.pressed.connect(func() -> void:
		round_choice = (round_choice + 1) % ROUND_CHOICES.size()
		rounds_button.text = _rounds_text())
	rounds_button.text = _rounds_text()

	_button("تجربة: أنت الضحية").pressed.connect(_solo.bind(false))
	_button("تجربة: أنت الصياد").pressed.connect(_solo.bind(true))

	_build_profile(layer)

	results = Label.new()
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	results.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results.offset_bottom = -140
	results.add_theme_font_size_override("font_size", 32)
	results.add_theme_color_override("font_outline_color", Color.BLACK)
	results.add_theme_constant_override("outline_size", 14)
	results.visible = false
	layer.add_child(results)

	exit_button = _corner_button(layer, "خروج")
	exit_button.pressed.connect(_leave_game)
	rematch_button = Button.new()
	rematch_button.text = "جولة جديدة مع تبديل الأدوار"
	rematch_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	rematch_button.offset_left = -280
	rematch_button.offset_right = 280
	rematch_button.offset_top = -130
	rematch_button.offset_bottom = -40
	rematch_button.add_theme_font_size_override("font_size", 34)
	rematch_button.visible = false
	rematch_button.pressed.connect(_rematch)
	layer.add_child(rematch_button)

	start_button = _corner_button(layer, "ابدأ المطاردة")
	start_button.pressed.connect(_start_chase)


# الملف الشخصي في واجهة البداية
func _build_profile(layer: CanvasLayer) -> void:
	var data: Dictionary = Profile.load_data()
	profile_box = VBoxContainer.new()
	profile_box.position = Vector2(30, 96)
	profile_box.custom_minimum_size = Vector2(320, 0)
	layer.add_child(profile_box)

	name_input = LineEdit.new()
	name_input.text = data["name"]
	name_input.max_length = 16
	name_input.custom_minimum_size = Vector2(0, 70)
	name_input.add_theme_font_size_override("font_size", 32)
	name_input.text_changed.connect(_save_name)
	profile_box.add_child(name_input)

	profile_label = Label.new()
	profile_label.add_theme_font_size_override("font_size", 28)
	profile_label.text = "النقاط: %d\nالعملات: %d\nالجولات: %d\nمرات النجاة: %d\nمرات القبض: %d\nالقطط الذهبية: %d" % [data["points"], data["coins"], data["rounds"], data["escapes"], data["catches"], data["golden"]]
	profile_box.add_child(profile_label)


func _save_name(text: String) -> void:
	var data: Dictionary = Profile.load_data()
	data["name"] = text
	Profile.save_data(data)


func _option_button(row: HBoxContainer) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 80)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 28)
	row.add_child(button)
	return button


func _rounds_text() -> String:
	var rounds: int = ROUND_CHOICES[round_choice]
	return "الجولات: " + ("الكل" if rounds == 0 else str(rounds))


func show_results(text: String, player_total: int) -> void:
	results.add_theme_font_size_override("font_size", 32 if player_total <= 4 else 25)
	results.text = text
	results.visible = true


func _corner_button(layer: CanvasLayer, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.position = Vector2(30, 90)
	button.custom_minimum_size = Vector2(260, 80)
	button.add_theme_font_size_override("font_size", 32)
	button.visible = false
	layer.add_child(button)
	return button


func _solo(as_hunter: bool) -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_start_game()
	# أنت ضمن الضحايا، أو أنت الصياد وكلهم آليون
	for i in victim_count:
		_spawn(FIRST_BOT_ID + i, true)
		game.bots[FIRST_BOT_ID + i] = true
	exit_button.visible = true
	var first: int = 1 if as_hunter else FIRST_BOT_ID
	game.start_round.rpc(first, 10.0, {}, [first], randi() % Maps.ALL.size(), randi(), victim_count, ROUND_CHOICES[round_choice])


# في اللعب الجماعي: المضيف هو الصياد
func _start_chase() -> void:
	if players.get_child_count() < 2:
		status.text = "انتظر انضمام لاعب آخر"
		return
	start_button.visible = false
	multiplayer.multiplayer_peer.refuse_new_connections = true
	for i in spots.size():
		if spots[i].occupant != 0:
			_set_occupant.rpc(i, 0)
	game.start_round.rpc(1, 20.0, {}, [1], randi() % Maps.ALL.size(), randi(), players.get_child_count() - 1, ROUND_CHOICES[round_choice])


# المضيف يبدأ جولة جديدة، وينتقل دور الصياد للاعب التالي
func _rematch() -> void:
	if not multiplayer.is_server() or not game.over:
		return
	var ids: Array = []
	for player in players.get_children():
		ids.append(int(str(player.name)))
	if ids.size() < 2:
		status.text = "انتظر لاعباً آخر"
		return
	ids.sort()
	var next_hunter: int = ids[(ids.find(game.hunter_id) + 1) % ids.size()]
	var match_totals: Dictionary = {}
	var match_hunted: Array = []
	# الخريطة ثابتة طوال المباراة، وتتغير عشوائياً مع المباراة الجديدة
	var map_index: int = randi() % Maps.ALL.size() if game.match_over else game.map_index
	if not game.match_over:
		match_totals = game.totals
		match_hunted = game.hunted.duplicate()
		# أول من لم يأخذ دور الصياد بعد، بالترتيب
		var start: int = ids.find(game.hunter_id) + 1
		for i in ids.size():
			var candidate: int = ids[(start + i) % ids.size()]
			if not match_hunted.has(candidate):
				next_hunter = candidate
				break
	match_hunted.append(next_hunter)
	var solo: bool = not game.bots.is_empty()
	if not solo:
		multiplayer.multiplayer_peer.refuse_new_connections = true
	game.start_round.rpc(next_hunter, 10.0 if solo else 20.0, match_totals, match_hunted, map_index, randi(), ids.size() - 1, game.round_limit)


func _leave_game() -> void:
	# من قُبض عليه وخرج مبكراً يأخذ نقاطه
	if game.active and game.is_done(multiplayer.get_unique_id()):
		game.award()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene()


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 90)
	button.add_theme_font_size_override("font_size", 36)
	menu.add_child(button)
	return button


func _host() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_CLIENTS) != OK:
		status.text = "تعذر إنشاء الغرفة"
		return
	multiplayer.multiplayer_peer = peer
	var addresses: Array[String] = []
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			addresses.append(address)
	status.text = "عنوانك: " + ("  |  ".join(addresses) if addresses.size() > 0 else "غير معروف")
	_start_game()
	start_button.visible = true


func _join() -> void:
	var address: String = ip_input.text.strip_edges()
	if not address.is_valid_ip_address():
		status.text = "اكتب عنواناً صحيحاً"
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status.text = "تعذر الاتصال"
		return
	multiplayer.multiplayer_peer = peer
	status.text = "جاري الاتصال..."
	host_button.disabled = true
	join_button.disabled = true


func _on_connected() -> void:
	status.text = "متصل"
	_start_game()


func _on_failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status.text = "فشل الاتصال، تأكد من العنوان والشبكة"
	host_button.disabled = false
	join_button.disabled = false


func _on_server_left() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene()


func _start_game() -> void:
	menu.visible = false
	profile_box.visible = false
	touch.visible = true
	_spawn(multiplayer.get_unique_id())
	_set_name.rpc(Profile.load_data()["name"])


func _spawn(id: int, is_bot: bool = false) -> void:
	if players.has_node(str(id)):
		return
	var player: CharacterBody3D = PlayerScript.new()
	player.name = str(id)
	player.touch = touch
	player.position = world.data["start"] + Vector3((id % 3 - 1) * 0.9, 0.1, 0)
	player.is_bot = is_bot
	player.set_multiplayer_authority(1 if is_bot else id)
	players.add_child(player)
	# إن كان اللاعب مختبئاً قبل ظهوره عندنا
	for spot in spots:
		if spot.occupant == id:
			player.enter_spot(spot)


func _despawn(id: int) -> void:
	if multiplayer.is_server():
		var index: int = _spot_of(id)
		if index != -1:
			_set_occupant.rpc(index, 0)
	if players.has_node(str(id)):
		players.get_node(str(id)).queue_free()


# ---------- المخابئ: المضيف هو من يقرر ----------

# بناء الخريطة ومخابئها من جديد
func rebuild_world(map_index: int, variation: int, victims: int) -> void:
	for spot in spots:
		remove_child(spot)
		spot.queue_free()
	spots.clear()
	world.build(map_index, variation, victims)
	for spot in world.spot_list:
		_add_spot(spot[0], spot[1], spot[2])


func _add_spot(kind: String, pos: Vector3, turn: float) -> void:
	var spot: Node3D = SpotScript.new()
	spot.kind = kind
	spot.position = pos
	spot.turn = turn
	add_child(spot)
	world.block(pos, Vector3(1.2, 1, 2.2) if kind == "bed" else Vector3(0.8, 1, 1.4))
	spots.append(spot)


@rpc("any_peer", "call_local", "reliable")
func _set_name(player_name: String) -> void:
	names[multiplayer.get_remote_sender_id()] = player_name.left(16)


func name_of(id: int) -> String:
	if game.bots.has(id):
		return "روبوت " + str(id - FIRST_BOT_ID + 1)
	return names.get(id, "لاعب")


func _on_peer_joined(id: int) -> void:
	_spawn(id)
	if touch.visible:
		_set_name.rpc_id(id, Profile.load_data()["name"])
	if multiplayer.is_server():
		for i in spots.size():
			if spots[i].occupant != 0:
				_set_occupant.rpc_id(id, i, spots[i].occupant)


func _spot_of(id: int) -> int:
	for i in spots.size():
		if spots[i].occupant == id:
			return i
	return -1


func _nearby_spot(pos: Vector3) -> int:
	for i in spots.size():
		if spots[i].occupant == 0 and pos.distance_to(spots[i].entry_point) <= REACH:
			return i
	return -1


func _local_player() -> Node3D:
	if not touch.visible:
		return null
	return players.get_node_or_null(str(multiplayer.get_unique_id()))


func _process(_delta: float) -> void:
	var player: Node3D = _local_player()
	if player == null:
		return
	var id: int = multiplayer.get_unique_id()
	if player.is_hunter:
		touch.set_crouch(game.listen_text() if game.active and not game.over and game.wait_left <= 0.0 else "")
	elif game.active and not game.over and game.is_done(id):
		touch.set_crouch("التالي")
	elif player.hidden_in != null or game.over:
		touch.set_crouch("")
	else:
		touch.set_crouch("قف" if player.is_crouching else "انحنِ")
	if game.active:
		touch.set_action(game.action_text(player))
	elif _spot_of(multiplayer.get_unique_id()) != -1:
		touch.set_action("اخرج")
	elif _nearby_spot(player.position) != -1:
		touch.set_action("اختبئ")
	else:
		touch.set_action("")


func _on_crouch() -> void:
	var player: Node3D = _local_player()
	if player == null:
		return
	if game.active and not game.over and game.is_done(multiplayer.get_unique_id()):
		spectator.next()
		return
	if player.is_hunter:
		game.listen()
	else:
		player.is_crouching = not player.is_crouching


func _on_action() -> void:
	var player: Node3D = _local_player()
	if player == null:
		return
	if game.active and game.press(player):
		return
	if _spot_of(multiplayer.get_unique_id()) != -1:
		_request_leave.rpc_id(1)
	else:
		var index: int = _nearby_spot(player.position)
		if index != -1:
			_request_hide.rpc_id(1, index)


@rpc("any_peer", "call_local", "reliable")
func _request_hide(index: int) -> void:
	if not multiplayer.is_server() or index < 0 or index >= spots.size():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if game.active and (game.over or id == game.hunter_id or game.is_done(id)):
		return
	var player: Node3D = players.get_node_or_null(str(id))
	if player == null or spots[index].occupant != 0 or _spot_of(id) != -1:
		return
	# هامش إضافي لتأخر الشبكة
	if player.position.distance_to(spots[index].entry_point) > REACH + 0.7:
		return
	_set_occupant.rpc(index, id)


@rpc("any_peer", "call_local", "reliable")
func _request_leave() -> void:
	if not multiplayer.is_server():
		return
	var index: int = _spot_of(multiplayer.get_remote_sender_id())
	if index != -1:
		_set_occupant.rpc(index, 0)


@rpc("authority", "call_local", "reliable")
func _set_occupant(index: int, id: int) -> void:
	var spot: Node3D = spots[index]
	var previous: int = spot.occupant
	spot.occupant = id
	var player: Node3D = players.get_node_or_null(str(id if id != 0 else previous))
	if player == null:
		return
	if id != 0:
		player.enter_spot(spot)
	else:
		player.leave_spot(spot)
	if player.is_local():
		peek.show_kind(spot.kind if id != 0 else "")
