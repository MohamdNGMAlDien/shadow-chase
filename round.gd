extends Node
# منطق الجولة: المضيف هو الحكم. ويشمل الخصم الآلي للتجربة الفردية

const ROUND_SECONDS: float = 60.0   # مؤقت إلى أن نضيف المناطق الآمنة
const WINDOW: float = 0.8           # مهلة زر «تم كشفك!»
const TOLERANCE: float = 0.15       # سماحية تأخر الشبكة
const CATCH_DISTANCE: float = 1.5
const STUN: float = 1.5
const BOOST: float = 2.0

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

# عند المضيف فقط
var pending_victim: int = 0
var pending_left: float = 0.0
var escaped: Dictionary = {}

# الخصم الآلي
var bot_dodge_in: float = -1.0
var bot_points: Array = []
var bot_goal: Vector3 = Vector3.ZERO
var bot_has_goal: bool = false


func _player(id: int):
	return main.players.get_node_or_null(str(id))


func _local_id() -> int:
	return multiplayer.get_unique_id()


func _say(text: String, seconds: float = 2.0) -> void:
	message = text
	message_left = seconds


@rpc("authority", "call_local", "reliable")
func start_round(hunter: int, delay: float) -> void:
	active = true
	over = false
	hunter_id = hunter
	wait_left = delay
	time_left = ROUND_SECONDS
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		player.reset_to(Vector3((id % 3 - 1) * 1.0, 0.1, 9.0))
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
		if multiplayer.is_server():
			_host_update(delta)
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
	main.status.text = text


func _host_update(delta: float) -> void:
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
		_finish.rpc("انتهى الوقت: نجت الضحية!")
	if bot_id != 0 and not over:
		_bot_update()


# ---------- الزر ----------

func action_text(player) -> String:
	var id: int = _local_id()
	if over or caught.has(id):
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


func _can_see(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP, to + Vector3.UP, 1)
	return main.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _catch_target(distance: float) -> int:
	var hunter = _player(hunter_id)
	if hunter == null:
		return 0
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id == hunter_id or caught.has(id) or player.hidden_in != null:
			continue
		if hunter.position.distance_to(player.position) <= distance and _can_see(hunter.position, player.position):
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
	if victim == _local_id():
		dodge_left = WINDOW
	_say("انقضاض!", 1.0)


@rpc("authority", "call_local", "reliable")
func _dodged(victim: int) -> void:
	dodge_left = 0.0
	var player = _player(victim)
	if player != null:
		player.unfreeze()
		player.boost(BOOST)
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.freeze(STUN)
		hunter.wobble()
	_say("صفعة! آآآه! 👋", 1.8)


@rpc("authority", "call_local", "reliable")
func _caught(victim: int) -> void:
	dodge_left = 0.0
	caught[victim] = true
	var player = _player(victim)
	if player != null:
		player.set_caught()
	var hunter = _player(hunter_id)
	if hunter != null:
		hunter.unfreeze()
	_say("تم القبض!")
	main.exit_button.visible = true
	if multiplayer.is_server():
		for other in main.players.get_children():
			var id: int = int(str(other.name))
			if id != hunter_id and not caught.has(id):
				return
		_finish.rpc("فاز الصياد!")


@rpc("authority", "call_local", "reliable")
func _finish(text: String) -> void:
	over = true
	message = text
	dodge_left = 0.0
	main.blindfold.visible = false
	main.exit_button.visible = true


# ---------- الخصم الآلي (عند المضيف) ----------

# يمشي في منتصف الممر ثم يتجه للهدف
func _steer(bot, goal: Vector3) -> void:
	var target: Vector3 = goal
	if absf(bot.position.z - goal.z) > 0.6:
		if absf(bot.position.x) > 0.3:
			target = Vector3(0, 0, bot.position.z)
		else:
			target = Vector3(0, 0, goal.z)
	var offset: Vector3 = target - bot.position
	offset.y = 0.0
	bot.bot_direction = offset.normalized() if offset.length() > 0.15 else Vector3.ZERO


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _bot_update() -> void:
	var bot = _player(bot_id)
	if bot == null or caught.has(bot_id):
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
		if player != bot and player.hidden_in == null and bot.position.distance_to(player.position) < 10.0 and _can_see(bot.position, player.position):
			_steer(bot, player.position)
			return
	# لا يرى أحداً: يجول ويفحص المخابئ
	if not bot_has_goal:
		if bot_points.is_empty():
			bot_points = [Vector3(0, 0, -9), Vector3(0, 0, 8)]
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
	if bot.hidden_in != null or bot.is_frozen():
		return
	var hunter = _player(hunter_id)
	if escaped.has(bot_id):
		# يهرب إلى الطرف البعيد عن الصياد
		var far_z: float = -9.5 if hunter.position.z > bot.position.z else 9.5
		_steer(bot, Vector3(0, 0, far_z))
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
