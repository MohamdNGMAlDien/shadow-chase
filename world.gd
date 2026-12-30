extends Node3D
# الخريطة: ممر على شكل L وأربع غرف. الخلية الواحدة متر واحد

const WIDTH: int = 30
const DEPTH: int = 28
const WALL_HEIGHT: float = 3.0
const PROP_SCALE: float = 0.65

# مستطيلات الأرضية: البداية ثم العرض والعمق، ونوع الأرضية
const AREAS: Array = [
	[Rect2i(13, 4, 3, 22), "wood"],    # الممر الطويل
	[Rect2i(16, 4, 11, 3), "wood"],    # الممر الجانبي
	[Rect2i(4, 17, 8, 7), "carpet"],   # غرفة النوم
	[Rect2i(17, 17, 9, 8), "dark"],    # غرفة الجلوس
	[Rect2i(4, 7, 8, 8), "tiles"],     # المطبخ
	[Rect2i(17, 8, 8, 7), "stone"],    # المخزن
	[Rect2i(12, 19, 1, 2), "wood"],    # فتحات الأبواب
	[Rect2i(16, 21, 1, 2), "wood"],
	[Rect2i(12, 10, 1, 2), "wood"],
	[Rect2i(20, 7, 2, 1), "wood"],
]

var grid := AStarGrid2D.new()
var _materials: Dictionary = {}
var lamps: Array = []
var environment: Environment


func build() -> void:
	grid.region = Rect2i(0, 0, WIDTH, DEPTH)
	grid.cell_size = Vector2(1, 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, true)

	_make_materials()
	for area in AREAS:
		var rect: Rect2i = area[0]
		grid.fill_solid_region(rect, false)
		var center := Vector3(rect.position.x + rect.size.x / 2.0, 0, rect.position.y + rect.size.y / 2.0)
		_box(Vector3(rect.size.x, 0.2, rect.size.y), center + Vector3(0, -0.1, 0), _materials[area[1]])
		_box(Vector3(rect.size.x, 0.2, rect.size.y), center + Vector3(0, WALL_HEIGHT + 0.1, 0), _materials["ceiling"])
	_build_walls()
	_furnish()

	for pos in [Vector2(14.5, 22), Vector2(14.5, 14), Vector2(14.5, 5.5), Vector2(23, 5.5), Vector2(8, 20), Vector2(21, 21), Vector2(8, 11), Vector2(21, 11)]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(pos.x, 2.7, pos.y)
		lamp.omni_range = 6.5
		lamp.light_energy = 0.75
		lamp.light_color = Color(1.0, 0.82, 0.55)
		add_child(lamp)
		lamps.append(lamp)


func _is_floor(x: int, z: int) -> bool:
	for area in AREAS:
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
	for z in DEPTH:
		var start: int = -1
		for x in WIDTH + 1:
			var wall: bool = x < WIDTH and _is_wall(x, z)
			if wall and start == -1:
				start = x
			if start != -1 and (not wall or x - start == 4):
				var length: int = x - start
				_box(Vector3(length, WALL_HEIGHT, 1), Vector3(start + length / 2.0, WALL_HEIGHT / 2.0, z + 0.5), _materials["wall"])
				start = x if wall else -1
	# فوق فتحات الأبواب
	for door in [[Vector3(1, 0.7, 2), Vector3(12.5, 2.65, 20)], [Vector3(1, 0.7, 2), Vector3(16.5, 2.65, 22)], [Vector3(1, 0.7, 2), Vector3(12.5, 2.65, 11)], [Vector3(2, 0.7, 1), Vector3(21, 2.65, 7.5)]]:
		_box(door[0], door[1], _materials["wall"])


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


# نقوش مرسومة بالكود: ألواح خشب وبلاط
func _pattern(base: Color, tile_w: int, tile_h: int, shift: int) -> StandardMaterial3D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		var row: int = y / tile_h
		for x in 64:
			var sx: int = (x + row * shift) % 64
			var color: Color = base.darkened(0.06 * float((row + sx / tile_w) % 3))
			if y % tile_h == 0 or sx % tile_w == 0:
				color = base.darkened(0.45)
			image.set_pixel(x, y, color)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return material


func _make_materials() -> void:
	_materials["wood"] = _pattern(Color(0.55, 0.35, 0.2), 32, 8, 13)
	_materials["dark"] = _pattern(Color(0.38, 0.22, 0.14), 32, 8, 19)
	_materials["tiles"] = _pattern(Color(0.75, 0.75, 0.7), 16, 16, 0)
	_materials["stone"] = _pattern(Color(0.4, 0.4, 0.42), 32, 16, 16)
	_materials["carpet"] = _pattern(Color(0.45, 0.2, 0.3), 8, 8, 4)
	_materials["wall"] = _pattern(Color(0.36, 0.4, 0.55), 8, 64, 0)
	_materials["ceiling"] = _pattern(Color(0.25, 0.24, 0.3), 32, 32, 0)


# يمنع الخصم الآلي من المشي داخل الأثاث
func block(center: Vector3, size: Vector3) -> void:
	for x in WIDTH:
		for z in DEPTH:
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
	var color: Color = Color(0.62, 0.46, 0.27) if high else Color(0.42, 0.26, 0.13)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var dark := StandardMaterial3D.new()
	dark.albedo_color = color.darkened(0.3)
	var rows: int = 3 if high else 4
	var row_height: float = size.y / rows
	for row in rows:
		var shrink: float = 0.04 * float(row % 2)
		var layer_size := Vector3(size.x - shrink, row_height - 0.03, size.z - shrink)
		_box(layer_size, pos + Vector3(0, row_height * (row + 0.5), 0), material if row % 2 == 0 else dark)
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


func _furnish() -> void:
	# غرفة النوم
	_prop("rug_oval_A", Vector3(8, 0.01, 20.5), 0.0)
	_prop("cabinet_small_decorated", Vector3(9, 0, 23.6), PI, Vector3(0.7, 1.0, 0.7))
	_prop("lamp_standing", Vector3(11.5, 0, 17.5), 0.0, Vector3(0.5, 1.6, 0.5))
	# غرفة الجلوس
	_prop("rug_rectangle_A", Vector3(21, 0.01, 19.8), 0.0)
	_prop("couch_pillows", Vector3(21, 0, 17.55), 0.0, Vector3(2.0, 0.8, 1.0))
	_prop("table_low", Vector3(21, 0, 19.6), 0.0, Vector3(1.5, 0.35, 0.9))
	_prop("armchair_pillows", Vector3(18, 0, 24.4), PI, Vector3(1.2, 0.8, 1.0))
	_prop("cabinet_medium_decorated", Vector3(22.5, 0, 24.6), PI, Vector3(1.3, 1.2, 0.65))
	_prop("pictureframe_large_A", Vector3(24, 1.8, 17.05), 0.0)
	_prop("cactus_medium_A", Vector3(25.5, 0, 24.5), 0.0, Vector3(0.5, 0.5, 0.5))
	# المطبخ
	_prop("kitchencounter_straight_A_decorated", Vector3(6, 0, 7.65), 0.0, Vector3(1.3, 0.9, 1.3))
	_prop("kitchencounter_sink", Vector3(7.3, 0, 7.65), 0.0, Vector3(1.3, 0.9, 1.3))
	_prop("stove_multi_decorated", Vector3(8.6, 0, 7.65), 0.0, Vector3(1.3, 0.9, 1.3))
	_prop("kitchentable_A_large_decorated", Vector3(8, 0, 11.5), 0.0, Vector3(1.9, 0.75, 1.3))
	_prop("chair_A_wood", Vector3(8, 0, 12.6), PI)
	_prop("chair_A_wood", Vector3(8, 0, 10.4), 0.0)
	# المخزن
	_prop("crate", Vector3(17.7, 0, 8.7), 0.0, Vector3(1.3, 0.55, 1.3))
	_prop("crate_potatoes", Vector3(17.7, 0, 10.0), 0.0, Vector3(1.3, 0.65, 1.3))
	_prop("crate_tomatoes", Vector3(18.7, 0, 14.3), 0.0, Vector3(1.3, 0.6, 1.3))
	# حواجز للالتفاف حولها
	_cover(Vector3(8, 0, 19.5), Vector3(1.8, 2.2, 1.0))
	_cover(Vector3(8, 0, 22), Vector3(1.8, 1.2, 0.6))
	_cover(Vector3(23, 0, 20), Vector3(1.0, 2.2, 1.8))
	_cover(Vector3(20, 0, 22.5), Vector3(1.8, 1.2, 0.6))
	_cover(Vector3(21.5, 0, 11.5), Vector3(2.0, 2.2, 1.0))
	_cover(Vector3(6.5, 0, 11), Vector3(0.6, 1.2, 1.8))
	_cover(Vector3(15.6, 0, 10), Vector3(0.7, 1.2, 1.6))
	_cover(Vector3(22, 0, 4.4), Vector3(1.6, 1.2, 0.6))
	# الممرات
	_prop("crate", Vector3(13.6, 0, 16), 0.0, Vector3(1.2, 0.55, 1.2))
	_prop("cabinet_medium_decorated", Vector3(19, 0, 4.35), 0.0, Vector3(1.3, 1.2, 0.65))
	_prop("pictureframe_large_A", Vector3(15.95, 1.8, 13), -PI / 2.0)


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
	var cell := Vector2i(clampi(floori(pos.x), 0, WIDTH - 1), clampi(floori(pos.z), 0, DEPTH - 1))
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
