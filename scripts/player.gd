extends CharacterBody3D
const ModestClothing := preload("res://scripts/modest_clothing.gd")

@export var move_speed: float = 5.2
@export var acceleration: float = 18.0
@export var jump_velocity: float = 4.8
@export var mouse_sensitivity: float = 0.0025

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var pitch: float = -0.18
var visual_body: Node3D
var walk_clock := 0.0
var arm_parts: Array[MeshInstance3D] = []
var leg_parts: Array[MeshInstance3D] = []
var character_skeleton: Skeleton3D
var animated_bones: Dictionary = {}
var ARM_DOWN := float(OS.get_environment("RV_ARM")) if OS.get_environment("RV_ARM") != "" else 1.2
var animation_player: AnimationPlayer
var animation_clips: Dictionary = {}
var current_animation_state := ""
var interaction_animation_time := 0.0

const ANIMATION_KEYWORDS := {
    "idle": ["idle", "stand", "breath"],
    "walk": ["walk", "walking"],
    "run": ["run", "jog", "sprint"],
    "jump": ["jump", "fall", "air"],
    "interact": ["talk", "wave", "gesture", "interact"]
}

func _ready() -> void:
    _build_character()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_character() -> void:
    var model_path := "res://assets/characters/player/Superhero_Male_FullBody.gltf"
    if ResourceLoader.exists(model_path):
        var imported_character := load(model_path) as PackedScene
        if imported_character != null:
            visual_body = Node3D.new()
            visual_body.name = "CharacterVisual"
            add_child(visual_body)
            var imported_model := imported_character.instantiate()
            imported_model.name = "RiggedPlayerModel"
            visual_body.add_child(imported_model)
            ModestClothing.dress(imported_model, Color(0.20, 0.30, 0.24), Color(0.17, 0.17, 0.19), Color(0.10, 0.07, 0.05), 0.02)
            _cache_character_skeleton(imported_model)
            _cache_character_animations(imported_model)
            _create_player_collision_and_camera()
            return

    _build_procedural_character()
    _create_player_collision_and_camera()

func _build_procedural_character() -> void:
    var outfit := StandardMaterial3D.new()
    outfit.albedo_color = Color(0.16, 0.23, 0.30)
    outfit.roughness = 0.92
    var trousers := StandardMaterial3D.new()
    trousers.albedo_color = Color(0.12, 0.14, 0.16)
    trousers.roughness = 0.96
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.55, 0.36, 0.25)
    skin.roughness = 0.88
    visual_body = Node3D.new()
    visual_body.name = "CharacterVisual"
    add_child(visual_body)

    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.29
    torso_mesh.height = 0.92
    torso.mesh = torso_mesh
    torso.position.y = 1.12
    torso.material_override = outfit
    visual_body.add_child(torso)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.48
    head.mesh = head_mesh
    head.position = Vector3(0, 1.78, 0)
    head.material_override = skin
    visual_body.add_child(head)

    var hair := MeshInstance3D.new()
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.225
    hair_mesh.height = 0.25
    hair.mesh = hair_mesh
    hair.position = Vector3(0, 1.91, 0.015)
    hair.material_override = trousers
    visual_body.add_child(hair)

    for side in [-1.0, 1.0]:
        var arm := MeshInstance3D.new()
        var arm_mesh := CapsuleMesh.new()
        arm_mesh.radius = 0.105
        arm_mesh.height = 0.72
        arm.mesh = arm_mesh
        arm.position = Vector3(side * 0.36, 1.13, 0)
        arm.rotation_degrees.z = side * -9.0
        arm.material_override = outfit
        visual_body.add_child(arm)
        arm_parts.append(arm)

        var leg := MeshInstance3D.new()
        var leg_mesh := CapsuleMesh.new()
        leg_mesh.radius = 0.13
        leg_mesh.height = 0.72
        leg.mesh = leg_mesh
        leg.position = Vector3(side * 0.16, 0.43, 0)
        leg.material_override = trousers
        visual_body.add_child(leg)
        leg_parts.append(leg)

func _create_player_collision_and_camera() -> void:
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

func _cache_character_skeleton(root: Node) -> void:
    var skeletons := root.find_children("*", "Skeleton3D", true, false)
    if skeletons.is_empty():
        return
    character_skeleton = skeletons[0] as Skeleton3D
    for bone_name in ["upperarm_l", "upperarm_r", "thigh_l", "thigh_r"]:
        var bone_index := character_skeleton.find_bone(bone_name)
        if bone_index >= 0:
            animated_bones[bone_name] = bone_index

func _cache_character_animations(root: Node) -> void:
    var players := root.find_children("*", "AnimationPlayer", true, false)
    if players.is_empty():
        return

    animation_player = players[0] as AnimationPlayer
    var available := animation_player.get_animation_list()
    for state in ANIMATION_KEYWORDS:
        var keywords: Array = ANIMATION_KEYWORDS[state]
        for animation_name in available:
            var normalized := String(animation_name).to_lower()
            if normalized == "reset":
                continue
            for keyword in keywords:
                if normalized.contains(keyword):
                    animation_clips[state] = animation_name
                    break
            if animation_clips.has(state):
                break

func _play_character_animation(state: String) -> bool:
    if animation_player == null or not animation_clips.has(state):
        return false

    var clip: StringName = animation_clips[state]
    if current_animation_state != state or animation_player.current_animation != clip:
        animation_player.play(clip, 0.18)
        current_animation_state = state
    animation_player.speed_scale = 1.15 if state == "run" else 1.0
    return true

func play_interaction_animation(duration: float = 1.2) -> void:
    interaction_animation_time = maxf(duration, 0.0)
    if interaction_animation_time > 0.0:
        _play_character_animation("interact")

func _animate_rigged_character() -> void:
    if character_skeleton == null:
        return
    var moving := Vector2(velocity.x, velocity.z).length() > 0.15 and is_on_floor()
    var stride := sin(walk_clock) if moving else 0.0
    var swing := 0.32 * stride
    for bone_name in animated_bones:
        var bone_index: int = animated_bones[bone_name]
        var side := -1.0 if bone_name.ends_with("_l") else 1.0
        var angle := swing * side
        if bone_name.begins_with("thigh"):
            angle = -swing * side * 1.15
        var q := Quaternion(Vector3.RIGHT, angle)
        if bone_name.begins_with("upperarm"):
            # Rest pose is a T-pose: bring the arms down to the sides, then swing.
            q = Quaternion(Vector3.BACK, ARM_DOWN * side) * Quaternion(Vector3.RIGHT, angle)
        var rest_q: Quaternion = character_skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
        character_skeleton.set_bone_pose_rotation(bone_index, rest_q * q)

func _animate_procedural_character(delta: float, moving: bool, running: bool) -> void:
    if moving:
        walk_clock += delta * (12.0 if running else 8.0)
        visual_body.position.y = absf(sin(walk_clock)) * (0.07 if running else 0.035)
        for i in range(arm_parts.size()):
            arm_parts[i].rotation.x = sin(walk_clock + PI if i == 0 else walk_clock) * 0.32
        for i in range(leg_parts.size()):
            leg_parts[i].rotation.x = sin(walk_clock if i == 0 else walk_clock + PI) * 0.38
    else:
        visual_body.position.y = move_toward(visual_body.position.y, 0.0, delta * 3.0)
        for limb in arm_parts:
            limb.rotation.x = move_toward(limb.rotation.x, 0.0, delta * 4.0)
        for limb in leg_parts:
            limb.rotation.x = move_toward(limb.rotation.x, 0.0, delta * 4.0)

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

    if direction.length() <= 0.01:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

    var running := Input.is_key_pressed(KEY_SHIFT)
    var target_speed := move_speed * (1.55 if running else 1.0)
    if direction.length() > 0.01:
        velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)

    move_and_slide()

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    var moving := horizontal_speed > 0.15 and is_on_floor()
    var desired_state := "idle"
    if not is_on_floor():
        desired_state = "jump"
    elif moving:
        desired_state = "run" if running else "walk"

    if interaction_animation_time > 0.0:
        interaction_animation_time = maxf(interaction_animation_time - delta, 0.0)
        desired_state = "interact"

    var has_imported_clip := _play_character_animation(desired_state)
    if not has_imported_clip:
        _animate_procedural_character(delta, moving, running)
        if character_skeleton != null:
            _animate_rigged_character()
