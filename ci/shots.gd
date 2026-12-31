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
	quit()
