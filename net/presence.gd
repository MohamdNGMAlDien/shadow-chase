extends CanvasLayer
# متانة الاتصال: نبضة بين المضيف واللاعبين. من انقطع صوته (مكالمة أو شبكة)
# تتوقف الجولة لانتظاره، ثم تُستأنف. المضيف هو من يقرر ويرسل الوقت الصحيح

const Texts = preload("res://config/texts.gd")
const Balance = preload("res://config/balance.gd")
const Style = preload("res://ui/style.gd")

var main
var paused: bool = false
var mute: bool = false              # للاختبار: يحاكي لاعباً خرج من اللعبة مؤقتاً
var _missing: int = 0               # من ننتظره، حسب المضيف
var _seen: Dictionary = {}          # متى وصلت آخر نبضة من كل لاعب
var _waited: Dictionary = {}        # كم انتظرنا كل لاعب في هذه الجولة
var _host_seen: int = 0
var _send_in: float = 0.0
var _last_frame: int = 0
var _overlay: ColorRect
var _text: Label


func _ready() -> void:
	layer = 6
	_overlay = ColorRect.new()
	_overlay.color = Color(Style.NIGHT, 0.82)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	center.add_child(box)
	_text = Style.label("", 40, Style.LAMP, true)
	box.add_child(_text)
	var leave := Button.new()
	leave.text = Texts.LEAVE_GAME
	leave.custom_minimum_size = Vector2(420, 84)
	Style.button(leave, "card", 30)
	leave.pressed.connect(func() -> void: main._leave_game())
	box.add_child(leave)


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	# إن كنا نحن من توقف فلا نلوم الآخرين
	if now - _last_frame > 1000:
		_forget(now)
	_last_frame = now

	if not _online():
		_show(0, false)
		_forget(now)
		return
	var game = main.game
	var running: bool = game.active and not game.over
	if not running:
		_waited.clear()
		_forget(now)

	_send_in -= delta
	var send: bool = _send_in <= 0.0 and not mute
	if send:
		_send_in = Balance.PING_EVERY

	if multiplayer.is_server():
		_missing = _find_missing(now, delta) if running else 0
		if send and not multiplayer.get_peers().is_empty():
			_state.rpc(_missing, game.wait_left, game.time_left)
		_show(_missing, running and _missing != 0)
	else:
		if send:
			_ping.rpc_id(1)
		var host_gone: bool = now - _host_seen > Balance.SILENCE_MS
		_show(1 if host_gone else _missing, running and (host_gone or _missing != 0))


func _online() -> bool:
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	return peer is ENetMultiplayerPeer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and main.touch.visible


func _forget(now: int) -> void:
	_seen.clear()
	_host_seen = now
	_missing = 0


# أول لاعب ما زال في الجولة وانقطع صوته، ما لم ننتظره طويلاً
func _find_missing(now: int, delta: float) -> int:
	for id in multiplayer.get_peers():
		if not main.players.has_node(str(id)) or main.game.is_done(id):
			continue
		if not _seen.has(id):
			_seen[id] = now
		if now - _seen[id] > Balance.SILENCE_MS and _waited.get(id, 0.0) < Balance.MAX_WAIT:
			_waited[id] = _waited.get(id, 0.0) + delta
			return id
	return 0


func _show(who: int, value: bool) -> void:
	if value:
		var name: String = Texts.HOST_PLAYER if who == 1 else main.name_of(who)
		if who == multiplayer.get_unique_id():
			_text.text = Texts.WEAK_LINK
		else:
			_text.text = Texts.WAITING_FOR % name
		main.touch.set_blocked(true)
	elif paused:
		main.touch.set_blocked(main.hud.overlay.visible)
	paused = value
	_overlay.visible = value


@rpc("any_peer", "call_remote", "unreliable")
func _ping() -> void:
	if multiplayer.is_server():
		_seen[multiplayer.get_remote_sender_id()] = Time.get_ticks_msec()


# من المضيف: من ننتظر، والوقت الصحيح للجولة
@rpc("authority", "call_remote", "unreliable")
func _state(missing: int, wait_left: float, time_left: float) -> void:
	_host_seen = Time.get_ticks_msec()
	_missing = missing
	var game = main.game
	if not game.active or game.over:
		return
	if absf(game.time_left - time_left) > 1.0:
		game.time_left = time_left
	if absf(game.wait_left - wait_left) > 1.0:
		game.wait_left = wait_left
