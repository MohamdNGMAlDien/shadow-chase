extends RefCounted
# الملف الشخصي محفوظ على الهاتف في user://
# كل قراءة وكتابة تمر من هنا، فيسهل لاحقاً ربطه بحساب ومزامنة

const Texts = preload("res://config/texts.gd")
const Catalog = preload("res://config/catalog.gd")
const Balance = preload("res://config/balance.gd")
const PATH: String = "user://profile.cfg"
const DEFAULTS: Dictionary = {
	"name": Texts.DEFAULT_NAME, "points": 0, "coins": 0, "rounds": 0, "escapes": 0, "catches": 0,
	"golden": 0, "matches": 0, "wins": 0,
	"owned": [], "look_victim": "", "look_hunter": "",   # "" يعني الشكل الافتراضي
	"collection": {},
	"training_done": [],
}


static func load_data() -> Dictionary:
	var file := ConfigFile.new()
	file.load(PATH)   # إن لم يوجد الملف تبقى القيم الافتراضية
	var data: Dictionary = DEFAULTS.duplicate(true)
	for key in DEFAULTS:
		data[key] = file.get_value("player", key, data[key])
	# القطط الملتقطة قبل وجود المخزن
	if data["golden"] > 0 and not data["collection"].has("cat"):
		data["collection"]["cat"] = data["golden"]
	return data


static func save_data(data: Dictionary) -> void:
	var file := ConfigFile.new()
	for key in data:
		file.set_value("player", key, data[key])
	file.save(PATH)


static func penalize(data: Dictionary) -> void:
	data["points"] = maxi(data["points"] - Balance.QUIT_PENALTY, 0)


# المستوى من مجموع النقاط: كل مستوى يحتاج 50 نقطة أكثر من سابقه
static func level_info(points: int) -> Dictionary:
	var level: int = 1
	var need: int = 100
	var left: int = points
	while left >= need:
		left -= need
		level += 1
		need += 50
	return {"level": level, "into": left, "need": need}


static func owns(data: Dictionary, id: String) -> bool:
	var entry: Dictionary = Catalog.look(id)
	return not entry.is_empty() and (entry["price"] == 0 or data["owned"].has(id))


# يشتري ويلبس. يعيد false إن لم تكف العملات
static func buy(data: Dictionary, id: String) -> bool:
	var entry: Dictionary = Catalog.look(id)
	if entry.is_empty() or owns(data, id) or data["coins"] < entry["price"]:
		return false
	data["coins"] -= entry["price"]
	data["owned"].append(id)
	equip(data, id)
	return true


static func equip(data: Dictionary, id: String) -> void:
	if owns(data, id):
		data["look_" + Catalog.look(id)["role"]] = id


static func collect(data: Dictionary, id: String, count: int) -> void:
	if count > 0:
		data["collection"][id] = data["collection"].get(id, 0) + count


static func progress(data: Dictionary, stat: String) -> int:
	if stat == "rares":
		return Catalog.rare_ids().filter(func(id): return data["collection"].get(id, 0) > 0).size()
	if stat.begins_with("collect:"):
		return data["collection"].get(stat.get_slice(":", 1), 0)
	return data.get(stat, 0)
