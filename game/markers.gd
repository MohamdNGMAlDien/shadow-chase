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


static func make_key() -> Node3D:
	var key := Node3D.new()
	# حلقة وساق وسن
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.09
	torus.outer_radius = 0.17
	torus.material = _glow(Color(1.0, 0.85, 0.1))
	ring.mesh = torus
	ring.rotation.x = PI / 2.0
	ring.position.y = 0.95
	key.add_child(ring)
	for part in [[Vector3(0.07, 0.35, 0.07), Vector3(0, 0.62, 0)], [Vector3(0.14, 0.07, 0.07), Vector3(0.09, 0.5, 0)]]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		box.material = torus.material
		mesh.mesh = box
		mesh.position = part[1]
		key.add_child(mesh)
	return key


static func make_zone() -> Node3D:
	var marker := Node3D.new()
	for part in [[0.8, 0.05, 0.03, 0.8], [0.25, 3.0, 1.5, 0.3]]:
		var mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = part[0]
		cylinder.bottom_radius = part[0]
		cylinder.height = part[1]
		cylinder.material = _glow(Color(0.2, 1.0, 0.4, part[3]))
		mesh.mesh = cylinder
		mesh.position.y = part[2]
		marker.add_child(mesh)
	return marker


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
