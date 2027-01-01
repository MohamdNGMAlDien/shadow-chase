extends SceneTree
# لعبة جماعية حقيقية بين عمليتين على الجهاز نفسه: مضيف ومنضم
# التشغيل: --script ci/net.gd -- host   أو   -- join

var main


func _initialize() -> void:
	_run("host" in OS.get_cmdline_user_args())


func _fail(text: String) -> void:
	printerr("NET FAIL: ", text)
	quit(1)


# ينتظر حتى يتحقق الشرط أو تمضي المهلة بالثواني
func _until(condition: Callable, seconds: float) -> bool:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return condition.call()


func _run(hosting: bool) -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if hosting:
		main._host()
		if not await _until(func() -> bool: return main.players.get_child_count() == 2, 40.0):
			return _fail("no one joined")
		await _until(func() -> bool: return false, 1.0)
		main._start_chase()
	else:
		await _until(func() -> bool: return false, 3.0)
		main.menu.ip_input.text = "127.0.0.1"
		main._join()
	if not await _until(func() -> bool: return main.game.active, 30.0):
		return _fail("round did not start")
	if main.game.hunter_id != 1 or main.game.victim_total != 1 or main.players.get_child_count() != 2:
		return _fail("wrong round state")
	await _until(func() -> bool: return false, 2.0)
	main._on_crouch()
	main._on_action()
	if main.names.size() != 2:
		return _fail("names not shared")
	if main.looks.size() != 2:
		return _fail("looks not shared")
	if hosting:
		# خروج مؤقت للمنضم: تتوقف الجولة ثم تُستأنف
		if not await _until(func() -> bool: return main.presence.paused, 15.0):
			return _fail("not paused")
		var frozen: float = main.game.time_left + main.game.wait_left
		await _until(func() -> bool: return false, 1.0)
		if absf(main.game.time_left + main.game.wait_left - frozen) > 0.05:
			return _fail("clock ran while paused")
		if not await _until(func() -> bool: return not main.presence.paused, 15.0):
			return _fail("not resumed")
		await _until(func() -> bool: return false, 1.0)
		main.game._finish.rpc("test")
	else:
		main.presence.mute = true
		await _until(func() -> bool: return false, 6.0)
		main.presence.mute = false
	if not await _until(func() -> bool: return main.game.over and main.game.totals.size() == 2, 30.0):
		return _fail("no scoreboard")
	# المنضم يغادر ثم يعود دون إعادة إنشاء الغرفة
	if hosting:
		if not await _until(func() -> bool: return main.players.get_child_count() == 1, 20.0):
			return _fail("leave not seen")
		if not await _until(func() -> bool: return main.players.get_child_count() == 2, 30.0):
			return _fail("no rejoin")
		await _until(func() -> bool: return false, 2.0)
		main._rematch()
		await _until(func() -> bool: return false, 2.0)
		if main.game.over:
			return _fail("rematch after rejoin")
		if not await _until(func() -> bool: return main.game.over and main.players.get_child_count() == 1, 30.0):
			return _fail("round did not end after leaving")
	else:
		await _until(func() -> bool: return false, 1.0)
		await _drop()
		await _until(func() -> bool: return false, 2.0)
		main.menu.ip_input.text = "127.0.0.1"
		main._join()
		if not await _until(func() -> bool: return main.game.active and not main.game.over, 30.0):
			return _fail("no round after rejoin")
		await _until(func() -> bool: return false, 3.0)
		await _drop()
	print("NET OK ", "host" if hosting else "join")
	quit()


# يغلق الاتصال ويبدأ اللعبة من جديد، كمن خرج وعاد
func _drop() -> void:
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	main.queue_free()
	for i in 5:
		await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
