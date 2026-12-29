extends CharacterBody3D
# لاعب بحركة ثقيلة وكاميرا من منظور الشخص الثالث

const SPEED: float = 3.6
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


func _ready() -> void:
	collision_layer = 2       # طبقة اللاعبين
	collision_mask = 1 | 2    # يصطدم بالجدران وبالآخرين
	target_position = position
	_build_body()
	if is_multiplayer_authority():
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
	var id: int = get_multiplayer_authority()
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


func enter_spot(spot: Node3D) -> void:
	hidden_in = spot
	velocity = Vector3.ZERO
	model.visible = false
	body_shape.set_deferred("disabled", true)
	position = spot.position
	if is_multiplayer_authority():
		spot.camera.rotation.y = spot.base_yaw
		spot.camera.make_current()


func leave_spot(spot: Node3D) -> void:
	hidden_in = null
	position = spot.entry_point
	target_position = position
	model.visible = true
	body_shape.set_deferred("disabled", false)
	if is_multiplayer_authority():
		follow_camera.make_current()


func _physics_process(delta: float) -> void:
	if hidden_in != null:
		if is_multiplayer_authority():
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
		return

	var look: Vector2 = touch.take_look()
	pivot.rotation.y -= look.x * LOOK_SPEED
	pivot.rotation.x = clampf(pivot.rotation.x - look.y * LOOK_SPEED, -0.8, 0.2)

	var input: Vector2 = touch.move
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, pivot.rotation.y)
	var rate: float = ACCELERATION if input.length() > 0.05 else BRAKING
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(direction * SPEED, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()

	if direction.length() > 0.05:
		var yaw: float = atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, yaw, minf(TURN_RATE * delta, 1.0))

	_sync.rpc(position, model.rotation.y)


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync(new_position: Vector3, yaw: float) -> void:
	target_position = new_position
	target_yaw = yaw
