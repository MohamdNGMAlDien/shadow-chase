extends Node3D
# نقطة البداية: تبني الأجزاء، وتدير الاتصال واللاعبين وبدء الجولات
# خريطة الملفات في docs/ARCHITECTURE.md

const Balance = preload("res://config/balance.gd")
const Catalog = preload("res://config/catalog.gd")
const Texts = preload("res://config/texts.gd")
const Actions = preload("res://game/actions.gd")
const RoundScript = preload("res://game/round.gd")
const HideoutsScript = preload("res://game/hideouts.gd")
const Maps = preload("res://world/maps.gd")
const WorldScript = preload("res://world/world.gd")
const PlayerScript = preload("res://player/player.gd")
const SpectateScript = preload("res://player/spectate.gd")
const Transport = preload("res://net/transport.gd")
const Style = preload("res://ui/style.gd")
const MusicScript = preload("res://ui/music.gd")
const Missions = preload("res://config/missions.gd")
const MainMenu = preload("res://ui/main_menu.gd")
const DiscoveryScript = preload("res://net/discovery.gd")
const ScreenScript = preload("res://ui/screen.gd")
const SensesScript = preload("res://ui/senses.gd")
const HudScript = preload("res://ui/hud.gd")
const Profile = preload("res://data/profile.gd")
const FIRST_BOT_ID: int = 2
const PresenceScript = preload("res://net/presence.gd")
const TutorialScript = preload("res://game/tutorial.gd")
const FriendsScript = preload("res://net/friends.gd")

static var notice: String = ""       # رسالة تبقى بعد العودة للقائمة
static var queued_mission: String = ""   # مرحلة تبدأ بعد إعادة بناء المشهد

var names: Dictionary = {}           # أسماء اللاعبين حسب رقمهم
var looks: Dictionary = {}           # أشكالهم المختارة حسب رقمهم
var uids: Dictionary = {}            # معرّفاتهم الثابتة حسب رقمهم
var world: Node3D
var players: Node3D
var hideouts: Node
var game: Node
var screen: CanvasLayer
var senses: CanvasLayer
var spectator: Node3D
var discovery: Node
var hud: CanvasLayer
var presence: CanvasLayer
var tutorial: CanvasLayer
var friends: CanvasLayer
var music: AudioStreamPlayer
# اختصارات لأجزاء الشاشة
var touch: Control
var peek: Control
var menu: Control


func _ready() -> void:
	# الخط نفسه لكل نص لا يحدد خطه
	ThemeDB.get_default_theme().default_font = Style.font()
	# التصميم ثابت المواضع: لا ينقلب على الهواتف التي لغتها عربية
	get_tree().root.set_layout_direction(Window.LAYOUT_DIRECTION_LTR)
	_build_world()
	hideouts = HideoutsScript.new()
	hideouts.name = "Hideouts"
	hideouts.main = self
	add_child(hideouts)
	rebuild_world(0, 0, 1)
	players = Node3D.new()
	players.name = "Players"
	add_child(players)
	_build_screen()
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
	presence = PresenceScript.new()
	presence.name = "Presence"
	presence.main = self
	add_child(presence)
	tutorial = TutorialScript.new()
	tutorial.name = "Tutorial"
	tutorial.main = self
	add_child(tutorial)
	friends = FriendsScript.new()
	friends.name = "Friends"
	friends.main = self
	add_child(friends)
	music = MusicScript.new()
	add_child(music)
	if notice != "":
		screen.status.show_message(notice)
		notice = ""
	if queued_mission != "":
		start_mission.call_deferred(queued_mission)
		queued_mission = ""
	multiplayer.peer_connected.connect(_on_peer_joined)
	multiplayer.peer_disconnected.connect(_on_peer_left)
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


# بناء الخريطة ومخابئها من جديد
func rebuild_world(map_index: int, variation: int, victims: int) -> void:
	world.build(map_index, variation, victims)
	hideouts.build(world.spot_list)


func _build_screen() -> void:
	screen = ScreenScript.new()
	screen.main = self
	add_child(screen)
	touch = screen.touch
	peek = screen.peek
	menu = screen.menu
	touch.action_pressed.connect(_on_action)
	touch.crouch_pressed.connect(_on_crouch)
	menu.host_requested.connect(_host)
	menu.join_requested.connect(_join)
	menu.solo_requested.connect(_solo)
	menu.mission_requested.connect(start_mission)
	menu.learn_requested.connect(func() -> void: tutorial.open())
	screen.exit_pressed.connect(_leave_game)
	screen.rematch_pressed.connect(_rematch)
	screen.start_pressed.connect(_start_chase)


# ---------- بدء الجولات ----------

func _start_round(hunter: int, delay: float, totals: Dictionary, hunted: Array, map_index: int, victims: int, rounds: int) -> void:
	game.start_round.rpc(hunter, delay, totals, hunted, map_index, randi(), victims, rounds)


# أنت ضمن الضحايا ومعك صياد آلي، أو أنت الصياد وكل الضحايا آليون
func _solo(as_hunter: bool) -> void:
	multiplayer.multiplayer_peer = Transport.offline()
	_start_game()
	for i in menu.victim_count:
		_spawn(FIRST_BOT_ID + i, true)
		game.bots[FIRST_BOT_ID + i] = true
	screen.exit_button.visible = true
	var first: int = 1 if as_hunter else FIRST_BOT_ID
	_start_round(first, Balance.HIDE_SECONDS_SOLO, {}, [first], menu.pick_map(), menu.victim_count, menu.round_limit())


# مرحلة من المهام الفردية: أنت مع روبوتات بعددها المحدد
func start_mission(id: String) -> void:
	var level: Dictionary = Missions.LEVELS[Missions.index_of(id)]
	multiplayer.multiplayer_peer = Transport.offline()
	_start_game()
	game.mission = level
	for i in level["victims"]:
		_spawn(FIRST_BOT_ID + i, true)
		game.bots[FIRST_BOT_ID + i] = true
		players.get_node(str(FIRST_BOT_ID + i)).pace = game.tune("pace", 1.0)
	var hunter: int = 1 if level["role"] == "hunter" else FIRST_BOT_ID
	_start_round(hunter, game.tune("hide", Balance.HIDE_SECONDS_SOLO), {}, [hunter], level["map"], level["victims"], 0)


# بعد نتيجة المرحلة: إعادة، أو التالية، أو صفحة المهام
func _after_mission() -> void:
	var index: int = Missions.index_of(game.mission["id"])
	var data: Dictionary = Profile.load_data()
	if data["missions"].get(game.mission["id"], 0) == 0 or screen.rematch_button.text == Texts.RETRY:
		queued_mission = game.mission["id"]
	elif index + 1 < Missions.LEVELS.size():
		queued_mission = Missions.LEVELS[index + 1]["id"]
	else:
		MainMenu.reopen_missions = true
	get_tree().reload_current_scene()


# جولة تدريب على خريطة البيت، بلا وقت ولا خسارة
func begin_training(bot_ids: Array, hunter: int) -> void:
	multiplayer.multiplayer_peer = Transport.offline()
	_start_game()
	for id in bot_ids:
		_spawn(id, true)
		game.bots[id] = true
	game.training = true
	_start_round(hunter, 0.0, {}, [hunter], 0, maxi(bot_ids.size(), 1), 0)


# في اللعب الجماعي: المضيف هو الصياد الأول
func _start_chase() -> void:
	if players.get_child_count() < 2:
		screen.status.show_message(Texts.WAIT_PLAYER)
		return
	screen.start_button.visible = false
	multiplayer.multiplayer_peer.refuse_new_connections = true
	for i in hideouts.spots.size():
		if hideouts.spots[i].occupant != 0:
			hideouts.set_occupant.rpc(i, 0)
	_start_round(1, Balance.HIDE_SECONDS_ONLINE, {}, [1], menu.pick_map(), players.get_child_count() - 1, menu.round_limit())


# المضيف يبدأ جولة جديدة، وينتقل دور الصياد للاعب التالي
func _rematch() -> void:
	if not multiplayer.is_server() or not game.over:
		return
	if not game.mission.is_empty():
		_after_mission()
		return
	var ids: Array = []
	for player in players.get_children():
		ids.append(int(str(player.name)))
	if ids.size() < 2:
		screen.status.show_message(Texts.WAIT_ANOTHER)
		return
	ids.sort()
	var next_hunter: int = ids[(ids.find(game.hunter_id) + 1) % ids.size()]
	var match_totals: Dictionary = {}
	var match_hunted: Array = []
	# الخريطة ثابتة طوال المباراة، وتُختار من جديد مع المباراة التالية
	var map_index: int = menu.pick_map() if game.match_over else game.map_index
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
	_start_round(next_hunter, Balance.HIDE_SECONDS_SOLO if solo else Balance.HIDE_SECONDS_ONLINE, match_totals, match_hunted, map_index, ids.size() - 1, game.round_limit)


# ---------- الاتصال ----------

func _host() -> void:
	var peer: MultiplayerPeer = Transport.host()
	if peer == null:
		screen.status.show_message(Texts.HOST_FAILED)
		return
	multiplayer.multiplayer_peer = peer
	var addresses: Array[String] = Transport.local_addresses()
	screen.status.show_message(Texts.YOUR_ADDRESS % ("  |  ".join(addresses) if addresses.size() > 0 else Texts.UNKNOWN_ADDRESS))
	_start_game()
	screen.start_button.visible = true


func _join() -> void:
	var address: String = menu.ip_input.text.strip_edges()
	if not address.is_valid_ip_address():
		screen.status.show_message(Texts.BAD_ADDRESS)
		return
	var peer: MultiplayerPeer = Transport.join(address)
	if peer == null:
		screen.status.show_message(Texts.JOIN_FAILED)
		return
	multiplayer.multiplayer_peer = peer
	screen.status.show_message(Texts.CONNECTING)
	menu.set_busy(true)


func _on_connected() -> void:
	screen.status.show_message(Texts.CONNECTED)
	Transport.patient(multiplayer, 1)
	_start_game()


func _on_failed() -> void:
	multiplayer.multiplayer_peer = Transport.offline()
	screen.status.show_message(Texts.CONNECTION_FAILED)
	menu.set_busy(false)


func _on_server_left() -> void:
	multiplayer.multiplayer_peer = Transport.offline()
	notice = Texts.HOST_LEFT
	get_tree().reload_current_scene()


func _leave_game() -> void:
	if not game.mission.is_empty():
		MainMenu.reopen_missions = true
	# من قُبض عليه وخرج مبكراً يأخذ نقاطه
	if game.active and game.is_done(multiplayer.get_unique_id()):
		game.award()
	elif presence.quit_costs():
		var data: Dictionary = Profile.load_data()
		Profile.penalize(data)
		Profile.save_data(data)
	multiplayer.multiplayer_peer = Transport.offline()
	get_tree().reload_current_scene()


# ---------- اللاعبون ----------

func _start_game() -> void:
	menu.close()
	touch.visible = true
	_spawn(multiplayer.get_unique_id())
	var data: Dictionary = Profile.load_data()
	_introduce.rpc(data["name"], data["look_victim"], data["look_hunter"], data["uid"])


func _spawn(id: int, is_bot: bool = false) -> void:
	if players.has_node(str(id)):
		return
	var player: CharacterBody3D = PlayerScript.new()
	player.name = str(id)
	player.touch = touch
	player.position = world.data["start"] + Vector3((id % 3 - 1) * 0.9, 0.1, 0)
	player.is_bot = is_bot
	player.looks = looks.get(id, {})
	player.set_multiplayer_authority(1 if is_bot else id)
	players.add_child(player)
	# إن كان اللاعب مختبئاً قبل ظهوره عندنا
	for spot in hideouts.spots:
		if spot.occupant == id:
			player.enter_spot(spot)


func _despawn(id: int) -> void:
	if multiplayer.is_server():
		var index: int = hideouts.spot_of(id)
		if index != -1:
			hideouts.set_occupant.rpc(index, 0)
	if players.has_node(str(id)):
		var player: Node = players.get_node(str(id))
		players.remove_child(player)
		player.queue_free()


func _on_peer_left(id: int) -> void:
	if players.has_node(str(id)):
		var text: String = Texts.PLAYER_LEFT % name_of(id)
		game.player_left(id)
		_despawn(id)
		friends.forget(id)
		if not game.active or game.over:
			screen.status.show_message(text)


func _on_peer_joined(id: int) -> void:
	if multiplayer.is_server():
		Transport.patient(multiplayer, id)
	_spawn(id)
	if touch.visible:
		var data: Dictionary = Profile.load_data()
		_introduce.rpc_id(id, data["name"], data["look_victim"], data["look_hunter"], data["uid"])
	if multiplayer.is_server():
		for i in hideouts.spots.size():
			if hideouts.spots[i].occupant != 0:
				hideouts.set_occupant.rpc_id(id, i, hideouts.spots[i].occupant)


@rpc("any_peer", "call_local", "reliable")
func _introduce(player_name: String, victim_look: String, hunter_look: String, uid: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	names[id] = player_name.left(16)
	# لا يُقبل إلا شكل معروف يناسب دوره
	var chosen: Dictionary = {}
	for pair in [["victim", victim_look], ["hunter", hunter_look]]:
		chosen[pair[0]] = pair[1] if Catalog.look(pair[1]).get("role", "") == pair[0] else ""
	looks[id] = chosen
	uids[id] = uid if Profile.valid_uid(uid) else ""
	if id != multiplayer.get_unique_id():
		friends.seen(id)
	if players.has_node(str(id)):
		players.get_node(str(id)).set_looks(chosen)


func name_of(id: int) -> String:
	if game.bots.has(id):
		return Texts.BOT_NAME % (id - FIRST_BOT_ID + 1)
	return names.get(id, Texts.DEFAULT_NAME)


func _local_player() -> Node3D:
	if not touch.visible:
		return null
	return players.get_node_or_null(str(multiplayer.get_unique_id()))


# ---------- أزرار اللمس ----------

func _process(_delta: float) -> void:
	music.wanted = menu.visible
	var player: Node3D = _local_player()
	if player == null:
		return
	var id: int = multiplayer.get_unique_id()
	if player.is_hunter:
		touch.set_crouch(game.listen_text() if game.active and not game.over and game.wait_left <= 0.0 else "")
	elif game.active and not game.over and game.is_done(id):
		touch.set_crouch("" if game.training else Texts.NEXT)
	elif player.hidden_in != null or game.over:
		touch.set_crouch("")
	else:
		touch.set_crouch(Texts.STAND if player.is_crouching else Texts.CROUCH)
	var action: String = game.action_for(player) if game.active else ""
	var working: bool = action == Actions.REPAIR or action == Actions.SABOTAGE
	if game.active:
		game.devices.set_holding(working and touch.held)
	touch.set_progress(game.devices.progress_of(player) if action == Actions.REPAIR else 0.0)
	if game.active:
		touch.set_action(action)
	elif hideouts.spot_of(id) != -1:
		touch.set_action(Actions.LEAVE)
	elif hideouts.free_spot_near(player.position) != -1:
		touch.set_action(Actions.HIDE)
	else:
		touch.set_action(Actions.NONE)


func _on_crouch() -> void:
	var player: Node3D = _local_player()
	if player == null:
		return
	if game.active and not game.over and game.is_done(multiplayer.get_unique_id()):
		spectator.next()
	elif player.is_hunter:
		game.listen()
	else:
		player.is_crouching = not player.is_crouching


func _on_action() -> void:
	var player: Node3D = _local_player()
	if player == null:
		return
	if game.active and game.press(player):
		return
	if hideouts.spot_of(multiplayer.get_unique_id()) != -1:
		hideouts.request_leave.rpc_id(1)
	else:
		var index: int = hideouts.free_spot_near(player.position)
		if index != -1:
			hideouts.request_hide.rpc_id(1, index)
