extends Control
# النصف الأيسر: عصا الحركة. النصف الأيمن: تدوير الكاميرا

const Texts = preload("res://config/texts.gd")
const Actions = preload("res://game/actions.gd")
const Style = preload("res://ui/style.gd")
const RADIUS: float = 110.0
const ACTION_RADIUS: float = 95.0

signal action_pressed
signal crouch_pressed

const CROUCH_RADIUS: float = 75.0

var _crouch: String = ""

var _action: String = ""
var held: bool = false          # إصبع على زر التفاعل (للضغط المطول)
var _action_finger: int = -1
var _progress: float = 0.0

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


func set_progress(value: float) -> void:
	if not is_equal_approx(value, _progress):
		_progress = value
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
	held = false
	_action_finger = -1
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
			_action_finger = event.index
			held = true
			action_pressed.emit()
			return
		if not event.pressed and event.index == _action_finger:
			_action_finger = -1
			held = false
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
	var font: Font = Style.font(true)
	if _crouch != "":
		var spot: Vector2 = _crouch_center()
		draw_circle(spot, CROUCH_RADIUS, Color(Style.PANEL, 0.92))
		draw_arc(spot, CROUCH_RADIUS - 2.0, 0.0, TAU, 48, Style.RING, 4.0, true)
		draw_string(font, spot + Vector2(-CROUCH_RADIUS, 11), _crouch, HORIZONTAL_ALIGNMENT_CENTER, CROUCH_RADIUS * 2.0, 30, Style.TEXT)
	if _action != "":
		var center: Vector2 = _action_center()
		var radius: float = _action_radius()
		var dodging: bool = _action == Actions.DODGE
		draw_circle(center, radius, Style.DANGER if dodging else Style.LAMP)
		draw_arc(center, radius - 3.0, 0.0, TAU, 64, Style.LAMP_LIGHT, 6.0, true)
		draw_string(font, center + Vector2(-radius, 13), Texts.ACTIONS[_action], HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 38, Style.TEXT if dodging else Style.NIGHT)
		if _progress > 0.0:
			draw_arc(center, radius + 12.0, -PI / 2.0, -PI / 2.0 + TAU * _progress, 64, Color(0.25, 1.0, 0.45), 10.0, true)
	# حلقة العصا: ثابتة دليلاً، وتنتقل إلى موضع الإصبع
	var base: Vector2 = _origin if _move_finger != -1 else Vector2(175, size.y - 165)
	var knob: Vector2 = _knob if _move_finger != -1 else base
	draw_arc(base, RADIUS - 5.0, 0.0, TAU, 64, Color(Style.RING, 0.8), 3.0, true)
	draw_circle(knob, 45.0, Color(Style.MUTED, 0.55 if _move_finger != -1 else 0.3))
