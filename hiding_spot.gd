extends Node3D
# مخبأ مغلق: دولاب أو سرير

var kind: String = "wardrobe"
var occupant: int = 0          # رقم اللاعب المختبئ، و0 يعني فارغ
var entry_point: Vector3        # المكان الذي يظهر عنده زر الاختباء ويخرج إليه اللاعب
var camera: Camera3D
var base_yaw: float = 0.0
var turn: float = 0.0          # تدوير المخبأ: 0 أو PI


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 70.0
	if kind == "wardrobe":
		_build_wardrobe()
	else:
		_build_bed()
	rotation.y = turn
	entry_point = position + Basis(Vector3.UP, turn) * entry_point
	base_yaw += turn
	camera.rotation.y = base_yaw - turn   # بالنسبة للمخبأ نفسه
	add_child(camera)


func _build_wardrobe() -> void:
	var wood := Color(0.42, 0.25, 0.14)
	_box(Vector3(0.8, 2.2, 1.4), Vector3(0, 1.1, 0), wood, true)
	# بابان ومقبضان
	_box(Vector3(0.04, 2.0, 0.66), Vector3(-0.42, 1.1, -0.34), wood.lightened(0.15), false)
	_box(Vector3(0.04, 2.0, 0.66), Vector3(-0.42, 1.1, 0.34), wood.lightened(0.15), false)
	_box(Vector3(0.05, 0.18, 0.05), Vector3(-0.46, 1.1, -0.08), Color(0.9, 0.75, 0.3), false)
	_box(Vector3(0.05, 0.18, 0.05), Vector3(-0.46, 1.1, 0.08), Color(0.9, 0.75, 0.3), false)
	entry_point = Vector3(-1.0, 0.1, 0)
	base_yaw = PI / 2.0
	camera.position = Vector3(-0.5, 1.4, 0)


func _build_bed() -> void:
	var wood := Color(0.35, 0.2, 0.12)
	_box(Vector3(1.2, 0.25, 2.2), Vector3(0, 0.55, 0), wood, true)
	_box(Vector3(1.15, 0.18, 2.15), Vector3(0, 0.75, 0), Color(0.75, 0.75, 0.85), false)
	_box(Vector3(0.8, 0.14, 0.45), Vector3(0, 0.9, -0.75), Color(0.95, 0.95, 0.95), false)
	for x in [-0.52, 0.52]:
		for z in [-1.0, 1.0]:
			_box(Vector3(0.12, 0.45, 0.12), Vector3(x, 0.22, z), wood, true)
	entry_point = Vector3(1.1, 0.1, 0)
	base_yaw = -PI / 2.0
	camera.position = Vector3(0.65, 0.25, 0)


func _box(size: Vector3, pos: Vector3, color: Color, solid: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box_mesh.material = material
	mesh.mesh = box_mesh
	mesh.position = pos
	add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		add_child(body)
