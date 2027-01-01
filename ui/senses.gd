extends CanvasLayer
# ما يراه ويسمعه كل لاعب: رؤية الصياد، نبض القلب، الحواف الحمراء، أنفاس المختبئ

const Texts = preload("res://config/texts.gd")
const Settings = preload("res://data/settings.gd")
const NEAR: float = 9.0
const CLOSE: float = 5.0
const BREATH_DISTANCE: float = 3.5
const SENSE_DISTANCE: float = 5.0

var main
var edges: Control
var danger: float = 0.0
var heart: AudioStreamPlayer
var sting: AudioStreamPlayer
var breath: AudioStreamPlayer
var slap: AudioStreamPlayer
var beat: AudioStreamPlayer
var pickup: AudioStreamPlayer
var hint: Label
var _second_beat_in: float = -1.0
var _hint_left: float = 0.0
var _dark: bool = false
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
	# دقة القلب: ضربتان مكتومتان من تسجيل حقيقي
	heart = _sound("thud", 0.42, -7.0)
	beat = _sound("thud", 0.38, -11.0)
	_muffle([heart, beat])
	pickup = _sound("bell", 2.2, -8.0)
	sting = _sound("bell", 0.6, 0.0)
	breath = _sound("breath", 1.0, 4.0)
	slap = _sound("slap", 1.0, 4.0)

	hint = Label.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 150
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 46)
	hint.add_theme_color_override("font_color", Color(1.0, 0.8, 0.1))
	hint.visible = false
	add_child(hint)


func play_slap() -> void:
	slap.play()


func _process(delta: float) -> void:
	var game = main.game
	var new_danger: float = 0.0
	var my_id: int = multiplayer.get_unique_id() if main.touch.visible else 0
	var hunter = main.players.get_node_or_null(str(game.hunter_id))
	var playing: bool = game.active and not game.over and hunter != null
	_sting_in -= delta
	_hint_left -= delta
	hint.visible = _hint_left > 0.0 and playing
	_set_darkness(playing and my_id != 0 and my_id == game.hunter_id)
	if _second_beat_in >= 0.0:
		_second_beat_in -= delta
		if _second_beat_in < 0.0:
			beat.play()

	# الصياد لا يرى الضحية إلا في الضوء أو ملاصقة له
	for player in main.players.get_children():
		if player.character == null:
			continue
		var id: int = int(str(player.name))
		var shown: bool = true
		if playing and my_id == game.hunter_id and id != my_id and not game.is_done(id):
			shown = game.sees(hunter, player)
		player.character.visible = shown
		var tagged: bool = playing and my_id != game.hunter_id and id != my_id and id != game.hunter_id and player.hidden_in == null and not game.is_done(id)
		player.tag.visible = tagged
		if tagged:
			player.tag.text = main.name_of(id)
			player.tag.position.y = 1.2 if player.is_crouching else 1.8

	if playing and game.wait_left <= 0.0 and my_id != 0:
		if my_id == game.hunter_id:
			_sense_targets(delta, hunter)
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
		main.game._say(Texts.HE_SAW_YOU, 1.2)
		Settings.vibrate(200)
	_was_lit = lit
	if distance > NEAR and not lit:
		return 0.0
	var close: bool = distance <= CLOSE or lit
	_beat_in -= delta
	if _beat_in <= 0.0:
		_beat_in = 0.75 if close else 1.3
		heart.play()
		_second_beat_in = 0.18
		Settings.vibrate(70 if close else 35)
	if lit:
		return 0.55
	return 0.3 if close else 0.0


# تنبيه متقطع بلا اتجاه لمن هو قريب ولا يراه
func _sense_targets(delta: float, hunter) -> void:
	_breath_in -= delta
	if _breath_in > 0.0:
		return
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id == main.game.hunter_id or main.game.is_done(id):
			continue
		if hunter.position.distance_to(player.position) > SENSE_DISTANCE:
			continue
		if player.hidden_in == null and (player.is_crouching or main.game.sees(hunter, player)):
			continue   # المنحني صامت فلا تنبيه
		_breath_in = 3.5
		_hint_left = 1.8
		if player.hidden_in != null:
			breath.play()
			hint.text = Texts.BREATH_NEAR
		else:
			hint.text = Texts.TARGET_NEAR
		Settings.vibrate(60)
		return


func _draw_edges() -> void:
	if danger <= 0.0:
		return
	for i in 8:
		var inset: float = i * 12.0
		var color := Color(0.9, 0.0, 0.0, danger * (1.0 - i / 8.0))
		edges.draw_rect(Rect2(Vector2(inset, inset), edges.size - Vector2(inset, inset) * 2.0), color, false, 12.0)


# ---------- أصوات مسجلة (CC0) ----------

func _sound(file: String, pitch: float = 1.0, volume: float = 0.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://sounds/" + file + ".ogg")
	player.pitch_scale = pitch
	player.volume_db = volume
	add_child(player)
	return player


# قناة صوت خاصة تقطع الترددات العالية
func _muffle(players: Array) -> void:
	if AudioServer.get_bus_index("Heart") == -1:
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, "Heart")
		var filter := AudioEffectLowPassFilter.new()
		filter.cutoff_hz = 220.0
		AudioServer.add_bus_effect(index, filter)
	for player in players:
		player.bus = "Heart"


# في الظلام لا يبقى للصياد إلا مصباحه
func _set_darkness(dark: bool) -> void:
	if dark == _dark:
		return
	_dark = dark
	main.world.environment.ambient_light_energy = 0.05 if dark else 0.45
	for lamp in main.world.lamps:
		lamp.light_energy = 0.08 if dark else 0.75
	if main.world.decor != null:
		main.world.decor.set_dark(dark)
