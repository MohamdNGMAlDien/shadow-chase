extends "res://ui/page.gd"
# المخزن: التحف التي التقطتها، مرئية بعددها

const Catalog = preload("res://config/catalog.gd")
const Icon = preload("res://ui/collectible_icon.gd")


func title() -> String:
	return Texts.COLLECTION


func fill(data: Dictionary) -> void:
	body.add_child(Style.label(Texts.COLLECTION_HINT, 22, Style.MUTED))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 16)
	body.add_child(grid)
	for item in Catalog.COLLECTIBLES:
		var count: int = data["collection"].get(item["id"], 0)
		var box := tile(Style.PANEL, 16)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.custom_minimum_size.y = 300
		grid.add_child(box)
		var column := VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(column)
		var icon := Icon.new()
		icon.id = item["id"]
		icon.found = count > 0
		column.add_child(icon)
		column.add_child(Style.label(item["name"] if count > 0 else Texts.UNKNOWN_ITEM, 22, Style.TEXT, true))
		column.add_child(Style.label("× %d" % count if count > 0 else Texts.NOT_FOUND, 24 if count > 0 else 18, Style.LAMP if count > 0 else Style.MUTED))
		if item["rare"]:
			column.add_child(Style.label(Texts.RARE, 18, Style.DANGER))
