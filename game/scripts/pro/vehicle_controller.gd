extends CharacterBody3D

@export var max_speed := 48.0
@export var acceleration := 20.0
@export var braking := 34.0
@export var drag := 5.0
@export var steering_rate := 1.65
@export var grip := 7.0

var speed := 0.0
var nitro := 100.0
var steer_input := 0.0
var throttle_input := 0.0
var brake_input := 0.0
var nitro_input := false
var lateral_velocity := 0.0

func _ready() -> void:
	_build_visual()

func set_controls(steer: float, throttle: float, brake: float, boost: bool) -> void:
	steer_input = clampf(steer, -1.0, 1.0)
	throttle_input = clampf(throttle, 0.0, 1.0)
	brake_input = clampf(brake, 0.0, 1.0)
	nitro_input = boost

func _physics_process(delta: float) -> void:
	if throttle_input > 0.0:
		speed = move_toward(speed, max_speed, acceleration * throttle_input * delta)
	elif brake_input > 0.0:
		speed = move_toward(speed, 0.0, braking * brake_input * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta)

	if nitro_input and nitro > 0.0 and speed > 8.0:
		speed = minf(speed + 18.0 * delta, max_speed * 1.3)
		nitro = maxf(0.0, nitro - 26.0 * delta)
	else:
		nitro = minf(100.0, nitro + 6.0 * delta)

	var steering_scale := clampf(absf(speed) / 16.0, 0.15, 1.0)
	rotation.y -= steer_input * steering_rate * steering_scale * delta
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var target_lateral := steer_input * absf(speed) * 0.12
	lateral_velocity = move_toward(lateral_velocity, target_lateral, grip * delta)
	velocity = forward * speed + right * lateral_velocity
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed *= 0.94

func _build_visual() -> void:
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.9, 0.58, 3.8)
	body.mesh = body_mesh
	body.position.y = 0.72
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.02, 0.62, 0.95)
	paint.metallic = 0.78
	paint.roughness = 0.22
	paint.clearcoat_enabled = true
	body.material_override = paint
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.45, 0.5, 1.65)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.22, -0.12)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.015, 0.06, 0.1)
	glass.metallic = 0.5
	glass.roughness = 0.12
	cabin.material_override = glass
	add_child(cabin)

	for x in [-0.91, 0.91]:
		for z in [-1.18, 1.18]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.4, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.012, 0.014, 0.02)
			wheel.material_override = rubber
			add_child(wheel)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.1, 3.8)
	collision.shape = shape
	collision.position.y = 0.72
	add_child(collision)
