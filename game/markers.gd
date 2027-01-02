extends RefCounted
# مجسمات مضيئة مرسومة بالكود: الأغراض والمفاتيح والمنطقة الآمنة


static func make_item(kind: String) -> Node3D:
	var item := Node3D.new()
	if kind == "crown":
		var gold := _glow(Color(1.0, 0.8, 0.25))
		var band := CylinderMesh.new()
		band.top_radius = 0.16
		band.bottom_radius = 0.16
		band.height = 0.1
		_part(item, band, Vector3.ONE, Vector3(0, 0.55, 0), gold)
		for i in 5:
			var tip := PrismMesh.new()
			tip.size = Vector3(0.08, 0.14, 0.04)
			var angle: float = TAU * i / 5.0
			var spike := _part(item, tip, Vector3.ONE, Vector3(sin(angle) * 0.14, 0.67, cos(angle) * 0.14), gold)
			spike.rotation.y = angle
	elif kind == "ruby":
		var red := _glow(Color(0.95, 0.15, 0.3))
		var stone := SphereMesh.new()
		stone.radial_segments = 6
		stone.rings = 2
		_part(item, stone, Vector3(0.3, 0.36, 0.3), Vector3(0, 0.6, 0), red)
	elif kind == "lantern":
		var flame := _glow(Color(1.0, 0.72, 0.28))
		var iron := _glow(Color(0.5, 0.38, 0.22))
		for part in [[Vector3(0.2, 0.26, 0.2), 0.55, flame], [Vector3(0.28, 0.06, 0.28), 0.71, iron], [Vector3(0.28, 0.06, 0.28), 0.39, iron], [Vector3(0.06, 0.12, 0.06), 0.79, iron]]:
			var box := BoxMesh.new()
			box.size = part[0]
			_part(item, box, Vector3.ONE, Vector3(0, part[1], 0), part[2])
	elif kind == "cat":
		# تمثال القط الذهبي
		var gold := _glow(Color(1.0, 0.75, 0.0))
		_part(item, SphereMesh.new(), Vector3(0.3, 0.36, 0.3), Vector3(0, 0.45, 0), gold)
		_part(item, SphereMesh.new(), Vector3(0.24, 0.22, 0.22), Vector3(0, 0.72, 0), gold)
		for x in [-0.08, 0.08]:
			var ear := PrismMesh.new()
			ear.size = Vector3(0.09, 0.12, 0.05)
			_part(item, ear, Vector3.ONE, Vector3(x, 0.87, 0), gold)
	else:
		var gem := _glow(Color(0.3, 0.85, 1.0))
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 0.18, 0.18)
		var node := _part(item, mesh, Vector3.ONE, Vector3(0, 0.6, 0), gem)
		node.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
	return item


# مفتاح ملقى على الأرض: معدن يعكس الضوء ولا يضيء، مع لمعة خاطفة بين حين وآخر
static func make_key() -> Node3D:
	var key := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.9, 0.72, 0.2)
	metal.metallic = 0.6
	metal.roughness = 0.35
	metal.emission_enabled = true
	metal.emission = Color(0.22, 0.16, 0.02)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.055
	torus.outer_radius = 0.105
	_part(key, torus, Vector3.ONE, Vector3(-0.13, 0.035, 0), metal)
	for part in [[Vector3(0.24, 0.035, 0.045), Vector3(0.09, 0.035, 0)], [Vector3(0.045, 0.035, 0.09), Vector3(0.19, 0.035, 0.05)], [Vector3(0.04, 0.035, 0.07), Vector3(0.11, 0.035, 0.04)]]:
		var box := BoxMesh.new()
		box.size = part[0]
		_part(key, box, Vector3.ONE, part[1], metal)
	var spark := BoxMesh.new()
	spark.size = Vector3(0.07, 0.07, 0.07)
	var glint := _part(key, spark, Vector3.ONE, Vector3(-0.13, 0.1, 0), _glow(Color(1.0, 0.97, 0.8)))
	glint.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
	glint.name = "Glint"
	glint.visible = false
	return key


# مستطيل أخضر مشع: أرضية وحدود وهالة
static func make_zone() -> Node3D:
	var marker := Node3D.new()
	var half := Vector2(0.9, 0.7)
	var green := Color(0.2, 1.0, 0.45)
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(half.x * 2.0, 0.02, half.y * 2.0)
	_part(marker, floor_mesh, Vector3.ONE, Vector3(0, 0.025, 0), _glow(Color(green, 0.35)))
	var solid := _glow(green)
	var haze := _glow(Color(green, 0.16))
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side in [-1.0, 1.0]:
		for edge in [[Vector3(half.x * 2.0, 0.05, 0.08), Vector3(0, 0.04, side * half.y)], [Vector3(0.08, 0.05, half.y * 2.0), Vector3(side * half.x, 0.04, 0)]]:
			var line := BoxMesh.new()
			line.size = edge[0]
			_part(marker, line, Vector3.ONE, edge[1], solid)
			var wall := BoxMesh.new()
			wall.size = Vector3(edge[0].x if edge[0].x > 0.1 else 0.01, 0.9, edge[0].z if edge[0].z > 0.1 else 0.01)
			_part(marker, wall, Vector3.ONE, edge[1] + Vector3(0, 0.45, 0), haze)
	marker.set_meta("haze", haze)
	return marker


# مولد: صندوق معدني بمصباح يبين حالته
static func make_generator() -> Node3D:
	var node := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.28, 0.33, 0.4)
	metal.metallic = 0.4
	metal.roughness = 0.5
	var body := BoxMesh.new()
	body.size = Vector3(0.8, 0.7, 0.55)
	_part(node, body, Vector3.ONE, Vector3(0, 0.35, 0), metal)
	for y in [0.2, 0.34, 0.48]:
		var slot := BoxMesh.new()
		slot.size = Vector3(0.5, 0.05, 0.58)
		_part(node, slot, Vector3.ONE, Vector3(0, y, 0), _glow(Color(0.08, 0.09, 0.12)))
	var pole := BoxMesh.new()
	pole.size = Vector3(0.07, 0.5, 0.07)
	_part(node, pole, Vector3.ONE, Vector3(0.28, 0.95, 0), metal)
	var lamp_material := _glow(Color.WHITE)
	_part(node, SphereMesh.new(), Vector3(0.22, 0.22, 0.22), Vector3(0.28, 1.28, 0), lamp_material)
	var block := StaticBody3D.new()
	block.collision_layer = 8      # يمنع المشي خلاله ولا يحجب الرؤية
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 1.0, 0.55)
	shape.shape = box
	shape.position.y = 0.5
	block.add_child(shape)
	node.add_child(block)
	node.set_meta("lamp", lamp_material)
	node.set_meta("shape", shape)
	return node


# الأرقام حالات game/devices.gd: 0 مخفي، 1 ينتظر، 2 يعمل، 3 معطل
static func set_generator(node: Node3D, state: int) -> void:
	node.visible = state != 0
	node.get_meta("shape").disabled = state == 0
	node.get_meta("lamp").albedo_color = [Color.BLACK, Color(1.0, 0.65, 0.1), Color(0.25, 1.0, 0.45), Color(0.35, 0.05, 0.05)][state]


# الكرة الافتراضية قطرها متر، فيكون المقياس هو الحجم المطلوب
static func _part(parent: Node3D, mesh: PrimitiveMesh, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.material = material
	node.mesh = mesh
	node.scale = size
	node.position = pos
	parent.add_child(node)
	return node


static func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
