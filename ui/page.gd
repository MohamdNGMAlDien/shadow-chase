extends Control
# أساس صفحات القائمة: خلفية وعنوان وزر رجوع ورصيد. كل صفحة ترث منه وتبني محتواها

const Style = preload("res://ui/style.gd")
const Texts = preload("res://config/texts.gd")
const Profile = preload("res://data/profile.gd")

var body: VBoxContainer
var _wallet: Label


func title() -> String:
	return ""


# تُعيد كل صفحة تعريفها، وتُستدعى من جديد بعد أي تغيير
func fill(_data: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Style.NIGHT
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var back := button(Texts.BACK, "outline", 26)
	back.custom_minimum_size = Vector2(180, 64)
	back.pressed.connect(queue_free)
	header.add_child(back)
	_wallet = Style.label("", 24, Style.LAMP)
	_wallet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_wallet)
	var heading := Style.label(title(), 40, Style.LAMP, true)
	heading.custom_minimum_size.x = 180
	header.add_child(heading)

	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	column.add_child(body)
	refresh()


func refresh() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var data: Dictionary = Profile.load_data()
	_wallet.text = Texts.COINS % data["coins"]
	fill(data)


static func button(text: String, kind: String, font_size: int) -> Button:
	var node := Button.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_PASS   # ليعمل السحب فوق الأزرار
	Style.button(node, kind, font_size)
	return node


static func tile(color: Color, padding: int = 10) -> PanelContainer:
	var node := PanelContainer.new()
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.add_theme_stylebox_override("panel", Style.box(color, 18, Style.BORDER, 2, padding))
	return node


# منطقة تُسحب بالإصبع
func scroller(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	return scroll
