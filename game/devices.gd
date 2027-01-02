extends Node
# المولدات والمنطقة الآمنة المشتركة، في الخرائط التي فيها generators
# المضيف يحكم: من يشغّل، ومن يخرّب، ومتى تفتح المنطقة وأين. والبقية تعرض ما يصلها

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Markers = preload("res://game/markers.gd")

const DORMANT: int = 0    # موقع لم يظهر بعد
const OFF: int = 1        # ينتظر التشغيل
const ON: int = 2
const DEAD: int = 3       # خرّبه الصياد

var game                               # game/round.gd
var active: bool = false               # بدأت مرحلة المولدات
var sites: Array = []                  # أماكن كل المولدات الممكنة
var states: Array = []
var progress: Array = []
var busy: Array = []                   # من يُعمل عليه الآن
var need: int = 0
var zone_open: bool = false
var zone_pos := Vector3.ZERO
var zone_left: float = 0.0             # حتى تُغلق أو حتى تفتح
var cooldown: float = 0.0              # مهلة الصياد قبل تخريب آخر

# عند المضيف
var holding: Dictionary = {}           # من يضغط الآن
var _sabotage: float = 0.0
var _sync_in: float = 0.0

var _nodes: Array = []                 # مجسمات المولدات
var _sent: bool = false                # آخر ما أرسلناه للمضيف
var _seen: Array = []                  # آخر ما عُرض، فالمضيف يغيّر القيم قبل أن تصله
var _seen_open: bool = false
var _hum_in: float = 0.0
var _hum: AudioStreamPlayer


func _ready() -> void:
	_hum = AudioStreamPlayer.new()
	_hum.stream = load("res://sounds/thud.ogg")
	_hum.pitch_scale = 0.75
	add_child(_hum)


func used() -> bool:
	return game.main.world.data.has("generators")


func reset() -> void:
	active = false
	for node in _nodes:
		node.queue_free()
	_nodes.clear()
	sites.clear()
	states.clear()
	progress.clear()
	busy.clear()
	holding.clear()
	need = 0
	zone_open = false
	zone_left = 0.0
	cooldown = 0.0
	_sabotage = 0.0
	_sent = false
	_seen.clear()
	_seen_open = false


func count_on() -> int:
	return states.count(ON)


# ---------- ما يفعله زر اللاعب ----------

# رقم مولد قريب يمكن العمل عليه، أو -1
func near(player, hunting: bool) -> int:
	if not active or (hunting and cooldown > 0.0):
		return -1
	var wanted: int = ON if hunting else OFF
	for i in sites.size():
		if states[i] == wanted and _flat(player.position, sites[i]) <= Balance.GEN_REACH:
			return i
	return -1


# تقدم ما يعمل عليه هذا اللاعب، من 0 إلى 1
func progress_of(player) -> float:
	var index: int = near(player, int(str(player.name)) == game.hunter_id)
	return progress[index] if index != -1 else 0.0


func set_holding(value: bool) -> void:
	if value != _sent:
		_sent = value
		_hold.rpc_id(1, value)


@rpc("any_peer", "call_local", "reliable")
func _hold(value: bool) -> void:
	if multiplayer.is_server():
		holding[multiplayer.get_remote_sender_id()] = value


# ---------- المضيف ----------

func update(delta: float) -> void:
	if not active:
		if game.wait_left > 0.0 or game.time_left > game.round_length - Balance.GEN_DELAY:
			return
		_start()
		return
	cooldown = maxf(cooldown - delta, 0.0)
	_work(delta)
	_update_zone(delta)
	for id in game.bots:
		holding.erase(id)       # الآلي يعيد الضغط كل إطار
	_sync_in -= delta
	if _sync_in <= 0.0:
		_send()


func _start() -> void:
	var points: Array = game.main.world.data["generators"]
	var order: Array = range(points.size())
	order.shuffle()
	var initial: Array = []
	initial.resize(points.size())
	initial.fill(DORMANT)
	var count: int = mini(Balance.generators_needed(game.victim_total), points.size())
	for i in count:
		initial[order[i]] = OFF
	game.open_goals()
	_begin.rpc(initial, count)
	zone_left = 0.0


func _work(delta: float) -> void:
	var worked: Array = []
	worked.resize(sites.size())
	worked.fill(false)
	var hunter_working: bool = false
	for player in game.main.players.get_children():
		var id: int = int(str(player.name))
		if not holding.get(id, false) or game.is_done(id) or player.hidden_in != null or id == game.pending_victim:
			continue
		var hunting: bool = id == game.hunter_id
		if hunting and (game.wait_left > 0.0 or player.is_frozen()):
			continue
		var index: int = near(player, hunting)
		if index == -1:
			continue
		worked[index] = true
		if hunting:
			hunter_working = true
			_sabotage += delta / Balance.SAB_TIME
			if _sabotage >= 1.0:
				_break(index)
		else:
			progress[index] = minf(progress[index] + delta / Balance.GEN_TIME, 1.0)
			if progress[index] >= 1.0:
				states[index] = ON
				progress[index] = 0.0
				_sync_in = 0.0
	if not hunter_working:
		_sabotage = 0.0
	busy = worked


# المولد المخرَّب ينطفئ، ويظهر غيره في أبعد موقع لم يُستعمل
func _break(index: int) -> void:
	states[index] = DEAD
	cooldown = Balance.SAB_COOLDOWN
	_sabotage = 0.0
	var next: int = -1
	for i in sites.size():
		if states[i] == DORMANT and (next == -1 or _flat(sites[i], sites[index]) > _flat(sites[next], sites[index])):
			next = i
	if next == -1:      # نفدت المواقع: يعود المخرَّب نفسه للتشغيل
		next = index
	states[next] = OFF
	progress[next] = 0.0
	_sync_in = 0.0


# تفتح حين يكتمل العدد، وفي آخر الجولة على أي حال
func _update_zone(delta: float) -> void:
	zone_left = maxf(zone_left - delta, 0.0)
	if zone_left > 0.0:
		return
	if zone_open:
		zone_open = false
		zone_left = Balance.ZONE_CLOSED
		_sync_in = 0.0
	elif count_on() >= need or game.time_left <= Balance.GEN_FINAL:
		var points: Array = game.main.world.data["zone_points"].filter(func(p): return _flat(p, zone_pos) > 10.0)
		zone_pos = points.pick_random()
		zone_open = true
		zone_left = Balance.ZONE_OPEN
		_sync_in = 0.0


# هل وصل هذا اللاعب للمنطقة المفتوحة؟
func inside(pos: Vector3) -> bool:
	return zone_open and absf(pos.x - zone_pos.x) < Balance.ZONE_HALF.x and absf(pos.z - zone_pos.z) < Balance.ZONE_HALF.y


func _send() -> void:
	_sync_in = 0.2
	_sync.rpc(states, progress, busy, zone_open, zone_pos, zone_left, cooldown)


# ---------- ما يصل للجميع ----------

@rpc("authority", "call_local", "reliable")
func _begin(initial: Array, count: int) -> void:
	active = true
	need = count
	sites = game.main.world.data["generators"]
	states = initial.duplicate()
	progress.resize(sites.size())
	progress.fill(0.0)
	busy.resize(sites.size())
	busy.fill(false)
	for site in sites:
		var node: Node3D = Markers.make_generator()
		node.position = site
		game.main.add_child(node)
		_nodes.append(node)
	_seen = initial.duplicate()
	_show()
	game._say(Texts.GENERATORS_NOW if multiplayer.get_unique_id() != game.hunter_id else Texts.GENERATORS_HUNTER, 3.0)


@rpc("authority", "call_local", "reliable")
func _sync(new_states: Array, new_progress: Array, new_busy: Array, open: bool, pos: Vector3, left: float, wait: float) -> void:
	if not active:
		return
	var was_on: int = _seen.count(ON)
	var was_dead: int = _seen.count(DEAD)
	var was_open: bool = _seen_open
	var changed: bool = new_states != _seen
	_seen = new_states.duplicate()
	_seen_open = open
	states = new_states.duplicate()
	progress = new_progress.duplicate()
	busy = new_busy.duplicate()
	zone_open = open
	zone_pos = pos
	zone_left = left
	cooldown = wait
	if states.count(DEAD) > was_dead:
		game._say(Texts.GENERATOR_BROKEN, 2.5)
		game.main.senses.sting.play()
	elif count_on() > was_on:
		game._say(Texts.GENERATOR_ON % [count_on(), need], 2.0)
		game.main.senses.pickup.play()
	if changed:
		_show()
	_show_zone(was_open)


func _show() -> void:
	for i in _nodes.size():
		Markers.set_generator(_nodes[i], states[i])


# الصياد لا يرى المنطقة
func _show_zone(was_open: bool) -> void:
	var mine: bool = multiplayer.get_unique_id() != game.hunter_id and not game.is_done(multiplayer.get_unique_id())
	if zone_open and mine:
		if game.my_zone == null:
			game.my_zone = Markers.make_zone()
			game.main.add_child(game.my_zone)
			game._say(Texts.ZONE_OPENED, 2.5)
			game.main.senses.sting.play()
		game.my_zone.position = zone_pos
	elif game.my_zone != null:
		game.my_zone.queue_free()
		game.my_zone = null
		if was_open and mine:
			game._say(Texts.ZONE_SHUT, 2.0)


# سطر الحالة أعلى الشاشة
func note(hunting: bool) -> String:
	if not active:
		var left: float = game.time_left - (game.round_length - Balance.GEN_DELAY)
		return (Texts.SURVIVE_FIRST if not hunting else Texts.GENERATORS_SOON) % maxi(ceili(left), 0)
	if hunting:
		var text: String = Texts.GENERATORS_COUNT % [count_on(), need]
		return text + ("" if cooldown <= 0.0 else Texts.SABOTAGE_WAIT % ceili(cooldown))
	if zone_open:
		return Texts.ZONE_TIME % ceili(zone_left)
	if count_on() >= need or game.time_left <= Balance.GEN_FINAL:
		return Texts.ZONE_NEXT % ceili(zone_left)
	return Texts.RUN_GENERATORS % [count_on(), need]


# ---------- الصوت: الصياد يسمع المولد الذي يُشغَّل ----------

func _process(delta: float) -> void:
	_hum_in -= delta
	if not active or game.over or _hum_in > 0.0 or not game.main.touch.visible or multiplayer.get_unique_id() != game.hunter_id:
		return
	var hunter = game._player(game.hunter_id)
	if hunter == null:
		return
	var nearest: float = 1000.0
	for i in sites.size():
		if busy[i] and states[i] == OFF:
			nearest = minf(nearest, _flat(hunter.position, sites[i]))
	if nearest > Balance.GEN_HEARD:
		return
	_hum_in = 0.8
	_hum.volume_db = lerpf(0.0, -20.0, nearest / Balance.GEN_HEARD)
	_hum.play()


# ---------- الآليون ----------

# أقرب مولد ينتظر (أو يعمل، للصياد)، أو -1
func nearest(pos: Vector3, hunting: bool) -> int:
	var best: int = -1
	for i in sites.size():
		if states[i] == (ON if hunting else OFF) and (best == -1 or _flat(pos, sites[i]) < _flat(pos, sites[best])):
			best = i
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
