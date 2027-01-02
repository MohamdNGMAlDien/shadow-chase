extends CharacterBody3D
# لاعب بحركة ثقيلة وكاميرا من منظور الشخص الثالث

const Balance = preload("res://config/balance.gd")
const GRAVITY: float = 18.0
const LOOK_SPEED: float = 0.005
const Settings = preload("res://data/settings.gd")
const Dresser = preload("res://player/dresser.gd")

var touch: Control
var model: Node3D
var pivot: Node3D
var target_position: Vector3
var target_yaw: float = 0.0
var hidden_in: Node3D = null
var body_shape: CollisionShape3D
var follow_camera: Camera3D
var character: Node3D
var _celebration: int = 0
var looks: Dictionary = {}          # ما اختاره صاحب اللاعب: {"victim": .., "hunter": ..}
var animator: AnimationPlayer
var _last_position: Vector3
var _anim_speed: float = 0.0
var _action_until: int = 0
var step_sound: AudioStreamPlayer3D
var tag: Label3D                    # اسم اللاعب فوق رأسه، يراه الضحايا فقط
const TAG_COLORS: Array = [Color(1, 1, 1), Color(0.35, 0.75, 1), Color(1, 0.85, 0.2), Color(0.45, 1, 0.45), Color(1, 0.5, 0.8), Color(1, 0.6, 0.25), Color(0.75, 0.55, 1), Color(0.3, 1, 0.9), Color(1, 0.45, 0.4)]
var _step_in: float = 0.0
var is_crouching: bool = false
var _knock: Vector3 = Vector3.ZERO
var _knock_until: int = 0
var is_bot: bool = false
var pace: float = 1.0        # أبطأ للآليين في المهام السهلة
var bot_direction: Vector3 = Vector3.ZERO
var is_hunter: bool = false
var flashlight: SpotLight3D
var target_pitch: float = 0.0
var is_caught: bool = false
var is_safe: bool = false
var _frozen_until: int = 0
var _boost_until: int = 0


func _ready() -> void:
	collision_layer = 2       # طبقة اللاعبين
	collision_mask = 1 | 2 | 8    # يصطدم بالجدران وبالآخرين
	target_position = position
	_build_body()
	if is_local():
		_build_camera()


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.5
	shape.shape = capsule
	shape.position.y = 0.75
	add_child(shape)
	body_shape = shape

	model = Node3D.new()
	add_child(model)
	_dress()
	_last_position = position

	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 40
	tag.outline_size = 10
	tag.pixel_size = 0.005
	tag.visible = false
	add_child(tag)

	step_sound = AudioStreamPlayer3D.new()
	step_sound.unit_size = 4.0
	step_sound.max_distance = 16.0
	add_child(step_sound)


func set_tag_color(slot: int) -> void:
	tag.modulate = TAG_COLORS[slot % TAG_COLORS.size()]


# صوت المشي والجري
func _footsteps(delta: float) -> void:
	_step_in -= delta
	if is_crouching or _anim_speed < 0.6 or _step_in > 0.0 or is_caught or is_safe or hidden_in != null:
		return
	var running: bool = _anim_speed > 2.0
	_step_in = 0.33 if running else 0.55
	step_sound.stream = load("res://sounds/step" + str(randi() % 4) + ".ogg")
	step_sound.volume_db = 2.0 if running else -8.0
	step_sound.pitch_scale = randf_range(0.9, 1.1) * (0.8 if is_hunter else 1.0)
	step_sound.play()


# شكل اللاعب حسب دوره. من لم يختر يأخذ الافتراضي حسب رقمه
func _dress() -> void:
	var fallback: String = "barbarian" if is_hunter else ("rogue" if int(str(name)) % 2 == 1 else "mage")
	var id: String = looks.get("hunter" if is_hunter else "victim", "")
	_set_character(id if id != "" else fallback)
	if is_hunter:
		for mesh in character.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_looks(chosen: Dictionary) -> void:
	looks = chosen
	if character != null and not is_caught:
		_dress()


# شخصيات KayKit المجانية (رخصة CC0)
func _set_character(id: String) -> void:
	if character != null:
		character.queue_free()
	character = Dresser.build(id)
	character.rotation.y = PI          # النموذج يواجه الجهة المعاكسة
	character.scale = Vector3(0.6, 0.72, 0.62)   # أنحف قليلاً مع الطول نفسه
	model.add_child(character)

	animator = null
	var found: Array[Node] = character.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0:
		animator = found[0]
		for loop_name in ["Idle", "Walking_A", "Running_A"]:
			if animator.has_animation(loop_name):
				animator.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
		_play("Idle")


func _play(animation: String) -> void:
	if animator != null and animator.has_animation(animation) and animator.assigned_animation != animation:
		animator.play(animation, 0.2)


# حركة لمرة واحدة تمنع المشي والوقوف مؤقتاً
func act(animation: String, seconds: float) -> void:
	_action_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	if animator != null and animator.has_animation(animation):
		animator.stop()
		animator.play(animation, 0.1)


# السرعة تُحسب من تغيّر الموقع، فتعمل للاعب المحلي والبعيد والآلي
func _animate(delta: float) -> void:
	var moved: Vector3 = position - _last_position
	_last_position = position
	moved.y = 0.0
	_anim_speed = lerpf(_anim_speed, minf(moved.length() / delta, 8.0), minf(delta * 10.0, 1.0))
	if is_caught or Time.get_ticks_msec() < _action_until:
		return
	if _anim_speed > 2.0:
		_play("Running_A")
	elif _anim_speed > 0.3:
		_play("Walking_A")
	else:
		_play("Idle")


func _build_camera() -> void:
	pivot = Node3D.new()
	pivot.position.y = 1.7
	pivot.rotation.x = -0.25
	add_child(pivot)

	# الذراع يقرّب الكاميرا عند ملامسة الجدار أو السقف
	var arm := SpringArm3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.2
	arm.shape = sphere
	arm.spring_length = 2.8
	arm.collision_mask = 1
	pivot.add_child(arm)

	var camera := Camera3D.new()
	camera.fov = 70.0
	arm.add_child(camera)
	camera.make_current()
	follow_camera = camera


# دفعة للخلف عند الصفعة
func knock(direction: Vector3) -> void:
	_knock = direction * 6.0
	_knock_until = Time.get_ticks_msec() + 300


func is_local() -> bool:
	return is_multiplayer_authority() and not is_bot


func freeze(seconds: float) -> void:
	_frozen_until = Time.get_ticks_msec() + int(seconds * 1000.0)


func unfreeze() -> void:
	_frozen_until = 0


func is_frozen() -> bool:
	return is_caught or is_safe or Time.get_ticks_msec() < _frozen_until


func boost(seconds: float) -> void:
	_boost_until = Time.get_ticks_msec() + int(seconds * 1000.0)


func reset_to(pos: Vector3) -> void:
	position = pos
	target_position = pos
	velocity = Vector3.ZERO


# إعادة اللاعب إلى حالة الضحية قبل جولة جديدة
func reset_role() -> void:
	collision_layer = 2
	collision_mask = 1 | 2 | 8
	for other in get_collision_exceptions():
		remove_collision_exception_with(other)
	is_hunter = false
	is_caught = false
	is_safe = false
	_celebration += 1
	model.position.y = 0.0
	is_crouching = false
	hidden_in = null
	_frozen_until = 0
	_boost_until = 0
	_action_until = 0
	_knock_until = 0
	target_pitch = 0.0
	target_yaw = 0.0
	if flashlight != null:
		flashlight.queue_free()
		flashlight = null
	model.visible = true
	model.scale = Vector3.ONE
	model.rotation = Vector3.ZERO
	body_shape.set_deferred("disabled", false)
	_dress()
	if is_local():
		pivot.rotation = Vector3(-0.25, 0, 0)
		follow_camera.make_current()


func make_hunter() -> void:
	is_hunter = true
	is_crouching = false
	_dress()
	var light := SpotLight3D.new()
	light.position = Vector3(0, 1.45, -0.4)
	light.spot_range = 11.0
	light.spot_angle = 36.0
	light.light_energy = 14.0
	light.shadow_enabled = true
	light.light_color = Color(1.0, 0.95, 0.75)
	model.add_child(light)
	flashlight = light


func set_caught() -> void:
	is_caught = true
	collision_layer = 0
	collision_mask = 1 | 8
	act("Death_A", 1.0)


# النجاة: يلتفت للكاميرا ويقفز فرحاً رافعاً يديه، ثم يختفي
func set_safe() -> void:
	is_safe = true
	_celebration += 1
	var number: int = _celebration
	if is_local() and pivot != null:
		model.rotation.y = pivot.rotation.y + PI
	act("Cheer", 2.4)
	var tween := create_tween()
	for hop in 3:
		tween.tween_property(model, "position:y", 0.5, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(model, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if hop == 1:
			tween.tween_callback(act.bind("Cheer", 1.2))
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		if number == _celebration:
			model.visible = false)
	body_shape.set_deferred("disabled", true)
	velocity = Vector3.ZERO


func enter_spot(spot: Node3D) -> void:
	hidden_in = spot
	is_crouching = false
	velocity = Vector3.ZERO
	model.visible = false
	body_shape.set_deferred("disabled", true)
	position = spot.position
	if is_local():
		spot.camera.rotation.y = spot.base_yaw - spot.turn
		spot.camera.make_current()


func leave_spot(spot: Node3D) -> void:
	hidden_in = null
	position = spot.entry_point
	target_position = position
	var away: Vector3 = spot.entry_point - spot.position
	var yaw: float = atan2(-away.x, -away.z)
	model.rotation.y = yaw
	target_yaw = yaw
	model.visible = true
	body_shape.set_deferred("disabled", false)
	if is_local():
		pivot.rotation.y = yaw
		follow_camera.make_current()


func _physics_process(delta: float) -> void:
	_move(delta)
	# الانحناء: تقصير الشخصية وخفض الكاميرا
	model.scale.y = lerpf(model.scale.y, 0.6 if is_crouching else 1.0, minf(delta * 12.0, 1.0))
	if is_local() and pivot != null:
		pivot.position.y = lerpf(pivot.position.y, 1.3 if is_crouching else 1.7, minf(delta * 8.0, 1.0))
	_animate(delta)
	_footsteps(delta)


func _move(delta: float) -> void:
	if hidden_in != null:
		if is_local():
			# داخل المخبأ: نظرة محدودة يميناً ويساراً فقط
			var drag: float = touch.take_look().x * LOOK_SPEED * Settings.look_factor()
			var base: float = hidden_in.base_yaw - hidden_in.turn
			hidden_in.camera.rotation.y = clampf(hidden_in.camera.rotation.y - drag, base - 0.6, base + 0.6)
		return

	if not is_multiplayer_authority():
		# لاعب بعيد: تنعيم الحركة نحو آخر موقع وصل
		var weight: float = minf(delta * 15.0, 1.0)
		position = position.lerp(target_position, weight)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, weight)
		if flashlight != null:
			flashlight.rotation.x = lerpf(flashlight.rotation.x, target_pitch, weight)
		return

	if is_safe and is_bot:
		return
	if Time.get_ticks_msec() < _knock_until:
		velocity = _knock
		move_and_slide()
		_sync.rpc(position, model.rotation.y, 0.0, is_crouching)
		return
	var direction: Vector3 = bot_direction
	if not is_bot:
		var look: Vector2 = touch.take_look() * Settings.look_factor()
		pivot.rotation.y -= look.x * LOOK_SPEED
		pivot.rotation.x = clampf(pivot.rotation.x - look.y * LOOK_SPEED, -0.8, 0.2)
		var input: Vector2 = touch.move
		direction = Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, pivot.rotation.y)
	if is_frozen():
		direction = Vector3.ZERO
	var speed: float = Balance.HUNTER_SPEED if is_hunter else Balance.SPEED
	if is_bot:
		speed = Balance.BOT_SPEED * pace
	if is_crouching:
		speed = Balance.CROUCH_SPEED
	if Time.get_ticks_msec() < _boost_until:
		speed *= 1.5
	var rate: float = Balance.ACCELERATION if direction.length() > 0.05 else Balance.BRAKING
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(direction * speed, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y = 0.0 if is_on_floor() or is_safe else velocity.y - GRAVITY * delta
	move_and_slide()

	var pitch: float = 0.0
	if is_hunter and not is_bot:
		# الصياد يواجه اتجاه الكاميرا، فيتبعها الكشاف
		if not is_caught:
			model.rotation.y = lerp_angle(model.rotation.y, pivot.rotation.y, minf(14.0 * delta, 1.0))
		pitch = clampf(pivot.rotation.x + 0.25, -0.3, 0.3)
		if flashlight != null:
			flashlight.rotation.x = pitch
	elif direction.length() > 0.05:
		var yaw: float = atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, yaw, minf(Balance.TURN_RATE * delta, 1.0))

	_sync.rpc(position, model.rotation.y, pitch, is_crouching)


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync(new_position: Vector3, yaw: float, pitch: float, crouching: bool) -> void:
	is_crouching = crouching
	target_pitch = pitch
	target_position = new_position
	target_yaw = yaw
