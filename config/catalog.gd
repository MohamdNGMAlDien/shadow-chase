extends RefCounted
# كل ما يُجمع أو يُشترى أو يُنجز. إضافة عنصر جديد تكون هنا فقط
# wash: لون الثياب، والأبيض يعني الأصلي. الألوان فاتحة عمداً: لا شخصية أغمق من غيرها، فلا يُشترى تفوق في الاختباء

const LOOKS: Array = [
	# role: ضحية victim أو صياد hunter
	{"id": "rogue", "role": "victim", "name": "المقنّع", "model": "Rogue_Hooded", "wash": Color.WHITE, "price": 0},
	{"id": "mage", "role": "victim", "name": "الساحر", "model": "Mage", "wash": Color.WHITE, "price": 0},
	{"id": "rogue_rose", "role": "victim", "name": "المقنّع الوردي", "model": "Rogue_Hooded", "wash": Color(1.0, 0.45, 0.72), "price": 40},
	{"id": "mage_sea", "role": "victim", "name": "ساحر البحر", "model": "Mage", "wash": Color(0.25, 0.75, 0.9), "price": 60},
	{"id": "rogue_gold", "role": "victim", "name": "المقنّع الذهبي", "model": "Rogue_Hooded", "wash": Color(1.0, 0.78, 0.22), "price": 150},
	{"id": "barbarian", "role": "hunter", "name": "المطارد", "model": "Barbarian", "wash": Color.WHITE, "price": 0},
	{"id": "barbarian_red", "role": "hunter", "name": "المطارد الأحمر", "model": "Barbarian", "wash": Color(0.9, 0.25, 0.22), "price": 80},
	{"id": "barbarian_frost", "role": "hunter", "name": "مطارد الجليد", "model": "Barbarian", "wash": Color(0.55, 0.8, 1.0), "price": 120},
]

# ما يُلتقط أثناء اللعب ويظهر في المخزن. rare: يظهر أحدها أحياناً بدل غرض عادي
const COLLECTIBLES: Array = [
	{"id": "gem", "name": "بلّورة", "rare": false},
	{"id": "cat", "name": "القط الذهبي", "rare": true},
	{"id": "crown", "name": "التاج القديم", "rare": true},
	{"id": "ruby", "name": "الياقوتة", "rare": true},
	{"id": "lantern", "name": "فانوس الظلال", "rare": true},
]

# stat: مفتاح في الملف الشخصي، أو "collect:رقم" أو "rares" لعدد الأنواع النادرة المكتشفة
const ACHIEVEMENTS: Array = [
	{"name": "أول نجاة", "text": "انجُ مرة", "stat": "escapes", "goal": 1},
	{"name": "خبير التخفي", "text": "انجُ 10 مرات", "stat": "escapes", "goal": 10},
	{"name": "أول قبضة", "text": "اقبض على هارب", "stat": "catches", "goal": 1},
	{"name": "صياد ماهر", "text": "اقبض على 25 هارباً", "stat": "catches", "goal": 25},
	{"name": "جامع البلّور", "text": "التقط 20 بلّورة", "stat": "collect:gem", "goal": 20},
	{"name": "صائد الكنوز", "text": "اكتشف كل التحف النادرة", "stat": "rares", "goal": 4},
	{"name": "مواظب", "text": "العب 50 جولة", "stat": "rounds", "goal": 50},
	{"name": "بطل", "text": "افز بخمس مباريات مع أصدقائك", "stat": "wins", "goal": 5},
]


# عنصر بمعرّفه، أو قاموس فارغ إن لم يوجد
static func look(id: String) -> Dictionary:
	for entry in LOOKS:
		if entry["id"] == id:
			return entry
	return {}


static func collectible(id: String) -> Dictionary:
	for entry in COLLECTIBLES:
		if entry["id"] == id:
			return entry
	return {}


static func rare_ids() -> Array:
	return COLLECTIBLES.filter(func(entry): return entry["rare"]).map(func(entry): return entry["id"])
