extends Control
# القائمة الرئيسية وملف اللاعب. ترسل إشارات، وmain.gd ينفذ

signal host_requested
signal join_requested
signal learn_requested
signal solo_requested(as_hunter: bool)

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Profile = preload("res://data/profile.gd")
const Style = preload("res://ui/style.gd")
const Background = preload("res://ui/night_background.gd")
const ProfilePage = preload("res://ui/profile_page.gd")
const StorePage = preload("res://ui/store_page.gd")
const CollectionPage = preload("res://ui/collection_page.gd")

var victim_count: int = Balance.DEFAULT_BOT_VICTIMS    # للتجربة الفردية
var round_choice: int = 0
var ip_input: LineEdit
var host_button: Button
var join_button: Button
var page: Control                  # الصفحة المفتوحة فوق القائمة
var _wallet: Label
var _level_bar: ProgressBar


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background: Control = Background.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_build_actions()
	_build_profile()


func _build_actions() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	column.offset_left = -520
	column.offset_right = -60
	column.offset_top = 24
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 0)
	title.add_child(Style.label(Texts.TITLE, 62, Style.LAMP, true))
	title.add_child(Style.label(Texts.SUBTITLE, 22, Style.MUTED))
	column.add_child(title)

	host_button = _button(column, Texts.HOST, "primary", 34, 86)
	host_button.pressed.connect(func() -> void: host_requested.emit())

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 12)
	column.add_child(join_row)
	join_button = _button(join_row, Texts.JOIN, "outline", 28, 76)
	join_button.custom_minimum_size.x = 170
	join_button.pressed.connect(func() -> void: join_requested.emit())
	ip_input = LineEdit.new()
	ip_input.placeholder_text = Texts.IP_HINT
	ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.input(ip_input, 22)
	join_row.add_child(ip_input)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	# الشبكة تُملأ من اليسار، فالأول في القراءة العربية يضاف ثانياً
	_button(grid, Texts.SOLO_HUNTER, "card", 26, 92).pressed.connect(func() -> void: solo_requested.emit(true))
	_button(grid, Texts.SOLO_VICTIM, "card", 26, 92).pressed.connect(func() -> void: solo_requested.emit(false))
	var rounds_button := _button(grid, _rounds_text(), "soft", 24, 66)
	rounds_button.pressed.connect(func() -> void:
		round_choice = (round_choice + 1) % Balance.ROUND_CHOICES.size()
		rounds_button.text = _rounds_text())
	var victims_button := _button(grid, Texts.BOT_VICTIMS % victim_count, "soft", 24, 66)
	victims_button.pressed.connect(func() -> void:
		victim_count = victim_count % Balance.MAX_VICTIMS + 1
		victims_button.text = Texts.BOT_VICTIMS % victim_count)
	_button(column, Texts.LEARN, "outline", 26, 66).pressed.connect(func() -> void: learn_requested.emit())


func _build_profile() -> void:
	var card := PanelContainer.new()
	card.offset_left = 40
	card.offset_top = 24
	card.custom_minimum_size = Vector2(400, 0)
	card.add_theme_stylebox_override("panel", Style.box(Style.PANEL, 22, Style.BORDER, 2, 14))
	add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)

	var name_input := LineEdit.new()
	name_input.text = Profile.load_data()["name"]
	name_input.max_length = 16
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.input(name_input, 28)
	name_input.text_changed.connect(_save_name)
	content.add_child(name_input)
	_wallet = Style.label("", 20, Style.LAMP)
	content.add_child(_wallet)
	_level_bar = ProfilePage.bar(0, 1)
	content.add_child(_level_bar)
	_update_card()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content.add_child(row)
	for entry in [[StorePage, Texts.STORE], [CollectionPage, Texts.COLLECTION], [ProfilePage, Texts.MY_PROFILE]]:
		var script: GDScript = entry[0]
		_button(row, entry[1], "soft", 24, 66).pressed.connect(func() -> void: open_page(script))


func _update_card() -> void:
	var data: Dictionary = Profile.load_data()
	var info: Dictionary = Profile.level_info(data["points"])
	_wallet.text = Texts.WALLET % [info["level"], data["coins"]]
	_level_bar.max_value = info["need"]
	_level_bar.value = info["into"]


# الصفحة تغطي القائمة وكل ما حولها، وتُغلق بزر الرجوع
func open_page(script: GDScript) -> void:
	if page != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	page = script.new()
	layer.add_child(page)
	page.tree_exited.connect(func() -> void:
		page = null
		layer.queue_free()
		_update_card())


func close_page() -> bool:
	if page == null:
		return false
	page.queue_free()
	return true


# 0 يعني أن يأخذ كل لاعب دور الصياد مرة
func round_limit() -> int:
	return Balance.ROUND_CHOICES[round_choice]


func set_busy(busy: bool) -> void:
	host_button.disabled = busy
	join_button.disabled = busy


func close() -> void:
	visible = false


func _save_name(text: String) -> void:
	var data: Dictionary = Profile.load_data()
	data["name"] = text
	Profile.save_data(data)


func _rounds_text() -> String:
	var rounds: int = round_limit()
	return Texts.ROUNDS % (Texts.ALL_ROUNDS if rounds == 0 else str(rounds))


func _button(parent: Control, text: String, kind: String, font_size: int, height: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.button(button, kind, font_size)
	parent.add_child(button)
	return button
