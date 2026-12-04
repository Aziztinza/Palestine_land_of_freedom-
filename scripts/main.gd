extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const NPCScript = preload("res://scripts/village_npc.gd")
const QuestManagerScript = preload("res://scripts/quest_manager.gd")
const DayNightScript = preload("res://scripts/day_night_cycle.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")
const DialogueControllerScript = preload("res://scripts/dialogue_controller.gd")
const MainMenuScript = preload("res://scripts/main_menu.gd")

var player: CharacterBody3D
var mission_marker: Node3D
var mission_done := false
var mission_label: Label
var mission_progress_label: Label
var hint_label: Label
var quest_manager: Node
var village_npc: CharacterBody3D
var save_manager: Node
var supply_box: Area3D
var dialogue_controller: Node
var surface_grain_texture: Texture2D
var surface_normal_texture: Texture2D
var hud_layer: CanvasLayer
var main_menu: CanvasLayer
var profile_layer: CanvasLayer
var selected_story_path := ""
var game_started := false

func _ready() -> void:
    _create_environment()
    _create_village()
    _create_player()
    _load_player_profile()
    _create_npc()
    _apply_story_path()
    _create_quest_manager()
    _create_save_manager()
    _create_dialogue_controller()
    _create_ui()
    _create_main_menu()
    _create_mission_marker()
    _create_supply_box()
    quest_manager.quest_updated.connect(_on_quest_updated)
    _load_saved_position()
    RealisticVisuals.apply.call_deferred(self)

func _process(_delta: float) -> void:
    if not game_started:
        return
    if not is_instance_valid(player) or not is_instance_valid(mission_marker):
        return
    if not mission_done and player.global_position.distance_to(mission_marker.global_position) < 2.4:
        mission_done = quest_manager.complete_quest("village_arrival")
        if mission_done:
            mission_marker.queue_free()

func _unhandled_input(event: InputEvent) -> void:
    if not game_started:
        return
    if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
        _save_progress()
    if event is InputEventKey and event.pressed and event.keycode == KEY_F9:
        _load_saved_position()
    if event.is_action_pressed("interact") and is_instance_valid(player):
        if dialogue_controller.is_dialogue_active():
            dialogue_controller.advance_dialogue()
        elif is_instance_valid(village_npc) and player.global_position.distance_to(village_npc.global_position) < village_npc.interaction_distance:
            if player.has_method("play_interaction_animation"):
                player.play_interaction_animation(1.35)
            dialogue_controller.start_dialogue(village_npc.character_name, village_npc.dialogue_lines)
        elif is_instance_valid(supply_box) and player.global_position.distance_to(supply_box.global_position) < 2.8:
            if not supply_box.is_collected and quest_manager.complete_quest("supply_box"):
                supply_box.collect()
                hint_label.text = "أوصلت المؤونة إلى العائلة. أحسنت!"
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        if game_started:
            _pause_to_menu()

func _create_surface_grain_texture() -> Texture2D:
    # Build a small deterministic stone/soil texture once at startup.
    # Layered noise avoids the obvious repeating geometric pattern of the old grain.
    const texture_size := 128
    var noise := FastNoiseLite.new()
    noise.seed = 7319
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    noise.frequency = 0.075
    noise.fractal_octaves = 3
    noise.fractal_gain = 0.48
    var heights := PackedFloat32Array()
    heights.resize(texture_size * texture_size)
    var albedo_image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGB8)
    for y in range(texture_size):
        for x in range(texture_size):
            var broad := noise.get_noise_2d(float(x), float(y))
            var fine := noise.get_noise_2d(float(x) * 3.7 + 19.0, float(y) * 3.7 - 11.0)
            var height_value := broad * 0.72 + fine * 0.28
            heights[y * texture_size + x] = height_value
            var shade := clampf(0.82 + height_value * 0.16, 0.58, 1.0)
            albedo_image.set_pixel(x, y, Color(shade, shade, shade, 1.0))

    var normal_image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGB8)
    for y in range(texture_size):
        for x in range(texture_size):
            var left := heights[y * texture_size + posmod(x - 1, texture_size)]
            var right := heights[y * texture_size + posmod(x + 1, texture_size)]
            var up := heights[posmod(y - 1, texture_size) * texture_size + x]
            var down := heights[posmod(y + 1, texture_size) * texture_size + x]
            var normal := Vector3((left - right) * 1.8, (up - down) * 1.8, 1.0).normalized()
            normal_image.set_pixel(x, y, Color(
                normal.x * 0.5 + 0.5,
                normal.y * 0.5 + 0.5,
                normal.z * 0.5 + 0.5,
                1.0
            ))
    surface_normal_texture = ImageTexture.create_from_image(normal_image)
    return ImageTexture.create_from_image(albedo_image)

func _apply_surface_grain(material: StandardMaterial3D, tiling: Vector3) -> void:
    if surface_grain_texture == null:
        surface_grain_texture = _create_surface_grain_texture()
    material.albedo_texture = surface_grain_texture
    material.uv1_scale = tiling
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    material.normal_enabled = true
    material.normal_texture = surface_normal_texture
    material.normal_scale = 0.32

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
    env.ambient_light_energy = 0.72
    env.ambient_light_color = Color(0.78, 0.81, 0.84)
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.08
    env.tonemap_white = 5.0
    env.fog_enabled = true
    env.fog_light_color = Color(0.69, 0.74, 0.73)
    env.fog_sun_scatter = 0.18
    env.fog_density = 0.0018
    env.fog_aerial_perspective = 0.28
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_color = Color(1.0, 0.91, 0.77)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.directional_shadow_max_distance = 90.0
    sun.shadow_bias = 0.035
    sun.shadow_normal_bias = 1.2
    sun.set_script(DayNightScript)
    add_child(sun)

    var ground_material := _mat(Color(0.47, 0.43, 0.31), 1.0)
    _apply_surface_grain(ground_material, Vector3(8.0, 8.0, 8.0))
    _create_terrain(ground_material)
    var path_base_material := _mat(Color(0.38, 0.33, 0.26), 1.0)
    _apply_surface_grain(path_base_material, Vector3(4.0, 4.0, 4.0))
    _box(self, "VillagePathBase", Vector3(5.8, 0.08, 50.0), Vector3(0, -0.015, 0), path_base_material)
    var path_material := _mat(Color(0.58, 0.51, 0.40), 1.0)
    _apply_surface_grain(path_material, Vector3(3.0, 3.0, 3.0))
    _box(self, "VillagePath", Vector3(4.7, 0.045, 48.0), Vector3(0, 0.035, 0), path_material)
    _scatter_path_stones()

func _create_terrain(material: StandardMaterial3D) -> void:
    # A gently undulating landscape with a mostly level playable village centre.
    const cells := 72
    const extent := 52.0
    var noise := FastNoiseLite.new()
    noise.seed = 18427
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 0.028
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.52
    var vertices := PackedVector3Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()
    for z in range(cells + 1):
        for x in range(cells + 1):
            var px := -extent + float(x) * (extent * 2.0 / float(cells))
            var pz := -extent + float(z) * (extent * 2.0 / float(cells))
            var distance_from_village := Vector2(px, pz).length()
            var blend := smoothstep(30.0, 50.0, distance_from_village)
            var broad := noise.get_noise_2d(px, pz)
            var detail := noise.get_noise_2d(px * 2.6 + 70.0, pz * 2.6 - 30.0)
            var elevation := (broad * 3.4 + detail * 0.42) * blend
            vertices.append(Vector3(px, elevation, pz))
            uvs.append(Vector2(float(x) / float(cells) * 8.0, float(z) / float(cells) * 8.0))
    for z in range(cells):
        for x in range(cells):
            var i := z * (cells + 1) + x
            indices.append_array(PackedInt32Array([i, i + cells + 1, i + 1, i + 1, i + cells + 1, i + cells + 2]))
    var surface_tool := SurfaceTool.new()
    surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface_tool.set_material(material)
    for vertex_index in indices:
        surface_tool.set_uv(uvs[vertex_index])
        surface_tool.add_vertex(vertices[vertex_index])
    surface_tool.generate_normals()
    var terrain_mesh := surface_tool.commit()
    var terrain_body := StaticBody3D.new()
    terrain_body.name = "NaturalTerrain"
    add_child(terrain_body)
    var terrain_instance := MeshInstance3D.new()
    terrain_instance.name = "RollingTerrainSurface"
    terrain_instance.mesh = terrain_mesh
    terrain_body.add_child(terrain_instance)
    var collision := CollisionShape3D.new()
    var collision_shape := ConcavePolygonShape3D.new()
    collision_shape.set_faces(terrain_mesh.get_faces())
    collision.shape = collision_shape
    terrain_body.add_child(collision)

func _create_house(pos: Vector3, width: float, depth: float, height: float, shade: Color) -> void:
    var root := StaticBody3D.new()
    root.name = "PalestinianStoneHouse"
    root.position = pos
    add_child(root)
    var stone := _mat(shade, 1.0)
    _apply_surface_grain(stone, Vector3(2.2, 2.2, 2.2))
    var trim := _mat(shade.darkened(0.16), 1.0)
    _apply_surface_grain(trim, Vector3(2.8, 2.8, 2.8))
    var wood := _mat(Color(0.19, 0.105, 0.055), 0.92)
    var recess := _mat(Color(0.075, 0.065, 0.052), 1.0)
    _box(root, "RoughLimestoneWalls", Vector3(width, height, depth), Vector3(0, height / 2.0, 0), stone)
    _box(root, "RoofSlab", Vector3(width + 0.38, 0.24, depth + 0.38), Vector3(0, height + 0.12, 0), trim)
    _box(root, "DoorRecess", Vector3(1.34, 2.08, 0.10), Vector3(0, 1.04, -depth / 2.0 - 0.065), recess)
    _box(root, "WoodenDoor", Vector3(1.02, 1.88, 0.10), Vector3(0, 0.94, -depth / 2.0 - 0.13), wood)
    _box(root, "DoorLintel", Vector3(1.48, 0.16, 0.20), Vector3(0, 2.08, -depth / 2.0 - 0.09), trim)
    _box(root, "DoorLeftJamb", Vector3(0.16, 2.12, 0.20), Vector3(-0.66, 1.06, -depth / 2.0 - 0.09), trim)
    _box(root, "DoorRightJamb", Vector3(0.16, 2.12, 0.20), Vector3(0.66, 1.06, -depth / 2.0 - 0.09), trim)
    for side in [-1.0, 1.0]:
        var wx: float = side * width * 0.29
        _box(root, "WindowRecess", Vector3(1.12, 1.05, 0.10), Vector3(wx, height * 0.62, -depth / 2.0 - 0.07), recess)
        _box(root, "WindowShadow", Vector3(0.84, 0.78, 0.06), Vector3(wx, height * 0.62, -depth / 2.0 - 0.13), _mat(Color(0.12, 0.19, 0.20), 0.35))
        _box(root, "WindowSill", Vector3(1.32, 0.13, 0.30), Vector3(wx, height * 0.62 - 0.56, -depth / 2.0 - 0.12), trim)
        _box(root, "WindowLintel", Vector3(1.28, 0.13, 0.22), Vector3(wx, height * 0.62 + 0.55, -depth / 2.0 - 0.10), trim)
        _box(root, "WindowMullion", Vector3(0.07, 0.82, 0.08), Vector3(wx, height * 0.62, -depth / 2.0 - 0.18), wood)
    for row in range(5):
        var y := 0.38 + float(row) * 0.62
        var x := -width * 0.46
        var block_index := 0
        while x < width * 0.46:
            var bw := minf(0.72 + float((row + block_index) % 3) * 0.18, width * 0.46 - x)
            _box(root, "LimestoneBlock", Vector3(bw - 0.035, 0.48, 0.045), Vector3(x + bw * 0.5, y, -depth / 2.0 - 0.035), trim if (row + block_index) % 4 == 0 else stone)
            x += bw
            block_index += 1
    _box(root, "RoofFrontParapet", Vector3(width + 0.4, 0.42, 0.20), Vector3(0, height + 0.43, -depth / 2.0), trim)
    _box(root, "RoofBackParapet", Vector3(width + 0.4, 0.42, 0.20), Vector3(0, height + 0.43, depth / 2.0), trim)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(width, height + 0.2, depth)
    collision.shape = shape
    collision.position.y = (height + 0.2) / 2.0
    root.add_child(collision)

func _create_olive_tree(pos: Vector3, scale_factor: float = 1.0) -> void:
    var imported_tree_path := "res://assets/environment/tree_small_02/tree_small_02.gltf"
    if ResourceLoader.exists(imported_tree_path):
        var imported_tree_scene := load(imported_tree_path) as PackedScene
        if imported_tree_scene != null:
            var imported_tree := imported_tree_scene.instantiate()
            imported_tree.position = pos
            imported_tree.scale = Vector3.ONE * scale_factor * 1.7
            imported_tree.name = "PhotorealTree"
            add_child(imported_tree)
            return
    var root := Node3D.new()
    root.position = pos
    add_child(root)
    var bark := _mat(Color(0.28, 0.20, 0.13), 1.0)
    var leaves := _mat(Color(0.20, 0.29, 0.15), 0.96)
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.12 * scale_factor
    trunk_mesh.bottom_radius = 0.29 * scale_factor
    trunk_mesh.height = 2.15 * scale_factor
    trunk.mesh = trunk_mesh
    trunk.position.y = 1.05 * scale_factor
    trunk.rotation_degrees.z = -7.0
    trunk.material_override = bark
    root.add_child(trunk)
    for i in range(4):
        var branch := MeshInstance3D.new()
        var branch_mesh := CylinderMesh.new()
        branch_mesh.top_radius = 0.045 * scale_factor
        branch_mesh.bottom_radius = 0.11 * scale_factor
        branch_mesh.height = 1.15 * scale_factor
        branch.mesh = branch_mesh
        branch.position = Vector3(cos(float(i) * TAU / 4.0) * 0.48, 1.65, sin(float(i) * TAU / 4.0) * 0.42) * scale_factor
        branch.rotation_degrees = Vector3(0, float(i) * 90.0, -38.0)
        branch.material_override = bark
        root.add_child(branch)
    var crowns := [Vector3(0, 2.55, 0), Vector3(-0.72, 2.35, 0.12), Vector3(0.72, 2.42, -0.08), Vector3(0.12, 2.78, 0.62), Vector3(-0.18, 2.25, -0.62), Vector3(0.45, 2.12, 0.52)]
    for offset in crowns:
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 0.78 * scale_factor
        crown_mesh.height = 1.08 * scale_factor
        crown.mesh = crown_mesh
        crown.position = offset * scale_factor
        crown.scale = Vector3(1.0, 0.72, 0.92)
        crown.material_override = leaves
        root.add_child(crown)

func _scatter_path_stones() -> void:
    var material := _mat(Color(0.43, 0.39, 0.32), 1.0)
    for i in range(42):
        var stone := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = 0.12 + float(i % 4) * 0.035
        mesh.height = 0.09 + float(i % 3) * 0.025
        stone.mesh = mesh
        stone.position = Vector3(sin(float(i) * 12.37) * 3.1, 0.06, -23.0 + float(i) * 1.12)
        stone.rotation_degrees.y = float(i * 37)
        stone.material_override = material
        add_child(stone)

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

    _create_rocky_horizon()
    _create_dry_shrubs()

func _create_rocky_horizon() -> void:
    var imported_rock_path := "res://assets/environment/boulder_01/boulder_01.gltf"
    if ResourceLoader.exists(imported_rock_path):
        var imported_rock_scene := load(imported_rock_path) as PackedScene
        if imported_rock_scene != null:
            for ridge_index in range(13):
                var ridge := Node3D.new()
                ridge.position = Vector3(-58.0 + float(ridge_index) * 9.5, -1.0, -47.0 - float(ridge_index % 3) * 5.0)
                add_child(ridge)
                for rock_index in range(5):
                    var rock := imported_rock_scene.instantiate()
                    rock.position = Vector3(float(rock_index) * 2.0 - 4.0, 1.0 + float((ridge_index + rock_index) % 3) * 0.8, float(rock_index % 2) * 1.8)
                    var rock_scale := 1.4 + float((ridge_index + rock_index) % 3) * 0.35
                    rock.scale = Vector3.ONE * rock_scale
                    rock.rotation_degrees = Vector3(float(rock_index * 7), float(ridge_index * 13), float(rock_index * 5 - 8))
                    ridge.add_child(rock)
            return
    var rock_shades := [
        _mat(Color(0.43, 0.39, 0.31), 1.0),
        _mat(Color(0.49, 0.43, 0.34), 1.0),
        _mat(Color(0.36, 0.37, 0.30), 1.0)
    ]
    for ridge_index in range(13):
        var ridge := Node3D.new()
        ridge.position = Vector3(-58.0 + float(ridge_index) * 9.5, -1.0, -47.0 - float(ridge_index % 3) * 5.0)
        add_child(ridge)
        for rock_index in range(5):
            var rock := MeshInstance3D.new()
            var rock_mesh := SphereMesh.new()
            rock_mesh.radius = 1.0
            rock_mesh.height = 1.35
            rock.mesh = rock_mesh
            rock.position = Vector3(float(rock_index) * 2.0 - 4.0, 1.5 + float((ridge_index + rock_index) % 3) * 0.8, float(rock_index % 2) * 1.8)
            rock.scale = Vector3(3.0 + float((ridge_index + rock_index) % 3), 2.2 + float(rock_index % 2), 2.8)
            rock.rotation_degrees = Vector3(float(rock_index * 7), float(ridge_index * 13), float(rock_index * 5 - 8))
            rock.material_override = rock_shades[(ridge_index + rock_index) % rock_shades.size()]
            ridge.add_child(rock)

func _create_dry_shrubs() -> void:
    var branch_material := _mat(Color(0.30, 0.25, 0.16), 1.0)
    var leaf_materials := [
        _mat(Color(0.34, 0.38, 0.22), 1.0),
        _mat(Color(0.43, 0.40, 0.24), 1.0)
    ]
    for i in range(28):
        var shrub := Node3D.new()
        var x := sin(float(i) * 8.71) * 35.0
        var z := cos(float(i) * 5.13) * 34.0
        if absf(x) < 5.0 or (absf(x) < 15.0 and absf(z) < 15.0):
            x += 19.0 if x >= 0.0 else -19.0
        shrub.position = Vector3(x, 0.0, z)
        add_child(shrub)
        for branch_index in range(3):
            var branch := MeshInstance3D.new()
            var branch_mesh := CylinderMesh.new()
            branch_mesh.top_radius = 0.018
            branch_mesh.bottom_radius = 0.045
            branch_mesh.height = 0.75
            branch.mesh = branch_mesh
            branch.position = Vector3(float(branch_index - 1) * 0.16, 0.27, 0)
            branch.rotation_degrees.z = float(branch_index - 1) * 24.0
            branch.material_override = branch_material
            shrub.add_child(branch)
        for leaf_index in range(4):
            var leaf := MeshInstance3D.new()
            var leaf_mesh := SphereMesh.new()
            leaf_mesh.radius = 0.20
            leaf_mesh.height = 0.28
            leaf.mesh = leaf_mesh
            leaf.position = Vector3(cos(float(leaf_index) * TAU / 4.0) * 0.24, 0.52 + float(leaf_index % 2) * 0.08, sin(float(leaf_index) * TAU / 4.0) * 0.2)
            leaf.scale = Vector3(1.0, 0.55, 0.8)
            leaf.material_override = leaf_materials[leaf_index % leaf_materials.size()]
            shrub.add_child(leaf)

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
    if is_instance_valid(hint_label):
        hint_label.text = description
    if is_instance_valid(mission_progress_label) and is_instance_valid(quest_manager):
        var progress: Dictionary = quest_manager.get_progress()
        mission_progress_label.text = "تقدم الحملة: %d / %d" % [int(progress.completed), int(progress.total)]

func _create_ui() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.name = "GameplayHUD"
    add_child(hud_layer)

    var panel := PanelContainer.new()
    panel.position = Vector2(18, 18)
    panel.custom_minimum_size = Vector2(0, 0)
    panel.anchor_left = 0.02
    panel.anchor_top = 0.025
    panel.anchor_right = 0.48
    panel.anchor_bottom = 0.23
    hud_layer.add_child(panel)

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

func _create_main_menu() -> void:
    main_menu = CanvasLayer.new()
    main_menu.name = "MainMenu"
    main_menu.set_script(MainMenuScript)
    main_menu.start_requested.connect(_show_profile_selection)
    add_child(main_menu)
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    hud_layer.visible = false
    game_started = false


func _load_player_profile() -> void:
    var config := ConfigFile.new()
    var load_error := config.load("user://player_profile.cfg")
    if load_error == OK:
        var saved_path := str(config.get_value("player", "story_path", ""))
        if saved_path in ["community", "counterpart"]:
            selected_story_path = saved_path

func _show_profile_selection() -> void:
    if profile_layer != null:
        profile_layer.visible = true
        main_menu.hide_menu()
        return
    profile_layer = CanvasLayer.new()
    profile_layer.name = "StoryPathSelection"
    add_child(profile_layer)

    var backdrop := ColorRect.new()
    backdrop.color = Color(0.015, 0.02, 0.025, 0.94)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    profile_layer.add_child(backdrop)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    profile_layer.add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(0, 0)
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    panel.custom_minimum_size.x = 640
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.075, 0.065, 0.055, 1.0)
    panel_style.border_color = Color(0.72, 0.53, 0.25)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(20)
    panel_style.content_margin_left = 28
    panel_style.content_margin_right = 28
    panel_style.content_margin_top = 24
    panel_style.content_margin_bottom = 24
    panel.add_theme_stylebox_override("panel", panel_style)
    center.add_child(panel)
    center.add_theme_constant_override("margin_left", 22)
    center.add_theme_constant_override("margin_right", 22)

    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    scroll.custom_minimum_size = Vector2(0, 430)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    var layout := VBoxContainer.new()
    layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    layout.custom_minimum_size.x = 560
    layout.add_theme_constant_override("separation", 12)
    scroll.add_child(layout)

    var heading := Label.new()
    heading.text = "اختر مسارك القصصي"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 30)
    heading.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
    layout.add_child(heading)

    var intro := Label.new()
    intro.text = "اختيارك يحدد بداية الحملة وشخصياتها وحواراتها، ولا يمنح أي أفضلية في اللعب التنافسي."
    intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    intro.add_theme_font_size_override("font_size", 16)
    layout.add_child(intro)

    if _has_saved_progress():
        var continue_button := Button.new()
        continue_button.text = "متابعة آخر حفظ"
        continue_button.custom_minimum_size = Vector2(0, 62)
        continue_button.pressed.connect(_continue_saved_game)
        _style_story_choice(continue_button)
        layout.add_child(continue_button)

    var community_button := Button.new()
    community_button.text = "المسار الأول — حكاية المجتمع الفلسطيني\nحماية المدنيين، مساعدة العائلات، وصون الذاكرة والتراث"
    community_button.custom_minimum_size = Vector2(0, 92)
    community_button.pressed.connect(func() -> void: _select_story_path("community"))
    _style_story_choice(community_button)
    layout.add_child(community_button)

    var counterpart_button := Button.new()
    counterpart_button.text = "المسار الثاني — منظور الشخصية المقابلة\nقصة خيالية تكشف تعقيدات العالم ونتائج القرارات الإنسانية"
    counterpart_button.custom_minimum_size = Vector2(0, 92)
    counterpart_button.pressed.connect(func() -> void: _select_story_path("counterpart"))
    _style_story_choice(counterpart_button)
    layout.add_child(counterpart_button)

    var cancel_button := Button.new()
    cancel_button.text = "العودة إلى القائمة"
    cancel_button.custom_minimum_size = Vector2(0, 48)
    cancel_button.pressed.connect(func() -> void:
        profile_layer.visible = false
        main_menu.show_menu()
    )
    layout.add_child(cancel_button)

    main_menu.hide_menu()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_start_requested() -> void:
    if selected_story_path in ["community", "counterpart"] and _has_saved_progress():
        _continue_saved_game()
    else:
        _show_profile_selection()

func _has_saved_progress() -> bool:
    return FileAccess.file_exists("user://palestine_save.json")

func _continue_saved_game() -> void:
    if not _has_saved_progress():
        _show_profile_selection()
        return
    _load_saved_position()
    if selected_story_path not in ["community", "counterpart"]:
        _show_profile_selection()
        return
    if profile_layer != null:
        profile_layer.visible = false
    _apply_story_path()
    _start_game()

func _style_story_choice(button: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.13, 0.105, 0.075)
    normal.border_color = Color(0.58, 0.43, 0.22)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(12)
    normal.content_margin_left = 18
    normal.content_margin_right = 18
    normal.content_margin_top = 12
    normal.content_margin_bottom = 12
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.22, 0.16, 0.095)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    button.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
    button.add_theme_font_size_override("font_size", 18)
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _select_story_path(path_id: String) -> void:
    if path_id not in ["community", "counterpart"]:
        return
    selected_story_path = path_id
    var config := ConfigFile.new()
    config.set_value("player", "story_path", selected_story_path)
    config.set_value("player", "profile_created", true)
    var save_error := config.save("user://player_profile.cfg")
    if save_error != OK:
        push_error("Could not save story path selection.")
        return
    profile_layer.visible = false
    _apply_story_path()
    _start_game()

func _start_game() -> void:
    game_started = true
    main_menu.hide_menu()
    hud_layer.visible = true
    player.set_physics_process(true)
    player.set_process_unhandled_input(true)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _pause_to_menu() -> void:
    game_started = false
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    hud_layer.visible = false
    main_menu.show_menu()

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
        var success: bool = save_manager.save_game(player.global_position, completed, selected_story_path)
        hint_label.text = "تم حفظ التقدم" if success else "تعذر حفظ التقدم"

func _load_saved_position() -> void:
    if not is_instance_valid(save_manager) or not is_instance_valid(player):
        return
    var data: Dictionary = save_manager.load_game()
    if data.is_empty():
        return
    var saved_story_path := str(data.get("story_path", ""))
    if saved_story_path in ["community", "counterpart"]:
        selected_story_path = saved_story_path
    _apply_story_path()
    quest_manager.restore_completed(data.get("completed_quests", []))
    mission_done = quest_manager.is_quest_completed("village_arrival")
    if mission_done and is_instance_valid(mission_marker):
        mission_marker.queue_free()
    if quest_manager.is_quest_completed("supply_box") and is_instance_valid(supply_box):
        supply_box.queue_free()
    var coords: Variant = data.get("player_position", [])
    if coords is Array and coords.size() == 3:
        player.global_position = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))

func _apply_story_path() -> void:
    if village_npc == null:
        return
    if selected_story_path == "community":
        village_npc.set("dialogue_lines", PackedStringArray([
            "أهلاً بك يا ضيفنا. القرية تحتاج كل يد تساعد.",
            "هناك صندوق مؤونة عند الساحة. العائلات تنتظره.",
            "احمله إلى البيت الأول، وسنحفظ حكاية هذا المكان معاً."
        ]))
    elif selected_story_path == "counterpart":
        village_npc.set("dialogue_lines", PackedStringArray([
            "لا أعرفك، لكن الجميع هنا يراقب كل خطوة تخطوها.",
            "كل قرار تأخذه له ثمن، حتى لو بدا صغيراً.",
            "خذ صندوق المؤونة إلى الساحة، وسترى كيف يتغير الناس من حولك."
        ]))
