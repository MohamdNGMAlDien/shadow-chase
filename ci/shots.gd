extends SceneTree
# يلتقط صوراً من داخل اللعبة لمراجعة الشكل. يحتاج شاشة (xvfb)

var main


func _initialize() -> void:
	_run()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(5)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	image.save_jpg("res://build/shots/" + name + ".jpg", 0.85)
	print("shot ", name)


func _run() -> void:
	TranslationServer.set_locale("ar")   # كهاتف لغته عربية
	root.size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	await _shot("1_menu")
	main.menu.show_view("solo")
	await _shot("1_menu_solo")
	main.menu.show_view("friends")
	await _shot("1_menu_friends")
	main.menu.open_page(load("res://ui/missions_page.gd"))
	await _frames(20)
	await _shot("24_missions")
	main.menu.close_page()
	await _frames(3)
	main.menu.show_view("main")
	var data: Dictionary = load("res://data/profile.gd").load_data()
	data.merge({"points": 640, "coins": 95, "rounds": 14, "escapes": 6, "catches": 9, "matches": 3, "wins": 1,
		"collection": {"gem": 27, "cat": 2, "ruby": 1}}, true)
	load("res://data/profile.gd").save_data(data)
	for entry in [["profile_page", "12_profile"], ["store_page", "13_store"], ["collection_page", "14_collection"]]:
		main.menu.open_page(load("res://ui/" + entry[0] + ".gd"))
		await _frames(30)
		await _shot(entry[1])
		if entry[0] == "store_page":
			for id in ["rogue_rose", "mage_sea", "barbarian_frost"]:
				main.menu.page._open(id)
				await _frames(20)
				await _shot("15_" + id)
			main.menu.page._press()
			await _frames(20)
			await _shot("15_confirm")
			main.menu.page._open("")
			await _frames(3)
		main.menu.close_page()
		await _frames(3)
	main.menu.victim_count = 4
	main._solo(true)
	main.game.start_round.rpc(1, 6.0, {}, [1], 0, 5, 4, 0)
	await _frames(20)
	await _shot("2_help")
	main.game.wait_left = 0.0
	await _frames(90)
	await _shot("3_hunter")
	main.hud.open(true)
	await _shot("4_settings")
	main.hud.open(false)
	main.game._finish.rpc("فاز الصياد!")
	await _shot("5_results")
	for id in [6, 7, 8, 9]:
		main._spawn(id, true)
		main.game.bots[id] = true
	main.game.start_round.rpc(2, 0.1, {}, [2], 1, 5, 8, 0)
	await _frames(60)
	await _shot("6_victim")
	main.game._finish.rpc("انتهت الجولة: نجا 5 من 8")
	await _shot("7_results_many")
	await _view(0, Vector3(23, 0, 24), PI * 0.2, "8_house_lounge")
	await _view(0, Vector3(14.5, 0, 24), 0.0, "9_house_corridor")
	await _view(1, Vector3(17, 0, 20), 0.0, "10_warehouse_hall")
	await _view(1, Vector3(6, 0, 16), 0.0, "11_warehouse_room")
	# المدرسة المهجورة
	for entry in [[Vector3(26, 0, 27), 0.0, "30_school_yard"], [Vector3(20, 0, 19), -PI * 0.75, "31_school_yard_corner"],
			[Vector3(16, 0, 13.5), -PI / 2.0, "32_school_corridor"], [Vector3(16, 0, 42), -PI * 0.3, "33_school_gym"]]:
		await _view(2, entry[0], entry[1], entry[2])
	# المولدات والمنطقة في المدرسة
	main.game.start_round.rpc(2, 0.0, {}, [2], 2, 5, 4, 0)
	await _frames(5)
	main.game.time_left = main.game.round_length - 91.0
	await _frames(20)
	var devices = main.game.devices
	var gen: int = devices.states.find(1)
	var player = main.players.get_node("1")
	player.position = devices.sites[gen] + Vector3(0, 0.1, 1.5)
	player.pivot.rotation = Vector3(-0.35, 0.0, 0)
	devices.progress[gen] = 0.6
	await _frames(30)
	await _shot("34_generator")
	for i in devices.states.size():
		if devices.states[i] == 1:
			devices.states[i] = 2
	await _frames(30)
	player.position = devices.zone_pos + Vector3(0, 0.1, 1.8)
	devices.zone_open = true
	await _frames(20)
	await _shot("35_zone_open")
	# الأصدقاء: غرفة انتظار فيها طلب صداقة، ثم النتائج، ثم صفحة الأصدقاء
	main.queue_free()
	await _frames(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	main._host()
	for entry in [[2, "سالم", "00000000000000a2"], [3, "أحمد", "00000000000000a3"]]:
		main._spawn(entry[0])
		main.names[entry[0]] = entry[1]
		main.uids[entry[0]] = entry[2]
		main.looks[entry[0]] = {"victim": "rogue", "hunter": ""}
	main.friends._add(3)
	main.friends.incoming[2] = true
	await _frames(30)
	await _shot("21_lobby_request")
	main.friends.incoming.clear()
	main.game.start_round.rpc(1, 6.0, {}, [1], 0, 5, 2, 0)
	await _frames(20)
	main.game._finish.rpc("فاز الصياد!")
	await _frames(20)
	await _shot("22_results_friends")
	main.menu.visible = true
	main.menu.open_page(load("res://ui/friends_page.gd"))
	await _frames(30)
	await _shot("23_friends_page")
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	# مرحلة من المهام: أهدافها أول الجولة ثم نتيجتها
	main.queue_free()
	await _frames(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	main.start_mission("c1_1")
	await _frames(30)
	await _shot("25_mission_start")
	main.game.safe[1] = true
	main.game._finish.rpc("تمت النجاة!")
	await _frames(20)
	await _shot("26_mission_result")
	# التدريب: المفتاح على الأرض، ثم المنطقة الآمنة وحركة النصر
	main.queue_free()
	await _frames(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	main.tutorial.open()
	await _frames(10)
	await _shot("16_learn")
	main.tutorial.start("victim")
	await _frames(20)
	await _shot("17_training")
	var me = main.players.get_node("1")
	main.tutorial._go(5)
	await _frames(10)
	var key: Vector3 = main.game.keys[0].position
	_look_at(main, me, key)
	await _frames(40)
	await _shot("18_key")
	me.position = key + Vector3(0, 0.1, 0)
	await _frames(30)
	var zone: Vector3 = main.game.my_zone.position
	_look_at(main, me, zone)
	await _frames(40)
	await _shot("19_zone")
	me.position = zone + Vector3(0, 0.1, 0)
	await _frames(25)
	await _shot("20_victory")
	quit()


# يضع اللاعب على أرض مكشوفة بجوار الهدف وينظر إليه
func _look_at(game_main, me, target: Vector3) -> void:
	var best := Vector3(0, 0, 1)
	var room: float = 0.0
	for direction in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		var free: float = 0.0
		while free < 4.0 and game_main.world._is_floor(int(floor(target.x + direction.x * (free + 0.25))), int(floor(target.z + direction.z * (free + 0.25)))):
			free += 0.25
		if free > room:
			room = free
			best = direction
	me.position = target + best * minf(room - 0.4, 1.8) + Vector3(0, 0.1, 0)
	var yaw: float = atan2(best.x, best.z)
	me.position += Vector3(cos(yaw), 0, -sin(yaw)) * 0.8     # جانباً حتى لا يحجب الهدف
	me.pivot.rotation = Vector3(-0.65, yaw, 0)


# منظر ثابت من داخل الخريطة
func _view(map: int, from: Vector3, yaw: float, name: String) -> void:
	main.game.start_round.rpc(2, 30.0, {}, [2], map, 5, 4, 0)
	await _frames(10)
	main.hud.open(false)
	var camera := Camera3D.new()
	camera.fov = 75.0
	camera.position = from + Vector3(0, 1.9, 0)
	camera.rotation = Vector3(-0.22, yaw, 0)
	main.add_child(camera)
	camera.make_current()
	await _frames(30)
	await _shot(name)
	camera.queue_free()
