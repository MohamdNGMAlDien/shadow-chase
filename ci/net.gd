extends SceneTree
# لعبة جماعية حقيقية بين عمليتين على الجهاز نفسه: مضيف ومنضم
# التشغيل: --script ci/net.gd -- host   أو   -- join

const Profile = preload("res://data/profile.gd")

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
	# العمليتان على جهاز واحد، فلكل منهما ملف ومعرّف
	Profile.path = "user://net_%s.cfg" % ("host" if hosting else "join")
	DirAccess.remove_absolute(Profile.path)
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
		# غياب الضحية لا يوقف اللعب
		var before: float = main.game.time_left + main.game.wait_left
		await _until(func() -> bool: return false, 5.0)
		if main.presence.paused:
			return _fail("paused for a victim")
		if before - (main.game.time_left + main.game.wait_left) < 3.0:
			return _fail("clock stopped for a victim")
		main.game._finish.rpc("test")
	else:
		main.presence.mute = true
		await _until(func() -> bool: return false, 4.0)
		main.presence.mute = false
	if not await _until(func() -> bool: return main.game.over and main.game.totals.size() == 2, 30.0):
		return _fail("no scoreboard")
	# طلب صداقة بين الجولتين: المنضم يطلب والمضيف يقبل
	if hosting:
		if not await _until(func() -> bool: return not main.friends.incoming.is_empty(), 10.0):
			return _fail("no friend request")
		main.friends.answer(main.friends.incoming.keys()[0], true)
	else:
		await _until(func() -> bool: return false, 0.5)
		main.friends.ask(1)
	if not await _until(func() -> bool: return Profile.load_data()["friends"].size() == 1, 10.0):
		return _fail("not friends")
	await _until(func() -> bool: return false, 1.0)
	# المنضم يغادر ثم يعود دون إعادة إنشاء الغرفة
	if hosting:
		if not await _until(func() -> bool: return main.players.get_child_count() == 1, 20.0):
			return _fail("leave not seen")
		if not await _until(func() -> bool: return main.players.get_child_count() == 2, 30.0):
			return _fail("no rejoin")
		await _until(func() -> bool: return false, 2.0)
		main._rematch()
		await _until(func() -> bool: return false, 2.0)
		if main.game.over or main.game.hunter_id == 1:
			return _fail("rematch after rejoin")
		# الصياد الغائب يوقف الجولة، ثم يُعرض إنهاؤها
		main.presence.free_after = 3.0
		if not await _until(func() -> bool: return main.presence.paused, 20.0):
			return _fail("not paused for the hunter")
		var frozen: float = main.game.time_left + main.game.wait_left
		await _until(func() -> bool: return false, 1.0)
		if absf(main.game.time_left + main.game.wait_left - frozen) > 0.05:
			return _fail("clock ran while paused")
		if not await _until(func() -> bool: return main.presence.free_exit, 10.0):
			return _fail("no free exit")
		main.presence.give_up()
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
		await _until(func() -> bool: return false, 2.0)
		main.presence.mute = true
		if not await _until(func() -> bool: return main.game.over, 30.0):
			return _fail("round not ended for absent hunter")
		main.presence.mute = false
		await _drop()
	var friends: Dictionary = Profile.load_data()["friends"]
	if friends.size() != 1 or friends.values()[0]["games"] != 1:
		return _fail("games together " + str(friends))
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
