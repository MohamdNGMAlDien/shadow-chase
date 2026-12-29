extends CharacterBody3D
# لاعب بحركة ثقيلة وكاميرا من منظور الشخص الثالث

const SPEED: float = 3.6
const HUNTER_SPEED: float = 4.0
const BOT_SPEED: float = 3.3
const ACCELERATION: float = 7.0   # قلّلها لحركة أثقل
const BRAKING: float = 10.0
const TURN_RATE: float = 6.0      # سرعة الالتفاف
const GRAVITY: float = 18.0
const LOOK_SPEED: float = 0.005

var touch: Control
var model: Node3D
var pivot: Node3D
var target_position: Vector3
var target_yaw: float = 0.0
var hidden_in: Node3D = null
var body_shape: CollisionShape3D
var follow_camera: Camera3D
var body_material: StandardMaterial3D
var is_bot: bool = false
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
	collision_mask = 1 | 2    # يصطدم بالجدران وبالآخرين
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

	var material := StandardMaterial3D.new()
	body_material = material
	var id: int = int(str(name))
	material.albedo_color = Color.from_hsv(fmod(id * 0.37, 1.0), 0.7, 0.95)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.5
	body_mesh.material = material
	body.mesh = body_mesh
	body.position.y = 0.75
	model.add_child(body)

	# العينان تبينان اتجاه الوجه
	for x in [-0.13, 0.13]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.08
		eye_mesh.height = 0.16
		eye.mesh = eye_mesh
		eye.position = Vector3(x, 1.2, -0.32)
		model.add_child(eye)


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


func make_hunter() -> void:
	is_hunter = true
	body_material.albedo_color = Color(0.85, 0.1, 0.1)
	var light := SpotLight3D.new()
	light.position = Vector3(0, 1.2, -0.45)
	light.spot_range = 9.0
	light.spot_angle = 30.0
	light.light_energy = 4.0
	light.light_color = Color(1.0, 0.95, 0.75)
	model.add_child(light)
	flashlight = light


func set_caught() -> void:
	is_caught = true
	model.rotation.x = -PI / 2.0
	model.position.y = 0.35


func set_safe() -> void:
	is_safe = true
	model.visible = false
	body_shape.set_deferred("disabled", true)
	velocity = Vector3.ZERO


func wobble() -> void:
	var tween := create_tween()
	for angle in [0.4, -0.35, 0.25, -0.15, 0.0]:
		tween.tween_property(model, "rotation:z", angle, 0.12)


func enter_spot(spot: Node3D) -> void:
	hidden_in = spot
	velocity = Vector3.ZERO
	model.visible = false
	body_shape.set_deferred("disabled", true)
	position = spot.position
	if is_local():
		spot.camera.rotation.y = spot.base_yaw
		spot.camera.make_current()


func leave_spot(spot: Node3D) -> void:
	hidden_in = null
	position = spot.entry_point
	target_position = position
	model.visible = true
	body_shape.set_deferred("disabled", false)
	if is_local():
		follow_camera.make_current()


func _physics_process(delta: float) -> void:
	if hidden_in != null:
		if is_local():
			# داخل المخبأ: نظرة محدودة يميناً ويساراً فقط
			var turn: float = touch.take_look().x * LOOK_SPEED
			var base: float = hidden_in.base_yaw
			hidden_in.camera.rotation.y = clampf(hidden_in.camera.rotation.y - turn, base - 0.6, base + 0.6)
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
	var direction: Vector3 = bot_direction
	if not is_bot:
		var look: Vector2 = touch.take_look()
		pivot.rotation.y -= look.x * LOOK_SPEED
		pivot.rotation.x = clampf(pivot.rotation.x - look.y * LOOK_SPEED, -0.8, 0.2)
		var input: Vector2 = touch.move
		direction = Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, pivot.rotation.y)
	if is_frozen():
		direction = Vector3.ZERO
	var speed: float = HUNTER_SPEED if is_hunter else SPEED
	if is_bot:
		speed = BOT_SPEED
	if Time.get_ticks_msec() < _boost_until:
		speed *= 1.5
	var rate: float = ACCELERATION if direction.length() > 0.05 else BRAKING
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
		pitch = pivot.rotation.x + 0.15
		if flashlight != null:
			flashlight.rotation.x = pitch
	elif direction.length() > 0.05:
		var yaw: float = atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, yaw, minf(TURN_RATE * delta, 1.0))

	_sync.rpc(position, model.rotation.y, pitch)


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync(new_position: Vector3, yaw: float, pitch: float) -> void:
	target_pitch = pitch
	target_position = new_position
	target_yaw = yaw
