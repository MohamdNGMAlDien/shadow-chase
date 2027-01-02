extends Node
# اكتشاف الغرف على الشبكة المحلية بلا إنترنت
# المضيف يعلن عن غرفته كل ثانية، ومن في القائمة يستمع ويعرض زر الانضمام

const Texts = preload("res://config/texts.gd")
const Transport = preload("res://net/transport.gd")
const Style = preload("res://ui/style.gd")
const Profile = preload("res://data/profile.gd")
const PORT: int = 7778
const TAG: String = "SHADOWCHASE1"
const EVERY: float = 1.0
const FORGET: float = 3.5
const MAX_SHOWN: int = 3

var main
var panel: VBoxContainer
var rooms: Dictionary = {}       # العنوان: {name, players, uid, age}
var _listener: PacketPeerUDP
var _sender: PacketPeerUDP
var _info: Label
var _buttons: Array = []
var _send_in: float = 0.0


func build(layer: CanvasLayer) -> void:
	panel = VBoxContainer.new()
	panel.offset_left = 40
	panel.offset_top = 290
	panel.custom_minimum_size = Vector2(340, 0)
	panel.add_theme_constant_override("separation", 12)
	layer.add_child(panel)

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 26)
	panel.add_child(_info)
	for i in MAX_SHOWN:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 84)
		Style.button(button, "outline", 24)
		button.visible = false
		button.pressed.connect(_pick.bind(button))
		panel.add_child(button)
		_buttons.append(button)


func _process(delta: float) -> void:
	var searching: bool = main.menu.visible and main.menu.view == "friends"
	panel.visible = searching
	if searching:
		_listen(delta)
	else:
		_stop_listening()
	if _hosting():
		_announce(delta)
	else:
		_sender = null


# تُقبل الانضمامات قبل المطاردة وبين الجولات فقط
func _hosting() -> bool:
	return Transport.is_hosting(multiplayer) and (not main.game.active or main.game.over)


func _announce(delta: float) -> void:
	_send_in -= delta
	if _send_in > 0.0:
		return
	_send_in = EVERY
	if _sender == null:
		_sender = PacketPeerUDP.new()
		_sender.set_broadcast_enabled(true)
	var player_name: String = str(main.names.get(1, Texts.DEFAULT_NAME)).replace("|", " ")
	var packet: PackedByteArray = (TAG + "|" + str(main.players.get_child_count()) + "|" + player_name + "|" + str(main.uids.get(1, ""))).to_utf8_buffer()
	# بعض الهواتف لا تمرر العنوان العام من نقطة الاتصال، فنرسل لكل شبكة فرعية أيضاً
	var targets: Array = ["255.255.255.255"]
	for address in Transport.local_addresses():
		var parts: PackedStringArray = address.split(".")
		targets.append(parts[0] + "." + parts[1] + "." + parts[2] + ".255")
	for target in targets:
		_sender.set_dest_address(target, PORT)
		_sender.put_packet(packet)


func _listen(delta: float) -> void:
	if _listener == null:
		var socket := PacketPeerUDP.new()
		if socket.bind(PORT, "0.0.0.0") != OK:
			_info.text = ""
			return
		socket.set_broadcast_enabled(true)   # يلزم أندرويد لاستقبال الإعلانات
		_listener = socket
	while _listener.get_available_packet_count() > 0:
		var parts: PackedStringArray = _listener.get_packet().get_string_from_utf8().split("|")
		var address: String = _listener.get_packet_ip()
		if parts.size() == 4 and parts[0] == TAG and address.is_valid_ip_address():
			rooms[address] = {"name": parts[2].left(16), "players": parts[1].to_int(), "uid": parts[3], "age": 0.0}
	for address in rooms.keys():
		rooms[address]["age"] += delta
		if rooms[address]["age"] > FORGET:
			rooms.erase(address)
	_refresh()


func _refresh() -> void:
	_info.text = Texts.SEARCHING if rooms.is_empty() else Texts.ROOMS
	var friends: Dictionary = Profile.load_data()["friends"] if not rooms.is_empty() else {}
	# غرف الأصدقاء أولاً
	var found: Array = rooms.keys()
	found.sort_custom(func(a, b): return friends.has(rooms[a]["uid"]) and not friends.has(rooms[b]["uid"]))
	for i in _buttons.size():
		var button: Button = _buttons[i]
		button.visible = i < found.size()
		if button.visible:
			var room: Dictionary = rooms[found[i]]
			var friend: bool = friends.has(room["uid"])
			button.text = (Texts.FRIEND_ROOM if friend else Texts.JOIN_ROOM) % [room["name"], room["players"]]
			if button.get_meta("friend", false) != friend:
				button.set_meta("friend", friend)
				Style.button(button, "primary" if friend else "outline", 24)
			button.disabled = main.menu.join_button.disabled
			button.set_meta("address", found[i])


func _pick(button: Button) -> void:
	main.menu.ip_input.text = button.get_meta("address")
	main._join()


func _stop_listening() -> void:
	if _listener != null:
		_listener.close()
		_listener = null
	rooms.clear()
