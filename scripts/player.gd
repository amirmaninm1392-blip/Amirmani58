extends CharacterBody3D

@export var move_speed: float = 4.0
@export var mouse_sensitivity: float = 0.002
@export var gravity: float = 18.0

@onready var head: Node3D = $Head

var look_pitch: float = 0.0

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        look_pitch = clampf(look_pitch - event.relative.y * mouse_sensitivity, -1.35, 1.35)
        head.rotation.x = look_pitch
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    var x := Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    var z := Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
    z += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
    var input_vector := Vector2(x, z).limit_length()
    var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()

    if direction.length() > 0.0:
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, move_speed * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * 5.0 * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0

    move_and_slide()
