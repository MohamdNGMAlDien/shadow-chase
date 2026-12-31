extends RefCounted
# حساب النقاط: دوال بلا حالة، تختبرها ci/tests.gd

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")


static func hunter(catches: int, victims: int, nobody_safe: bool) -> Dictionary:
	# حصة المقبوض عليهم، فلا يتضخم رصيد الصياد بكثرة الضحايا
	var total: int = roundi(float(Balance.HUNTER_CATCH_POOL) * catches / maxi(victims, 1))
	var lines: Array = [Texts.SCORE_CATCHES % [catches, victims, total]]
	if catches > 0 and nobody_safe:
		total += Balance.HUNTER_SWEEP
		lines.append(Texts.SCORE_SWEEP % Balance.HUNTER_SWEEP)
	return {"total": total, "lines": lines}


static func victim(escaped: bool, items: int, golden: int, dodges: int) -> Dictionary:
	var lines: Array = []
	var total: int = 0
	var loot: int = items * Balance.ITEM_POINTS + golden * Balance.GOLDEN_POINTS
	if escaped:
		total += Balance.ESCAPE_POINTS
		lines.append(Texts.SCORE_ESCAPE % Balance.ESCAPE_POINTS)
	else:
		loot = loot / 2
	if loot > 0:
		lines.append((Texts.SCORE_ITEMS if escaped else Texts.SCORE_ITEMS_HALF) % loot)
	var dodge_points: int = dodges * Balance.DODGE_POINTS
	if dodge_points > 0:
		lines.append(Texts.SCORE_DODGES % dodge_points)
	total += loot + dodge_points
	return {"total": total, "lines": lines}


# عدد جولات المباراة: الاختيار، ولا يتجاوز عدد اللاعبين
static func planned_rounds(players: int, limit: int) -> int:
	return players if limit == 0 else mini(limit, players)
