extends Node3D

const SERVER_URL := "wss://neon-rush-server.onrender.com/race"
const TRACK_RX := 34.0
const TRACK_RZ := 23.0
const ROAD_WIDTH := 12.0
const MAX_SPEED := 52.0

var car: CharacterBody3D
var camera: Camera3D
var speed := 0.0
var nitro := 100.0
var online_mode := false
var race_started := false
var socket := WebSocketPeer.new()
var net_timer := 0.0
var player_id := ""
var remote_cars: Dictionary = {}
var hud_label: Label
var status_label: Label
var menu_layer: Control
var controls_layer: Control
var touch_left := false
var touch_right := false
var touch_accel := false
var touch_brake := false
var touch_nitro := false
var race_time := 0.0
var lap := 1

func _ready() -> void:
	_build_world()
	_build_track()
	_build_player_car()
	_build_camera()
	_build_ui()
	_show_menu()

func _process(delta: float) -> void:
	_update_camera(delta)
	_update_network(delta)
	_update_remote_cars(delta)
	if race_started:
		race_time += delta
		_update_hud()

func _physics_process(delta: float) -> void:
	if not race_started or car == null:
		return
	var steer := Input.get_axis("steer_left", "steer_right")
	if touch_left:
		steer -= 1.0
	if touch_right:
		steer += 1.0
	steer = clampf(steer, -1.0, 1.0)
	var throttle := Input.is_action_pressed("accelerate") or touch_accel
	var brake := Input.is_action_pressed("brake") or touch_brake
	var boost := (Input.is_action_pressed("nitro") or touch_nitro) and nitro > 0.0
	if throttle:
		speed = move_toward(speed, MAX_SPEED, 23.0 * delta)
	elif brake:
		speed = move_toward(speed, -9.0, 42.0 * delta)
	else:
		speed = move_toward(speed, 0.0, 5.5 * delta)
	if boost and speed > 8.0:
		speed = minf(speed + 24.0 * delta, MAX_SPEED * 1.35)
		nitro = maxf(0.0, nitro - 28.0 * delta)
	else:
		nitro = minf(100.0, nitro + 7.0 * delta)
	var steering_factor := clampf(absf(speed) / 18.0, 0.18, 1.0)
	car.rotation.y -= steer * 1.8 * steering_factor * delta * signf(speed if absf(speed) > 0.1 else 1.0)
	car.velocity = -car.global_transform.basis.z * speed
	car.move_and_slide()
	if car.global_position.y < -5.0:
		car.global_position = Vector3(TRACK_RX, 0.5, 0)
		speed = 0.0

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.012, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.28, 0.34, 0.52)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 150)
	ground.mesh = plane
	ground.position.y = -0.65
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.018, 0.027, 0.045)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	add_child(ground)

func _build_track() -> void:
	var road := MeshInstance3D.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var segments := 160
	for i in range(segments + 1):
		var angle := TAU * float(i) / float(segments)
		var center := Vector3(TRACK_RX * cos(angle), 0.0, TRACK_RZ * sin(angle))
		var tangent := Vector3(-TRACK_RX * sin(angle), 0.0, TRACK_RZ * cos(angle)).normalized()
		var side := Vector3(-tangent.z, 0.0, tangent.x)
		vertices.append(center + side * ROAD_WIDTH * 0.5)
		vertices.append(center - side * ROAD_WIDTH * 0.5)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		if i < segments:
			var base := i * 2
			indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	road.mesh = mesh
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.035, 0.045, 0.065)
	road_mat.roughness = 0.82
	road.material_override = road_mat
	add_child(road)
	_add_track_edge(1.0, Color(0.0, 0.85, 1.0))
	_add_track_edge(-1.0, Color(1.0, 0.05, 0.48))
	for i in range(32):
		var a := TAU * float(i) / 32.0
		var post := MeshInstance3D.new()
		var pole := CylinderMesh.new()
		pole.top_radius = 0.12
		pole.bottom_radius = 0.18
		pole.height = 3.2
		post.mesh = pole
		post.position = Vector3((TRACK_RX + 10.0) * cos(a), 1.0, (TRACK_RZ + 10.0) * sin(a))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.0, 0.65, 0.95)
		mat.emission_enabled = true
		mat.emission = Color(0.0, 0.4, 1.0)
		mat.emission_energy_multiplier = 2.5
		post.material_override = mat
		add_child(post)

func _add_track_edge(side_sign: float, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	for i in range(160):
		var a1 := TAU * float(i) / 160.0
		var a2 := TAU * float(i + 1) / 160.0
		var p1 := Vector3((TRACK_RX + side_sign * ROAD_WIDTH * 0.5) * cos(a1), 0.12, (TRACK_RZ + side_sign * ROAD_WIDTH * 0.5) * sin(a1))
		var p2 := Vector3((TRACK_RX + side_sign * ROAD_WIDTH * 0.5) * cos(a2), 0.12, (TRACK_RZ + side_sign * ROAD_WIDTH * 0.5) * sin(a2))
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.18, 0.22, p1.distance_to(p2) + 0.12)
		bar.mesh = box
		bar.position = (p1 + p2) * 0.5
		bar.look_at(Vector3(p2.x, bar.position.y, p2.z), Vector3.UP)
		bar.material_override = mat
		add_child(bar)

func _build_car_model(parent: Node3D, body_color: Color) -> void:
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.0, 0.62, 4.0)
	body.mesh = body_mesh
	body.position.y = 0.72
	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.72
	paint.roughness = 0.24
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.8
	body.material_override = paint
	parent.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.55, 0.55, 1.85)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.25, -0.12)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.015, 0.08, 0.12, 0.9)
	glass.metallic = 0.4
	glass.roughness = 0.12
	cabin.material_override = glass
	parent.add_child(cabin)
	for x in [-0.92, 0.92]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.42
			cylinder.bottom_radius = 0.42
			cylinder.height = 0.26
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.42, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.012, 0.014, 0.02)
			wheel.material_override = rubber
			parent.add_child(wheel)
	for x in [-0.66, 0.66]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.36, 0.14, 0.06)
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(x, 0.78, -2.02)
		var lamp_mat := StandardMaterial3D.new()
		lamp_mat.albedo_color = Color(0.2, 0.9, 1.0)
		lamp_mat.emission_enabled = true
		lamp_mat.emission = Color(0.1, 0.8, 1.0)
		lamp_mat.emission_energy_multiplier = 3.0
		lamp.material_override = lamp_mat
		parent.add_child(lamp)

func _build_player_car() -> void:
	car = CharacterBody3D.new()
	car.name = "PlayerCar"
	car.position = Vector3(TRACK_RX, 0.0, 0.0)
	car.rotation.y = PI
	add_child(car)
	_build_car_model(car, Color(0.0, 0.72, 1.0))
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.2, 4.0)
	collision.shape = shape
	collision.position.y = 0.75
	car.add_child(collision)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 76.0
	camera.position = Vector3(0, 7, 12)
	add_child(camera)

func _update_camera(delta: float) -> void:
	if car == null:
		return
	var target := car.global_position + car.global_transform.basis.z * 10.5 + Vector3.UP * 5.2
	camera.global_position = camera.global_position.lerp(target, clampf(delta * 4.5, 0.0, 1.0))
	camera.look_at(car.global_position + Vector3.UP * 1.0, Vector3.UP)

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	menu_layer = Control.new()
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(menu_layer)
	controls_layer = Control.new()
	controls_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(controls_layer)
	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.add_theme_font_size_override("font_size", 28)
	hud_label.add_theme_color_override("font_color", Color(0.75, 0.96, 1.0))
	controls_layer.add_child(hud_label)
	status_label = Label.new()
	status_label.position = Vector2(24, 58)
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	controls_layer.add_child(status_label)
	var pause_button := Button.new()
	pause_button.text = "PAUSE"
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.position = Vector2(-116, 22)
	pause_button.size = Vector2(92, 44)
	pause_button.pressed.connect(_show_menu)
	controls_layer.add_child(pause_button)
	_make_touch_button(controls_layer, "◀", Vector2(28, -128), Vector2(88, 88), "left")
	_make_touch_button(controls_layer, "▶", Vector2(126, -128), Vector2(88, 88), "right")
	_make_touch_button(controls_layer, "BRAKE", Vector2(-218, -118), Vector2(92, 82), "brake")
	_make_touch_button(controls_layer, "DRIVE", Vector2(-116, -128), Vector2(104, 92), "accel")
	_make_touch_button(controls_layer, "N₂O", Vector2(-118, -232), Vector2(104, 72), "nitro")
	controls_layer.visible = false

func _make_touch_button(parent: Control, text_value: String, offset: Vector2, size_value: Vector2, action: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.size = size_value
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.07, 0.12, 0.78)
	style.border_color = Color(0.0, 0.78, 1.0, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	button.add_theme_stylebox_override("normal", style)
	var pressed_style = style.duplicate()
	pressed_style.bg_color = Color(0.0, 0.35, 0.5, 0.95)
	button.add_theme_stylebox_override("pressed", pressed_style)
	parent.add_child(button)
	if action == "left":
		button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		button.position = Vector2(28, -128)
	elif action == "right":
		button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		button.position = Vector2(126, -128)
	else:
		button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		button.position = offset
	button.button_down.connect(_set_touch_action.bind(action, true))
	button.button_up.connect(_set_touch_action.bind(action, false))
	return button

func _set_touch_action(action: String, value: bool) -> void:
	match action:
		"left": touch_left = value
		"right": touch_right = value
		"accel": touch_accel = value
		"brake": touch_brake = value
		"nitro": touch_nitro = value

func _show_menu() -> void:
	race_started = false
	controls_layer.visible = false
	for child in menu_layer.get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.004, 0.008, 0.02, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-220, -220)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.015, 0.035, 0.065, 0.96)
	panel_style.border_color = Color(0.0, 0.75, 1.0, 0.9)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(22)
	panel.add_theme_stylebox_override("panel", panel_style)
	menu_layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title := Label.new()
	title.text = "NEON RUSH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.0, 0.88, 1.0))
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "OWN THE NIGHT. OWN THE ROAD."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(1.0, 0.15, 0.56))
	column.add_child(subtitle)
	_add_menu_button(column, "QUICK RACE  •  OFFLINE", _start_offline)
	_add_menu_button(column, "ONLINE MULTIPLAYER", _connect_online)
	_add_menu_button(column, "BACK TO RACE", _resume_race)
	var hint := Label.new()
	hint.text = "3D STREET RACING  /  EARLY ACCESS"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.5, 0.62, 0.75))
	column.add_child(hint)

func _add_menu_button(parent: VBoxContainer, text_value: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 54)
	button.add_theme_font_size_override("font_size", 17)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.13, 0.2)
	style.border_color = Color(0.0, 0.72, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	button.add_theme_stylebox_override("normal", style)
	button.pressed.connect(callback)
	parent.add_child(button)

func _start_offline() -> void:
	online_mode = false
	_close_menu_and_start()
	status_label.text = "OFFLINE PRACTICE  •  SOLO"

func _resume_race() -> void:
	if race_started:
		menu_layer.visible = false
		controls_layer.visible = true

func _close_menu_and_start() -> void:
	menu_layer.visible = false
	controls_layer.visible = true
	race_started = true
	race_time = 0.0
	speed = 0.0

func _connect_online() -> void:
	status_label.text = "CONNECTING TO RACE SERVER..."
	var error := socket.connect_to_url(SERVER_URL)
	if error != OK:
		status_label.text = "SERVER UNAVAILABLE  •  TRY PRACTICE"
		return
	online_mode = true
	race_started = true
	menu_layer.visible = false
	controls_layer.visible = true
	race_time = 0.0

func _update_network(delta: float) -> void:
	if not online_mode:
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if player_id.is_empty():
			socket.send_text(JSON.stringify({"type": "join", "name": "Racer"}))
		while socket.get_available_packet_count() > 0:
			var packet := socket.get_packet().get_string_from_utf8()
			var data = JSON.parse_string(packet)
			if data is Dictionary:
				_handle_server_message(data)
		net_timer += delta
		if net_timer >= 0.05 and car != null:
			net_timer = 0.0
			socket.send_text(JSON.stringify({"type": "state", "x": car.global_position.x, "z": car.global_position.z, "yaw": car.rotation.y, "speed": speed}))
	elif state == WebSocketPeer.STATE_CLOSED:
		status_label.text = "DISCONNECTED  •  OFFLINE PRACTICE AVAILABLE"

func _handle_server_message(data: Dictionary) -> void:
	match str(data.get("type", "")):
		"welcome":
			player_id = str(data.get("id", ""))
			status_label.text = "ONLINE ROOM  " + str(data.get("room", ""))
		"snapshot":
			var players = data.get("players", [])
			if players is Array:
				for item in players:
					if item is Dictionary and str(item.get("id", "")) != player_id:
						_update_remote_player(item)

func _update_remote_player(data: Dictionary) -> void:
	var id := str(data.get("id", ""))
	if id.is_empty():
		return
	if not remote_cars.has(id):
		var remote := Node3D.new()
		remote.name = "Opponent_" + id
		_build_car_model(remote, Color(1.0, 0.08, 0.42))
		add_child(remote)
		remote_cars[id] = remote
	var remote_car: Node3D = remote_cars[id]
	remote_car.set_meta("target_position", Vector3(float(data.get("x", 0.0)), 0.0, float(data.get("z", 0.0))))
	remote_car.set_meta("target_yaw", float(data.get("yaw", 0.0)))

func _update_remote_cars(delta: float) -> void:
	for id in remote_cars.keys():
		var remote: Node3D = remote_cars[id]
		var target: Vector3 = remote.get_meta("target_position", remote.global_position)
		remote.global_position = remote.global_position.lerp(target, clampf(delta * 12.0, 0.0, 1.0))
		remote.rotation.y = lerp_angle(remote.rotation.y, float(remote.get_meta("target_yaw", 0.0)), clampf(delta * 12.0, 0.0, 1.0))

func _update_hud() -> void:
	hud_label.text = "%03d KM/H     LAP %02d     NITRO %03d%%" % [int(absf(speed) * 3.6), lap, int(nitro)]
