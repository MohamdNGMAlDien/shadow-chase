extends SubViewportContainer
# عرض شخصية تدور ببطء، للمتجر والملف الشخصي

const Dresser = preload("res://player/dresser.gd")

var _stage: SubViewport
var _holder: Node3D


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = SubViewport.new()
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	add_child(_stage)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.9)
	env.ambient_light_energy = 0.8
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_stage.add_child(world_env)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.6, 0.5, 0)
	light.light_color = Color(1.0, 0.92, 0.75)
	_stage.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.position = Vector3(0, 1.05, 3.1)
	camera.rotation.x = -0.08
	_stage.add_child(camera)
	_holder = Node3D.new()
	_stage.add_child(_holder)


func show_look(id: String) -> void:
	for child in _holder.get_children():
		child.queue_free()
	var character: Node3D = Dresser.build(id)
	character.scale = Vector3(0.6, 0.72, 0.62)
	_holder.add_child(character)
	_holder.rotation.y = 0.0


func _process(delta: float) -> void:
	_holder.rotation.y += delta * 0.6
