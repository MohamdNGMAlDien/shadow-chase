extends "res://ui/page.gd"
# المتجر: أشكال الشخصيات تُشترى بعملات اللعب. لا شيء فيها يعطي تفوقاً

const Catalog = preload("res://config/catalog.gd")
const Preview = preload("res://ui/character_preview.gd")

var _selected: String = "rogue"


func title() -> String:
	return Texts.STORE


func fill(data: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	body.add_child(row)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroller(row).add_child(list)
	for role in ["victim", "hunter"]:
		list.add_child(Style.label(Texts.VICTIM_LOOKS if role == "victim" else Texts.HUNTER_LOOKS, 24, Style.MUTED))
		var grid := GridContainer.new()
		grid.columns = 3
		list.add_child(grid)
		for look in Catalog.LOOKS.filter(func(entry): return entry["role"] == role):
			var state: String = Texts.PRICE % look["price"]
			if data["look_" + role] == look["id"]:
				state = Texts.EQUIPPED
			elif Profile.owns(data, look["id"]):
				state = Texts.OWNED
			var card := button(look["name"] + "\n" + state, "outline" if _selected == look["id"] else "card", 22)
			card.custom_minimum_size = Vector2(0, 104)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.pressed.connect(func() -> void:
				_selected = look["id"]
				refresh.call_deferred())
			grid.add_child(card)

	_details(row, data)


func _details(row: Control, data: Dictionary) -> void:
	var look: Dictionary = Catalog.look(_selected)
	var panel := tile(Style.PANEL)
	panel.custom_minimum_size.x = 330
	row.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_child(Style.label(look["name"], 28, Style.LAMP, true))
	var preview := Preview.new()
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(preview)
	preview.show_look(_selected)
	var owned: bool = Profile.owns(data, _selected)
	var text: String = Texts.BUY % look["price"]
	if data["look_" + look["role"]] == _selected:
		text = Texts.EQUIPPED
	elif owned:
		text = Texts.EQUIP
	elif data["coins"] < look["price"]:
		text = Texts.NEED_COINS % (look["price"] - data["coins"])
	var action := button(text, "primary", 26)
	action.name = "Action"
	action.custom_minimum_size.y = 72
	action.disabled = text == Texts.EQUIPPED or (not owned and data["coins"] < look["price"])
	action.pressed.connect(_act)
	column.add_child(action)


func _act() -> void:
	var data: Dictionary = Profile.load_data()
	if Profile.owns(data, _selected):
		Profile.equip(data, _selected)
	else:
		Profile.buy(data, _selected)
	Profile.save_data(data)
	refresh.call_deferred()
