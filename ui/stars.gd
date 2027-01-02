extends Control
# نجوم ماسية فضية: المكتسبة تلمع، وغيرها إطار خافت. تُرسم من اليمين

const Style = preload("res://ui/style.gd")
const SHADES: Array = [Color("ffffff"), Color("b9c9e8"), Color("e8f1ff"), Color("91a6d0")]

var earned: int = 0
var total: int = 3
var radius: float = 30.0


func _init(count: int = 0, out_of: int = 3, star_radius: float = 30.0) -> void:
	earned = count
	total = out_of
	radius = star_radius
	custom_minimum_size = Vector2(out_of * star_radius * 2.4, star_radius * 2.3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if earned > 0 and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var step: float = radius * 2.4
	var start: float = (size.x + step * (total - 1)) / 2.0
	for i in total:
		_star(Vector2(start - i * step, size.y / 2.0), i < earned, i)


func _star(center: Vector2, lit: bool, index: int) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var reach: float = radius if i % 2 == 0 else radius * 0.48
		points.append(center + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * reach)
	if lit:
		draw_circle(center, radius * 1.05, Color(0.75, 0.85, 1.0, 0.13))
		# أوجه متناوبة تعطي مظهر الألماس
		for i in 10:
			draw_colored_polygon(PackedVector2Array([center, points[i], points[(i + 1) % 10]]), SHADES[i % 4])
	else:
		draw_colored_polygon(points, Style.PANEL_SOFT)
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color("f4f8ff") if lit else Style.RING, 2.0, true)
	if not lit:
		return
	# بريق يمر على النجوم بالتتابع
	var glow: float = maxf(sin(Time.get_ticks_msec() / 320.0 - index * 1.1), 0.0)
	var spark: Vector2 = center + Vector2(-radius * 0.22, -radius * 0.38)
	var reach: float = radius * (0.18 + 0.32 * glow)
	draw_line(spark - Vector2(reach, 0), spark + Vector2(reach, 0), Color.WHITE, 2.0, true)
	draw_line(spark - Vector2(0, reach), spark + Vector2(0, reach), Color.WHITE, 2.0, true)
	draw_circle(spark, 2.5, Color.WHITE)
