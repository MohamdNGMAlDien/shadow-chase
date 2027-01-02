extends Control
# خريطة مصغرة للجميع
# الضحية: ترى نفسها ومنطقتها الآمنة، وترى الصياد أثناء إنصاته
# الصياد: يرى نفسه، ويرى من ليس في مخبأ أثناء الإنصات

const MAP_WIDTH: float = 240.0
const Style = preload("res://ui/style.gd")

var main
var _built: int = -1
var _plan := Rect2()                # حدود الأرضيات داخل العالم


func _process(_delta: float) -> void:
	var game = main.game
	var id: int = multiplayer.get_unique_id() if main.touch.visible else 0
	visible = game.active and not game.over and id != 0 and (id != game.hunter_id or game.wait_left <= 0.0)
	if visible:
		queue_redraw()


func _draw() -> void:
	var game = main.game
	var world = main.world
	if _built != world.version:
		_built = world.version
		_plan = Rect2(world.areas[0][0])
		for area in world.areas:
			_plan = _plan.merge(Rect2(area[0]))
	var cell: float = MAP_WIDTH / _plan.size.x
	var corner := Vector2(size.x - MAP_WIDTH - 36.0, 28.0)
	var origin: Vector2 = corner - _plan.position * cell      # مكان النقطة (0,0) من العالم
	var frame := Rect2(corner - Vector2(14, 14), _plan.size * cell + Vector2(28, 28))
	draw_style_box(Style.box(Color(Style.NIGHT, 0.9), 20, Style.BORDER, 2), frame)
	_draw_rooms(world, origin, cell)
	if main.tutorial.target != null:
		var goal: Vector2 = origin + Vector2(main.tutorial.target.x, main.tutorial.target.z) * cell
		draw_arc(goal, 9.0, 0, TAU, 20, Style.LAMP, 3.0, true)
	var devices = game.devices
	if devices.active:
		var beat: float = fmod(Time.get_ticks_msec() / 600.0, 1.0)
		for i in devices.sites.size():
			var state: int = devices.states[i]
			if state != 1 and state != 2:
				continue
			var at: Vector2 = origin + Vector2(devices.sites[i].x, devices.sites[i].z) * cell
			var color := Color(0.25, 1.0, 0.45) if state == 2 else Color(1.0, 0.65, 0.1)
			draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), color, state == 2, -1.0 if state == 2 else 2.0)
			if devices.busy[i]:
				draw_arc(at, 7.0 + beat * 8.0, 0, TAU, 24, Color(color, 1.0 - beat), 2.0, true)
	var me: int = multiplayer.get_unique_id()
	var hunting: bool = me == game.hunter_id
	var listening: bool = game.listen_in >= 0.0 or game.reveal_left > 0.0
	var pulse: float = fmod(Time.get_ticks_msec() / 900.0, 1.0)
	if not hunting and game.my_zone != null:
		var zone: Vector2 = origin + Vector2(game.my_zone.position.x, game.my_zone.position.z) * cell
		var green := Color(0.3, 1.0, 0.55)
		draw_circle(zone, 7.0, Color(green, 0.35))
		draw_arc(zone, 7.0, 0, TAU, 24, green, 2.0, true)
		draw_arc(zone, 7.0 + pulse * 7.0, 0, TAU, 24, Color(green, 1.0 - pulse), 1.5, true)
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		var point: Vector2 = origin + Vector2(player.position.x, player.position.z) * cell
		if id == game.hunter_id:
			if hunting or listening:
				_arrow(point, player, Color(1.0, 0.27, 0.27))
		elif id == me:
			if not game.is_done(id):
				_arrow(point, player, Color(0.35, 0.75, 1.0))
		elif hunting and game.reveal_left > 0.0 and player.hidden_in == null and not game.is_done(id):
			draw_circle(point, 6.0, Style.LAMP)
			draw_arc(point, 6.0 + pulse * 8.0, 0, TAU, 24, Color(Style.LAMP, 1.0 - pulse), 2.0, true)


# الغرف بألوانها، ثم السواتر والجدران والأبواب. بلا كتابة
func _draw_rooms(world, origin: Vector2, cell: float) -> void:
	for index in world.areas.size():
		var rect: Rect2i = world.areas[index][0]
		draw_rect(Rect2(origin + Vector2(rect.position) * cell, Vector2(rect.size) * cell), world.room_color(index).darkened(0.52))
	for cover in world.cover_list:
		var flat := Vector2(cover[1].x, cover[1].z) * cell
		var center: Vector2 = origin + Vector2(cover[0].x, cover[0].z) * cell
		draw_rect(Rect2(center - flat / 2.0, flat), Color(0.82, 0.68, 0.46, 0.75 if cover[1].y > 1.5 else 0.4))
	for edge in world.edges:
		draw_line(origin + edge[0] * cell, origin + edge[1] * cell, world.room_color(edge[2]).lightened(0.3), 2.0)
	for door in world.data["doors"]:
		var rect := Rect2(door)
		draw_rect(Rect2(origin + rect.position * cell, rect.size * cell).grow(-1.0), Color(Style.LAMP, 0.8))


# سهم بحد أبيض يبين المكان والاتجاه
func _arrow(point: Vector2, player, color: Color) -> void:
	var facing: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, player.model.rotation.y)
	var forward := Vector2(facing.x, facing.z)
	var side: Vector2 = forward.orthogonal()
	var shape := PackedVector2Array([point + forward * 11.0, point - forward * 7.0 + side * 7.5,
		point - forward * 3.0, point - forward * 7.0 - side * 7.5])
	draw_colored_polygon(shape, color)
	shape.append(shape[0])
	draw_polyline(shape, Color.WHITE, 1.5, true)
