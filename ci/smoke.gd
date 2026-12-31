extends SceneTree
# تجربة آلية على GitHub: تشغّل جولات على كل خريطة لكشف الأخطاء البرمجية


func _initialize() -> void:
	_run()


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# إعلان غرفة وهمية: يجب أن يظهر في القائمة
	var beacon := PacketPeerUDP.new()
	beacon.set_dest_address("127.0.0.1", 7778)
	for i in 10:
		await process_frame
		beacon.put_packet("SHADOWCHASE1|1|test".to_utf8_buffer())
	for i in 3:
		await process_frame
	if main.discovery.rooms.is_empty():
		printerr("SMOKE FAIL: room not discovered")
		quit(1)
		return
	print("discovery ok")
	Engine.time_scale = 6.0
	main.victim_count = 8
	main._solo(false)
	for map in 2:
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
	# قائمة اللعب وأزرار الإعدادات
	main.hud.open(true)
	for button in [main.hud._sensitivity, main.hud._sound, main.hud._vibration]:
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
