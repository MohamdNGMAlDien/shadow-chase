extends Node3D
# متابعة المباراة بعد القبض أو النجاة: كاميرا خلف لاعب ما زال في اللعب
# لا تُتابَع الضحية المختبئة، حتى لا يعرف المتابع مخبأها

const Texts = preload("res://config/texts.gd")
const DELAY: float = 2.8    # ليرى اللاعب ما حدث له أولاً، وحركة النصر

var main
var target: Node3D = null
var camera: Camera3D
var _pivot: Node3D
var _wait: float = DELAY


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	var arm := SpringArm3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.2
	arm.shape = sphere
	arm.spring_length = 2.8
	arm.collision_mask = 1
	_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	arm.add_child(camera)


func _watchable(player) -> bool:
	var id: int = int(str(player.name))
	if id == multiplayer.get_unique_id() or player.is_queued_for_deletion():
		return false
	return id == main.game.hunter_id or (player.hidden_in == null and not main.game.is_done(id))


func next() -> void:
	var list: Array = main.players.get_children()
	var start: int = list.find(target)
	for i in range(1, list.size() + 1):
		var candidate = list[(start + i) % list.size()]
		if _watchable(candidate):
			target = candidate
			position = target.position + Vector3(0, 1.7, 0)
			return


func _process(delta: float) -> void:
	var game = main.game
	var me = main._local_player()
	if me == null or not game.active or game.over or game.training or not game.is_done(multiplayer.get_unique_id()):
		_stop(me)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if target == null or not is_instance_valid(target) or not _watchable(target):
		target = null
		next()
	if target == null:
		return
	position = position.lerp(target.position + Vector3(0, 1.7, 0), minf(delta * 10.0, 1.0))
	# السحب على الشاشة يدير الكاميرا حول من نتابعه
	_pivot.rotation = me.pivot.rotation
	if not camera.current:
		camera.make_current()


func _stop(me) -> void:
	_wait = DELAY
	target = null
	if camera.current and me != null:
		me.follow_camera.make_current()


func label() -> String:
	if target == null or not is_instance_valid(target):
		return ""
	if int(str(target.name)) == main.game.hunter_id:
		return Texts.SPECTATING % Texts.HUNTER
	return Texts.SPECTATING % main.name_of(int(str(target.name)))
