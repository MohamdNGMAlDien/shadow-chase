extends Control
# خلفية القائمة: قمر ونجوم وظل الصياد بمصباحه، مرسومة بالكود

const Style = preload("res://ui/style.gd")
const SHADOW := Color("03050f")


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.NIGHT)
	for star in [Vector2(0.07, 0.1), Vector2(0.33, 0.06), Vector2(0.45, 0.17), Vector2(0.37, 0.36), Vector2(0.55, 0.05)]:
		draw_circle(star * size, 2.5, Color("dfe4ff"))
	var moon := Vector2(size.x * 0.47, 90)
	draw_circle(moon, 40, Color("dfe4ff", 0.9))
	draw_circle(moon + Vector2(-18, -11), 38, Style.NIGHT)
	var floor_y: float = size.y - 70.0
	var x: float = size.x * 0.40
	draw_colored_polygon(PackedVector2Array([Vector2(x + 50, floor_y - 118), Vector2(size.x, floor_y - 330), Vector2(size.x, floor_y)]), Color(Style.LAMP, 0.10))
	draw_rect(Rect2(0, floor_y, size.x, 70), Color("070a1a"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 46, floor_y + 8), Vector2(x - 30, floor_y - 135), Vector2(x, floor_y - 170), Vector2(x + 30, floor_y - 135), Vector2(x + 46, floor_y + 8)]), SHADOW)
	draw_circle(Vector2(x, floor_y - 180), 34, SHADOW)
	draw_circle(Vector2(x + 8, floor_y - 182), 5, Style.LAMP)
	draw_circle(Vector2(x + 25, floor_y - 182), 5, Style.LAMP)
	draw_style_box(Style.box(Style.LAMP, 6), Rect2(x + 24, floor_y - 128, 34, 18))
