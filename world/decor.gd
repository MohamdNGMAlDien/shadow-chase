extends Node3D
# زينة الخريطة: كلها أشكال بلا تصادم، فلا تسد باباً ولا تغير حركة أحد

var world
var _tools: Dictionary = {}                 # أداة دمج لكل لون لتخفيف الرسم
var _glows: Array = []                      # [المادة، لونها، هل هي مصباح]
var _bulb: StandardMaterial3D


func begin(owner_world) -> void:
	world = owner_world


func finish() -> void:
	for color in _tools:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.8
		var instance := MeshInstance3D.new()
		var mesh: ArrayMesh = _tools[color].commit()
		mesh.surface_set_material(0, material)
		instance.mesh = mesh
		add_child(instance)
	_tools.clear()


# صندوق زخرفي يُدمج مع ما يشاركه اللون
func box(size: Vector3, pos: Vector3, color: Color) -> void:
	if not _tools.has(color):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[color] = tool
	var mesh := BoxMesh.new()
	mesh.size = size
	_tools[color].append_from(mesh, 0, Transform3D(Basis(), pos))


func build() -> void:
	var warehouse: bool = world.data["style"] == "warehouse"
	_bulb = _glow(world.lamp_color.lightened(0.3), true)
	_trim(warehouse)
	_door_frames(warehouse)
	for pos in world.data["lamps"]:
		_fixture(Vector3(pos.x, 0, pos.y), warehouse)
	for pos in world.data.get("posts", []):
		_cylinder(0.3, 0.18, 0.28, Vector3(pos.x, 3.04, pos.y), _bulb)
	match world.data["style"]:
		"warehouse": _warehouse_extras()
		"house": _house_extras()
		"school": _school_extras()


# شريط على كل حافة جدار، بلون الغرفة ليعرف اللاعب مكانه
func _trim(warehouse: bool) -> void:
	for edge in world.edges:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var inward: Vector2 = edge[3]
		var color: Color = world.room_color(edge[2])
		var along: bool = absf(b.x - a.x) > 0.5
		var mid: Vector2 = (a + b) / 2.0
		var strips: Array = []
		if warehouse:
			strips = [[0.9, 0.45, 0.03, Color(0.17, 0.19, 0.23)], [0.12, 0.96, 0.05, color.darkened(0.1)],
				[0.16, 1.2, 0.04, color], [0.1, 2.95, 0.08, Color(0.14, 0.15, 0.18)]]
		else:
			strips = [[0.95, 0.475, 0.03, color.darkened(0.45)], [0.14, 0.07, 0.07, Color(0.22, 0.13, 0.09)],
				[0.09, 0.99, 0.08, color], [0.12, 2.94, 0.09, Color(0.72, 0.64, 0.52)]]
		for strip in strips:
			var depth: float = strip[2]
			var center: Vector2 = mid + inward * depth / 2.0
			var size := Vector3(1.0 if along else depth, strip[0], depth if along else 1.0)
			box(size, Vector3(center.x, strip[1], center.y), strip[3])
		# ألواح رأسية صغيرة تعطي الجدار عمقاً
		var panel: Vector2 = a + inward * 0.04
		box(Vector3(0.07, 0.9, 0.07), Vector3(panel.x, 0.5, panel.y), color.darkened(0.25))


# إطار حول كل باب حتى يُرى من بعيد
func _door_frames(warehouse: bool) -> void:
	var color: Color = Color(0.92, 0.7, 0.12) if warehouse else Color(0.5, 0.31, 0.17)
	for door in world.data["doors"]:
		var rect := Rect2(door)
		var wide: bool = door.size.x > door.size.y      # فتحة في جدار أفقي
		var faces: Array = [rect.position.y, rect.end.y] if wide else [rect.position.x, rect.end.x]
		for face in faces:
			var from: float = rect.position.x if wide else rect.position.y
			var to: float = rect.end.x if wide else rect.end.y
			for side in [from - 0.06, to + 0.06]:
				var pos := Vector3(side, 1.15, face) if wide else Vector3(face, 1.15, side)
				box(Vector3(0.14, 2.3, 0.14), pos, color)
				if warehouse:
					for stripe in 4:
						box(Vector3(0.16, 0.22, 0.16), Vector3(pos.x, 0.25 + stripe * 0.55, pos.z), Color(0.08, 0.08, 0.09))
			var top := Vector3((from + to) / 2.0, 2.33, face) if wide else Vector3(face, 2.33, (from + to) / 2.0)
			var length: float = to - from + 0.28
			box(Vector3(length, 0.14, 0.14) if wide else Vector3(0.14, 0.14, length), top, color)


# شكل المصباح نفسه
func _fixture(pos: Vector3, warehouse: bool) -> void:
	if warehouse:
		box(Vector3(0.04, 0.4, 0.04), pos + Vector3(0, 2.8, 0), Color(0.08, 0.08, 0.09))
		_cylinder(0.12, 0.42, 0.22, pos + Vector3(0, 2.52, 0), _flat(Color(0.2, 0.3, 0.32)))
		_cylinder(0.22, 0.22, 0.04, pos + Vector3(0, 2.39, 0), _bulb)
	else:
		_cylinder(0.42, 0.42, 0.05, pos + Vector3(0, 2.97, 0), _flat(Color(0.3, 0.2, 0.12)))
		_cylinder(0.34, 0.2, 0.16, pos + Vector3(0, 2.87, 0), _bulb)


func _house_extras() -> void:
	# بساط الممر
	box(Vector3(1.5, 0.012, 19.0), Vector3(14.5, 0.006, 15.5), Color(0.42, 0.13, 0.15))
	for side in [-0.62, 0.62]:
		box(Vector3(0.09, 0.014, 19.0), Vector3(14.5 + side, 0.008, 15.5), Color(0.8, 0.62, 0.28))
	# نوافذ يدخل منها ضوء القمر
	var moon: StandardMaterial3D = _glow(Color(0.24, 0.36, 0.66), false)
	var star: StandardMaterial3D = _glow(Color(0.85, 0.9, 1.0), false)
	for window in world.data["windows"]:
		var pos: Vector3 = window[0]
		var inward: Vector3 = window[1]
		var flat: bool = absf(inward.z) > 0.5
		var glass: Vector3 = Vector3(1.5, 1.1, 0.02) if flat else Vector3(0.02, 1.1, 1.5)
		_mesh_box(glass, pos + inward * 0.09, moon)
		var side: Vector3 = Vector3(1, 0, 0) if flat else Vector3(0, 0, 1)
		_mesh_box(Vector3(0.14, 0.14, 0.02) if flat else Vector3(0.02, 0.14, 0.14), pos + inward * 0.105 + side * 0.35 + Vector3(0, 0.26, 0), star)
		var wood := Color(0.24, 0.15, 0.1)
		for offset in [-0.75, 0.0, 0.75]:
			box(Vector3(0.08, 1.18, 0.08), pos + inward * 0.12 + side * offset, wood)
		for height in [-0.57, 0.0, 0.57]:
			box(side * 1.58 + Vector3(0.1, 0.08, 0.1), pos + inward * 0.12 + Vector3(0, height, 0), wood)
		# ستارتان
		for offset in [-0.95, 0.95]:
			box(side * 0.28 + Vector3(0.1, 1.5, 0.1), pos + inward * 0.12 + side * offset + Vector3(0, -0.05, 0), Color(0.5, 0.17, 0.2))


func _school_extras() -> void:
	var white := Color(0.88, 0.9, 0.86)
	# خطوط الملعب في صالة الرياضة
	for x in [15.2, 21.5, 27.8]:
		box(Vector3(0.1, 0.012, 5.6), Vector3(x, 0.006, 39.0), white)
	for z in [36.2, 41.8]:
		box(Vector3(12.7, 0.012, 0.1), Vector3(21.5, 0.006, z), white)
	# ممرات مرصوفة تتقاطع في الساحة
	var paving := Color(0.45, 0.43, 0.38)
	box(Vector3(2.0, 0.01, 14.0), Vector3(26.0, 0.004, 23.0), paving)
	box(Vector3(16.0, 0.008, 2.0), Vector3(26.0, 0.003, 23.0), paving)
	# سبورات على جدران الفصول
	for board in [Vector3(5.06, 1.6, 19.5), Vector3(5.06, 1.6, 31.5), Vector3(46.94, 1.6, 31.5)]:
		box(Vector3(0.08, 1.1, 2.6), board, Color(0.45, 0.3, 0.18))
		box(Vector3(0.12, 0.9, 2.4), board, Color(0.1, 0.28, 0.2))


func _warehouse_extras() -> void:
	var yellow := Color(0.9, 0.7, 0.1)
	# خطوط السلامة في القاعة الوسطى
	for x in [11.6, 22.4]:
		box(Vector3(0.14, 0.012, 9.8), Vector3(x, 0.006, 14.5), yellow)
	for z in [9.6, 19.4]:
		box(Vector3(10.94, 0.012, 0.14), Vector3(17.0, 0.006, z), yellow)
	# عوارض السقف والأنابيب
	var steel := Color(0.2, 0.22, 0.27)
	for z in [9.5, 12.5, 16.5, 19.5]:
		box(Vector3(14.0, 0.2, 0.22), Vector3(17.0, 2.9, z), steel)
	box(Vector3(28.0, 0.14, 0.14), Vector3(17.0, 2.78, 3.35), Color(0.6, 0.26, 0.18))
	box(Vector3(28.0, 0.1, 0.1), Vector3(17.0, 2.62, 3.25), Color(0.25, 0.45, 0.4))
	# حرف كبير على أرض كل قسم
	for i in world.data["areas"].size():
		var area: Array = world.data["areas"][i]
		if area[3].length() != 1:
			continue
		var rect := Rect2(area[0])
		var label := Label3D.new()
		label.text = area[3]
		label.font_size = 200
		label.pixel_size = 0.012
		label.outline_size = 0
		label.shaded = true
		label.modulate = world.room_color(i).lightened(0.25)
		label.rotation.x = -PI / 2.0
		label.position = Vector3(rect.get_center().x, 0.02, rect.get_center().y)
		add_child(label)


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


# مادة مضيئة تخفت حين تنطفئ الأنوار
func _glow(color: Color, lamp: bool) -> StandardMaterial3D:
	var material := _flat(color)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glows.append([material, color, lamp])
	return material


func set_dark(dark: bool) -> void:
	for glow in _glows:
		glow[0].albedo_color = glow[1].darkened(0.9) if dark else glow[1]


func tint(color: Color) -> void:
	_bulb.albedo_color = color.lightened(0.3)
	for glow in _glows:
		if glow[2]:
			glow[1] = _bulb.albedo_color


func _mesh_box(size: Vector3, pos: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)


func _cylinder(top: float, bottom: float, height: float, pos: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)
