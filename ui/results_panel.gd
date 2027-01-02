extends ColorRect
# لوحة النتائج: العنوان، تفصيل نقاطي، ثم ترتيب اللاعبين

const Style = preload("res://ui/style.gd")
const Stars = preload("res://ui/stars.gd")

var _column: VBoxContainer


func _ready() -> void:
	color = Color(Style.NIGHT, 0.96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.offset_top = 18
	_column.offset_bottom = -130
	_column.add_theme_constant_override("separation", 8)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	visible = false


# data: title, subtitle, chips: [نص], rows: [{name, score, me}]
func present(data: Dictionary) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var many: bool = data["rows"].size() > 5
	_column.add_child(Style.label(data["title"], 44, Style.LAMP, true))
	_column.add_child(Style.label(data["subtitle"], 22, Style.MUTED))

	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 10)
	_column.add_child(chips)
	for text in data["chips"]:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Style.box(Style.PANEL_SOFT, 24, Color.TRANSPARENT, 0, 8))
		chip.add_child(Style.label(text, 19))
		chips.add_child(chip)

	for i in data["rows"].size():
		var entry: Dictionary = data["rows"][i]
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(700, 0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_theme_stylebox_override("panel", Style.box(Style.LAMP if entry["me"] else Style.PANEL, 14, Color.TRANSPARENT, 0, 2 if many else 8))
		var line := HBoxContainer.new()
		row.add_child(line)
		var text_color: Color = Style.NIGHT if entry["me"] else Style.TEXT
		var score: Label = Style.label("   " + str(entry["score"]), 20 if many else 26, text_color, entry["me"])
		line.add_child(score)
		var name_label: Label = Style.label("%s .%d   " % [entry["name"], i + 1], 20 if many else 26, text_color, entry["me"])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_label.text = "%d. %s   " % [i + 1, entry["name"]]
		line.add_child(name_label)
		_column.add_child(row)
	# أهداف المرحلة في المهام الفردية
	for goal in data.get("goals", []):
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 16)
		line.add_child(Style.label(goal["text"], 28, Style.TEXT if goal["done"] else Style.MUTED, true))
		line.add_child(Stars.new(1 if goal["done"] else 0, 1, 24.0))
		_column.add_child(line)
	visible = true
