extends Node3D
# المشهد الرئيسي: الممر، القائمة، والاتصال المحلي

const PORT: int = 7777
const MAX_CLIENTS: int = 5
const PlayerScript = preload("res://player.gd")
const TouchScript = preload("res://touch.gd")

var players: Node3D
var touch: Control
var menu: VBoxContainer
var status: Label
var ip_input: LineEdit
var host_button: Button
var join_button: Button


func _ready() -> void:
	_build_world()
	players = Node3D.new()
	players.name = "Players"
	add_child(players)
	_build_ui()
	multiplayer.peer_connected.connect(_spawn)
	multiplayer.peer_disconnected.connect(_despawn)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_left)


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.45, 0.65)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# الأرضية والسقف والجدران
	_box(Vector3(4.4, 0.2, 22), Vector3(0, -0.1, 0), Color(0.35, 0.22, 0.14))
	_box(Vector3(4.4, 0.2, 22), Vector3(0, 3.1, 0), Color(0.2, 0.2, 0.26))
	_box(Vector3(0.2, 3, 22), Vector3(-2.1, 1.5, 0), Color(0.3, 0.35, 0.5))
	_box(Vector3(0.2, 3, 22), Vector3(2.1, 1.5, 0), Color(0.3, 0.35, 0.5))
	_box(Vector3(4.4, 3, 0.2), Vector3(0, 1.5, -11), Color(0.45, 0.25, 0.3))
	_box(Vector3(4.4, 3, 0.2), Vector3(0, 1.5, 11), Color(0.25, 0.4, 0.3))

	# صناديق
	_box(Vector3(1, 1, 1), Vector3(-1.4, 0.5, 2), Color(0.65, 0.45, 0.2))
	_box(Vector3(1, 1, 1), Vector3(1.4, 0.5, -3), Color(0.65, 0.45, 0.2))
	_box(Vector3(1, 1.4, 1), Vector3(-1.4, 0.7, -7), Color(0.55, 0.38, 0.18))

	for z in [7.0, 0.0, -7.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 2.7, z)
		lamp.omni_range = 6.0
		lamp.light_color = Color(1.0, 0.85, 0.6)
		add_child(lamp)


func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box_mesh.material = material
	mesh.mesh = box_mesh
	body.add_child(mesh)
	add_child(body)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	touch = TouchScript.new()
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch.visible = false
	layer.add_child(touch)

	status = Label.new()
	status.position = Vector2(30, 20)
	status.add_theme_font_size_override("font_size", 28)
	layer.add_child(status)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	menu = VBoxContainer.new()
	menu.custom_minimum_size = Vector2(520, 0)
	menu.add_theme_constant_override("separation", 18)
	center.add_child(menu)

	host_button = _button("إنشاء غرفة")
	host_button.pressed.connect(_host)

	ip_input = LineEdit.new()
	ip_input.placeholder_text = "عنوان المضيف مثل 192.168.43.1"
	ip_input.custom_minimum_size = Vector2(0, 80)
	ip_input.add_theme_font_size_override("font_size", 32)
	menu.add_child(ip_input)

	join_button = _button("انضمام")
	join_button.pressed.connect(_join)


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 90)
	button.add_theme_font_size_override("font_size", 36)
	menu.add_child(button)
	return button


func _host() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_CLIENTS) != OK:
		status.text = "تعذر إنشاء الغرفة"
		return
	multiplayer.multiplayer_peer = peer
	var addresses: Array[String] = []
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			addresses.append(address)
	status.text = "عنوانك: " + ("  |  ".join(addresses) if addresses.size() > 0 else "غير معروف")
	_start_game()


func _join() -> void:
	var address: String = ip_input.text.strip_edges()
	if not address.is_valid_ip_address():
		status.text = "اكتب عنواناً صحيحاً"
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status.text = "تعذر الاتصال"
		return
	multiplayer.multiplayer_peer = peer
	status.text = "جاري الاتصال..."
	host_button.disabled = true
	join_button.disabled = true


func _on_connected() -> void:
	status.text = "متصل"
	_start_game()


func _on_failed() -> void:
	multiplayer.multiplayer_peer = null
	status.text = "فشل الاتصال، تأكد من العنوان والشبكة"
	host_button.disabled = false
	join_button.disabled = false


func _on_server_left() -> void:
	multiplayer.multiplayer_peer = null
	get_tree().reload_current_scene()


func _start_game() -> void:
	menu.visible = false
	touch.visible = true
	_spawn(multiplayer.get_unique_id())


func _spawn(id: int) -> void:
	if players.has_node(str(id)):
		return
	var player: CharacterBody3D = PlayerScript.new()
	player.name = str(id)
	player.touch = touch
	player.position = Vector3((id % 3 - 1) * 1.0, 0.1, 9.0)
	player.set_multiplayer_authority(id)
	players.add_child(player)


func _despawn(id: int) -> void:
	if players.has_node(str(id)):
		players.get_node(str(id)).queue_free()
