extends Control
# النصف الأيسر: عصا الحركة. النصف الأيمن: تدوير الكاميرا

const RADIUS: float = 110.0

var move: Vector2 = Vector2.ZERO
var _look: Vector2 = Vector2.ZERO
var _move_finger: int = -1
var _look_finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO


func take_look() -> Vector2:
	var value: Vector2 = _look
	_look = Vector2.ZERO
	return value


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.5 and _move_finger == -1:
				_move_finger = event.index
				_origin = event.position
				_knob = event.position
			elif event.position.x >= size.x * 0.5 and _look_finger == -1:
				_look_finger = event.index
		elif event.index == _move_finger:
			_move_finger = -1
			move = Vector2.ZERO
		elif event.index == _look_finger:
			_look_finger = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _move_finger:
			var offset: Vector2 = (event.position - _origin).limit_length(RADIUS)
			_knob = _origin + offset
			move = offset / RADIUS
			queue_redraw()
		elif event.index == _look_finger:
			_look += event.relative


func _draw() -> void:
	if _move_finger != -1:
		draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.12))
		draw_circle(_knob, 45.0, Color(1, 1, 1, 0.45))
