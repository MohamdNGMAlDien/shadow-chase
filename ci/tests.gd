extends SceneTree
# اختبارات القواعد: أرقام التوازن والنقاط. تتوقف برمز 1 عند أي خطأ

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Scoring = preload("res://game/scoring.gd")
const Maps = preload("res://world/maps.gd")

var _failed: int = 0


func _initialize() -> void:
	_tiers()
	_scores()
	_maps()
	if _failed == 0:
		print("TESTS OK")
	quit(1 if _failed > 0 else 0)


func _check(name: String, got, want) -> void:
	if got != want:
		_failed += 1
		printerr("TEST FAIL: ", name, " got ", got, " want ", want)


func _tiers() -> void:
	_check("3 victims seconds", Balance.round_seconds(3), 180.0)
	_check("4 victims seconds", Balance.round_seconds(4), 240.0)
	_check("8 victims seconds", Balance.round_seconds(8), 300.0)
	_check("listen 1", Balance.listen_cooldown(1), 25.0)
	_check("listen 5", Balance.listen_cooldown(5), 20.0)
	_check("listen 6", Balance.listen_cooldown(6), 15.0)
	_check("hiding 3", Balance.extra_hiding(3), 0)
	_check("hiding 8", Balance.extra_hiding(8), 4)
	_check("items 1", Balance.item_count(1, 11), 6)
	_check("items 8", Balance.item_count(8, 11), 11)


func _scores() -> void:
	_check("hunter none", Scoring.hunter(0, 4, false)["total"], 0)
	_check("hunter half", Scoring.hunter(4, 8, false)["total"], 40)
	_check("hunter sweep", Scoring.hunter(8, 8, true)["total"], 100)
	_check("victim escaped", Scoring.victim(true, 2, 1, 1)["total"], 75)
	_check("victim caught keeps half", Scoring.victim(false, 2, 1, 0)["total"], 20)
	_check("victim nothing", Scoring.victim(false, 0, 0, 0)["total"], 0)
	_check("rounds all", Scoring.planned_rounds(9, 0), 9)
	_check("rounds limit", Scoring.planned_rounds(9, 3), 3)
	_check("rounds capped", Scoring.planned_rounds(2, 5), 2)


# كل خريطة تكفي أكبر عدد من الضحايا
func _maps() -> void:
	for map in Maps.ALL:
		_check(map["name"] + " keys", map["key_points"].size() >= Balance.MAX_VICTIMS, true)
		_check(map["name"] + " zones", map["zone_points"].size() >= Balance.MAX_VICTIMS, true)
		_check(map["name"] + " spots", map["spots"].size() >= Balance.MAX_VICTIMS, true)
