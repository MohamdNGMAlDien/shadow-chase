extends CanvasLayer
# طلبات الصداقة بين من في الغرفة: أزرار الإضافة، ونافذة القبول أو الرفض
# تظهر في غرفة الانتظار وبين الجولات فقط، حتى لا تشغل أحداً أثناء المطاردة
# لاحقاً مع السيرفر تبقى القائمة في الملف الشخصي ويتغير طريق الطلب وحده

const Texts = preload("res://config/texts.gd")
const Profile = preload("res://data/profile.gd")
const Style = preload("res://ui/style.gd")

var main
var asked: Dictionary = {}      # من أرسلت لهم طلباً
var incoming: Dictionary = {}   # من ينتظرون ردي
var _refused: Dictionary = {}   # من رفضتهم، فلا يتكرر سؤالهم
var _scroll: ScrollContainer
var _list: VBoxContainer
var _popup: PanelContainer
var _question: Label
var _asker: int = 0
var _shown: String = ""         # لتجنب إعادة بناء الأزرار كل إطار


func _ready() -> void:
	layer = 3
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_scroll.offset_left = -280
	_scroll.offset_right = -16
	_scroll.offset_top = 90
	_scroll.offset_bottom = 430
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)

	_popup = PanelContainer.new()
	_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_popup.offset_left = -300
	_popup.offset_right = 300
	_popup.offset_top = -100
	_popup.offset_bottom = 100
	_popup.add_theme_stylebox_override("panel", Style.box(Style.PANEL, 22, Style.LAMP, 2, 16))
	_popup.visible = false
	add_child(_popup)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_popup.add_child(box)
	_question = Style.label("", 28, Style.TEXT, true)
	box.add_child(_question)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for yes in [false, true]:
		var button := Button.new()
		button.text = Texts.ACCEPT if yes else Texts.DECLINE
		button.custom_minimum_size = Vector2(0, 80)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Style.button(button, "primary" if yes else "card", 30)
		button.pressed.connect(func() -> void: answer(_asker, yes))
		row.add_child(button)


func _process(_delta: float) -> void:
	var game = main.game
	var free: bool = main.touch.visible and game.bots.is_empty() and (not game.active or game.over)
	_scroll.visible = free
	_popup.visible = free and not incoming.is_empty()
	if not free:
		return
	if _popup.visible:
		_asker = incoming.keys()[0]
		_question.text = Texts.FRIEND_REQUEST % main.name_of(_asker)
	var data: Dictionary = Profile.load_data() if not main.uids.is_empty() else {}
	var wanted: Array = []
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id == multiplayer.get_unique_id() or main.uids.get(id, "") in ["", data.get("uid", "")]:
			continue
		var state: String = "add"
		if Profile.is_friend(data, main.uids[id]):
			state = "friend"
		elif asked.has(id):
			state = "sent"
		wanted.append([id, state, main.name_of(id)])
	if str(wanted) != _shown:
		_shown = str(wanted)
		_rebuild(wanted)


func _rebuild(wanted: Array) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for entry in wanted:
		var text: String = {"add": Texts.ADD_FRIEND, "sent": Texts.REQUEST_SENT, "friend": Texts.IS_FRIEND}[entry[1]]
		var button := Button.new()
		button.text = text % entry[2]
		button.custom_minimum_size = Vector2(0, 66)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		Style.button(button, "outline" if entry[1] == "add" else "soft", 22)
		button.disabled = entry[1] != "add"
		button.pressed.connect(ask.bind(entry[0]))
		_list.add_child(button)


func ask(id: int) -> void:
	if main.uids.get(id, "") == "" or asked.has(id):
		return
	asked[id] = true
	_ask.rpc_id(id)


# الطرف الآخر طلب صداقتي
@rpc("any_peer", "call_remote", "reliable")
func _ask() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if main.uids.get(id, "") == "" or _refused.has(id):
		return
	# سبق أن وافقت: إما صديق عندي، أو أرسلت له طلباً في الوقت نفسه
	if asked.has(id) or Profile.is_friend(Profile.load_data(), main.uids[id]):
		_add(id)
		_answer.rpc_id(id, true)
	else:
		incoming[id] = true


func answer(id: int, yes: bool) -> void:
	if not incoming.erase(id):
		return
	if yes:
		_add(id)
	else:
		_refused[id] = true
	_answer.rpc_id(id, yes)


@rpc("any_peer", "call_remote", "reliable")
func _answer(yes: bool) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	# لا يُقبل رد على طلب لم أرسله
	if not asked.has(id):
		return
	if yes:
		asked.erase(id)
		_add(id)
	else:
		main.screen.status.show_message(Texts.DECLINED)


func _add(id: int) -> void:
	var data: Dictionary = Profile.load_data()
	if Profile.add_friend(data, main.uids.get(id, ""), main.name_of(id), _look(id)):
		Profile.save_data(data)
		asked.erase(id)
		incoming.erase(id)
		main.screen.status.show_message(Texts.NOW_FRIENDS % main.name_of(id))


# وصل تعريف لاعب: نحدّث اسم الصديق وشكله
func seen(id: int) -> void:
	var data: Dictionary = Profile.load_data()
	var uid: String = main.uids.get(id, "")
	if Profile.is_friend(data, uid):
		Profile.add_friend(data, uid, main.name_of(id), _look(id))
		Profile.save_data(data)


func round_played() -> void:
	var data: Dictionary = Profile.load_data()
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		if id != multiplayer.get_unique_id():
			Profile.played_with(data, main.uids.get(id, ""))
	Profile.save_data(data)


func forget(id: int) -> void:
	asked.erase(id)
	incoming.erase(id)
	_refused.erase(id)
	main.uids.erase(id)


func _look(id: int) -> String:
	return main.looks.get(id, {}).get("victim", "")
