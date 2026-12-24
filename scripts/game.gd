extends Node3D

const PLAYER_SPEED := 4.2
const ENEMY_SPEED := 2.0
var player: CharacterBody3D
var camera: Camera3D
var flashlight: SpotLight3D
var enemy: Node3D
var has_key := false
var door_open := false
var yaw := 0.0
var pitch := 0.0
var touch_move := Vector2.ZERO
var status_label: Label
var message_label: Label
var joystick_origin := Vector2.ZERO
var joystick_id := -1

func _ready() -> void:
	_build_world()
	_build_player()
	_build_enemy()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color, solid := true) -> Node3D:
	var body: Node3D
	if solid:
		body = StaticBody3D.new()
	else:
		body = MeshInstance3D.new()
	body.name = name
	body.position = pos
	parent.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(color)
	if solid:
		body.add_child(mesh_instance)
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
	else:
		body.add_child(mesh_instance)
	return body

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.18, 0.23)
	environment.ambient_light_energy = 0.22
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 0.12
	add_child(sun)
	_box(self, "Corridor floor", Vector3(0, -0.2, -10), Vector3(8, 0.4, 48), Color(0.20, 0.21, 0.23))
	_box(self, "Left wall", Vector3(-4.1, 1.8, -10), Vector3(0.3, 3.6, 48), Color(0.30, 0.29, 0.27))
	_box(self, "Right wall", Vector3(4.1, 1.8, -10), Vector3(0.3, 3.6, 48), Color(0.30, 0.29, 0.27))
	_box(self, "Ceiling", Vector3(0, 3.7, -10), Vector3(8, 0.25, 48), Color(0.12, 0.13, 0.15))
	for z in [-28.0, -20.0, -12.0, -4.0, 4.0]:
		# Leave a central passage so the player can walk down the hall.
		_box(self, "Classroom partition left", Vector3(-2.5, 1.7, z), Vector3(3.0, 3.4, 0.22), Color(0.25, 0.25, 0.27))
		_box(self, "Classroom partition right", Vector3(2.5, 1.7, z), Vector3(3.0, 3.4, 0.22), Color(0.25, 0.25, 0.27))
	for z in [-24.0, -16.0, -8.0, 0.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.1, z)
		lamp.light_color = Color(0.65, 0.72, 0.82)
		lamp.omni_range = 5.5
		lamp.light_energy = 0.45
		add_child(lamp)
		_box(self, "Ceiling lamp", Vector3(0, 3.48, z), Vector3(1.1, 0.08, 0.35), Color(0.72, 0.76, 0.78), false)
	# Classroom props
	for z in [-25.0, -17.0, -9.0, -1.0]:
		_box(self, "Desk", Vector3(-2.6, 0.55, z), Vector3(1.3, 1.1, 0.9), Color(0.25, 0.15, 0.09))
		_box(self, "Desk", Vector3(2.6, 0.55, z - 2.0), Vector3(1.3, 1.1, 0.9), Color(0.25, 0.15, 0.09))
	# Locked exit door at the end of the hall
	_box(self, "Exit door", Vector3(0, 1.35, -33.4), Vector3(2.4, 2.7, 0.25), Color(0.10, 0.16, 0.20))
	_box(self, "Door handle", Vector3(0.82, 1.35, -33.2), Vector3(0.08, 0.18, 0.08), Color(0.75, 0.62, 0.25), false)
	# Key, glowing and visible in the far classroom
	var key_light := OmniLight3D.new()
	key_light.position = Vector3(-2.4, 1.2, -27.0)
	key_light.light_color = Color(1.0, 0.72, 0.18)
	key_light.light_energy = 1.4
	key_light.omni_range = 3.0
	key_light.name = "KeyGlow"
	add_child(key_light)
	var key_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	key_mesh.mesh = sphere
	key_mesh.material_override = _mat(Color(1.0, 0.72, 0.12), 0.25)
	key_mesh.position = Vector3(-2.4, 1.2, -27.0)
	key_mesh.name = "KeyPickup"
	add_child(key_mesh)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.1, 2.0)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	player.add_child(collision)
	var head := Node3D.new()
	head.position.y = 1.55
	player.add_child(head)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 78.0
	head.add_child(camera)
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0, 0, -0.12)
	flashlight.rotation_degrees.x = -4
	flashlight.light_color = Color(0.88, 0.93, 1.0)
	flashlight.light_energy = 3.2
	flashlight.spot_range = 18.0
	flashlight.spot_angle = 30.0
	camera.add_child(flashlight)

func _build_enemy() -> void:
	enemy = Node3D.new()
	enemy.name = "The Watcher"
	enemy.position = Vector3(0, 0, -25)
	add_child(enemy)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.9
	body.mesh = mesh
	body.material_override = _mat(Color(0.035, 0.025, 0.04))
	body.position.y = 0.95
	enemy.add_child(body)
	var eyes := MeshInstance3D.new()
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.07
	eye_mesh.height = 0.14
	eyes.mesh = eye_mesh
	eyes.material_override = _mat(Color(0.9, 0.04, 0.025), 0.2)
	eyes.position = Vector3(0, 1.45, -0.36)
	enemy.add_child(eyes)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.02, 0.025, 0.04, 0.72)
	panel.position = Vector2(16, 14)
	panel.size = Vector2(310, 76)
	layer.add_child(panel)
	status_label = Label.new()
	status_label.position = Vector2(28, 22)
	status_label.size = Vector2(290, 60)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.text = "مدرسه امام جواد\nماموریت: کلید را پیدا کن"
	layer.add_child(status_label)
	message_label = Label.new()
	message_label.anchor_left = 0.5
	message_label.anchor_right = 0.5
	message_label.position = Vector2(-190, 24)
	message_label.size = Vector2(380, 40)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(message_label)
	var flashlight_button := Button.new()
	flashlight_button.text = "چراغ‌قوه"
	flashlight_button.anchor_left = 1.0
	flashlight_button.anchor_right = 1.0
	flashlight_button.position = Vector2(-150, 25)
	flashlight_button.size = Vector2(125, 54)
	flashlight_button.pressed.connect(_toggle_flashlight)
	layer.add_child(flashlight_button)
	var interact_button := Button.new()
	interact_button.text = "تعامل"
	interact_button.anchor_left = 1.0
	interact_button.anchor_right = 1.0
	interact_button.position = Vector2(-150, 92)
	interact_button.size = Vector2(125, 54)
	interact_button.pressed.connect(_interact)
	layer.add_child(interact_button)
	var hint := Label.new()
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.position = Vector2(18, -38)
	hint.text = "حرکت: WASD / جهت‌ها  |  نگاه: ماوس  |  F: چراغ‌قوه  |  E: تعامل"
	hint.add_theme_font_size_override("font_size", 13)
	layer.add_child(hint)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0025
		pitch = clamp(pitch - event.relative.y * 0.0025, -1.25, 1.25)
		player.rotation.y = yaw
		camera.rotation.x = pitch
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_F:
			_toggle_flashlight()
		elif event.keycode == KEY_E:
			_interact()
	if event is InputEventScreenTouch:
		if event.pressed:
			joystick_id = event.index
			joystick_origin = event.position
		elif event.index == joystick_id:
			joystick_id = -1
			touch_move = Vector2.ZERO
	if event is InputEventScreenDrag and event.index == joystick_id:
		touch_move = (event.position - joystick_origin).limit_length(70.0) / 70.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var input_dir := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)
	if input_dir.length() < 0.1:
		input_dir = touch_move
	var direction := (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	player.velocity.x = direction.x * PLAYER_SPEED
	player.velocity.z = direction.z * PLAYER_SPEED
	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	else:
		player.velocity.y = 0.0
	player.move_and_slide()
	if is_instance_valid(enemy):
		var to_player: Vector3 = player.global_position - enemy.global_position
		to_player.y = 0
		if to_player.length() < 17.0 and to_player.length() > 1.4:
			enemy.position += to_player.normalized() * ENEMY_SPEED * delta
			enemy.look_at(Vector3(player.global_position.x, enemy.global_position.y, player.global_position.z), Vector3.UP)
		if to_player.length() < 1.4:
			message_label.text = "گرفتارت کرد! دوباره تلاش کن"
			player.position = Vector3(0, 0.1, 2)
			enemy.position = Vector3(0, 0, -25)
	_check_pickup()

func _check_pickup() -> void:
	if has_key:
		return
	var key_node := get_node_or_null("KeyPickup")
	if key_node and player.global_position.distance_to(key_node.global_position) < 1.35:
		has_key = true
		key_node.queue_free()
		var glow := get_node_or_null("KeyGlow")
		if glow:
			glow.queue_free()
		status_label.text = "کلید را پیدا کردی!\nبه در خروجی برو"
		message_label.text = "صدای باز شدن قفل از انتهای راهرو..."

func _interact() -> void:
	if player.global_position.distance_to(Vector3(0, 1.35, -33.4)) < 3.0:
		if has_key:
			door_open = true
			var exit_door := get_node_or_null("Exit door")
			if exit_door:
				exit_door.queue_free()
			message_label.text = "در باز شد! مرحله اول تمام شد."
			status_label.text = "مرحله اول کامل شد\nبه‌زودی ادامه دارد..."
		else:
			message_label.text = "در قفل است؛ اول کلید را پیدا کن."
	else:
		message_label.text = "چیزی برای تعامل نزدیکت نیست."

func _toggle_flashlight() -> void:
	if flashlight:
		flashlight.visible = not flashlight.visible
		message_label.text = "چراغ‌قوه روشن شد" if flashlight.visible else "چراغ‌قوه خاموش شد"
