extends CharacterBody3D

@export var move_speed: float = 5.2
@export var acceleration: float = 18.0
@export var jump_velocity: float = 4.8
@export var mouse_sensitivity: float = 0.0025

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var pitch: float = -0.18
var visual_body: MeshInstance3D
var walk_clock := 0.0

func _ready() -> void:
    _build_character()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_character() -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.65
    var body_mesh := MeshInstance3D.new()
    body_mesh.name = "CharacterVisual"
    visual_body = body_mesh
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.92
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.18, 0.29, 0.42)
    material.roughness = 0.9
    body_mesh.material_override = material
    add_child(body_mesh)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.75
    collision.shape = shape
    collision.position.y = 0.9
    add_child(collision)

    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position = Vector3(0, 1.55, 0)
    add_child(camera_pivot)

    var spring := SpringArm3D.new()
    spring.name = "CameraArm"
    spring.spring_length = 5.0
    spring.margin = 0.2
    camera_pivot.add_child(spring)

    var camera := Camera3D.new()
    camera.current = true
    camera.fov = 70.0
    spring.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -0.85, 0.35)
        camera_pivot.rotation.x = pitch
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

    if direction.length() > 0.01:
        velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

    var running := Input.is_key_pressed(KEY_SHIFT)
    var target_speed := move_speed * (1.55 if running else 1.0)
    if direction.length() > 0.01:
        velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)
        walk_clock += delta * (12.0 if running else 8.0)
        visual_body.position.y = 0.92 + absf(sin(walk_clock)) * (0.09 if running else 0.045)
    else:
        visual_body.position.y = move_toward(visual_body.position.y, 0.92, delta * 3.0)
    move_and_slide()
