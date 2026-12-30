extends Node
# منطق الجولة: المضيف هو الحكم. ويشمل الخصم الآلي للتجربة الفردية

const ROUND_SECONDS: float = 180.0       # لاعبان أو ثلاثة
const BIG_ROUND_SECONDS: float = 240.0   # أربعة فأكثر
const FINAL_SECONDS: float = 30.0
const ITEM_COUNT: int = 6
const GOLDEN_CHANCE: float = 0.25
const ITEM_POINTS: Array = [Vector3(7, 0, 18.5), Vector3(10.5, 0, 21), Vector3(18, 0, 23), Vector3(24, 0, 21.5), Vector3(6, 0, 9), Vector3(10.5, 0, 12.5), Vector3(21, 0, 14), Vector3(20, 0, 10), Vector3(14.5, 0, 12), Vector3(20, 0, 5.5), Vector3(14.5, 0, 18)]
const Profile = preload("res://profile.gd")
const KEY_DELAY: float = 15.0       # بعد انطلاق الصياد
const WINDOW: float = 1.2           # مهلة زر «تم كشفك!»
const TOLERANCE: float = 0.15       # سماحية تأخر الشبكة
const CATCH_DISTANCE: float = 1.5
const STUN: float = 1.5
const BOOST: float = 2.0
const LISTEN_WARNING: float = 1.5   # مهلة للضحايا قبل ظهورهم، والصياد ثابت
const LISTEN_SHOW: float = 2.0
const LISTEN_COOLDOWN: float = 25.0
const VIEW_RANGE: float = 10.0      # مدى المصباح
const VIEW_ANGLE: float = 36.0      # نصف زاوية المصباح بالدرجات
const CLOSE_SIGHT: float = 1.5      # ما يراه حوله خارج الضوء
const PICK_DISTANCE: float = 0.9
const MIN_ZONE_WALK: int = 16      # أقل مسافة مشي بين المفتاح والمنطقة
const KEY_POINTS: Array = [Vector3(5.5, 0, 18), Vector3(10.5, 0, 22.5), Vector3(23, 0, 22), Vector3(18.5, 0, 18.5), Vector3(10.5, 0, 13.5), Vector3(5.5, 0, 9.5), Vector3(19.5, 0, 12.5), Vector3(23, 0, 11), Vector3(25.5, 0, 4.5), Vector3(14.5, 0, 8)]
const ZONE_POINTS: Array = [Vector3(10.5, 0, 18), Vector3(6.5, 0, 23), Vector3(24.5, 0, 23), Vector3(19.5, 0, 23.5), Vector3(10.5, 0, 14), Vector3(10.5, 0, 8.5), Vector3(20.5, 0, 9), Vector3(23.5, 0, 14.5), Vector3(22.5, 0, 6)]
const SEARCH_POINTS: Array = [Vector3(10.5, 0, 20), Vector3(21, 0, 21.5), Vector3(7, 0, 13), Vector3(20, 0, 13), Vector3(14.5, 0, 5.5), Vector3(24, 0, 5.5), Vector3(14.5, 0, 22)]

var main
var active: bool = false
var over: bool = false
var hunter_id: int = 0
var bot_id: int = 0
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
var bot_leave_in: float = 2.0

# عند المضيف فقط
var pending_victim: int = 0
var pending_left: float = 0.0
var escaped: Dictionary = {}

# الخصم الآلي
var bot_dodge_in: float = -1.0
var bot_points: Array = []
var bot_goal: Vector3 = Vector3.ZERO
var bot_has_goal: bool = false
var bot_last_seen: Vector3 = Vector3.ZERO
var bot_chasing: bool = false

# النقاط
var round_length: float = ROUND_SECONDS
var items: Array = []               # مجسمات الأغراض، و null بعد التقاطها
var golden_index: int = -1
var items_spawned: bool = false
var final_phase: bool = false
var items_by: Dictionary = {}       # لكل لاعب، وتُحسب عند جميع الأجهزة
var golden_by: Dictionary = {}
var dodges_by: Dictionary = {}

# المباراة: جولات حتى يأخذ كل لاعب دور الصياد
var totals: Dictionary = {}
var hunted: Array = []              # من كان صياداً في هذه المباراة
var match_over: bool = false
var catches: int = 0
var awarded: bool = false
var listen_cooldown: float = 0.0
var listen_in: float = -1.0
var reveal_left: float = 0.0


func _player(id: int):
	return main.players.get_node_or_null(str(id))


func _local_id() -> int:
	return multiplayer.get_unique_id()


func is_done(id: int) -> bool:
	return caught.has(id) or safe.has(id)


func _say(text: String, seconds: float = 2.0) -> void:
	message = text
	message_left = seconds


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
	escaped.clear()
	bot_points.clear()
	keys_spawned = false
	items_spawned = false
	final_phase = false
	awarded = false
	bot_has_goal = false
	bot_chasing = false
	golden_index = -1
	pending_victim = 0
	bot_dodge_in = -1.0
	bot_leave_in = 2.0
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
	for spot in main.spots:
		spot.occupant = 0
	for player in main.players.get_children():
		player.reset_role()
	for lamp in main.world.lamps:
		lamp.light_color = Color(1.0, 0.82, 0.55)
	main.peek.show_kind("")
	main.results.visible = false
	main.rematch_button.visible = false
	main.exit_button.visible = bot_id != 0


@rpc("authority", "call_local", "reliable")
func start_round(hunter: int, delay: float, match_totals: Dictionary, match_hunted: Array) -> void:
	_reset()
	totals = match_totals.duplicate()
	hunted = match_hunted.duplicate()
	active = true
	over = false
	hunter_id = hunter
	wait_left = delay
	listen_cooldown = 10.0
	round_length = BIG_ROUND_SECONDS if main.players.get_child_count() > 3 else ROUND_SECONDS
	time_left = round_length
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		player.reset_to(Vector3(14.5 + (id % 3 - 1) * 0.9, 0.1, 23.0))
		if id == hunter:
			player.make_hunter()
			player.freeze(delay)
	main.blindfold.visible = _local_id() == hunter


func _process(delta: float) -> void:
	if not active:
		return
	message_left -= delta
	dodge_left = maxf(dodge_left - delta, 0.0)
	if not over:
		if wait_left > 0.0:
			wait_left -= delta
		else:
			time_left -= delta
			main.blindfold.visible = false
			_update_listen(delta)
			if time_left <= FINAL_SECONDS and not final_phase:
				_start_final()
		if multiplayer.is_server():
			_host_update(delta)
	for key in keys + items:
		if key != null:
			key.rotate_y(delta * 2.0)
	_update_status()


func _update_status() -> void:
	var text: String = ""
	if over or message_left > 0.0:
		text = message
	elif wait_left > 0.0:
		if _local_id() == hunter_id:
			text = "انتظر... " + str(ceili(wait_left))
		else:
			text = "اختبئ! الصياد ينطلق بعد " + str(ceili(wait_left))
	else:
		text = "الوقت المتبقي " + str(ceili(time_left))
		var id: int = _local_id()
		if safe.has(id):
			text += "  |  أنت في أمان"
		elif my_zone != null:
			text += "  |  اذهب إلى الضوء الأخضر"
		elif keys.size() > 0 and id != hunter_id:
			text += "  |  التقط مفتاحاً"
	main.status.text = text


func _host_update(delta: float) -> void:
	if _player(hunter_id) == null:
		_finish.rpc("انسحب الصياد!")
		return
	if pending_victim != 0:
		pending_left -= delta
		if bot_dodge_in >= 0.0:
			bot_dodge_in -= delta
			if bot_dodge_in < 0.0:
				_try_dodge(bot_id)
		if pending_victim != 0 and pending_left <= 0.0:
			var victim: int = pending_victim
			pending_victim = 0
			_caught.rpc(victim)
	elif time_left <= 0.0:
		_finish.rpc("انتهى الوقت! " + _result_text())
	if not over:
		_update_goals()
	if not over:
		_check_end()
	if bot_id != 0 and not over:
		_bot_update()


# ---------- الإنصات ----------

func listen_text() -> String:
	if listen_cooldown > 0.0:
		return "أنصت " + str(ceili(listen_cooldown))
	return "أنصت"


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
	listen_cooldown = LISTEN_COOLDOWN
	listen_in = LISTEN_WARNING
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(LISTEN_WARNING)
	if _local_id() == hunter_id:
		_say("تنصت...", LISTEN_WARNING)
	else:
		_say("الصياد ينصت! اختبئ!", LISTEN_WARNING)
		main.senses.sting.play()
		Input.vibrate_handheld(150)


func _update_listen(delta: float) -> void:
	listen_cooldown = maxf(listen_cooldown - delta, 0.0)
	reveal_left = maxf(reveal_left - delta, 0.0)
	if listen_in < 0.0:
		return
	listen_in -= delta
	if listen_in >= 0.0:
		return
	reveal_left = LISTEN_SHOW
	var me = _player(_local_id())
	if _local_id() != hunter_id and me != null and me.hidden_in == null and not is_done(_local_id()):
		_say("إنه يراك على الخريطة!", LISTEN_SHOW)
	if multiplayer.is_server() and hunter_id == bot_id:
		_bot_use_reveal()


# الصياد الآلي يتجه إلى أقرب من ظهر له
func _bot_use_reveal() -> void:
	var bot = _player(bot_id)
	var best: float = 1000.0
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id == bot_id or is_done(id) or player.hidden_in != null:
			continue
		var distance: float = bot.position.distance_to(player.position)
		if distance < best:
			best = distance
			bot_last_seen = player.position
			bot_chasing = true


# ---------- الزر ----------

func action_text(player) -> String:
	var id: int = _local_id()
	if over or is_done(id):
		return ""
	if dodge_left > 0.0:
		return "تم كشفك!"
	if id == hunter_id:
		if wait_left > 0.0 or player.is_frozen():
			return ""
		if _catch_target(CATCH_DISTANCE) != 0:
			return "أمسكه"
		if _spot_near(player.position, main.REACH) != -1:
			return "فحص"
		return ""
	if main._spot_of(id) != -1:
		return "اخرج"
	if not player.is_frozen() and main._nearby_spot(player.position) != -1:
		return "اختبئ"
	return ""


# يعيد true إن تولى الضغطة، وإلا فهي ضغطة اختباء أو خروج
func press(player) -> bool:
	var text: String = action_text(player)
	if text == "تم كشفك!":
		dodge_left = 0.0
		_request_dodge.rpc_id(1)
	elif text == "أمسكه":
		_request_catch.rpc_id(1)
	elif text == "فحص":
		_request_inspect.rpc_id(1)
	else:
		return text == ""
	return true


# ---------- أدوات ----------

func _spot_near(pos: Vector3, reach: float) -> int:
	for i in main.spots.size():
		if pos.distance_to(main.spots[i].entry_point) <= reach:
			return i
	return -1


func _can_see(from: Vector3, to: Vector3, height: float) -> bool:
	var eye: Vector3 = from + Vector3(0, 1.4, 0)
	var query := PhysicsRayQueryParameters3D.create(eye, to + Vector3(0, height, 0), 1)
	return main.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# هل يرى الصياد هذا اللاعب؟ الجدران تحجب دائماً
func sees(hunter, player) -> bool:
	var offset: Vector3 = player.position - hunter.position
	offset.y = 0.0
	var distance: float = offset.length()
	if distance > VIEW_RANGE:
		return false
	if distance > CLOSE_SIGHT:
		var forward: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, hunter.model.rotation.y)
		if forward.angle_to(offset) > deg_to_rad(VIEW_ANGLE):
			return false
	# المنحني أخفض، فتحجبه الحواجز المنخفضة
	var height: float = 0.55 if player.is_crouching else 1.3
	return _can_see(hunter.position, player.position, height)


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
	var victim: int = _catch_target(CATCH_DISTANCE + 0.4)
	if victim != 0:
		_begin_catch(victim)


func _try_inspect(id: int) -> void:
	if not _hunter_ready(id):
		return
	var index: int = _spot_near(_player(id).position, main.REACH + 0.5)
	if index == -1:
		return
	var victim: int = main.spots[index].occupant
	if victim == 0:
		_empty_spot.rpc()
		return
	main._set_occupant.rpc(index, 0)
	_begin_catch(victim)


func _begin_catch(victim: int) -> void:
	if escaped.has(victim):
		_caught.rpc(victim)
		return
	pending_victim = victim
	pending_left = WINDOW + TOLERANCE
	if victim == bot_id:
		bot_dodge_in = 0.4 if randf() < 0.6 else -1.0
	_catch_started.rpc(victim)


func _try_dodge(id: int) -> void:
	if id != pending_victim or pending_left <= 0.0:
		return
	pending_victim = 0
	escaped[id] = true
	bot_has_goal = false
	_dodged.rpc(id)


# ---------- نتائج تصل للجميع ----------

@rpc("authority", "call_local", "reliable")
func _empty_spot() -> void:
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(1.0)
	_say("لا أحد هنا!", 1.0)


@rpc("authority", "call_local", "reliable")
func _catch_started(victim: int) -> void:
	for id in [victim, hunter_id]:
		var player = _player(id)
		if player != null:
			player.freeze(WINDOW + TOLERANCE)
	var lunger = _player(hunter_id)
	if lunger != null:
		lunger.act("Dodge_Forward", 0.6)
	if victim == _local_id():
		dodge_left = WINDOW
	_say("انقضاض!", 1.0)


@rpc("authority", "call_local", "reliable")
func _dodged(victim: int) -> void:
	dodge_left = 0.0
	dodges_by[victim] = dodges_by.get(victim, 0) + 1
	var player = _player(victim)
	if player != null:
		player.unfreeze()
		player.boost(BOOST)
		player.act("Unarmed_Melee_Attack_Punch_A", 0.6)
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(STUN)
		hunter.act("Hit_A", STUN)
	_say("صفعة! آآآه! 👋", 1.8)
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
	_say("تم القبض!")
	main.exit_button.visible = true


@rpc("authority", "call_local", "reliable")
func _finish(text: String) -> void:
	over = true
	message = text
	dodge_left = 0.0
	main.blindfold.visible = false
	main.exit_button.visible = true
	if multiplayer.is_server():
		main.rematch_button.visible = true
		multiplayer.multiplayer_peer.refuse_new_connections = false
	award()
	_show_board()


# ---------- المفاتيح والمناطق الآمنة ----------

func _victims() -> Array:
	var ids: Array = []
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id != hunter_id:
			ids.append(id)
	return ids


# المضيف: توزيع المفاتيح ثم مراقبة التقاطها والوصول للمناطق
func _update_goals() -> void:
	if wait_left <= 0.0 and not items_spawned:
		items_spawned = true
		var spots: Array = ITEM_POINTS.duplicate()
		spots.shuffle()
		var golden: int = randi() % ITEM_COUNT if randf() < GOLDEN_CHANCE else -1
		_spawn_items.rpc(spots.slice(0, ITEM_COUNT), golden)
	if not keys_spawned:
		if wait_left > 0.0 or time_left > round_length - KEY_DELAY:
			return
		keys_spawned = true
		var key_points: Array = KEY_POINTS.duplicate()
		key_points.shuffle()
		var victims: Array = _victims()
		_spawn_keys.rpc(key_points.slice(0, victims.size()))
		return
	for id in _victims():
		var player = _player(id)
		if is_done(id) or player.hidden_in != null or id == pending_victim:
			continue
		for i in items.size():
			if items[i] != null and _flat_distance(player.position, items[i].position) < PICK_DISTANCE:
				_item_taken.rpc(i, id)
		# في النهاية تظهر المنطقة حتى لمن لم يجد المفتاح
		if final_phase and not key_holders.has(id):
			key_holders[id] = true
			_assign_zone(id, player.position)
			if id != bot_id:
				_show_zone.rpc_id(id, zones[id])
		if not key_holders.has(id):
			for i in keys.size():
				if keys[i] != null and _flat_distance(player.position, keys[i].position) < PICK_DISTANCE:
					_assign_zone(id, keys[i].position)
					_key_taken.rpc(i, id)
					if id != bot_id:
						_show_zone.rpc_id(id, zones[id])
					break
		elif _flat_distance(player.position, zones[id]) < PICK_DISTANCE:
			_reached_safety.rpc(id)


# منطقة بعيدة مشياً عن المكان المعطى، وغير محجوزة للاعب آخر
func _assign_zone(id: int, from: Vector3) -> void:
	var far_enough: Array = []
	var farthest: Vector3 = ZONE_POINTS[0]
	var best: int = -1
	for point in ZONE_POINTS:
		if zones.values().has(point):
			continue
		var steps: int = main.world.walk_distance(from, point)
		if steps >= MIN_ZONE_WALK:
			far_enough.append(point)
		if steps > best:
			best = steps
			farthest = point
	zones[id] = far_enough.pick_random() if far_enough.size() > 0 else farthest


func _check_end() -> void:
	var victims: Array = _victims()
	for id in victims:
		if not is_done(id):
			return
	_finish.rpc(_result_text())


func _result_text() -> String:
	var victims: Array = _victims()
	var survivors: int = 0
	for id in victims:
		if safe.has(id):
			survivors += 1
	if survivors == 0:
		return "فاز الصياد!"
	if survivors == victims.size():
		return "نجت الضحية!"
	return "انتهت الجولة: نجا " + str(survivors) + " من " + str(victims.size())


# آخر 30 ثانية: إنذار وإضاءة حمراء
func _start_final() -> void:
	final_phase = true
	for lamp in main.world.lamps:
		lamp.light_color = Color(1.0, 0.1, 0.1)
	main.senses.sting.play()
	_say("آخر 30 ثانية!", 2.5)


@rpc("authority", "call_local", "reliable")
func _spawn_items(points: Array, golden: int) -> void:
	golden_index = golden
	for i in points.size():
		var item := Node3D.new()
		item.position = points[i]
		if i == golden:
			# تمثال القط الذهبي
			var gold := _glow(Color(1.0, 0.75, 0.0))
			_part(item, SphereMesh.new(), Vector3(0.3, 0.36, 0.3), Vector3(0, 0.45, 0), gold)
			_part(item, SphereMesh.new(), Vector3(0.24, 0.22, 0.22), Vector3(0, 0.72, 0), gold)
			for x in [-0.08, 0.08]:
				var ear := PrismMesh.new()
				ear.size = Vector3(0.09, 0.12, 0.05)
				_part(item, ear, Vector3.ONE, Vector3(x, 0.87, 0), gold)
		else:
			var gem := _glow(Color(0.3, 0.85, 1.0))
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.18, 0.18, 0.18)
			var node := _part(item, mesh, Vector3.ONE, Vector3(0, 0.6, 0), gem)
			node.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
		item.visible = _local_id() != hunter_id
		main.add_child(item)
		items.append(item)


# الكرة الافتراضية قطرها متر، فيكون المقياس هو الحجم المطلوب
func _part(parent: Node3D, mesh: PrimitiveMesh, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.material = material
	node.mesh = mesh
	node.scale = size
	node.position = pos
	parent.add_child(node)
	return node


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
			_say("وجدت القط الذهبي! 🐈", 2.5)
		else:
			_say("+1 غرض", 1.2)


# ---------- النقاط والمكافآت ----------

# نقاط لاعب في هذه الجولة مع تفصيلها
func _score(id: int) -> Dictionary:
	var lines: Array = []
	var total: int = 0
	if id == hunter_id:
		total = catches * 25
		lines.append("القبض: " + str(catches) + " × 25")
		if catches > 0 and safe.is_empty():
			total += 20
			lines.append("لم ينجُ أحد: +20")
	else:
		var escaped_safely: bool = safe.has(id)
		var loot: int = items_by.get(id, 0) * 10 + golden_by.get(id, 0) * 20
		if escaped_safely:
			total += 30
			lines.append("الوصول للأمان: +30")
		else:
			loot = loot / 2
		if loot > 0:
			lines.append("الأغراض: +" + str(loot) + ("" if escaped_safely else " (النصف)"))
		var dodge_points: int = dodges_by.get(id, 0) * 5
		if dodge_points > 0:
			lines.append("الإفلات: +" + str(dodge_points))
		total += loot + dodge_points
	return {"total": total, "lines": lines}


# حفظ نقاطي في ملفي الشخصي
func award() -> void:
	var id: int = _local_id()
	if awarded or not active or _player(id) == null:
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
		data["golden"] += golden_by.get(id, 0)
	data["points"] += total
	data["coins"] += total / 10
	data["rounds"] += 1
	Profile.save_data(data)


# لوحة المباراة بعد كل جولة
func _show_board() -> void:
	var ids: Array = []
	match_over = true
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		ids.append(id)
		totals[id] = totals.get(id, 0) + _score(id)["total"]
		if not hunted.has(id):
			match_over = false
	ids.sort_custom(func(a, b): return totals[a] > totals[b])

	var mine: Dictionary = _score(_local_id())
	var lines: Array = []
	if match_over:
		lines.append("انتهت المباراة!")
	else:
		lines.append("الجولة " + str(hunted.size()) + " من " + str(ids.size()))
	lines.append("جولتك: " + str(mine["total"]) + " نقطة")
	lines.append("  |  ".join(mine["lines"]))
	lines.append("")
	for i in ids.size():
		lines.append(str(i + 1) + ". " + main.name_of(ids[i]) + " — " + str(totals[ids[i]]))
	if match_over and ids.size() > 1:
		lines.append("")
		if totals[ids[0]] == totals[ids[1]]:
			lines.append("تعادل!")
		else:
			lines.append("الفائز: " + main.name_of(ids[0]) + " 🏆")
	main.show_results("\n".join(lines))
	main.rematch_button.text = "مباراة جديدة" if match_over else "الجولة التالية (تبديل الأدوار)"


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


@rpc("authority", "call_local", "reliable")
func _spawn_keys(points: Array) -> void:
	for point in points:
		var key := Node3D.new()
		key.position = point
		# حلقة وساق وسن
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.09
		torus.outer_radius = 0.17
		torus.material = _glow(Color(1.0, 0.85, 0.1))
		ring.mesh = torus
		ring.rotation.x = PI / 2.0
		ring.position.y = 0.95
		key.add_child(ring)
		for part in [[Vector3(0.07, 0.35, 0.07), Vector3(0, 0.62, 0)], [Vector3(0.14, 0.07, 0.07), Vector3(0.09, 0.5, 0)]]:
			var mesh := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = part[0]
			box.material = torus.material
			mesh.mesh = box
			mesh.position = part[1]
			key.add_child(mesh)
		key.visible = _local_id() != hunter_id
		main.add_child(key)
		keys.append(key)
	if _local_id() == hunter_id:
		_say("ظهرت المفاتيح! سيخرجون للبحث عنها", 3.0)
	else:
		_say("ظهرت المفاتيح!")


@rpc("authority", "call_local", "reliable")
func _key_taken(index: int, victim: int) -> void:
	key_holders[victim] = true
	if keys[index] != null:
		keys[index].queue_free()
		keys[index] = null
	if victim == _local_id():
		_say("ظهرت منطقتك الآمنة!")


# يصل لصاحب المنطقة فقط
@rpc("authority", "call_local", "reliable")
func _show_zone(pos: Vector3) -> void:
	my_zone = Node3D.new()
	my_zone.position = pos
	for part in [[0.8, 0.05, 0.03, 0.8], [0.25, 3.0, 1.5, 0.3]]:
		var mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = part[0]
		cylinder.bottom_radius = part[0]
		cylinder.height = part[1]
		cylinder.material = _glow(Color(0.2, 1.0, 0.4, part[3]))
		mesh.mesh = cylinder
		mesh.position.y = part[2]
		my_zone.add_child(mesh)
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
	_say("وصلت ضحية إلى الأمان!")
	main.exit_button.visible = true


# ---------- الخصم الآلي (عند المضيف) ----------

# الخصم الآلي يتبع أقصر طريق على الخريطة
func _steer(bot, goal: Vector3) -> void:
	var target: Vector3 = main.world.next_step(bot.position, goal)
	var offset: Vector3 = target - bot.position
	offset.y = 0.0
	bot.bot_direction = offset.normalized() if offset.length() > 0.15 else Vector3.ZERO


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _bot_update() -> void:
	var bot = _player(bot_id)
	if bot == null or is_done(bot_id):
		return
	bot.bot_direction = Vector3.ZERO
	if bot_id == hunter_id:
		_bot_hunt(bot)
	else:
		_bot_hide(bot)


func _bot_hunt(bot) -> void:
	if wait_left > 0.0 or bot.is_frozen():
		return
	if _catch_target(CATCH_DISTANCE - 0.2) != 0:
		_try_catch(bot_id)
		return
	for player in main.players.get_children():
		if player != bot and player.hidden_in == null and not is_done(int(str(player.name))) and sees(bot, player):
			bot_last_seen = player.position
			bot_chasing = true
			_steer(bot, player.position)
			return
	if not bot_chasing and listen_cooldown <= 0.0:
		_try_listen(bot_id)
		return
	# فقد أثره: يذهب إلى آخر مكان رآه فيه
	if bot_chasing:
		if _flat_distance(bot.position, bot_last_seen) < 0.8:
			bot_chasing = false
		else:
			_steer(bot, bot_last_seen)
			return
	# لا يرى أحداً: يجول ويفحص المخابئ
	if not bot_has_goal:
		if bot_points.is_empty():
			bot_points = SEARCH_POINTS.duplicate()
			for spot in main.spots:
				bot_points.append(spot.entry_point)
			bot_points.shuffle()
		bot_goal = bot_points.pop_back()
		bot_has_goal = true
	if _flat_distance(bot.position, bot_goal) < 0.5:
		bot_has_goal = false
		if _spot_near(bot.position, main.REACH) != -1:
			_try_inspect(bot_id)
	else:
		_steer(bot, bot_goal)


func _bot_hide(bot) -> void:
	# بعد ظهور المفاتيح يغادر مخبأه بقليل
	if keys_spawned and bot.hidden_in != null:
		bot_leave_in -= get_process_delta_time()
		if bot_leave_in <= 0.0:
			main._set_occupant.rpc(main._spot_of(bot_id), 0)
			bot_has_goal = false
		return
	if bot.hidden_in != null or bot.is_frozen():
		return
	if keys_spawned:
		if key_holders.has(bot_id):
			_steer(bot, zones[bot_id])
			return
		for key in keys:
			if key != null:
				_steer(bot, key.position)
				return
	var hunter = _player(hunter_id)
	bot.is_crouching = bot.position.distance_to(hunter.position) < 7.0 and not escaped.has(bot_id)
	if escaped.has(bot_id):
		# يهرب إلى الطرف البعيد عن الصياد
		var far: Vector3 = SEARCH_POINTS[0]
		for point in SEARCH_POINTS:
			if hunter.position.distance_to(point) > hunter.position.distance_to(far):
				far = point
		_steer(bot, far)
		return
	if not bot_has_goal:
		bot_goal = main.spots[randi() % main.spots.size()].entry_point
		bot_has_goal = true
	if _flat_distance(bot.position, bot_goal) < 0.5:
		var index: int = _spot_near(bot.position, main.REACH)
		if index != -1 and main.spots[index].occupant == 0:
			main._set_occupant.rpc(index, bot_id)
	else:
		_steer(bot, bot_goal)
