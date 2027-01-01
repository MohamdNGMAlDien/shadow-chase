extends Control
# رسم تحفة في المخزن. غير المكتشفة تظهر ظلاً

var id: String = "gem"
var found: bool = true


func _ready() -> void:
	custom_minimum_size = Vector2(120, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size / 2.0
	match id:
		"gem":
			_shape(c, [Vector2(0, -48), Vector2(32, -14), Vector2(0, 48), Vector2(-32, -14)], Color(0.35, 0.82, 1.0))
			_shape(c, [Vector2(0, -48), Vector2(12, -14), Vector2(0, 48), Vector2(-12, -14)], Color(0.65, 0.93, 1.0))
		"cat":
			var gold := Color(1.0, 0.76, 0.1)
			_circle(c + Vector2(0, 20), 28, gold)
			_circle(c + Vector2(0, -18), 23, gold)
			_shape(c, [Vector2(-22, -26), Vector2(-18, -52), Vector2(-4, -38)], gold)
			_shape(c, [Vector2(22, -26), Vector2(18, -52), Vector2(4, -38)], gold)
			for x in [-9, 9]:
				_circle(c + Vector2(x, -20), 3.5, Color(0.2, 0.12, 0.0))
		"crown":
			_shape(c, [Vector2(-42, 30), Vector2(-46, -28), Vector2(-20, -2), Vector2(0, -40), Vector2(20, -2), Vector2(46, -28), Vector2(42, 30)], Color(1.0, 0.8, 0.25))
			for x in [-22, 0, 22]:
				_circle(c + Vector2(x, 15), 6, Color(0.9, 0.25, 0.3))
		"ruby":
			_shape(c, [Vector2(-22, -36), Vector2(22, -36), Vector2(44, -10), Vector2(0, 42), Vector2(-44, -10)], Color(0.9, 0.2, 0.32))
			_shape(c, [Vector2(-22, -36), Vector2(22, -36), Vector2(12, -10), Vector2(-12, -10)], Color(1.0, 0.55, 0.6))
		"lantern":
			var iron := Color(0.55, 0.42, 0.25)
			draw_arc(c + Vector2(0, -34), 14, PI, TAU, 16, _tone(iron), 5.0, true)
			_shape(c, [Vector2(-28, -32), Vector2(28, -32), Vector2(20, -20), Vector2(-20, -20)], iron)
			_shape(c, [Vector2(-22, -20), Vector2(22, -20), Vector2(28, 30), Vector2(-28, 30)], Color(1.0, 0.72, 0.28))
			_shape(c, [Vector2(-32, 30), Vector2(32, 30), Vector2(32, 42), Vector2(-32, 42)], iron)
			_circle(c + Vector2(0, 8), 10, Color(1.0, 0.95, 0.75))


func _tone(color: Color) -> Color:
	return color if found else Color(0.2, 0.24, 0.42)


func _circle(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius, _tone(color))


func _shape(center: Vector2, points: Array, color: Color) -> void:
	var polygon := PackedVector2Array()
	for point in points:
		polygon.append(center + point)
	draw_colored_polygon(polygon, _tone(color))
