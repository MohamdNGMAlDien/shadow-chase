extends SceneTree
const Profile = preload("res://data/profile.gd")
const ProfilePage = preload("res://ui/profile_page.gd")
const StorePage = preload("res://ui/store_page.gd")
const CollectionPage = preload("res://ui/collection_page.gd")
const FriendsPage = preload("res://ui/friends_page.gd")
const MissionsPage = preload("res://ui/missions_page.gd")
const Missions = preload("res://config/missions.gd")
const Balance = preload("res://config/balance.gd")
const Maps = preload("res://world/maps.gd")
# تجربة آلية على GitHub: تشغّل جولات على كل خريطة لكشف الأخطاء البرمجية


func _initialize() -> void:
	_run()


# يمر بخطوات التدريب كلها بمحاكاة ما يفعله اللاعب
func _training(role: String) -> bool:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tutorial = main.tutorial
	tutorial.start(role)
	var game = main.game
	var me = main.players.get_node("1")
	var seen: int = -1
	var frames: int = 0
	while tutorial.step >= 0 and frames < 20000:
		await physics_frame
		frames += 1
		var step: int = tutorial.step
		if step < 0:
			break
		if step != seen:
			seen = step
			print("training ", role, " step ", step)
		var target = tutorial.target
		if role == "victim":
			if step == 0 or step == 1:
				me.is_crouching = step == 1
				me.position.z += 0.03 if (frames / 30) % 2 == 0 else -0.03
			elif step == 2 and target != null:
				me.is_crouching = false
				me.position = target + Vector3(0, 0.1, 0)
				main.hideouts.request_hide.rpc_id(1, tutorial._nearest_spot())
			elif step == 3:
				main.hideouts.request_leave.rpc_id(1)
			elif step == 4 and game.dodge_left > 0.0:
				game.press(me)
			elif (step == 5 or step == 6) and target != null:
				me.position = target + Vector3(0, 0.1, 0)
		else:
			if (step == 0 or step == 2) and target != null:
				me.position = target + Vector3(0, 0.1, 1.2)
				me.pivot.rotation.y = 0.0
				me.model.rotation.y = 0.0
				if step == 2:
					game.press(me)
			elif step == 1:
				game.listen()
			elif step == 3 and target != null:
				me.position = target + Vector3(0, 0.1, 0)
				game.press(me)
	var ok: bool = tutorial.step < 0
	if not ok:
		printerr("SMOKE FAIL: training ", role, " stuck at ", tutorial.step)
	main.queue_free()
	for i in 5:
		await process_frame
	return ok


# المنطقة تتأخر بعد المفتاح، ثم تنتقل، ولا تنتقل في آخر الجولة
func _zones() -> bool:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.menu.victim_count = 1
	main._solo(false)
	var game = main.game
	var me = main.players.get_node("1")
	main.players.get_node("2").freeze(999.0)
	game.wait_left = 0.0
	game.time_left = game.round_length - 20.0
	for i in 10:
		await physics_frame
	me.position = game.keys[0].position + Vector3(0, 0.1, 0)
	for i in 10:
		await physics_frame
	var waiting: bool = game.key_holders.has(1) and game.my_zone == null and game.zone_wait.has(1)
	game.zone_wait[1] = 0.05
	for i in 10:
		await physics_frame
	var shown: bool = game.my_zone != null
	var first: Vector3 = game.zones.get(1, Vector3.ZERO)
	game.zone_move[1] = 0.05
	for i in 10:
		await physics_frame
	var moved: bool = game.zones.get(1, Vector3.ZERO) != first and game.my_zone != null and game.my_zone.position == game.zones[1]
	game.time_left = 20.0
	for i in 10:
		await physics_frame
	var last: Vector3 = game.zones[1]
	game.zone_move[1] = 0.05
	for i in 10:
		await physics_frame
	var stays: bool = game.zones[1] == last
	main.queue_free()
	for i in 5:
		await process_frame
	if not (waiting and shown and moved and stays):
		printerr("SMOKE FAIL: zones ", [waiting, shown, moved, stays])
		return false
	print("zones ok")
	return true


# المدرسة: تظهر المولدات بعد المهلة، وتفتح المنطقة حين تعمل، والتخريب يبدل المولد
func _devices() -> bool:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	main._start_game()
	main._spawn(2, true)
	main.game.bots[2] = true
	var game = main.game
	var devices = game.devices
	var me = main.players.get_node("1")
	var hunter = main.players.get_node("2")
	game.start_round.rpc(2, 0.0, {}, [2], 2, 5, 1, 0)
	hunter.freeze(999.0)
	for i in 10:
		await physics_frame
	var early: bool = not devices.active and game.keys.is_empty()
	game.time_left = game.round_length - Balance.GEN_DELAY - 1.0
	for i in 20:
		await physics_frame
	var started: bool = devices.active and devices.need == 2 and devices.states.count(1) == 2 and not devices.zone_open
	var first: int = devices.states.find(1)
	me.position = devices.sites[first] + Vector3(0.9, 0.1, 0)
	devices.progress[first] = 0.9
	main.touch.held = true      # كإصبع على زر «شغّل»
	for i in 60:
		await physics_frame
	var one: bool = devices.states[first] == 2
	main.touch.held = false
	# الصياد يخرّبه
	hunter.unfreeze()
	game.bots.erase(2)
	hunter.position = devices.sites[first] + Vector3(-0.9, 0.1, 0)
	me.position = main.world.data["start"] + Vector3(0, 0.1, 0)
	devices.holding[2] = true
	for i in 240:
		await physics_frame
	var broken: bool = devices.states[first] == 3 and devices.states.count(1) == 2 and devices.cooldown > 0.0
	devices.holding.clear()
	game.bots[2] = true
	hunter.freeze(999.0)
	for i in devices.states.size():
		if devices.states[i] == 1:
			devices.states[i] = 2
	for i in 20:
		await physics_frame
	var opened: bool = devices.zone_open and game.my_zone != null
	var spot: Vector3 = devices.zone_pos
	devices.zone_left = 0.05
	for i in 20:
		await physics_frame
	var shut: bool = not devices.zone_open and game.my_zone == null
	devices.zone_left = 0.05
	for i in 20:
		await physics_frame
	var moved: bool = devices.zone_open and devices.zone_pos != spot
	me.position = devices.zone_pos + Vector3(0, 0.1, 0)
	for i in 20:
		await physics_frame
	var safe: bool = game.safe.has(1)
	main.queue_free()
	for i in 5:
		await process_frame
	var all: Array = [early, started, one, broken, opened, shut, moved, safe]
	if all.has(false):
		printerr("SMOKE FAIL: devices ", all)
		return false
	print("devices ok")
	return true


# يشغّل كل مرحلة قليلاً ثم ينهيها بفوز مصطنع، ويتأكد من حفظ النجوم
func _missions() -> bool:
	var data: Dictionary = Profile.load_data()
	data["missions"] = {}
	Profile.save_data(data)
	for level in Missions.LEVELS:
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.start_mission(level["id"])
		for i in 300:
			await physics_frame
		var game = main.game
		if not game.over:
			if level["role"] == "victim":
				game.safe[1] = true
			else:
				game.catches = game.victim_total
			game._finish.rpc("test")
		await process_frame
		var stars: int = Profile.load_data()["missions"].get(level["id"], 0)
		var won: bool = game.safe.has(1) or level["role"] == "hunter"
		if won and (stars == 0 or not main.screen.results.visible):
			printerr("SMOKE FAIL: mission ", level["id"], " stars ", stars)
			return false
		print("mission ok ", level["id"], " stars ", stars)
		main.queue_free()
		for i in 5:
			await process_frame
	return true


# يفتح كل صفحة، ويتأكد أنها داخل الشاشة، ويجرب الشراء
func _pages(main, view: Rect2) -> void:
	var data: Dictionary = Profile.load_data()
	data["coins"] = 500
	for i in 6:
		Profile.add_friend(data, "%016x" % (i + 1), "صديق %d" % i, "rogue")
	Profile.save_data(data)
	for script in [ProfilePage, StorePage, CollectionPage, FriendsPage, MissionsPage]:
		main.menu.open_page(script)
		for i in 5:
			await process_frame
		for node in main.menu.page.find_children("*", "Control", true, false):
			var scrolled: bool = false
			var parent: Node = node.get_parent()
			while parent != main.menu.page:
				scrolled = scrolled or parent is ScrollContainer
				parent = parent.get_parent()
			if not scrolled and node.is_visible_in_tree() and not view.grow(1.0).encloses(node.get_global_rect()):
				printerr("SMOKE FAIL: page off screen ", script.resource_path, " ", node.get_class(), " ", node.get_global_rect())
				quit(1)
				return
		if script == StorePage:
			main.menu.page._selected = "rogue_rose"
			main.menu.page._press()
			if Profile.load_data()["coins"] != 500:
				printerr("SMOKE FAIL: bought without confirm")
				quit(1)
				return
			main.menu.page._act()
			data = Profile.load_data()
			if data["look_victim"] != "rogue_rose" or data["coins"] != 460:
				printerr("SMOKE FAIL: could not buy")
				quit(1)
				return
		if script == StorePage and (not main.menu.close_page() or main.menu.page._selected != ""):
			printerr("SMOKE FAIL: store back")
			quit(1)
			return
		main.menu.close_page()
		for i in 3:
			await process_frame
	print("pages ok")


func _run() -> void:
	TranslationServer.set_locale("ar")   # كهاتف لغته عربية
	for role in ["victim", "hunter"]:
		if not await _training(role):
			quit(1)
			return
	print("training ok")
	if not await _devices():
		quit(1)
		return
	if not await _zones():
		quit(1)
		return
	Engine.time_scale = 4.0
	if not await _missions():
		quit(1)
		return
	Engine.time_scale = 1.0
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if main.menu.is_layout_rtl():
		printerr("SMOKE FAIL: UI is mirrored")
		quit(1)
		return
	for i in 5:
		await process_frame
	# لا يخرج شيء من القائمة عن الشاشة
	var view: Rect2 = main.get_viewport().get_visible_rect()
	for id in ["main", "solo", "friends"]:
		main.menu.show_view(id)
		for i in 5:
			await process_frame
		for node in main.menu.find_children("*", "Control", true, false) + main.discovery.panel.find_children("*", "Control", true, false):
			if node.is_visible_in_tree() and not view.grow(1.0).encloses(node.get_global_rect()):
				printerr("SMOKE FAIL: off screen ", id, " ", node.get_class(), " ", node.get_global_rect())
				quit(1)
				return
	if not main.menu.back() or main.menu.view != "main" or main.menu.back():
		printerr("SMOKE FAIL: back")
		quit(1)
		return
	print("layout ok")
	await _pages(main, view)
	# إعلان غرفة وهمية: يجب أن يظهر في القائمة
	main.menu.show_view("friends")
	var beacon := PacketPeerUDP.new()
	beacon.set_dest_address("127.0.0.1", 7778)
	for i in 10:
		await process_frame
		beacon.put_packet("SHADOWCHASE1|1|test|0000000000000001".to_utf8_buffer())
	for i in 3:
		await process_frame
	if main.discovery.rooms.is_empty():
		printerr("SMOKE FAIL: room not discovered")
		quit(1)
		return
	if not main.discovery._buttons[0].text.begins_with("★"):
		printerr("SMOKE FAIL: friend room not marked")
		quit(1)
		return
	print("discovery ok")
	Engine.time_scale = 6.0
	main.menu.victim_count = 8
	main._solo(false)
	for map in Maps.ALL.size():
		for hunter in [1, 2]:
			main.game.start_round.rpc(hunter, 0.5, {}, [hunter], map, 7 + map + hunter, 8, 0)
			for i in 900:
				await physics_frame
				# نقبض على اللاعب البشري فنختبر المتابعة
				if i == 200 and hunter == 2 and not main.game.is_done(1):
					main.game._caught.rpc(1)
				if i == 300 and hunter == 2 and not main.game.over:
					main._on_crouch()
					print("spectating: ", main.spectator.label(), " camera ", main.spectator.camera.current)
				if i == 450:
					main.game.time_left = minf(main.game.time_left, 31.0)
			if not main.game.over:
				main.game._finish.rpc("test")
			await process_frame
			print("round ok: map ", map, " hunter ", hunter, " caught ", main.game.caught.size(), " safe ", main.game.safe.size(), " keys ", main.game.key_holders.size())
	# أزرار اللاعب البشري: اختباء ثم خروج
	main.game.start_round.rpc(2, 0.5, {}, [2], 0, 3, 8, 0)
	for i in 30:
		await physics_frame
	var me = main.players.get_node("1")
	me.position = main.hideouts.spots[0].entry_point
	main._on_crouch()
	main._on_action()
	await process_frame
	if main.hideouts.spot_of(1) != 0:
		printerr("SMOKE FAIL: could not hide")
		quit(1)
		return
	main._on_action()
	await process_frame
	if main.hideouts.spot_of(1) != -1:
		printerr("SMOKE FAIL: could not leave")
		quit(1)
		return
	print("hide ok")
	main.game._finish.rpc("test")
	await process_frame
	# قائمة اللعب وأزرار الإعدادات
	main.hud.open(true)
	for button in [main.hud._sensitivity, main.hud._sound, main.hud._music, main.hud._vibration]:
		for i in 3:
			button.pressed.emit()
	await process_frame
	main.hud.open(false)
	print("menu ok")
	main._rematch()
	for i in 120:
		await physics_frame
	print("SMOKE OK")
	quit()
