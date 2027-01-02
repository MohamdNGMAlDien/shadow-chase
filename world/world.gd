extends Node3D
# الخريطة: ممر على شكل L وأربع غرف. الخلية الواحدة متر واحد

const WALL_HEIGHT: float = 3.0
const PROP_SCALE: float = 0.65
const Maps = preload("res://world/maps.gd")
const Decor = preload("res://world/decor.gd")

var grid := AStarGrid2D.new()
var lamps: Array = []
var environment: Environment
var data: Dictionary = {}
var width: int = 30
var depth: int = 28
var areas: Array = []               # أرضيات الغرف وفتحات الأبواب
var spot_list: Array = []           # مخابئ هذه الجولة
var cover_list: Array = []          # سواتر هذه الجولة
var edges: Array = []               # حواف الجدران: [من، إلى، رقم الغرفة، اتجاه الداخل]
var lamp_color := Color(1.0, 0.82, 0.55)
var decor
var version: int = 0                # يزيد مع كل بناء لتعيد الخريطة المصغرة رسمها
var _materials: Dictionary = {}


# نفس الخريطة والبذرة تعطيان النتيجة نفسها على جميع الأجهزة
func build(map_index: int, variation: int, victims: int) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	lamps.clear()
	data = Maps.ALL[map_index]
	width = data["width"]
	depth = data["depth"]
	areas = data["areas"].duplicate()
	for door in data["doors"]:
		areas.append([door, "wood"])
	lamp_color = data["lamp"]
	if environment != null:
		environment.ambient_light_color = data["ambient"]
	version += 1

	grid.region = Rect2i(0, 0, width, depth)
	grid.cell_size = Vector2(1, 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, true)

	_make_materials()
	for area in areas:
		var rect: Rect2i = area[0]
		grid.fill_solid_region(rect, false)
		var center := Vector3(rect.position.x + rect.size.x / 2.0, 0, rect.position.y + rect.size.y / 2.0)
		_box(Vector3(rect.size.x, 0.2, rect.size.y), center + Vector3(0, -0.1, 0), _materials[area[1]])
		if area[1] != "yard":     # الساحة مفتوحة على السماء
			_box(Vector3(rect.size.x, 0.2, rect.size.y), center + Vector3(0, WALL_HEIGHT + 0.1, 0), _materials["ceiling"])
	_build_walls()
	_find_edges()
	decor = Decor.new()
	add_child(decor)
	decor.begin(self)

	for item in data["props"]:
		_prop(item[0], item[1], item[2], item[3])
	var random := RandomNumberGenerator.new()
	random.seed = variation
	# مخابئ وسواتر أكثر كلما كثر الضحايا
	var extra: int = 4 if victims >= 6 else (2 if victims >= 4 else 0)
	cover_list = _pick(data["covers"], data["cover_count"] + extra, random)
	for cover in cover_list:
		_cover(cover[0], cover[1])
	spot_list = _pick(data["spots"], data["spot_count"] + extra, random)

	for pos in data["lamps"]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(pos.x, 2.7, pos.y)
		lamp.omni_range = 6.5
		lamp.light_energy = 0.75
		lamp.light_color = lamp_color
		add_child(lamp)
		lamps.append(lamp)
	for pos in data.get("posts", []):
		_post(pos)
	decor.build()
	decor.finish()


# عمود إنارة: عمود رفيع بمصباح في أعلاه
func _post(pos: Vector2) -> void:
	var size := Vector3(0.24, 2.9, 0.24)
	_box(size, Vector3(pos.x, size.y / 2.0, pos.y), _materials["ceiling"])
	block(Vector3(pos.x, 0, pos.y), size)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(pos.x, 3.2, pos.y)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.75
	lamp.light_color = lamp_color
	add_child(lamp)
	lamps.append(lamp)


func tint_lamps(color: Color) -> void:
	for lamp in lamps:
		lamp.light_color = color
	if decor != null:
		decor.tint(color)
		decor.set_dark(false)


func room_color(index: int) -> Color:
	return areas[index][2] if areas[index].size() > 2 else Color(0.66, 0.5, 0.3)


func _find_edges() -> void:
	edges.clear()
	var done: Dictionary = {}
	for index in areas.size():
		var rect: Rect2i = areas[index][0]
		for x in range(rect.position.x, rect.end.x):
			for z in range(rect.position.y, rect.end.y):
				# [الجار، بداية الحافة، نهايتها، اتجاه الداخل]
				for side in [[Vector2i(0, -1), Vector2(x, z), Vector2(x + 1, z), Vector2(0, 1)],
						[Vector2i(0, 1), Vector2(x, z + 1), Vector2(x + 1, z + 1), Vector2(0, -1)],
						[Vector2i(-1, 0), Vector2(x, z), Vector2(x, z + 1), Vector2(1, 0)],
						[Vector2i(1, 0), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(-1, 0)]]:
					var next: Vector2i = Vector2i(x, z) + side[0]
					var key := [x, z, side[0]]
					if not _is_floor(next.x, next.y) and not done.has(key):
						done[key] = true
						edges.append([side[1], side[2], index, side[3]])


func _pick(source: Array, count: int, random: RandomNumberGenerator) -> Array:
	var pool: Array = source.duplicate()
	var chosen: Array = []
	while chosen.size() < count and pool.size() > 0:
		chosen.append(pool.pop_at(random.randi_range(0, pool.size() - 1)))
	return chosen


func _is_floor(x: int, z: int) -> bool:
	for area in areas:
		var rect: Rect2i = area[0]
		if rect.has_point(Vector2i(x, z)):
			return true
	return false


func _is_wall(x: int, z: int) -> bool:
	if _is_floor(x, z):
		return false
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if _is_floor(x + dx, z + dz):
				return true
	return false


# دمج خلايا الجدار المتتالية في قطع قصيرة لتخفيف الرسم
func _build_walls() -> void:
	for z in depth:
		var start: int = -1
		for x in width + 1:
			var wall: bool = x < width and _is_wall(x, z)
			if wall and start == -1:
				start = x
			if start != -1 and (not wall or x - start == 4):
				var length: int = x - start
				_box(Vector3(length, WALL_HEIGHT, 1), Vector3(start + length / 2.0, WALL_HEIGHT / 2.0, z + 0.5), _materials["wall"])
				start = x if wall else -1
	# فوق فتحات الأبواب
	for door in data["doors"]:
		var center := Vector3(door.position.x + door.size.x / 2.0, 2.65, door.position.y + door.size.y / 2.0)
		_box(Vector3(door.size.x, 0.7, door.size.y), center, _materials["wall"])


func _box(size: Vector3, pos: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	box_mesh.material = material
	mesh.mesh = box_mesh
	body.add_child(mesh)
	add_child(body)


# نقوش مرسومة بالكود: خشب وبلاط وإسمنت. العشوائية ثابتة البذرة
func _pattern(base: Color, tile_w: int, tile_h: int, shift: int, grain: float, line: float = 0.4, checker: float = 0.0) -> StandardMaterial3D:
	var image := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for y in 128:
		var row: int = y / tile_h
		for x in 128:
			var sx: int = (x + row * shift) % 128
			var column: int = sx / tile_w
			var color: Color = base.darkened(0.05 * float((row * 2 + column) % 3))
			if checker > 0.0 and (row + column) % 2 == 1:
				color = color.darkened(checker)
			color = color.darkened(random.randf() * grain)
			if y % tile_h < 2 or sx % tile_w < 2:
				color = color.darkened(line)
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return material


func _make_materials() -> void:
	_materials.clear()
	for area in areas:
		var kind: String = area[1]
		if _materials.has(kind):
			continue
		match kind:
			"wood": _materials[kind] = _pattern(Color(0.6, 0.39, 0.22), 64, 16, 27, 0.14)
			"dark": _materials[kind] = _pattern(Color(0.43, 0.26, 0.16), 64, 16, 39, 0.14)
			"tiles": _materials[kind] = _pattern(Color(0.8, 0.8, 0.76), 32, 32, 0, 0.06, 0.25, 0.45)
			"stone": _materials[kind] = _pattern(Color(0.46, 0.42, 0.38), 64, 32, 32, 0.2)
			"carpet": _materials[kind] = _pattern(Color(0.46, 0.22, 0.34), 128, 128, 0, 0.28, 0.0)
			"concrete": _materials[kind] = _pattern(Color(0.44, 0.46, 0.5), 128, 128, 0, 0.2, 0.3)
			"plate": _materials[kind] = _pattern(Color(0.34, 0.37, 0.43), 32, 32, 0, 0.1, 0.45, 0.14)
			"yard": _materials[kind] = _pattern(Color(0.26, 0.34, 0.28), 64, 64, 32, 0.3, 0.2)
	if data["style"] != "warehouse":
		_materials["wall"] = _pattern(data["wall"], 16, 128, 0, 0.06, 0.12)
	else:
		_materials["wall"] = _pattern(data["wall"], 64, 32, 32, 0.16, 0.3)
	_materials["ceiling"] = _pattern(data["ceiling"], 64, 64, 0, 0.08)


# يمنع الخصم الآلي من المشي داخل الأثاث
func block(center: Vector3, size: Vector3) -> void:
	for x in width:
		for z in depth:
			if absf(x + 0.5 - center.x) < size.x / 2.0 + 0.2 and absf(z + 0.5 - center.z) < size.z / 2.0 + 0.2:
				grid.set_point_solid(Vector2i(x, z), true)


# جدار حركة خفي: يمنع صعود اللاعب فوق الأثاث المنخفض
# على طبقة منفصلة، فلا يحجب رؤية الصياد ولا الكاميرا
func _blocker(center: Vector3, solid: Vector3) -> void:
	if solid.y >= 1.0:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.position = Vector3(center.x, 0.5, center.z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(solid.x, 1.0, solid.z)
	shape.shape = box
	body.add_child(shape)
	add_child(body)


# حاجز: منخفض (خشب) يخفي المنحني، أو عالٍ (كراتين) يخفي الواقف أيضاً
func _cover(pos: Vector3, size: Vector3) -> void:
	var high: bool = size.y > 1.5
	var color: Color = Color(0.66, 0.49, 0.29) if high else Color(0.48, 0.3, 0.15)
	var rows: int = 3 if high else 4
	var row_height: float = size.y / rows
	var wood: StandardMaterial3D = _pattern(color, 128, 24, 0, 0.14)
	for row in rows:
		var shrink: float = 0.06 * float(row % 2)
		var layer_size := Vector3(size.x - shrink, row_height - 0.02, size.z - shrink)
		var center: Vector3 = pos + Vector3(0, row_height * (row + 0.5), 0)
		_box(layer_size, center, wood)
		# أطر الصندوق: حافة علوية وزوايا
		var edge: Color = color.darkened(0.5)
		for x in [-1, 1]:
			for z in [-1, 1]:
				decor.box(Vector3(0.09, row_height - 0.02, 0.09), center + Vector3(x * (layer_size.x / 2.0 - 0.03), 0, z * (layer_size.z / 2.0 - 0.03)), edge)
			decor.box(Vector3(0.06, 0.06, layer_size.z), center + Vector3(x * (layer_size.x / 2.0), row_height / 2.0 - 0.05, 0), edge)
			decor.box(Vector3(layer_size.x, 0.06, 0.06), center + Vector3(0, row_height / 2.0 - 0.05, x * (layer_size.z / 2.0)), edge)
	block(pos, size)


# نموذج أثاث. إن كان solid غير صفري صار حاجزاً
func _prop(file: String, pos: Vector3, yaw: float, solid: Vector3 = Vector3.ZERO) -> void:
	var scene: PackedScene = load("res://props/" + file + ".gltf")
	var model: Node3D = scene.instantiate()
	model.position = pos
	model.rotation.y = yaw
	model.scale = Vector3.ONE * PROP_SCALE
	add_child(model)
	if solid != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.position = Vector3(pos.x, solid.y / 2.0, pos.z)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = solid
		shape.shape = box
		body.add_child(shape)
		add_child(body)
		_blocker(body.position, solid)
		block(pos, solid)


# الخطوة التالية للخصم الآلي نحو الهدف
func next_step(from: Vector3, to: Vector3) -> Vector3:
	var start: Vector2i = _free_cell(from)
	var goal: Vector2i = _free_cell(to)
	var path: Array[Vector2i] = grid.get_id_path(start, goal, true)
	if path.size() <= 2:
		return to
	return Vector3(path[1].x + 0.5, 0, path[1].y + 0.5)


# طول الطريق بالأمتار تقريباً
func walk_distance(from: Vector3, to: Vector3) -> int:
	return grid.get_id_path(_free_cell(from), _free_cell(to), true).size()


func _free_cell(pos: Vector3) -> Vector2i:
	var cell := Vector2i(clampi(floori(pos.x), 0, width - 1), clampi(floori(pos.z), 0, depth - 1))
	if not grid.is_point_solid(cell):
		return cell
	var best: Vector2i = cell
	var best_distance: float = 1000.0
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var other: Vector2i = cell + Vector2i(dx, dz)
			if grid.is_in_boundsv(other) and not grid.is_point_solid(other):
				var distance: float = Vector2(other.x + 0.5 - pos.x, other.y + 0.5 - pos.z).length()
				if distance < best_distance:
					best = other
					best_distance = distance
	return best
