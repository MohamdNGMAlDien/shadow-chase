extends "res://ui/page.gd"
# ملفي: الشخصية المختارة، المستوى، الإحصاءات، الإنجازات

const Catalog = preload("res://config/catalog.gd")
const Preview = preload("res://ui/character_preview.gd")

var _role: String = "victim"


func title() -> String:
	return Texts.MY_PROFILE


func fill(data: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	body.add_child(row)
	# الترتيب من اليسار: الإنجازات، ثم الإحصاءات، ثم الشخصية على اليمين
	_achievements(row, data)
	_summary(row, data)
	_character(row, data)


func _character(row: Control, data: Dictionary) -> void:
	var panel := tile(Style.PANEL)
	panel.custom_minimum_size.x = 300
	row.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_child(Style.label(data["name"], 30, Style.TEXT, true))
	var roles := HBoxContainer.new()
	column.add_child(roles)
	for entry in [["hunter", Texts.AS_HUNTER], ["victim", Texts.AS_VICTIM]]:
		var choose := button(entry[1], "primary" if _role == entry[0] else "soft", 22)
		choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choose.pressed.connect(func() -> void:
			_role = entry[0]
			refresh.call_deferred())
		roles.add_child(choose)

	var owned: Array = Catalog.LOOKS.filter(func(look): return look["role"] == _role and Profile.owns(data, look["id"]))
	var current: String = data["look_" + _role]
	if current == "":
		current = owned[0]["id"]
	var preview := Preview.new()
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(preview)
	preview.show_look(current)
	column.add_child(Style.label(Catalog.look(current)["name"], 24, Style.LAMP))
	var change := button(Texts.NEXT_LOOK, "outline", 24)
	change.custom_minimum_size.y = 58
	change.pressed.connect(func() -> void:
		var ids: Array = owned.map(func(look): return look["id"])
		var fresh: Dictionary = Profile.load_data()
		Profile.equip(fresh, ids[(ids.find(current) + 1) % ids.size()])
		Profile.save_data(fresh)
		refresh.call_deferred())
	column.add_child(change)


func _summary(row: Control, data: Dictionary) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	row.add_child(column)
	var info: Dictionary = Profile.level_info(data["points"])
	column.add_child(Style.label(Texts.LEVEL % info["level"], 34, Style.LAMP, true))
	column.add_child(bar(info["into"], info["need"]))
	column.add_child(Style.label(Texts.LEVEL_PROGRESS % [info["into"], info["need"]], 20, Style.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(grid)
	for entry in [[data["rounds"], Texts.STAT_ROUNDS], [data["points"], Texts.STAT_POINTS],
			[data["escapes"], Texts.STAT_ESCAPES], [data["catches"], Texts.STAT_CATCHES],
			[data["matches"], Texts.STAT_MATCHES], [data["wins"], Texts.STAT_WINS]]:
		var box := tile(Style.PANEL, 4)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(box)
		var lines := VBoxContainer.new()
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.add_theme_constant_override("separation", 0)
		box.add_child(lines)
		lines.add_child(Style.label(str(entry[0]), 30, Style.TEXT, true))
		lines.add_child(Style.label(entry[1], 18, Style.MUTED))


func _achievements(row: Control, data: Dictionary) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 380
	row.add_child(column)
	var done: int = Catalog.ACHIEVEMENTS.filter(func(a): return Profile.progress(data, a["stat"]) >= a["goal"]).size()
	column.add_child(Style.label(Texts.ACHIEVEMENTS % [done, Catalog.ACHIEVEMENTS.size()], 26, Style.TEXT, true))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller(column).add_child(list)
	for achievement in Catalog.ACHIEVEMENTS:
		var have: int = mini(Profile.progress(data, achievement["stat"]), achievement["goal"])
		var complete: bool = have >= achievement["goal"]
		var box := tile(Style.PANEL_SOFT if complete else Style.PANEL)
		list.add_child(box)
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", 2)
		box.add_child(lines)
		lines.add_child(Style.label(("★ " if complete else "") + achievement["name"], 22, Style.LAMP if complete else Style.TEXT, true))
		lines.add_child(Style.label("%s  (%d / %d)" % [achievement["text"], have, achievement["goal"]], 18, Style.MUTED))
		lines.add_child(bar(have, achievement["goal"]))


# شريط تقدم يمتلئ من اليمين
static func bar(value: int, goal: int) -> ProgressBar:
	var node := ProgressBar.new()
	node.max_value = goal
	node.value = value
	node.show_percentage = false
	node.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	node.custom_minimum_size.y = 12
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.add_theme_stylebox_override("background", Style.box(Style.NIGHT, 6))
	node.add_theme_stylebox_override("fill", Style.box(Style.LAMP, 6))
	return node
