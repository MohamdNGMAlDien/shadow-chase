extends Node
# المخابئ المغلقة: المضيف هو من يقرر من يدخلها

const Balance = preload("res://config/balance.gd")
const SpotScript = preload("res://world/hiding_spot.gd")

var main
var spots: Array = []


# مخابئ الجولة الجديدة
func build(list: Array) -> void:
	for spot in spots:
		main.remove_child(spot)
		spot.queue_free()
	spots.clear()
	for entry in list:
		var spot: Node3D = SpotScript.new()
		spot.kind = entry[0]
		spot.position = entry[1]
		spot.turn = entry[2]
		main.add_child(spot)
		main.world.block(entry[1], Vector3(1.2, 1, 2.2) if entry[0] == "bed" else Vector3(0.8, 1, 1.4))
		spots.append(spot)


func spot_of(id: int) -> int:
	for i in spots.size():
		if spots[i].occupant == id:
			return i
	return -1


# أقرب مخبأ فارغ في متناول اللاعب
func free_spot_near(pos: Vector3) -> int:
	for i in spots.size():
		if spots[i].occupant == 0 and pos.distance_to(spots[i].entry_point) <= Balance.REACH:
			return i
	return -1


func spot_near(pos: Vector3, reach: float) -> int:
	for i in spots.size():
		if pos.distance_to(spots[i].entry_point) <= reach:
			return i
	return -1


@rpc("any_peer", "call_local", "reliable")
func request_hide(index: int) -> void:
	if not multiplayer.is_server() or index < 0 or index >= spots.size():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var game = main.game
	if game.active and (game.over or id == game.hunter_id or game.is_done(id)):
		return
	var player: Node3D = main.players.get_node_or_null(str(id))
	if player == null or spots[index].occupant != 0 or spot_of(id) != -1:
		return
	# هامش إضافي لتأخر الشبكة
	if player.position.distance_to(spots[index].entry_point) > Balance.REACH + 0.7:
		return
	set_occupant.rpc(index, id)


@rpc("any_peer", "call_local", "reliable")
func request_leave() -> void:
	if not multiplayer.is_server():
		return
	var index: int = spot_of(multiplayer.get_remote_sender_id())
	if index != -1:
		set_occupant.rpc(index, 0)


@rpc("authority", "call_local", "reliable")
func set_occupant(index: int, id: int) -> void:
	var spot: Node3D = spots[index]
	var previous: int = spot.occupant
	spot.occupant = id
	var player: Node3D = main.players.get_node_or_null(str(id if id != 0 else previous))
	if player == null:
		return
	if id != 0:
		player.enter_spot(spot)
	else:
		player.leave_spot(spot)
	if player.is_local():
		main.peek.show_kind(spot.kind if id != 0 else "")
