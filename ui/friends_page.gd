extends "res://ui/page.gd"
# قائمة الأصدقاء: الاسم والشخصية وعدد الجولات معاً، مع الحذف بتأكيد

const Catalog = preload("res://config/catalog.gd")

var _asked: String = ""   # من ضُغط حذفه مرة وينتظر التأكيد


func title() -> String:
	return Texts.FRIENDS


func fill(data: Dictionary) -> void:
	var friends: Dictionary = data["friends"]
	body.add_child(Style.label(Texts.MY_ID % data["uid"].to_upper(), 20, Style.MUTED))
	if friends.is_empty():
		var empty := Style.label(Texts.NO_FRIENDS, 28, Style.MUTED)
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		body.add_child(empty)
		return
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroller(body).add_child(list)
	var ids: Array = friends.keys()
	ids.sort_custom(func(a, b): return friends[a]["games"] > friends[b]["games"])
	for uid in ids:
		var friend: Dictionary = friends[uid]
		var card := tile(Style.PANEL)
		list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)
		var remove := button(Texts.CONFIRM_REMOVE if _asked == uid else Texts.REMOVE, "outline" if _asked == uid else "soft", 24)
		remove.custom_minimum_size = Vector2(220, 72)
		remove.pressed.connect(_remove.bind(uid))
		row.add_child(remove)
		var details := Style.label(Texts.GAMES_TOGETHER % friend["games"], 22, Style.MUTED)
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(details)
		var who := Style.label(friend["name"], 30, Style.LAMP, true)
		var look: Dictionary = Catalog.look(friend["look"])
		if not look.is_empty():
			who.text += "\n" + look["name"]
			who.add_theme_font_size_override("font_size", 24)
		who.custom_minimum_size.x = 280
		who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(who)


func _remove(uid: String) -> void:
	if _asked != uid:
		_asked = uid
	else:
		var data: Dictionary = Profile.load_data()
		Profile.remove_friend(data, uid)
		Profile.save_data(data)
		_asked = ""
	refresh.call_deferred()
