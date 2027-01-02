extends "res://ui/page.gd"
# المتجر: الشخصيات نفسها للاختيار، ثم عرض موسع يُلف بالإصبع، وتأكيد قبل الشراء
# لا شيء فيها يعطي تفوقاً

const Catalog = preload("res://config/catalog.gd")
const Preview = preload("res://ui/character_preview.gd")

var _selected: String = ""       # فارغ يعني عرض الكل
var _confirm: bool = false


func title() -> String:
	return Texts.STORE


func fill(data: Dictionary) -> void:
	if _selected == "":
		_gallery(data)
	else:
		_details(data)


# زر رجوع الهاتف من العرض الموسع يعيد لكل الشخصيات
func back() -> bool:
	if _selected == "":
		return false
	_open("")
	return true


func _open(id: String) -> void:
	_selected = id
	_confirm = false
	refresh.call_deferred()


func _state(data: Dictionary, look: Dictionary) -> String:
	if data["look_" + look["role"]] == look["id"]:
		return Texts.EQUIPPED
	return Texts.OWNED if Profile.owns(data, look["id"]) else Texts.PRICE % look["price"]


func _gallery(data: Dictionary) -> void:
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroller(body).add_child(list)
	for role in ["victim", "hunter"]:
		list.add_child(Style.label(Texts.VICTIM_LOOKS if role == "victim" else Texts.HUNTER_LOOKS, 24, Style.MUTED))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		for look in Catalog.LOOKS.filter(func(entry): return entry["role"] == role):
			var worn: bool = data["look_" + role] == look["id"]
			var card := button("", "outline" if worn else "card", 20)
			card.custom_minimum_size = Vector2(214, 236)
			card.pressed.connect(_open.bind(look["id"]))
			row.add_child(card)
			var column := VBoxContainer.new()
			column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(column)
			var preview := Preview.new()
			preview.still = true
			preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
			column.add_child(preview)
			preview.show_look(look["id"])
			column.add_child(Style.label(_state(data, look), 20, Style.LAMP))


func _details(data: Dictionary) -> void:
	var look: Dictionary = Catalog.look(_selected)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	body.add_child(row)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 420
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 16)
	row.add_child(side)
	side.add_child(Style.label(_state(data, look), 34, Style.LAMP, true))
	side.add_child(Style.label(Texts.DRAG_TO_TURN, 22, Style.MUTED))

	var owned: bool = Profile.owns(data, _selected)
	var worn: bool = data["look_" + look["role"]] == _selected
	if _confirm:
		side.add_child(Style.label(Texts.CONFIRM_BUY % look["price"], 28, Style.TEXT, true))
		_action(side, Texts.CONFIRM, "primary", _act)
		_action(side, Texts.CANCEL, "card", _open.bind(_selected))
	else:
		var text: String = Texts.BUY % look["price"]
		if worn:
			text = Texts.EQUIPPED
		elif owned:
			text = Texts.EQUIP
		elif data["coins"] < look["price"]:
			text = Texts.NEED_COINS % (look["price"] - data["coins"])
		var action := _action(side, text, "primary", _press)
		action.disabled = worn or (not owned and data["coins"] < look["price"])
		_action(side, Texts.ALL_LOOKS, "outline", _open.bind(""))

	var stage := tile(Style.PANEL)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	var preview := Preview.new()
	preview.draggable = true
	stage.add_child(preview)
	preview.show_look(_selected)


func _action(parent: Control, text: String, kind: String, call: Callable) -> Button:
	var node := button(text, kind, 28)
	node.custom_minimum_size.y = 76
	node.pressed.connect(call)
	parent.add_child(node)
	return node


# اللبس فوري، أما الشراء فبعد التأكيد
func _press() -> void:
	if Profile.owns(Profile.load_data(), _selected):
		_act()
	else:
		_confirm = true
		refresh.call_deferred()


func _act() -> void:
	var data: Dictionary = Profile.load_data()
	if Profile.owns(data, _selected):
		Profile.equip(data, _selected)
	else:
		Profile.buy(data, _selected)
	Profile.save_data(data)
	_confirm = false
	refresh.call_deferred()
