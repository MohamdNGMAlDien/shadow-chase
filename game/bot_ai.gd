extends RefCounted
# اللاعبون الآليون (عند المضيف): يستعملون قواعد الجولة نفسها التي يستعملها البشر

const Balance = preload("res://config/balance.gd")

var game                            # game/round.gd
var dodge_in: float = -1.0
var brains: Dictionary = {}         # حالة كل ضحية آلية
# الصياد الآلي
var points: Array = []
var goal: Vector3 = Vector3.ZERO
var has_goal: bool = false
var last_seen: Vector3 = Vector3.ZERO
var chasing: bool = false


func reset() -> void:
	dodge_in = -1.0
	brains.clear()
	points.clear()
	has_goal = false
	chasing = false


# ---------- أحداث من الجولة ----------

func on_catch_started(victim: int) -> void:
	dodge_in = 0.4 if randf() < game.tune("bot_dodge", 0.6) else -1.0


func on_dodged(victim: int) -> void:
	brains.erase(victim)


func tick_dodge(delta: float) -> void:
	if dodge_in < 0.0:
		return
	dodge_in -= delta
	if dodge_in < 0.0:
		game._try_dodge(game.pending_victim)


# الصياد الآلي يتجه إلى أقرب من ظهر له في الإنصات
func on_reveal() -> void:
	var bot = game._player(game.hunter_id)
	var best: float = 1000.0
	for player in game.main.players.get_children():
		var id: int = int(str(player.name))
		if id == game.hunter_id or game.is_done(id) or player.hidden_in != null:
			continue
		var distance: float = bot.position.distance_to(player.position)
		if distance < best:
			best = distance
			last_seen = player.position
			chasing = true


# ---------- كل إطار ----------

func update() -> void:
	for id in game.bots:
		var bot = game._player(id)
		if bot == null or game.is_done(id):
			continue
		bot.bot_direction = Vector3.ZERO
		if id == game.hunter_id:
			_hunt(bot)
		else:
			_hide(bot, id)


# يتبع أقصر طريق على الخريطة
func _steer(bot, target: Vector3) -> void:
	var next: Vector3 = game.main.world.next_step(bot.position, target)
	var offset: Vector3 = next - bot.position
	offset.y = 0.0
	bot.bot_direction = offset.normalized() if offset.length() > 0.15 else Vector3.ZERO


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _hunt(bot) -> void:
	if game.wait_left > 0.0 or bot.is_frozen():
		return
	if game._catch_target(Balance.CATCH_DISTANCE - 0.2) != 0:
		game._try_catch(game.hunter_id)
		return
	# يطارد أقرب من يراه
	var target = null
	for player in game.main.players.get_children():
		if player != bot and player.hidden_in == null and not game.is_done(int(str(player.name))) \
				and bot.position.distance_to(player.position) <= game.tune("sight", Balance.VIEW_RANGE) and game.sees(bot, player):
			if target == null or bot.position.distance_to(player.position) < bot.position.distance_to(target.position):
				target = player
	if target != null:
		last_seen = target.position
		chasing = true
		_steer(bot, target.position)
		return
	if not chasing and game.listen_cooldown <= 0.0:
		game._try_listen(game.hunter_id)
		return
	# فقد أثره: يذهب إلى آخر مكان رآه فيه
	if chasing:
		if _flat_distance(bot.position, last_seen) < 0.8:
			chasing = false
		else:
			_steer(bot, last_seen)
			return
	# مولد يعمل وانتهت مهلته: يذهب ليخرّبه
	if game.devices.active and game.devices.cooldown <= 0.0:
		var index: int = game.devices.nearest(bot.position, true)
		if index != -1:
			_operate(bot, game.hunter_id, game.devices.sites[index])
			return
	# لا يرى أحداً: يجول ويفحص المخابئ
	if not has_goal:
		if points.is_empty():
			points = game.main.world.data["search_points"].duplicate()
			for spot in game.main.hideouts.spots:
				points.append(spot.entry_point)
			points.shuffle()
		goal = points.pop_back()
		has_goal = true
	if _flat_distance(bot.position, goal) < 0.5:
		has_goal = false
		if game.main.hideouts.spot_near(bot.position, Balance.REACH) != -1:
			game._try_inspect(game.hunter_id)
	else:
		_steer(bot, goal)


# يقف عند المولد ويضغط
func _operate(bot, id: int, site: Vector3) -> void:
	if _flat_distance(bot.position, site) < Balance.GEN_REACH - 0.3:
		game.devices.holding[id] = true
		bot.is_crouching = false
	else:
		_steer(bot, site)


# لكل ضحية آلية قرارها: أغلبهم في المخابئ، والباقون منحنون خلف الأثاث
func _brain(id: int) -> Dictionary:
	if not brains.has(id):
		var use_spot: bool = randf() < 0.7
		var place: Vector3 = game.main.world.data["item_points"].pick_random()
		if use_spot:
			var free: Array = []
			var taken: Array = []
			for other in brains.values():
				taken.append(other["goal"])
			for spot in game.main.hideouts.spots:
				if spot.occupant == 0 and not taken.has(spot.entry_point):
					free.append(spot.entry_point)
			if free.is_empty():
				use_spot = false
			else:
				place = free.pick_random()
		brains[id] = {"goal": place, "spot": use_spot, "leave_in": randf_range(1.0, 8.0)}
	return brains[id]


func _hide(bot, id: int) -> void:
	var brain: Dictionary = _brain(id)
	var hideouts = game.main.hideouts
	# بعد ظهور المفاتيح يغادر مخبأه، وكلٌّ في وقته
	if bot.hidden_in != null:
		if game.keys_spawned:
			brain["leave_in"] -= game.get_process_delta_time()
			if brain["leave_in"] <= 0.0:
				hideouts.set_occupant.rpc(hideouts.spot_of(id), 0)
		return
	if bot.is_frozen():
		return
	var hunter = game._player(game.hunter_id)
	bot.is_crouching = bot.position.distance_to(hunter.position) < 7.0 and not game.escaped.has(id)
	if game.keys_spawned:
		var devices = game.devices
		if devices.active:
			if devices.zone_open:
				_steer(bot, devices.zone_pos)
				return
			var index: int = devices.nearest(bot.position, false)
			if index != -1:
				_operate(bot, id, devices.sites[index])
				return
		if game.zones.has(id):
			_steer(bot, game.zones[id])
			return
		# أقرب مفتاح إليه
		var best = null
		for key in (game.keys if not game.key_holders.has(id) else []):
			if key != null and (best == null or _flat_distance(bot.position, key.position) < _flat_distance(bot.position, best.position)):
				best = key
		if best != null:
			_steer(bot, best.position)
			return
	if game.escaped.has(id):
		# يهرب إلى الطرف البعيد عن الصياد
		var far: Vector3 = game.main.world.data["search_points"][0]
		for point in game.main.world.data["search_points"]:
			if hunter.position.distance_to(point) > hunter.position.distance_to(far):
				far = point
		_steer(bot, far)
		return
	if _flat_distance(bot.position, brain["goal"]) < 0.5:
		if brain["spot"]:
			var index: int = hideouts.spot_near(bot.position, Balance.REACH)
			if index != -1 and hideouts.spots[index].occupant == 0:
				hideouts.set_occupant.rpc(index, id)
			else:
				brains.erase(id)
		else:
			bot.is_crouching = true
	else:
		_steer(bot, brain["goal"])
