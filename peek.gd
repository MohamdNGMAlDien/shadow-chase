extends Control
# ما يراه اللاعب من داخل المخبأ

var kind: String = ""


func show_kind(new_kind: String) -> void:
	kind = new_kind
	queue_redraw()


func _draw() -> void:
	var dark := Color(0, 0, 0, 0.95)
	if kind == "wardrobe":
		# شقوق باب الدولاب
		var step: float = size.y / 7.0
		for i in 8:
			draw_rect(Rect2(0, i * step - step * 0.3, size.x, step * 0.6), dark)
		draw_rect(Rect2(0, 0, size.x * 0.18, size.y), dark)
		draw_rect(Rect2(size.x * 0.82, 0, size.x * 0.18, size.y), dark)
	elif kind == "bed":
		# حافة السرير من الأعلى
		draw_rect(Rect2(0, 0, size.x, size.y * 0.42), dark)
		draw_rect(Rect2(0, size.y * 0.9, size.x, size.y * 0.1), dark)
