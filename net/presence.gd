extends CanvasLayer
# متانة الاتصال: نبضة بين المضيف واللاعبين. الضحية الغائبة تبقى مكانها واللعب
# مستمر. أما غياب الصياد أو المضيف فيوقف الجولة، وبعد مهلة يُعرض الخروج بلا خصم

const Texts = preload("res://config/texts.gd")
const Balance = preload("res://config/balance.gd")
const Style = preload("res://ui/style.gd")

var main
var paused: bool = false
var mute: bool = false              # للاختبار: يحاكي لاعباً خرج من اللعبة مؤقتاً
var free_exit: bool = false         # طال الغياب: من خرج الآن لا يُخصم منه
var free_after: float = Balance.FREE_EXIT_AFTER
var _paused_for: float = 0.0
var _button: Button
var _missing: int = 0               # من ننتظره، حسب المضيف
var _seen: Dictionary = {}          # متى وصلت آخر نبضة من كل لاعب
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
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PANEL, 24, Style.LAMP, 2, 24))
	card.add_child(_text)
	box.add_child(card)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(420, 84)
	Style.button(_button, "card", 30)
	_button.pressed.connect(give_up)
	box.add_child(_button)


# المضيف ينهي الجولة للجميع وتبقى الغرفة، وغيره يغادر
func give_up() -> void:
	if multiplayer.is_server():
		main.game._finish.rpc(Texts.HUNTER_LEFT)
	else:
		main._leave_game()


# هل يُخصم من هذا اللاعب إن خرج الآن؟
func quit_costs() -> bool:
	var game = main.game
	return _online() and game.active and not game.over and not free_exit \
			and not game.is_done(multiplayer.get_unique_id())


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
		_forget(now)

	_send_in -= delta
	var send: bool = _send_in <= 0.0 and not mute
	if send:
		_send_in = Balance.PING_EVERY

	if multiplayer.is_server():
		_missing = _missing_hunter(now) if running else 0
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


# رقم الصياد إن انقطع صوته، وإلا صفر
func _missing_hunter(now: int) -> int:
	var id: int = main.game.hunter_id
	if not multiplayer.get_peers().has(id):
		return 0
	if not _seen.has(id):
		_seen[id] = now
	return id if now - _seen[id] > Balance.SILENCE_MS else 0


func _show(who: int, value: bool) -> void:
	_paused_for = _paused_for + get_process_delta_time() if value else 0.0
	free_exit = value and _paused_for >= free_after
	if value:
		var name: String = Texts.HOST_PLAYER if who == 1 else Texts.THE_HUNTER
		if who == multiplayer.get_unique_id():
			_text.text = Texts.WEAK_LINK
		else:
			_text.text = Texts.WAITING_FOR % name
		_button.visible = free_exit
		_button.text = Texts.END_ROUND if multiplayer.is_server() else Texts.LEAVE_FREE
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
