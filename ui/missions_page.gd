extends "res://ui/page.gd"
# صفحة المهام الفردية: مراحل الفصل ونجومها

signal chosen(id: String)

const Missions = preload("res://config/missions.gd")
const Maps = preload("res://world/maps.gd")
const Stars = preload("res://ui/stars.gd")


func title() -> String:
	return Texts.MISSIONS


func fill(data: Dictionary) -> void:
	body.add_child(Style.label(Texts.CHAPTER_ONE, 26, Style.LAMP, true))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroller(body).add_child(list)
	for i in Missions.LEVELS.size():
		var level: Dictionary = Missions.LEVELS[i]
		var mask: int = data["missions"].get(level["id"], 0)
		var open: bool = Missions.unlocked(data, i)
		var card := tile(Style.PANEL)
		list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)
		var start := button(Texts.PLAY if open else Texts.LOCKED, "primary" if open else "soft", 28)
		start.custom_minimum_size = Vector2(200, 90)
		start.disabled = not open
		start.pressed.connect(func() -> void: chosen.emit(level["id"]))
		row.add_child(start)
		var stars := Stars.new(Missions.count(mask), level["goals"].size(), 34.0)
		stars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(stars)
		var who := VBoxContainer.new()
		who.custom_minimum_size.x = 300
		who.alignment = BoxContainer.ALIGNMENT_CENTER
		who.add_theme_constant_override("separation", 0)
		who.add_child(Style.label("%d. %s" % [i + 1, Texts.LEVEL_NAMES[level["id"]]], 30, Style.LAMP if open else Style.MUTED, true))
		var role: String = Texts.AS_VICTIM if level["role"] == "victim" else Texts.AS_HUNTER
		who.add_child(Style.label("%s  •  %s" % [Maps.ALL[level["map"]]["name"], role], 20, Style.MUTED))
		row.add_child(who)
	for text in [Texts.MORE_MISSIONS, Texts.NEXT_CHAPTER]:
		var soon := tile(Style.PANEL_SOFT, 18)
		soon.add_child(Style.label(text, 26, Style.MUTED))
		list.add_child(soon)
