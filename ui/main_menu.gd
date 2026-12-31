extends Control
# القائمة الرئيسية وملف اللاعب. ترسل إشارات، وmain.gd ينفذ

signal host_requested
signal join_requested
signal solo_requested(as_hunter: bool)

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Profile = preload("res://data/profile.gd")
const Style = preload("res://ui/style.gd")
const Background = preload("res://ui/night_background.gd")

var victim_count: int = Balance.DEFAULT_BOT_VICTIMS    # للتجربة الفردية
var round_choice: int = 0
var ip_input: LineEdit
var host_button: Button
var join_button: Button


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


func _build_profile() -> void:
	var data: Dictionary = Profile.load_data()
	var card := PanelContainer.new()
	card.offset_left = 40
	card.offset_top = 24
	card.custom_minimum_size = Vector2(340, 0)
	card.add_theme_stylebox_override("panel", Style.box(Style.PANEL, 22, Style.BORDER, 2, 14))
	add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)

	var name_input := LineEdit.new()
	name_input.text = data["name"]
	name_input.max_length = 16
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.input(name_input, 28)
	name_input.text_changed.connect(_save_name)
	content.add_child(name_input)
	content.add_child(Style.label(Texts.WALLET % [data["coins"], data["points"], data["golden"]], 19, Style.LAMP))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	content.add_child(stats)
	for entry in [[data["catches"], Texts.STAT_CATCHES, Style.DANGER], [data["escapes"], Texts.STAT_ESCAPES, Style.SAFE], [data["rounds"], Texts.STAT_ROUNDS, Style.TEXT]]:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", Style.box(Style.NIGHT, 12, Color.TRANSPARENT, 0, 4))
		stats.add_child(tile)
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", 0)
		tile.add_child(lines)
		lines.add_child(Style.label(str(entry[0]), 26, entry[2], true))
		lines.add_child(Style.label(entry[1], 17, Style.MUTED))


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
