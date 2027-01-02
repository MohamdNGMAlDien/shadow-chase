extends SceneTree
# اختبارات القواعد: أرقام التوازن والنقاط. تتوقف برمز 1 عند أي خطأ

const Balance = preload("res://config/balance.gd")
const Texts = preload("res://config/texts.gd")
const Scoring = preload("res://game/scoring.gd")
const Maps = preload("res://world/maps.gd")
const Missions = preload("res://config/missions.gd")
const Catalog = preload("res://config/catalog.gd")
const Profile = preload("res://data/profile.gd")

var _failed: int = 0


func _initialize() -> void:
	_tiers()
	_scores()
	_maps()
	_doors()
	_keys()
	_profile()
	if _failed == 0:
		print("TESTS OK")
	quit(1 if _failed > 0 else 0)


func _check(name: String, got, want) -> void:
	if got != want:
		_failed += 1
		printerr("TEST FAIL: ", name, " got ", got, " want ", want)


# المفتاح على الأرض: لا يجوز أن يقع تحت صندوق أو أثاث
func _keys() -> void:
	for map in Maps.ALL:
		for key in map["key_points"]:
			for cover in map["covers"]:
				var inside: bool = absf(key.x - cover[0].x) < cover[1].x / 2.0 and absf(key.z - cover[0].z) < cover[1].z / 2.0
				_check(map["name"] + " key under cover " + str(key), inside, false)
			for prop in map["props"]:
				if prop[3] is Vector3:
					var under: bool = absf(key.x - prop[1].x) < prop[3].x / 2.0 and absf(key.z - prop[1].z) < prop[3].z / 2.0
					_check(map["name"] + " key under prop " + str(key), under, false)


func _profile() -> void:
	var quitter: Dictionary = {"points": 50}
	Profile.penalize(quitter)
	_check("penalty", quitter["points"], 30)
	Profile.penalize(quitter)
	Profile.penalize(quitter)
	_check("penalty floor", quitter["points"], 0)
	_check("level start", Profile.level_info(0)["level"], 1)
	_check("level two", Profile.level_info(100)["level"], 2)
	_check("level three", Profile.level_info(250)["level"], 3)
	var data: Dictionary = Profile.DEFAULTS.duplicate(true)
	_check("free look owned", Profile.owns(data, "rogue"), true)
	_check("no coins", Profile.buy(data, "rogue_gold"), false)
	data["coins"] = 100
	_check("buy", Profile.buy(data, "mage_sea"), true)
	_check("paid", data["coins"], 40)
	_check("worn", data["look_victim"], "mage_sea")
	_check("no double buy", Profile.buy(data, "mage_sea"), false)
	Profile.collect(data, "gem", 3)
	Profile.collect(data, "ruby", 1)
	_check("gems", Profile.progress(data, "collect:gem"), 3)
	_check("rares", Profile.progress(data, "rares"), 1)
	# الأصدقاء
	data["uid"] = "aaaaaaaaaaaaaaaa"
	var other: String = "0123456789abcdef"
	_check("bad uid", Profile.add_friend(data, "x|y", "a", ""), false)
	_check("not myself", Profile.add_friend(data, data["uid"], "a", ""), false)
	_check("add friend", Profile.add_friend(data, other, "سالم", "mage_sea"), true)
	Profile.played_with(data, other)
	Profile.add_friend(data, other, "سالم الجديد", "rogue")
	_check("renamed", data["friends"][other]["name"], "سالم الجديد")
	_check("games kept", data["friends"][other]["games"], 1)
	Profile.remove_friend(data, other)
	_check("removed", Profile.is_friend(data, other), false)
	_check("saved uid stays", Profile.load_data()["uid"], Profile.load_data()["uid"])
	_check("uid made", Profile.valid_uid(Profile.load_data()["uid"]), true)
	_missions()
	for look in Catalog.LOOKS:
		_check("model " + look["id"], ResourceLoader.exists("res://characters/" + look["model"] + ".glb"), true)


func _missions() -> void:
	var result: Dictionary = {"escaped": true, "items": 2, "seen": false, "caught": 0, "victims": 1, "time_left": 100.0, "round_length": 180.0}
	var first: Dictionary = Missions.LEVELS[0]
	_check("all stars", Missions.earned(first, result), 7)
	result["escaped"] = false
	_check("no escape no stars", Missions.earned(first, result), 0)
	var hunt: Dictionary = {"escaped": false, "items": 0, "seen": false, "caught": 1, "victims": 2, "time_left": 100.0, "round_length": 180.0}
	_check("one catch", Missions.earned(Missions.LEVELS[1], hunt), 1)
	hunt["caught"] = 2
	_check("all early", Missions.earned(Missions.LEVELS[1], hunt), 7)
	hunt["time_left"] = 20.0
	_check("all late", Missions.earned(Missions.LEVELS[1], hunt), 3)
	var data: Dictionary = Profile.DEFAULTS.duplicate(true)
	_check("locked", Missions.unlocked(data, 1), false)
	_check("first coins", Missions.record(data, "c1_1", 1), 10)
	_check("unlocked", Missions.unlocked(data, 1), true)
	_check("new star only", Missions.record(data, "c1_1", 5), 10)
	_check("no repeat", Missions.record(data, "c1_1", 7), 10)
	_check("done", Missions.record(data, "c1_1", 7), 0)
	for level in Missions.LEVELS:
		_check("goals " + level["id"], level["goals"].size(), 3)


func _tiers() -> void:
	_check("generators 1", Balance.generators_needed(1), 2)
	_check("generators 5", Balance.generators_needed(5), 3)
	_check("generators 8", Balance.generators_needed(8), 4)
	for map in Maps.ALL:
		if map.has("generators"):
			_check(map["name"] + " generator sites", map["generators"].size() >= 6, true)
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


# لا شيء يسد باباً: يجب أن يمر جسم أعرض من اللاعب عبر كل فتحة
func _doors() -> void:
	for map in Maps.ALL:
		var floors: Array = []
		for area in map["areas"]:
			floors.append(area[0])
		floors.append_array(map["doors"])
		# كل ما قد يقف في الطريق، بما فيه كل المخابئ والسواتر المحتملة
		var blocks: Array = []
		for prop in map["props"]:
			if prop[3] != Vector3.ZERO:
				blocks.append(_footprint(prop[1], prop[3]))
		for spot in map["spots"]:
			blocks.append(_footprint(spot[1], Vector3(1.2, 1, 2.2) if spot[0] == "bed" else Vector3(0.8, 1, 1.4)))
		for cover in map["covers"]:
			blocks.append(_footprint(cover[0], cover[1]))
		for post in map.get("posts", []):
			blocks.append(_footprint(Vector3(post.x, 0, post.y), Vector3(0.24, 1, 0.24)))
		for door in map["doors"]:
			_check(map["name"] + " door " + str(door.position), _passable(door, floors, blocks, 0.55), true)


func _footprint(center: Vector3, size: Vector3) -> Rect2:
	return Rect2(center.x - size.x / 2.0, center.z - size.z / 2.0, size.x, size.z)


func _clear(point: Vector2, radius: float, floors: Array, blocks: Array) -> bool:
	for dx in [-radius, 0.0, radius]:
		for dz in [-radius, 0.0, radius]:
			var cell := Vector2i(floori(point.x + dx * 0.999), floori(point.y + dz * 0.999))
			if not floors.any(func(rect: Rect2i) -> bool: return rect.has_point(cell)):
				return false
	for block in blocks:
		if point.distance_to(point.clamp(block.position, block.end)) < radius:
			return false
	return true


# بحث في شبكة دقيقة من جهة الباب إلى جهته الأخرى
func _passable(door: Rect2i, floors: Array, blocks: Array, radius: float) -> bool:
	const STEP: float = 0.1
	var sideways: bool = door.size.x == 1 and door.size.y == 2    # يُعبر على محور x
	var margin := Vector2(2.0, 1.5) if sideways else Vector2(1.5, 2.0)
	var origin: Vector2 = Vector2(door.position) - margin
	var span: Vector2 = Vector2(door.size) + margin * 2.0
	var count := Vector2i(int(span.x / STEP) + 1, int(span.y / STEP) + 1)
	var seen: Dictionary = {}
	var queue: Array[Vector2i] = []
	for i in (count.y if sideways else count.x):
		var cell := Vector2i(0, i) if sideways else Vector2i(i, 0)
		if _clear(origin + Vector2(cell) * STEP, radius, floors, blocks):
			seen[cell] = true
			queue.append(cell)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		if (sideways and at.x == count.x - 1) or (not sideways and at.y == count.y - 1):
			return true
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if next.x < 0 or next.y < 0 or next.x >= count.x or next.y >= count.y or seen.has(next):
				continue
			seen[next] = true
			if _clear(origin + Vector2(next) * STEP, radius, floors, blocks):
				queue.append(next)
	return false
