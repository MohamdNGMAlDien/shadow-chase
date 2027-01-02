extends Node
# قواعد الجولة والمباراة: المضيف هو الحكم
# الأرقام في config/balance.gd، واللاعبون الآليون في game/bot_ai.gd

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Actions = preload("res://game/actions.gd")
const Scoring = preload("res://game/scoring.gd")
const Catalog = preload("res://config/catalog.gd")
const Vision = preload("res://game/vision.gd")
const Markers = preload("res://game/markers.gd")
const BotAI = preload("res://game/bot_ai.gd")
const Settings = preload("res://data/settings.gd")
const Profile = preload("res://data/profile.gd")
const Missions = preload("res://config/missions.gd")
const Devices = preload("res://game/devices.gd")

var main
var active: bool = false
var over: bool = false
var hunter_id: int = 0
var bots: Dictionary = {}           # أرقام اللاعبين الآليين في التجربة الفردية
var victim_total: int = 1
var round_limit: int = 0            # 0 يعني أن يأخذ كل لاعب دور الصياد
var listen_wait: float = 25.0
var bot_ai: RefCounted
var devices: Node
var wait_left: float = 0.0
var time_left: float = 0.0
var message: String = ""
var message_left: float = 0.0
var dodge_left: float = 0.0
var caught: Dictionary = {}
var safe: Dictionary = {}
var keys: Array = []                # مجسمات المفاتيح، و null بعد التقاطها
var key_holders: Dictionary = {}
var my_zone: Node3D = null

# عند المضيف فقط
var keys_spawned: bool = false
var zones: Dictionary = {}
var zone_wait: Dictionary = {}       # من أخذ مفتاحاً وينتظر ظهور منطقته
var zone_move: Dictionary = {}       # الوقت الباقي قبل انتقال منطقة كل لاعب

# عند المضيف فقط
var pending_victim: int = 0
var pending_left: float = 0.0
var escaped: Dictionary = {}

# النقاط
var round_length: float = 180.0
var items: Array = []               # مجسمات الأغراض، و null بعد التقاطها
var golden_index: int = -1
var rare_kind: String = "cat"        # التحفة النادرة في هذه الجولة
var items_spawned: bool = false
var final_phase: bool = false
var items_by: Dictionary = {}       # لكل لاعب، وتُحسب عند جميع الأجهزة
var golden_by: Dictionary = {}
var dodges_by: Dictionary = {}

# المباراة: جولات حتى يأخذ كل لاعب دور الصياد
var totals: Dictionary = {}
var hunted: Array = []              # من كان صياداً في هذه المباراة
var match_over: bool = false
var map_index: int = 0
var catches: int = 0
var awarded: bool = false
var training: bool = false           # جولة «تعلّم اللعب»: يقودها game/tutorial.gd
var mission: Dictionary = {}        # المرحلة الجارية من config/missions.gd، وفارغ خارج المهام
var seen_me: bool = false           # هل ظهر لي «تم كشفك!» في هذه الجولة
var listen_cooldown: float = 0.0
var listen_in: float = -1.0
var reveal_left: float = 0.0


func _ready() -> void:
	bot_ai = BotAI.new()
	bot_ai.game = self
	devices = Devices.new()
	devices.name = "Devices"
	devices.game = self
	add_child(devices)


func _player(id: int):
	return main.players.get_node_or_null(str(id))


func _local_id() -> int:
	return multiplayer.get_unique_id()


# رقم تغيّره صعوبة المهمة، وإلا فالقيمة العادية
func tune(key: String, normal: float) -> float:
	return Balance.DIFFICULTY.get(mission.get("difficulty", ""), {}).get(key, normal)


func is_done(id: int) -> bool:
	return caught.has(id) or safe.has(id)


func _say(text: String, seconds: float = 2.0) -> void:
	message = text
	message_left = seconds


# لاعب غادر وسط الجولة: لا يُحسب على الصياد من خرج قبل أن ينتهي أمره
func player_left(id: int) -> void:
	if not active or over:
		return
	_say(Texts.PLAYER_LEFT % main.name_of(id), 2.5)
	if id != hunter_id and not is_done(id):
		victim_total -= 1
	if pending_victim == id:
		pending_victim = 0


# تنظيف كل ما خلّفته الجولة السابقة، عند جميع الأجهزة
func _reset() -> void:
	for node in keys + items + [my_zone]:
		if node != null:
			node.queue_free()
	keys.clear()
	items.clear()
	my_zone = null
	caught.clear()
	safe.clear()
	key_holders.clear()
	zones.clear()
	zone_wait.clear()
	zone_move.clear()
	escaped.clear()
	bot_ai.reset()
	devices.reset()
	keys_spawned = false
	items_spawned = false
	final_phase = false
	awarded = false
	seen_me = false
	golden_index = -1
	pending_victim = 0
	dodge_left = 0.0
	listen_in = -1.0
	reveal_left = 0.0
	message = ""
	message_left = 0.0
	items_by.clear()
	golden_by.clear()
	dodges_by.clear()
	match_over = false
	catches = 0
	for spot in main.hideouts.spots:
		spot.occupant = 0
	for player in main.players.get_children():
		player.reset_role()
	main.world.tint_lamps(main.world.lamp_color)
	main.peek.show_kind("")
	main.screen.new_round(not bots.is_empty())


@rpc("authority", "call_local", "reliable")
func start_round(hunter: int, delay: float, match_totals: Dictionary, match_hunted: Array, map: int, variation: int, victims: int, rounds: int) -> void:
	_reset()
	map_index = map
	victim_total = victims
	round_limit = rounds
	main.rebuild_world(map, variation, victims)
	_say(Texts.MAP_NAME % main.world.data["name"], 2.5)
	totals = match_totals.duplicate()
	hunted = match_hunted.duplicate()
	active = true
	over = false
	hunter_id = hunter
	wait_left = delay
	listen_cooldown = Balance.LISTEN_FIRST
	round_length = Balance.round_seconds(victims) * float(main.world.data.get("time", 1.0))
	listen_wait = Balance.listen_cooldown(victims)
	if bots.has(hunter):
		listen_wait *= tune("listen", 1.0)
	time_left = round_length
	# الترتيب نفسه عند جميع الأجهزة، فلا يبدأ لاعبان في المكان نفسه
	var order: Array = _ids()
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		var slot: int = order.find(id)
		player.reset_to(main.world.data["start"] + Vector3((slot % 3 - 1) * 0.9, 0.1, (slot / 3 - 1) * 0.9))
		player.set_tag_color(slot)
		# الآليون لا يسدّون طريق بعضهم في الأبواب
		for other in main.players.get_children():
			if other != player and bots.has(id) and bots.has(int(str(other.name))):
				player.add_collision_exception_with(other)
		if id == hunter:
			player.make_hunter()
			player.freeze(delay)
	main.screen.blindfold.visible = _local_id() == hunter


func _process(delta: float) -> void:
	if not active:
		return
	message_left -= delta
	if not main.presence.paused:
		dodge_left = maxf(dodge_left - delta, 0.0)
	if not over and not main.presence.paused:
		if wait_left > 0.0:
			wait_left -= delta
		else:
			time_left -= delta
			main.screen.blindfold.visible = false
			_update_listen(delta)
			if time_left <= Balance.FINAL_SECONDS and not final_phase:
				_start_final()
		if multiplayer.is_server():
			_host_update(delta)
	for item in items:
		if item != null:
			item.rotate_y(delta * 2.0)
	# لمعة المفتاح وتنفس المنطقة الآمنة
	var seconds: float = Time.get_ticks_msec() / 1000.0
	for key in keys:
		if key != null:
			key.get_node("Glint").visible = fmod(seconds + key.position.x, 2.8) < 0.16
	if my_zone != null:
		my_zone.get_meta("haze").albedo_color.a = 0.12 + 0.1 * (0.5 + 0.5 * sin(seconds * 3.0))
	_update_status()


func _update_status() -> void:
	var pill = main.screen.status
	if over or training:
		pill.show_message("")       # النتيجة في لوحة النتائج
		return
	var id: int = _local_id()
	var note: String = ""
	if message_left > 0.0:
		note = message
	elif wait_left > 0.0:
		note = (Texts.HUNTER_WAITS if id == hunter_id else Texts.HIDE_NOW) % ceili(wait_left)
	elif safe.has(id):
		note = Texts.YOU_ARE_SAFE
	elif devices.used():
		note = devices.note(id == hunter_id)
	elif my_zone != null:
		note = Texts.GO_TO_LIGHT
	elif key_holders.has(id) and id != hunter_id:
		note = Texts.WAIT_ZONE
	elif keys.size() > 0 and id != hunter_id:
		note = Texts.TAKE_KEY
	else:
		note = Texts.LEFT_OF % [maxi(victim_total - caught.size(), 0), victim_total]
	if main.spectator.label() != "":
		note += "\n" + main.spectator.label()
	pill.show_round(ceili(time_left), maxi(victim_total - caught.size(), 0), victim_total, note)


func _host_update(delta: float) -> void:
	if _player(hunter_id) == null:
		_finish.rpc(Texts.HUNTER_LEFT)
		return
	if pending_victim != 0:
		pending_left -= delta
		bot_ai.tick_dodge(delta)
		if pending_victim != 0 and pending_left <= 0.0:
			var victim: int = pending_victim
			pending_victim = 0
			if training and victim == _local_id():
				main.tutorial.missed()
			else:
				_caught.rpc(victim)
	elif training:
		time_left = round_length
	elif time_left <= 0.0:
		_finish.rpc(Texts.TIME_UP % _result_text())
	if not over:
		_update_goals(delta)
	if not over and not training:
		_check_end()
	if not bots.is_empty() and not over and not training:
		bot_ai.update()


# ---------- الإنصات ----------


func listen_text() -> String:
	if listen_cooldown > 0.0:
		return Texts.LISTEN + " " + str(ceili(listen_cooldown))
	return Texts.LISTEN


func listen() -> void:
	if listen_cooldown <= 0.0:
		_request_listen.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _request_listen() -> void:
	if multiplayer.is_server():
		_try_listen(multiplayer.get_remote_sender_id())


func _try_listen(id: int) -> void:
	if _hunter_ready(id) and listen_cooldown <= 0.0:
		_listen_started.rpc()


@rpc("authority", "call_local", "reliable")
func _listen_started() -> void:
	listen_cooldown = listen_wait
	listen_in = Balance.LISTEN_WARNING
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(Balance.LISTEN_WARNING)
	if _local_id() == hunter_id:
		_say(Texts.LISTENING, Balance.LISTEN_WARNING)
	else:
		_say(Texts.HUNTER_LISTENS, Balance.LISTEN_WARNING)
		main.senses.sting.play()
		Settings.vibrate(150)


func _update_listen(delta: float) -> void:
	listen_cooldown = maxf(listen_cooldown - delta, 0.0)
	reveal_left = maxf(reveal_left - delta, 0.0)
	if listen_in < 0.0:
		return
	listen_in -= delta
	if listen_in >= 0.0:
		return
	reveal_left = Balance.LISTEN_SHOW
	var me = _player(_local_id())
	if _local_id() != hunter_id and me != null and me.hidden_in == null and not is_done(_local_id()):
		_say(Texts.HE_SEES_YOU_ON_MAP, Balance.LISTEN_SHOW)
	if multiplayer.is_server() and bots.has(hunter_id):
		bot_ai.on_reveal()


# ---------- الزر ----------

# معرّف ما يفعله زر التفاعل الآن (game/actions.gd)
func action_for(player) -> String:
	var id: int = _local_id()
	if over or is_done(id):
		return Actions.NONE
	if dodge_left > 0.0:
		return Actions.DODGE
	if id == hunter_id:
		if wait_left > 0.0 or player.is_frozen():
			return Actions.NONE
		if _catch_target(Balance.CATCH_DISTANCE) != 0:
			return Actions.CATCH
		if devices.near(player, true) != -1:
			return Actions.SABOTAGE
		if main.hideouts.spot_near(player.position, Balance.REACH) != -1:
			return Actions.INSPECT
		return Actions.NONE
	if main.hideouts.spot_of(id) != -1:
		return Actions.LEAVE
	if not player.is_frozen() and devices.near(player, false) != -1:
		return Actions.REPAIR
	if not player.is_frozen() and main.hideouts.free_spot_near(player.position) != -1:
		return Actions.HIDE
	return Actions.NONE


# يعيد true إن تولى الضغطة، وإلا فهي ضغطة اختباء أو خروج
func press(player) -> bool:
	var action: String = action_for(player)
	if action == Actions.DODGE:
		dodge_left = 0.0
		_request_dodge.rpc_id(1)
	elif action == Actions.CATCH:
		_request_catch.rpc_id(1)
	elif action == Actions.INSPECT:
		_request_inspect.rpc_id(1)
	elif action == Actions.REPAIR or action == Actions.SABOTAGE:
		pass      # ضغط مطول: يتولاه devices.set_holding
	else:
		return action == Actions.NONE
	return true


# ---------- أدوات ----------

# هل يرى الصياد هذا اللاعب؟ (game/vision.gd)
func sees(hunter, player) -> bool:
	return Vision.sees(main.get_world_3d().direct_space_state, hunter, player)


func _catch_target(distance: float) -> int:
	var hunter = _player(hunter_id)
	if hunter == null:
		return 0
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id == hunter_id or is_done(id) or player.hidden_in != null:
			continue
		if hunter.position.distance_to(player.position) <= distance and sees(hunter, player):
			return id
	return 0


# ---------- قرارات المضيف ----------


@rpc("any_peer", "call_local", "reliable")
func _request_catch() -> void:
	if multiplayer.is_server():
		_try_catch(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_local", "reliable")
func _request_inspect() -> void:
	if multiplayer.is_server():
		_try_inspect(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_local", "reliable")
func _request_dodge() -> void:
	if multiplayer.is_server():
		_try_dodge(multiplayer.get_remote_sender_id())


func _hunter_ready(id: int) -> bool:
	var hunter = _player(id)
	return active and not over and id == hunter_id and wait_left <= 0.0 and pending_victim == 0 and hunter != null and not hunter.is_frozen()


func _try_catch(id: int) -> void:
	if not _hunter_ready(id):
		return
	var victim: int = _catch_target(Balance.CATCH_DISTANCE + 0.4)
	if victim != 0:
		_begin_catch(victim)


func _try_inspect(id: int) -> void:
	if not _hunter_ready(id):
		return
	var index: int = main.hideouts.spot_near(_player(id).position, Balance.REACH + 0.5)
	if index == -1:
		return
	var victim: int = main.hideouts.spots[index].occupant
	if victim == 0:
		_empty_spot.rpc()
		return
	main.hideouts.set_occupant.rpc(index, 0)
	_begin_catch(victim)


func _begin_catch(victim: int) -> void:
	if escaped.has(victim):
		_caught.rpc(victim)
		return
	pending_victim = victim
	pending_left = tune("dodge_window", Balance.DODGE_WINDOW) + Balance.TOLERANCE
	if bots.has(victim):
		bot_ai.on_catch_started(victim)
	_catch_started.rpc(victim)


func _try_dodge(id: int) -> void:
	if id != pending_victim or pending_left <= 0.0:
		return
	pending_victim = 0
	escaped[id] = true
	bot_ai.on_dodged(id)
	_dodged.rpc(id)


# ---------- نتائج تصل للجميع ----------


@rpc("authority", "call_local", "reliable")
func _empty_spot() -> void:
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(1.0)
	_say(Texts.EMPTY_SPOT, 1.0)


@rpc("authority", "call_local", "reliable")
func _catch_started(victim: int) -> void:
	for id in [victim, hunter_id]:
		var player = _player(id)
		if player != null:
			player.freeze(tune("dodge_window", Balance.DODGE_WINDOW) + Balance.TOLERANCE)
	var lunger = _player(hunter_id)
	if lunger != null:
		lunger.act("Dodge_Forward", 0.6)
	if victim == _local_id():
		dodge_left = tune("dodge_window", Balance.DODGE_WINDOW)
		seen_me = true
	_say(Texts.LUNGE, 1.0)


@rpc("authority", "call_local", "reliable")
func _dodged(victim: int) -> void:
	dodge_left = 0.0
	dodges_by[victim] = dodges_by.get(victim, 0) + 1
	var player = _player(victim)
	if player != null:
		player.unfreeze()
		player.boost(Balance.BOOST)
		player.act("Unarmed_Melee_Attack_Punch_A", 0.6)
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(Balance.STUN)
		hunter.act("Hit_A", Balance.STUN)
	_say(Texts.SLAP, 1.8)
	if player != null and hunter != null:
		_break_free(player, hunter)
	main.senses.play_slap()


# يُدفع الصياد للخلف، وتمرّ الضحية من خلاله قليلاً فلا يسدّ طريقها
func _break_free(victim, hunter) -> void:
	var away: Vector3 = hunter.position - victim.position
	away.y = 0.0
	if hunter.is_multiplayer_authority():
		hunter.knock(away.normalized())
	victim.add_collision_exception_with(hunter)
	hunter.add_collision_exception_with(victim)
	await get_tree().create_timer(2.5).timeout
	if is_instance_valid(victim) and is_instance_valid(hunter):
		victim.remove_collision_exception_with(hunter)
		hunter.remove_collision_exception_with(victim)


@rpc("authority", "call_local", "reliable")
func _caught(victim: int) -> void:
	dodge_left = 0.0
	if not caught.has(victim):
		catches += 1
	caught[victim] = true
	var player = _player(victim)
	if player != null:
		player.set_caught()
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.unfreeze()
	_say(Texts.CAUGHT)
	main.screen.exit_button.visible = true


@rpc("authority", "call_local", "reliable")
func _finish(text: String) -> void:
	over = true
	message = text
	dodge_left = 0.0
	main.screen.blindfold.visible = false
	main.screen.exit_button.visible = true
	if multiplayer.is_server():
		main.screen.rematch_button.visible = true
		multiplayer.multiplayer_peer.refuse_new_connections = false
	award()
	if not training and bots.is_empty():
		main.friends.round_played()
	_show_board()


# ---------- المفاتيح والمناطق الآمنة ----------


func _ids() -> Array:
	var ids: Array = []
	for player in main.players.get_children():
		ids.append(int(str(player.name)))
	ids.sort()
	return ids


func _victims() -> Array:
	var ids: Array = []
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id != hunter_id:
			ids.append(id)
	return ids


# المضيف: توزيع المفاتيح ثم مراقبة التقاطها والوصول للمناطق
func _update_goals(delta: float) -> void:
	if training and not keys_spawned:
		return
	if devices.used():
		_update_devices(delta)
		return
	if not keys_spawned:
		# حين تكون أنت الصياد في مهمة سهلة لا تظهر المفاتيح إلا بعد جزء من الوقت
		var delay: float = Balance.KEY_DELAY
		if not mission.is_empty() and not bots.has(hunter_id):
			delay = round_length * tune("keys_at", 0.0)
		if wait_left > 0.0 or time_left > round_length - delay:
			return
		keys_spawned = true
		# القطع تظهر مع المفاتيح، حين يصير أخذها ممكناً. أكثر كلما كثر الضحايا
		_place_items()
		var key_points: Array = main.world.data["key_points"].duplicate()
		key_points.shuffle()
		var victims: Array = _victims()
		_spawn_keys.rpc(key_points.slice(0, victims.size()))
		return
	_update_zones(delta)
	for id in _victims():
		var player = _player(id)
		if is_done(id) or player.hidden_in != null or id == pending_victim:
			continue
		for i in items.size():
			if items[i] != null and _flat_distance(player.position, items[i].position) < Balance.PICK_DISTANCE:
				_item_taken.rpc(i, id)
		# في النهاية تظهر المنطقة حتى لمن لم يجد المفتاح
		if final_phase and not key_holders.has(id):
			key_holders[id] = true
			_open_zone(id, player.position)
		if not key_holders.has(id):
			for i in keys.size():
				if keys[i] != null and _flat_distance(player.position, keys[i].position) < Balance.PICK_DISTANCE:
					var spot: Vector3 = keys[i].position
					_key_taken.rpc(i, id)
					if training:
						_open_zone(id, spot)
					else:
						zone_wait[id] = Balance.ZONE_DELAY
					break
		elif zones.has(id) and absf(player.position.x - zones[id].x) < Balance.ZONE_HALF.x and absf(player.position.z - zones[id].z) < Balance.ZONE_HALF.y:
			zone_move.erase(id)
			_reached_safety.rpc(id)


# خرائط المولدات: لا مفاتيح، ومنطقة واحدة للجميع
func _update_devices(delta: float) -> void:
	devices.update(delta)
	if not devices.active:
		return
	for id in _victims():
		var player = _player(id)
		if is_done(id) or player.hidden_in != null or id == pending_victim:
			continue
		for i in items.size():
			if items[i] != null and _flat_distance(player.position, items[i].position) < Balance.PICK_DISTANCE:
				_item_taken.rpc(i, id)
		if devices.inside(player.position):
			_reached_safety.rpc(id)


# بدأت مرحلة الأهداف: تظهر القطع، ويغادر الآليون مخابئهم
func open_goals() -> void:
	keys_spawned = true
	_place_items()


func _place_items() -> void:
	items_spawned = true
	var spots: Array = main.world.data["item_points"].duplicate()
	spots.shuffle()
	var count: int = Balance.item_count(victim_total, spots.size())
	var golden: int = randi() % count if randf() < Balance.GOLDEN_CHANCE else -1
	_spawn_items.rpc(spots.slice(0, count), golden, Catalog.rare_ids().pick_random())


# ظهور المناطق المنتظرة ثم انتقالها. لا انتقال في آخر الجولة حتى يبقى الوصول ممكناً
func _update_zones(delta: float) -> void:
	for id in _victims():
		if is_done(id):
			continue
		var position: Vector3 = _player(id).position
		if zone_wait.has(id):
			zone_wait[id] -= delta
			if zone_wait[id] <= 0.0 or final_phase:
				zone_wait.erase(id)
				_open_zone(id, position)
		elif zone_move.has(id) and not final_phase and not training:
			zone_move[id] -= delta
			if zone_move[id] <= 0.0:
				_open_zone(id, position, true)


func _open_zone(id: int, from: Vector3, moved: bool = false) -> void:
	_assign_zone(id, from)
	zone_move[id] = Balance.ZONE_MOVE
	if not bots.has(id):
		_show_zone.rpc_id(id, zones[id], moved)


# منطقة بعيدة مشياً عن المكان المعطى، وغير محجوزة للاعب آخر
func _assign_zone(id: int, from: Vector3) -> void:
	var far_enough: Array = []
	var farthest: Vector3 = main.world.data["zone_points"][0]
	var best: int = -1
	for point in main.world.data["zone_points"]:
		if zones.values().has(point):
			continue
		var steps: int = main.world.walk_distance(from, point)
		if steps >= Balance.MIN_ZONE_WALK:
			far_enough.append(point)
		if steps > best:
			best = steps
			farthest = point
	zones[id] = far_enough.pick_random() if far_enough.size() > 0 else farthest
	if training:     # في التدريب منطقة قريبة
		zones[id] = main.tutorial._near_point(main.world.data["zone_points"], 4.0)


func _check_end() -> void:
	var victims: Array = _victims()
	for id in victims:
		if not is_done(id):
			return
	_finish.rpc(_result_text())


func _result_text() -> String:
	var victims: Array = _victims()
	if victims.is_empty():
		return Texts.VICTIMS_LEFT
	var survivors: int = 0
	for id in victims:
		if safe.has(id):
			survivors += 1
	if survivors == 0:
		return Texts.HUNTER_WINS
	if survivors == victims.size():
		return Texts.VICTIM_ESCAPED
	return Texts.SOME_ESCAPED % [survivors, victims.size()]


# آخر 30 ثانية: إنذار وإضاءة حمراء
func _start_final() -> void:
	final_phase = true
	main.world.tint_lamps(Color(1.0, 0.1, 0.1))
	main.senses.sting.play()
	_say(Texts.FINAL_PHASE, 2.5)


@rpc("authority", "call_local", "reliable")
func _spawn_items(points: Array, golden: int, kind: String) -> void:
	golden_index = golden
	rare_kind = kind
	for i in points.size():
		var item: Node3D = Markers.make_item(kind if i == golden else "gem")
		item.position = points[i]
		item.visible = _local_id() != hunter_id
		main.add_child(item)
		items.append(item)


@rpc("authority", "call_local", "reliable")
func _item_taken(index: int, victim: int) -> void:
	if items[index] == null:
		return
	items[index].queue_free()
	items[index] = null
	if index == golden_index:
		golden_by[victim] = golden_by.get(victim, 0) + 1
	else:
		items_by[victim] = items_by.get(victim, 0) + 1
	if victim == _local_id():
		main.senses.pickup.play()
		if index == golden_index:
			_say(Texts.FOUND_RARE % Catalog.collectible(rare_kind)["name"], 2.5)
		else:
			_say(Texts.ONE_ITEM, 1.2)


# ---------- النقاط والمكافآت ----------


# نقاط لاعب في هذه الجولة مع تفصيلها
func _score(id: int) -> Dictionary:
	if id == hunter_id:
		return Scoring.hunter(catches, victim_total, safe.is_empty())
	return Scoring.victim(safe.has(id), items_by.get(id, 0), golden_by.get(id, 0), dodges_by.get(id, 0))


# حفظ نقاطي في ملفي الشخصي
func award() -> void:
	var id: int = _local_id()
	if training or awarded or not active or _player(id) == null:
		return
	awarded = true
	var score: Dictionary = _score(id)
	var total: int = score["total"]
	var data: Dictionary = Profile.load_data()
	if id == hunter_id:
		data["catches"] += catches
	else:
		if safe.has(id):
			data["escapes"] += 1
		data["golden"] += golden_by.get(id, 0) if rare_kind == "cat" else 0
		Profile.collect(data, "gem", items_by.get(id, 0))
		Profile.collect(data, rare_kind, golden_by.get(id, 0))
	data["points"] += total
	data["coins"] += total / Balance.POINTS_PER_COIN
	data["rounds"] += 1
	Profile.save_data(data)


# المباريات والفوز تُحسب في اللعب مع الأصدقاء فقط
func _record_match(won: bool) -> void:
	var data: Dictionary = Profile.load_data()
	data["matches"] += 1
	if won:
		data["wins"] += 1
	Profile.save_data(data)


# لوحة المباراة بعد كل جولة
func _show_board() -> void:
	var ids: Array = []
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		ids.append(id)
		totals[id] = totals.get(id, 0) + _score(id)["total"]
	if not mission.is_empty():
		_show_mission()
		return
	var planned: int = Scoring.planned_rounds(ids.size(), round_limit)
	match_over = hunted.size() >= planned
	ids.sort_custom(func(a, b): return totals[a] > totals[b])

	if match_over and ids.size() > 1 and bots.is_empty():
		_record_match(totals[_local_id()] == totals[ids[0]] and totals[ids[0]] != totals[ids[1]])

	var mine: Dictionary = _score(_local_id())
	var rows: Array = []
	for id in ids:
		rows.append({"name": main.name_of(id), "score": totals[id], "me": id == _local_id()})
	var title: String = message
	var subtitle: String = Texts.ROUND_OF % [hunted.size(), planned]
	if match_over:
		subtitle = message + "  •  " + Texts.MATCH_OVER
		if ids.size() > 1:
			title = Texts.TIE if totals[ids[0]] == totals[ids[1]] else Texts.WINNER % main.name_of(ids[0])
	var chips: Array = [Texts.YOUR_ROUND % mine["total"]]
	chips.append_array(mine["lines"])
	main.screen.show_results({"title": title, "subtitle": subtitle, "chips": chips, "rows": rows})
	main.screen.rematch_button.text = Texts.NEW_MATCH if match_over else Texts.NEXT_ROUND


# نتيجة المرحلة: النجوم بدل ترتيب اللاعبين
func _show_mission() -> void:
	var me: int = _local_id()
	var mask: int = Missions.earned(mission, {
		"escaped": safe.has(me), "items": items_by.get(me, 0) + golden_by.get(me, 0), "seen": seen_me or caught.has(me),
		"caught": catches, "victims": victim_total, "time_left": time_left, "round_length": round_length,
	})
	var data: Dictionary = Profile.load_data()
	var coins: int = Missions.record(data, mission["id"], mask)
	Profile.save_data(data)
	var goals: Array = []
	for i in mission["goals"].size():
		goals.append({"text": Texts.goal(mission["goals"][i]), "done": mask & (1 << i) != 0})
	var chips: Array = [Texts.YOUR_ROUND % _score(me)["total"]]
	if coins > 0:
		chips.append(Texts.STARS_COINS % coins)
	main.screen.show_results({"title": Texts.MISSION_DONE if mask > 0 else Texts.MISSION_FAILED,
		"subtitle": message, "chips": chips, "rows": [], "goals": goals})
	var last: bool = Missions.index_of(mission["id"]) == Missions.LEVELS.size() - 1
	main.screen.rematch_button.text = Texts.RETRY if mask == 0 else (Texts.TO_MISSIONS if last else Texts.NEXT_LEVEL)


@rpc("authority", "call_local", "reliable")
func _spawn_keys(points: Array) -> void:
	for point in points:
		var key: Node3D = Markers.make_key()
		key.position = point
		key.rotation.y = point.x * 1.7 + point.z * 2.3     # الاتجاه نفسه عند الجميع
		key.visible = _local_id() != hunter_id
		main.add_child(key)
		keys.append(key)
	if _local_id() == hunter_id:
		_say(Texts.KEYS_APPEARED_HUNTER, 3.0)
	else:
		_say(Texts.KEYS_APPEARED)


@rpc("authority", "call_local", "reliable")
func _key_taken(index: int, victim: int) -> void:
	key_holders[victim] = true
	if keys[index] != null:
		keys[index].queue_free()
		keys[index] = null
	if victim == _local_id():
		_say(Texts.KEY_TAKEN)


# يصل لصاحب المنطقة فقط
@rpc("authority", "call_local", "reliable")
func _show_zone(pos: Vector3, moved: bool) -> void:
	if my_zone != null:
		my_zone.queue_free()
	_say(Texts.ZONE_MOVED if moved else Texts.ZONE_APPEARED, 2.5)
	if moved:
		main.senses.sting.play()
	my_zone = Markers.make_zone()
	my_zone.position = pos
	main.add_child(my_zone)


@rpc("authority", "call_local", "reliable")
func _reached_safety(victim: int) -> void:
	safe[victim] = true
	var player = _player(victim)
	if player != null:
		player.set_safe()
	if victim == _local_id() and my_zone != null:
		my_zone.queue_free()
		my_zone = null
	_say(Texts.REACHED_SAFETY)
	main.screen.exit_button.visible = true




func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
