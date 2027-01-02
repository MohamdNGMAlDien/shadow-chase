extends RefCounted
# المهام الفردية. مرحلة جديدة تعني سطراً جديداً هنا
# goals: [النوع، العدد]. الأول شرط النجاح، وبقيتها نجوم إضافية

const Balance = preload("res://config/balance.gd")

const LEVELS: Array = [
	{"id": "c1_1", "map": 0, "role": "victim", "victims": 1, "difficulty": "easy", "goals": [["escape", 0], ["items", 2], ["unseen", 0]]},
	{"id": "c1_2", "map": 0, "role": "hunter", "victims": 2, "difficulty": "easy", "goals": [["catch", 1], ["catch", 2], ["fast_catch", 0]]},
	{"id": "c1_3", "map": 1, "role": "victim", "victims": 1, "difficulty": "easy", "goals": [["escape", 0], ["items", 3], ["unseen", 0]]},
	{"id": "c1_4", "map": 1, "role": "hunter", "victims": 3, "difficulty": "easy", "goals": [["catch", 2], ["catch", 3], ["fast_catch", 0]]},
	{"id": "c1_5", "map": 0, "role": "victim", "victims": 1, "difficulty": "easy", "goals": [["escape", 0], ["fast_escape", 0], ["unseen", 0]]},
]


static func index_of(id: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i]["id"] == id:
			return i
	return -1


# النجوم المكتسبة كخانات بت. لا شيء إن لم يتحقق الهدف الأول
static func earned(level: Dictionary, result: Dictionary) -> int:
	var mask: int = 0
	var goals: Array = level["goals"]
	for i in goals.size():
		if _met(goals[i], result):
			mask |= 1 << i
		elif i == 0:
			return 0
	return mask


static func _met(goal: Array, result: Dictionary) -> bool:
	var early: bool = result["time_left"] >= result["round_length"] / 2.0
	match goal[0]:
		"escape": return result["escaped"]
		"fast_escape": return result["escaped"] and early
		"items": return result["items"] >= goal[1]
		"unseen": return not result["seen"]
		"catch": return result["caught"] >= goal[1]
		"fast_catch": return result["caught"] >= result["victims"] and early
	return false


static func count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)


static func unlocked(data: Dictionary, index: int) -> bool:
	return index == 0 or data["missions"].get(LEVELS[index - 1]["id"], 0) > 0


# يحفظ النتيجة ويكافئ كل نجمة جديدة مرة واحدة. يعيد العملات المكتسبة
static func record(data: Dictionary, id: String, mask: int) -> int:
	var before: int = data["missions"].get(id, 0)
	var after: int = before | mask
	var coins: int = (count(after) - count(before)) * Balance.STAR_COINS
	data["missions"][id] = after
	data["coins"] += coins
	return coins
