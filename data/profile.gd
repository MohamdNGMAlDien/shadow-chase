extends RefCounted
# الملف الشخصي محفوظ على الهاتف في user://

const Texts = preload("res://config/texts.gd")
const PATH: String = "user://profile.cfg"
const DEFAULTS: Dictionary = {"name": Texts.DEFAULT_NAME, "points": 0, "coins": 0, "rounds": 0, "escapes": 0, "catches": 0, "golden": 0}


static func load_data() -> Dictionary:
	var file := ConfigFile.new()
	file.load(PATH)   # إن لم يوجد الملف تبقى القيم الافتراضية
	var data: Dictionary = {}
	for key in DEFAULTS:
		data[key] = file.get_value("player", key, DEFAULTS[key])
	return data


static func save_data(data: Dictionary) -> void:
	var file := ConfigFile.new()
	for key in data:
		file.set_value("player", key, data[key])
	file.save(PATH)
