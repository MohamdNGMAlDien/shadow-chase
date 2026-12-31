extends VBoxContainer
# القائمة الرئيسية وملف اللاعب. ترسل إشارات، وmain.gd ينفذ

signal host_requested
signal join_requested
signal solo_requested(as_hunter: bool)

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Profile = preload("res://data/profile.gd")

var victim_count: int = Balance.DEFAULT_BOT_VICTIMS    # للتجربة الفردية
var round_choice: int = 0
var ip_input: LineEdit
var host_button: Button
var join_button: Button
var profile_box: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(520, 0)
	add_theme_constant_override("separation", 14)

	host_button = _button(Texts.HOST)
	host_button.pressed.connect(func() -> void: host_requested.emit())

	ip_input = LineEdit.new()
	ip_input.placeholder_text = Texts.IP_HINT
	ip_input.custom_minimum_size = Vector2(0, 80)
	ip_input.add_theme_font_size_override("font_size", 32)
	add_child(ip_input)

	join_button = _button(Texts.JOIN)
	join_button.pressed.connect(func() -> void: join_requested.emit())

	var options := HBoxContainer.new()
	add_child(options)
	var victims_button := _option_button(options)
	victims_button.text = Texts.BOT_VICTIMS % victim_count
	victims_button.pressed.connect(func() -> void:
		victim_count = victim_count % Balance.MAX_VICTIMS + 1
		victims_button.text = Texts.BOT_VICTIMS % victim_count)
	var rounds_button := _option_button(options)
	rounds_button.text = _rounds_text()
	rounds_button.pressed.connect(func() -> void:
		round_choice = (round_choice + 1) % Balance.ROUND_CHOICES.size()
		rounds_button.text = _rounds_text())

	_button(Texts.SOLO_VICTIM).pressed.connect(func() -> void: solo_requested.emit(false))
	_button(Texts.SOLO_HUNTER).pressed.connect(func() -> void: solo_requested.emit(true))


# 0 يعني أن يأخذ كل لاعب دور الصياد مرة
func round_limit() -> int:
	return Balance.ROUND_CHOICES[round_choice]


func set_busy(busy: bool) -> void:
	host_button.disabled = busy
	join_button.disabled = busy


func close() -> void:
	visible = false
	profile_box.visible = false


func build_profile(layer: CanvasLayer) -> void:
	var data: Dictionary = Profile.load_data()
	profile_box = VBoxContainer.new()
	profile_box.position = Vector2(30, 96)
	profile_box.custom_minimum_size = Vector2(320, 0)
	layer.add_child(profile_box)

	var name_input := LineEdit.new()
	name_input.text = data["name"]
	name_input.max_length = 16
	name_input.custom_minimum_size = Vector2(0, 70)
	name_input.add_theme_font_size_override("font_size", 32)
	name_input.text_changed.connect(_save_name)
	profile_box.add_child(name_input)

	var label := Label.new()
	label.add_theme_font_size_override("font_size", 28)
	label.text = Texts.PROFILE % [data["points"], data["coins"], data["rounds"], data["escapes"], data["catches"], data["golden"]]
	profile_box.add_child(label)


func _save_name(text: String) -> void:
	var data: Dictionary = Profile.load_data()
	data["name"] = text
	Profile.save_data(data)


func _rounds_text() -> String:
	var rounds: int = round_limit()
	return Texts.ROUNDS % (Texts.ALL_ROUNDS if rounds == 0 else str(rounds))


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 90)
	button.add_theme_font_size_override("font_size", 36)
	add_child(button)
	return button


func _option_button(row: HBoxContainer) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 80)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 28)
	row.add_child(button)
	return button
