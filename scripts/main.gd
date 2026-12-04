extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const NPCScript = preload("res://scripts/village_npc.gd")
const QuestManagerScript = preload("res://scripts/quest_manager.gd")
const DayNightScript = preload("res://scripts/day_night_cycle.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")
const DialogueControllerScript = preload("res://scripts/dialogue_controller.gd")

var player: CharacterBody3D
var mission_marker: Node3D
var mission_done := false
var mission_label: Label
var hint_label: Label
var quest_manager: Node
var village_npc: CharacterBody3D
var save_manager: Node
var supply_box: Area3D
var dialogue_controller: Node
var quest_list_label: Label
var completion_banner: Label

func _ready() -> void:
    _create_environment()
    _create_village()
    _create_player()
    _create_npc()
    _create_quest_manager()
    _create_save_manager()
    _create_dialogue_controller()
    _create_ui()
    _create_mission_marker()
    _create_supply_box()
    quest_manager.quest_updated.connect(_on_quest_updated)
    _load_saved_position()
    _refresh_quest_list()

func _process(_delta: float) -> void:
    if not is_instance_valid(player) or not is_instance_valid(mission_marker):
        return
    if not mission_done and player.global_position.distance_to(mission_marker.global_position) < 2.4:
        mission_done = quest_manager.complete_quest("village_arrival")
        if mission_done:
            mission_marker.queue_free()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
        _save_progress()
    if event is InputEventKey and event.pressed and event.keycode == KEY_F9:
        _load_saved_position()
    if event.is_action_pressed("interact") and is_instance_valid(player):
        if dialogue_controller.is_dialogue_active():
            dialogue_controller.advance_dialogue()
        elif is_instance_valid(village_npc) and player.global_position.distance_to(village_npc.global_position) < village_npc.interaction_distance:
            dialogue_controller.start_dialogue(village_npc.character_name, village_npc.dialogue_lines)
        elif is_instance_valid(supply_box) and player.global_position.distance_to(supply_box.global_position) < 2.8:
            if not supply_box.is_collected and quest_manager.complete_quest("supply_box"):
                supply_box.collect()
                hint_label.text = "أوصلت المؤونة إلى العائلة. أحسنت!"
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _mat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _static_box(node_name: String, size: Vector3, pos: Vector3, material: Material) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = pos
    add_child(body)
    _box(body, node_name + "Visual", size, Vector3.ZERO, material)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)

func _create_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.12, 0.32, 0.55)
    sky_material.sky_horizon_color = Color(0.68, 0.79, 0.86)
    sky_material.ground_bottom_color = Color(0.18, 0.20, 0.16)
    sky_material.ground_horizon_color = Color(0.68, 0.72, 0.65)
    sky.sky_material = sky_material
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.65
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.set_script(DayNightScript)
    add_child(sun)

    _static_box("VillageGround", Vector3(100, 1, 100), Vector3(0, -0.55, 0), _mat(Color(0.47, 0.43, 0.31)))
    _box(self, "VillagePath", Vector3(5.0, 0.035, 48.0), Vector3(0, -0.02, 0), _mat(Color(0.62, 0.57, 0.46)))

func _create_house(pos: Vector3, width: float, depth: float, height: float, shade: Color) -> void:
    var root := StaticBody3D.new()
    root.name = "PalestinianStoneHouse"
    root.position = pos
    add_child(root)
    _box(root, "StoneWalls", Vector3(width, height, depth), Vector3(0, height / 2.0, 0), _mat(shade))
    _box(root, "FlatRoof", Vector3(width + 0.25, 0.22, depth + 0.25), Vector3(0, height + 0.11, 0), _mat(Color(0.43, 0.36, 0.29)))
    _box(root, "WoodenDoor", Vector3(1.05, 1.9, 0.12), Vector3(0, 0.95, -depth / 2.0 - 0.07), _mat(Color(0.24, 0.13, 0.07)))
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(width, height + 0.2, depth)
    collision.shape = shape
    collision.position.y = (height + 0.2) / 2.0
    root.add_child(collision)

func _create_olive_tree(pos: Vector3, scale_factor: float = 1.0) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.16 * scale_factor
    trunk_mesh.bottom_radius = 0.24 * scale_factor
    trunk_mesh.height = 2.0 * scale_factor
    trunk.mesh = trunk_mesh
    trunk.position = pos + Vector3(0, scale_factor, 0)
    trunk.material_override = _mat(Color(0.34, 0.25, 0.15))
    add_child(trunk)

    var foliage := MeshInstance3D.new()
    var foliage_mesh := SphereMesh.new()
    foliage_mesh.radius = 1.15 * scale_factor
    foliage_mesh.height = 1.7 * scale_factor
    foliage.mesh = foliage_mesh
    foliage.position = pos + Vector3(0, 2.1 * scale_factor, 0)
    foliage.material_override = _mat(Color(0.24, 0.34, 0.19))
    add_child(foliage)

func _create_village() -> void:
    _create_house(Vector3(-9, 0, -9), 7, 6, 3.5, Color(0.68, 0.61, 0.49))
    _create_house(Vector3(10, 0, -12), 8, 6, 3.8, Color(0.72, 0.65, 0.53))
    _create_house(Vector3(-11, 0, 10), 6, 7, 3.2, Color(0.61, 0.55, 0.45))
    _create_house(Vector3(12, 0, 11), 7, 6, 3.6, Color(0.69, 0.62, 0.51))
    _create_house(Vector3(-21, 0, -2), 6, 6, 3.3, Color(0.65, 0.58, 0.47))
    _create_house(Vector3(22, 0, 1), 7, 6, 3.5, Color(0.72, 0.64, 0.52))

    var tree_positions: Array[Vector3] = [
        Vector3(-18, 0, -18), Vector3(18, 0, -20), Vector3(-22, 0, 17),
        Vector3(22, 0, 20), Vector3(-5, 0, 23), Vector3(7, 0, -25),
        Vector3(-28, 0, 7), Vector3(29, 0, -9), Vector3(0, 0, 30)
    ]
    for tree_position in tree_positions:
        _create_olive_tree(tree_position, 0.9)

    for i in range(7):
        var hill := MeshInstance3D.new()
        var hill_mesh := SphereMesh.new()
        hill_mesh.radius = 9.0 + float(i % 3) * 2.0
        hill_mesh.height = 8.0
        hill.mesh = hill_mesh
        hill.position = Vector3(-42 + i * 14, 2.0, -43)
        hill.material_override = _mat(Color(0.39, 0.43, 0.29))
        add_child(hill)

func _create_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PlayerScript)
    player.position = Vector3(0, 0.0, 17)
    player.add_to_group("player")
    add_child(player)

func _create_mission_marker() -> void:
    mission_marker = Node3D.new()
    mission_marker.name = "VillageSquareMissionMarker"
    mission_marker.position = Vector3(0, 0.2, -8)
    add_child(mission_marker)

    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 0.48
    torus.outer_radius = 0.62
    ring.mesh = torus
    ring.rotation_degrees.x = 90
    ring.position.y = 0.08
    ring.material_override = _mat(Color(1.0, 0.72, 0.18), 0.35)
    mission_marker.add_child(ring)

    var beam := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.035
    cylinder.bottom_radius = 0.035
    cylinder.height = 2.2
    beam.mesh = cylinder
    beam.position.y = 1.2
    var glow := _mat(Color(1.0, 0.72, 0.18), 0.3)
    glow.emission_enabled = true
    glow.emission = Color(1.0, 0.55, 0.08)
    glow.emission_energy_multiplier = 1.5
    beam.material_override = glow
    mission_marker.add_child(beam)

func _create_supply_box() -> void:
    supply_box = Area3D.new()
    supply_box.name = "FamilySupplyBox"
    supply_box.position = Vector3(3.0, 0.0, -8.0)
    supply_box.set_script(preload("res://scripts/supply_box.gd"))
    add_child(supply_box)

func _on_quest_updated(title: String, description: String, completed: bool) -> void:
    if is_instance_valid(mission_label):
        mission_label.text = "المهمة: " + title
    _refresh_quest_list()
    if is_instance_valid(hint_label):
        hint_label.text = description

func _create_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var list_panel := PanelContainer.new()
    list_panel.name = "QuestListPanel"
    list_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    list_panel.offset_left = -330
    list_panel.offset_right = -18
    list_panel.offset_top = 18
    layer.add_child(list_panel)
    quest_list_label = Label.new()
    quest_list_label.add_theme_font_size_override("font_size", 15)
    list_panel.add_child(quest_list_label)

    completion_banner = Label.new()
    completion_banner.name = "CompletionBanner"
    completion_banner.text = "أحسنت! اكتملت مهام القرية"
    completion_banner.add_theme_font_size_override("font_size", 34)
    completion_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    completion_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
    completion_banner.offset_left = -300
    completion_banner.offset_right = 300
    completion_banner.offset_top = 170
    completion_banner.visible = false
    layer.add_child(completion_banner)

    var panel := PanelContainer.new()
    panel.position = Vector2(18, 18)
    panel.custom_minimum_size = Vector2(520, 132)
    layer.add_child(panel)

    var box := VBoxContainer.new()
    panel.add_child(box)

    var title := Label.new()
    title.text = "فلسطين: أرض الحرية"
    title.add_theme_font_size_override("font_size", 24)
    box.add_child(title)

    mission_label = Label.new()
    mission_label.text = "المهمة الأولى: توجّه إلى ساحة القرية"
    mission_label.add_theme_font_size_override("font_size", 16)
    box.add_child(mission_label)

    hint_label = Label.new()
    hint_label.text = "WASD للحركة · Shift للركض · Space للقفز · E للتفاعل · F5 حفظ · F9 تحميل"
    hint_label.add_theme_font_size_override("font_size", 13)
    box.add_child(hint_label)

func _create_dialogue_controller() -> void:
    dialogue_controller = Node.new()
    dialogue_controller.name = "DialogueController"
    dialogue_controller.set_script(DialogueControllerScript)
    dialogue_controller.dialogue_finished.connect(_on_dialogue_finished)
    add_child(dialogue_controller)

func _on_dialogue_finished(speaker_name: String) -> void:
    if speaker_name == "أمينة" and quest_manager.get_active_id() == "meet_amina":
        if quest_manager.complete_quest("meet_amina"):
            hint_label.text = "اكتمل اللقاء مع أمينة. ابحث عن صندوق المؤونة."

func _create_npc() -> void:
    village_npc = CharacterBody3D.new()
    village_npc.name = "Amina"
    village_npc.set_script(NPCScript)
    village_npc.position = Vector3(-4.5, 0.0, -1.5)
    add_child(village_npc)

func _create_quest_manager() -> void:
    quest_manager = Node.new()
    quest_manager.name = "QuestManager"
    quest_manager.set_script(QuestManagerScript)
    add_child(quest_manager)

func _create_save_manager() -> void:
    save_manager = Node.new()
    save_manager.name = "SaveManager"
    save_manager.set_script(SaveManagerScript)
    add_child(save_manager)

func _save_progress() -> void:
    if is_instance_valid(save_manager) and is_instance_valid(player):
        var completed: Array[String] = quest_manager.get_completed_ids()
        var success: bool = save_manager.save_game(player.global_position, completed)
        hint_label.text = "تم حفظ التقدم" if success else "تعذر حفظ التقدم"

func _load_saved_position() -> void:
    if not is_instance_valid(save_manager) or not is_instance_valid(player):
        return
    var data: Dictionary = save_manager.load_game()
    if data.is_empty():
        return
    quest_manager.restore_completed(data.get("completed_quests", []))
    mission_done = quest_manager.is_quest_completed("village_arrival")
    if mission_done and is_instance_valid(mission_marker):
        mission_marker.queue_free()
    if quest_manager.is_quest_completed("supply_box") and is_instance_valid(supply_box):
        supply_box.queue_free()
    var coords: Variant = data.get("player_position", [])
    if coords is Array and coords.size() == 3:
        player.global_position = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))

func _refresh_quest_list() -> void:
    if not is_instance_valid(quest_list_label) or not is_instance_valid(quest_manager):
        return
    var lines: PackedStringArray = ["قائمة المهام"]
    for quest in quest_manager.quests:
        var mark := "[x] " if bool(quest.completed) else "[ ] "
        lines.append(mark + str(quest.title))
    quest_list_label.text = "\n".join(lines)
    if is_instance_valid(completion_banner):
        completion_banner.visible = quest_manager.get_active_id() == ""
