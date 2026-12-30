extends CanvasLayer
# ما يراه ويسمعه كل لاعب: رؤية الصياد، نبض القلب، الحواف الحمراء، أنفاس المختبئ

const NEAR: float = 9.0
const CLOSE: float = 5.0
const BREATH_DISTANCE: float = 3.5
const RATE: int = 22050

var main
var edges: Control
var danger: float = 0.0
var heart: AudioStreamPlayer
var sting: AudioStreamPlayer
var breath: AudioStreamPlayer
var slap: AudioStreamPlayer
var _beat_in: float = 0.0
var _breath_in: float = 0.0
var _sting_in: float = 0.0
var _was_lit: bool = false


func _ready() -> void:
	layer = 2
	edges = Control.new()
	edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edges.draw.connect(_draw_edges)
	add_child(edges)
	heart = _sound(_make_heart())
	sting = _sound(_make_sting())
	breath = _sound(_make_breath())
	slap = _sound(_make_slap())


func play_slap() -> void:
	slap.play()


func _process(delta: float) -> void:
	var game = main.game
	var new_danger: float = 0.0
	var my_id: int = multiplayer.get_unique_id() if main.touch.visible else 0
	var hunter = main.players.get_node_or_null(str(game.hunter_id))
	var playing: bool = game.active and not game.over and hunter != null
	_sting_in -= delta

	# الصياد لا يرى الضحية إلا في الضوء أو ملاصقة له
	for player in main.players.get_children():
		if player.character == null:
			continue
		var id: int = int(str(player.name))
		var shown: bool = true
		if playing and my_id == game.hunter_id and id != my_id and not game.is_done(id):
			shown = game.sees(hunter, player)
		player.character.visible = shown

	if playing and game.wait_left <= 0.0 and my_id != 0:
		if my_id == game.hunter_id:
			_listen_for_breath(delta, hunter)
		elif not game.is_done(my_id):
			new_danger = _warn(delta, hunter, main.players.get_node_or_null(str(my_id)))

	if not is_equal_approx(danger, new_danger):
		danger = new_danger
		edges.queue_redraw()


# تحذير متدرج للضحية، ويعيد شدة الحواف الحمراء
func _warn(delta: float, hunter, me) -> float:
	if me == null:
		return 0.0
	var distance: float = hunter.position.distance_to(me.position)
	var lit: bool = me.hidden_in == null and main.game.sees(hunter, me)
	if lit and not _was_lit and _sting_in <= 0.0:
		_sting_in = 4.0
		sting.play()
		main.game._say("رآك!", 1.2)
		Input.vibrate_handheld(200)
	_was_lit = lit
	if distance > NEAR and not lit:
		return 0.0
	var close: bool = distance <= CLOSE or lit
	_beat_in -= delta
	if _beat_in <= 0.0:
		_beat_in = 0.5 if close else 1.0
		heart.play()
		Input.vibrate_handheld(70 if close else 35)
	if lit:
		return 0.55
	return 0.3 if close else 0.0


# تلميح متقطع بلا اتجاه
func _listen_for_breath(delta: float, hunter) -> void:
	_breath_in -= delta
	if _breath_in > 0.0:
		return
	for player in main.players.get_children():
		if player.hidden_in != null and hunter.position.distance_to(player.position) <= BREATH_DISTANCE:
			_breath_in = randf_range(4.0, 7.0)
			breath.play()
			main.game._say("تسمع نَفَساً قريباً...", 1.5)
			return


func _draw_edges() -> void:
	if danger <= 0.0:
		return
	for i in 8:
		var inset: float = i * 12.0
		var color := Color(0.9, 0.0, 0.0, danger * (1.0 - i / 8.0))
		edges.draw_rect(Rect2(Vector2(inset, inset), edges.size - Vector2(inset, inset) * 2.0), color, false, 12.0)


# ---------- أصوات مصنوعة بالكود ----------

func _sound(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	return player


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


func _make_heart() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.4))
	for i in samples.size():
		var t: float = float(i) / RATE
		var value: float = sin(TAU * 70.0 * t) * exp(-t * 25.0)
		if t > 0.18:
			value += sin(TAU * 60.0 * (t - 0.18)) * exp(-(t - 0.18) * 25.0) * 0.7
		samples[i] = value
	return _wav(samples)


func _make_sting() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.5))
	var phase: float = 0.0
	for i in samples.size():
		var t: float = float(i) / RATE
		phase += (400.0 + 1000.0 * t) / RATE
		samples[i] = (fmod(phase, 1.0) * 2.0 - 1.0) * 0.4 * (1.0 - t * 2.0)
	return _wav(samples)


func _make_breath() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 1.4))
	var smooth: float = 0.0
	for i in samples.size():
		var t: float = float(i) / RATE
		smooth = lerpf(smooth, randf_range(-1.0, 1.0), 0.12)
		samples[i] = smooth * absf(sin(PI * t / 0.7)) * 0.9
	return _wav(samples)


func _make_slap() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.15))
	for i in samples.size():
		var t: float = float(i) / RATE
		samples[i] = randf_range(-1.0, 1.0) * exp(-t * 35.0)
	return _wav(samples)
