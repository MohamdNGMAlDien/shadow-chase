extends Control
# النصف الأيسر: عصا الحركة. النصف الأيمن: تدوير الكاميرا

const Texts = preload("res://config/texts.gd")
const Actions = preload("res://game/actions.gd")
const RADIUS: float = 110.0
const ACTION_RADIUS: float = 95.0

signal action_pressed
signal crouch_pressed

const CROUCH_RADIUS: float = 75.0

var _crouch: String = ""

var _action: String = ""

var move: Vector2 = Vector2.ZERO
var _look: Vector2 = Vector2.ZERO
var _move_finger: int = -1
var _look_finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO


func set_action(text: String) -> void:
	if text != _action:
		_action = text
		queue_redraw()


func set_crouch(text: String) -> void:
	if text != _crouch:
		_crouch = text
		queue_redraw()


func _crouch_center() -> Vector2:
	return size - Vector2(410, 120)


func _action_center() -> Vector2:
	# زر الكشف كبير وفي الوسط ليسهل اللحاق به
	if _action == Actions.DODGE:
		return Vector2(size.x * 0.5, size.y * 0.68)
	return size - Vector2(200, 180)


func _action_radius() -> float:
	return 140.0 if _action == Actions.DODGE else ACTION_RADIUS


var _blocked: bool = false


func set_blocked(value: bool) -> void:
	_blocked = value
	move = Vector2.ZERO
	_look = Vector2.ZERO
	_move_finger = -1
	_look_finger = -1
	queue_redraw()


func take_look() -> Vector2:
	var value: Vector2 = _look
	_look = Vector2.ZERO
	return value


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _blocked:
		return
	if event is InputEventScreenTouch:
		# زر التفاعل يستجيب لأي إصبع حتى أثناء المشي
		if event.pressed and _action != "" and event.position.distance_to(_action_center()) <= _action_radius():
			action_pressed.emit()
			return
		if event.pressed and _crouch != "" and event.position.distance_to(_crouch_center()) <= CROUCH_RADIUS:
			crouch_pressed.emit()
			return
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
	if _crouch != "":
		var spot: Vector2 = _crouch_center()
		draw_circle(spot, CROUCH_RADIUS, Color(0.2, 0.45, 0.85, 0.8))
		draw_string(get_theme_default_font(), spot + Vector2(-CROUCH_RADIUS, 12), _crouch, HORIZONTAL_ALIGNMENT_CENTER, CROUCH_RADIUS * 2.0, 34)
	if _action != "":
		var center: Vector2 = _action_center()
		var radius: float = _action_radius()
		var color := Color(0.9, 0.15, 0.1, 0.9) if _action == Actions.DODGE else Color(0.9, 0.6, 0.15, 0.85)
		draw_circle(center, radius, color)
		var font: Font = get_theme_default_font()
		draw_string(font, center + Vector2(-radius, 14), Texts.ACTIONS[_action], HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 40)
	if _move_finger != -1:
		draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.12))
		draw_circle(_knob, 45.0, Color(1, 1, 1, 0.45))
