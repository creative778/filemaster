extends Node3D

const VehicleScript = preload("res://scripts/pro/vehicle_controller.gd")
const TrackScript = preload("res://scripts/pro/track_builder.gd")
const CameraScript = preload("res://scripts/pro/chase_camera.gd")

var player: CharacterBody3D
var chase_camera: Camera3D
var hud: Label
var menu: Control
var driving_ui: Control
var race_active := false
var elapsed := 0.0
var lap := 1
var left_pressed := false
var right_pressed := false
var gas_pressed := false
var brake_pressed := false
var boost_pressed := false

func _ready() -> void:
	_build_world()
	var track := Node3D.new()
	track.set_script(TrackScript)
	add_child(track)
	_build_player()
	_build_camera()
	_build_interface()
	_show_menu()

func _process(delta: float) -> void:
	if race_active:
		elapsed += delta
		_update_hud()

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or not race_active:
		return
	var steer := Input.get_axis("steer_left", "steer_right")
	if left_pressed:
		steer -= 1.0
	if right_pressed:
		steer += 1.0
	var throttle := 1.0 if gas_pressed or Input.is_action_pressed("accelerate") else 0.0
	var brake := 1.0 if brake_pressed or Input.is_action_pressed("brake") else 0.0
	var boost := boost_pressed or Input.is_action_pressed("nitro")
	player.set_controls(steer, throttle, brake, boost)

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.012, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.4, 0.55)
	environment.ambient_light_energy = 0.8
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	add_child(sun)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(VehicleScript)
	player.name = "PlayerCar"
	player.position = Vector3(38.0, 0.0, 0.0)
	player.rotation.y = PI
	add_child(player)

func _build_camera() -> void:
	chase_camera = Camera3D.new()
	chase_camera.set_script(CameraScript)
	chase_camera.target = player
	chase_camera.current = true
	chase_camera.fov = 76.0
	chase_camera.position = Vector3(38.0, 5.0, 10.0)
	add_child(chase_camera)

func _build_interface() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(menu)
	driving_ui = Control.new()
	driving_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(driving_ui)

	hud = Label.new()
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.position = Vector2(24, 18)
	hud.add_theme_font_size_override("font_size", 27)
	hud.add_theme_color_override("font_color", Color(0.65, 0.94, 1.0))
	driving_ui.add_child(hud)

	var pause := _make_button(driving_ui, "Ⅱ", Vector2(-82, 18), Vector2(60, 54), Control.PRESET_TOP_RIGHT)
	pause.pressed.connect(_pause_race)
	_add_touch(driving_ui, "◀", Vector2(24, -112), Vector2(82, 82), Control.PRESET_BOTTOM_LEFT, "left")
	_add_touch(driving_ui, "▶", Vector2(116, -112), Vector2(82, 82), Control.PRESET_BOTTOM_LEFT, "right")
	_add_touch(driving_ui, "BRAKE", Vector2(-206, -112), Vector2(92, 82), Control.PRESET_BOTTOM_RIGHT, "brake")
	_add_touch(driving_ui, "GAS", Vector2(-104, -112), Vector2(92, 82), Control.PRESET_BOTTOM_RIGHT, "gas")
	_add_touch(driving_ui, "NITRO", Vector2(-104, -204), Vector2(92, 72), Control.PRESET_BOTTOM_RIGHT, "boost")
	driving_ui.visible = false

func _make_button(parent: Control, text_value: String, offset: Vector2, size_value: Vector2, anchor: int) -> Button:
	var button := Button.new()
	button.text = text_value
	button.set_anchors_preset(anchor)
	button.position = offset
	button.size = size_value
	button.add_theme_font_size_override("font_size", 20)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.08, 0.14, 0.88)
	style.border_color = Color(0.0, 0.78, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	button.add_theme_stylebox_override("normal", style)
	parent.add_child(button)
	return button

func _add_touch(parent: Control, label: String, offset: Vector2, size_value: Vector2, anchor: int, action: String) -> void:
	var button := _make_button(parent, label, offset, size_value, anchor)
	button.button_down.connect(_set_touch.bind(action, true))
	button.button_up.connect(_set_touch.bind(action, false))

func _set_touch(action: String, value: bool) -> void:
	match action:
		"left": left_pressed = value
		"right": right_pressed = value
		"gas": gas_pressed = value
		"brake": brake_pressed = value
		"boost": boost_pressed = value

func _show_menu() -> void:
	menu.visible = true
	for child in menu.get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.01, 0.025, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-210, -180)
	panel.custom_minimum_size = Vector2(420, 360)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.015, 0.035, 0.07, 0.98)
	panel_style.border_color = Color(0.0, 0.72, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(22)
	panel.add_theme_stylebox_override("panel", panel_style)
	menu.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var title := Label.new()
	title.text = "NEON RUSH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.0, 0.86, 1.0))
	column.add_child(title)
	var tagline := Label.new()
	tagline.text = "NIGHT CIRCUIT  •  ARCADE RACING"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 13)
	tagline.add_theme_color_override("font_color", Color(1.0, 0.12, 0.48))
	column.add_child(tagline)
	var start := Button.new()
	start.text = "START RACE"
	start.custom_minimum_size = Vector2(0, 58)
	start.pressed.connect(_start_race)
	column.add_child(start)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.custom_minimum_size = Vector2(0, 48)
	resume.pressed.connect(_resume_race)
	column.add_child(resume)
	var note := Label.new()
	note.text = "OFFLINE MODE  •  TOUCH / KEYBOARD"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	column.add_child(note)

func _start_race() -> void:
	player.global_position = Vector3(38.0, 0.0, 0.0)
	player.rotation.y = PI
	player.speed = 0.0
	elapsed = 0.0
	lap = 1
	race_active = true
	menu.visible = false
	driving_ui.visible = true

func _pause_race() -> void:
	if race_active:
		race_active = false
		driving_ui.visible = false
		_show_menu()

func _resume_race() -> void:
	if player.speed >= 0.0:
		race_active = true
		menu.visible = false
		driving_ui.visible = true

func _update_hud() -> void:
	hud.text = "%03d KM/H     LAP %02d/03     TIME %05.1f     NITRO %02d%%" % [int(absf(player.speed) * 3.6), lap, elapsed, int(player.nitro)]
