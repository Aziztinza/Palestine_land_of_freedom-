extends RefCounted
class_name RealisticVisuals
# Replaces the flat blockout materials with CC0 PBR textures (Poly Haven), adds an HDRI sky,
# lighting/post-processing that run in the browser (Compatibility renderer), and scatters CC0 props.
# Everything is optional: if an asset is missing the original look is kept.

const PBR := "res://assets/pbr/%s/%s_%s.jpg"
const HDRI_PATH := "res://assets/hdri/citrus_orchard_road_puresky_1k.hdr"
static var _cache := {}

static func pbr(id: String, meters_per_tile: float, tint := Color.WHITE, normal_strength := 1.0, rough := 1.0) -> StandardMaterial3D:
    var key := "%s|%s|%s" % [id, meters_per_tile, tint]
    if _cache.has(key):
        return _cache[key]
    var diff_path := PBR % [id, id, "diff"]
    if not ResourceLoader.exists(diff_path):
        return null
    var m := StandardMaterial3D.new()
    m.albedo_texture = load(diff_path)
    m.albedo_color = tint
    var nor_path := PBR % [id, id, "nor"]
    if ResourceLoader.exists(nor_path):
        m.normal_enabled = true
        m.normal_texture = load(nor_path)
        m.normal_scale = normal_strength
    var rough_path := PBR % [id, id, "rough"]
    if ResourceLoader.exists(rough_path):
        m.roughness_texture = load(rough_path)
    m.roughness = rough
    m.uv1_triplanar = true
    m.uv1_world_triplanar = true
    m.uv1_scale = Vector3.ONE / meters_per_tile
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    _cache[key] = m
    return m

static func apply(main: Node3D) -> void:
    await main.get_tree().physics_frame
    await main.get_tree().physics_frame
    var walls := pbr("old_sandstone_02", 3.2, Color(1.0, 0.97, 0.9))
    var trim := pbr("large_sandstone_blocks_01", 2.4, Color(0.95, 0.92, 0.86))
    var roof := pbr("white_plaster_rough_01", 2.5, Color(0.9, 0.88, 0.82))
    var ground := pbr("dry_ground_01", 4.0, Color(0.62, 0.55, 0.45))
    var path := pbr("stone_pathway", 3.0)
    var path_base := pbr("rocky_terrain_02", 3.0, Color(0.85, 0.8, 0.72))
    for n in main.find_children("*", "MeshInstance3D", true, false):
        var mi := n as MeshInstance3D
        match mi.name:
            "RoughLimestoneWalls":
                if walls: mi.material_override = walls
            "LimestoneBlock":
                if trim: mi.material_override = trim
            "RoofSlab", "RoofFrontParapet", "RoofBackParapet", "DoorLintel", "DoorLeftJamb", "DoorRightJamb", "WindowSill", "WindowLintel":
                if roof and mi.name != "DoorLintel" and not mi.name.begins_with("DoorL") and not mi.name.begins_with("DoorR"):
                    mi.material_override = roof
                elif trim:
                    mi.material_override = trim
            "RollingTerrainSurface":
                var dbg := OS.get_environment("RV_GROUND")
                if dbg == "none":
                    pass
                elif dbg == "nonormal" and ground:
                    var g2 := ground.duplicate() as StandardMaterial3D
                    g2.normal_enabled = false
                    mi.material_override = g2
                elif dbg == "norough" and ground:
                    var g3 := ground.duplicate() as StandardMaterial3D
                    g3.roughness_texture = null
                    mi.material_override = g3
                elif ground: mi.material_override = ground
            "VillagePath":
                if path: mi.material_override = path
            "VillagePathBase":
                if path_base: mi.material_override = path_base
    if OS.get_environment("RV_SKIP").find("env") < 0: _setup_environment(main)
    if OS.get_environment("RV_SKIP").find("q") < 0: _quality(main)
    if OS.get_environment("RV_SKIP").find("props") < 0: _scatter_props(main)

static func _setup_environment(main: Node3D) -> void:
    var we: WorldEnvironment = null
    for n in main.get_children():
        if n is WorldEnvironment:
            we = n
    if we == null or we.environment == null:
        return
    var env := we.environment
    if ResourceLoader.exists(HDRI_PATH) and OS.get_environment("RV_SKIP").find("sky") < 0:
        var sky_mat := PanoramaSkyMaterial.new()
        sky_mat.panorama = load(HDRI_PATH)
        sky_mat.filter = true
        var sky := Sky.new()
        sky.sky_material = sky_mat
        env.sky = sky
        env.background_mode = Environment.BG_SKY
        env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
        env.ambient_light_energy = 0.7
        env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.8
    env.tonemap_white = 6.0
    env.glow_enabled = true
    env.glow_intensity = 0.35
    env.glow_bloom = 0.04
    env.glow_hdr_threshold = 1.2
    env.adjustment_enabled = true
    env.adjustment_saturation = 1.08
    env.adjustment_contrast = 1.06
    env.fog_enabled = true
    env.fog_light_color = Color(0.78, 0.74, 0.66)
    env.fog_density = 0.0022
    env.fog_sky_affect = 0.35

static func _quality(main: Node3D) -> void:
    var vp := main.get_viewport()
    vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
    for n in main.get_children():
        if n is DirectionalLight3D:
            n.shadow_enabled = true
            n.directional_shadow_max_distance = 70.0

static func _load_scene(path: String) -> PackedScene:
    if ResourceLoader.exists(path):
        return load(path) as PackedScene
    return null

static func _scatter_props(main: Node3D) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 4412
    var holder := Node3D.new()
    holder.name = "RealisticProps"
    main.add_child(holder)
    var specs := [
        ["res://assets/environment/namaqualand_rocks_01/namaqualand_rocks_01.gltf", 9, 0.9, 1.6],
        ["res://assets/environment/namaqualand_boulder_02/namaqualand_boulder_02.gltf", 6, 0.8, 1.5],
        ["res://assets/environment/grass_medium_01/grass_medium_01.gltf", 70, 1.0, 2.2],
        ["res://assets/environment/jug_01/jug_01.gltf", 6, 1.0, 1.4],
        ["res://assets/environment/ceramic_pot/ceramic_pot.gltf", 6, 1.0, 1.6],
        ["res://assets/environment/barrel_03/barrel_03.gltf", 5, 1.0, 1.3],
    ]
    for spec in specs:
        var scene := _load_scene(spec[0])
        if scene == null:
            continue
        for i in int(spec[1]):
            var inst := scene.instantiate() as Node3D
            var small_prop: bool = String(spec[0]).contains("jug") or String(spec[0]).contains("pot") or String(spec[0]).contains("barrel")
            var x := rng.randf_range(-26.0, 26.0)
            var z := rng.randf_range(-26.0, 26.0)
            if small_prop:
                # near the village path, outside the walkway and house footprints
                x = (rng.randf_range(3.2, 5.2)) * (1.0 if i % 2 == 0 else -1.0)
                z = rng.randf_range(-20.0, 18.0)
            elif absf(x) < 4.0:
                x += 8.0 * signf(x if x != 0.0 else 1.0)
            inst.position = Vector3(x, _ground_y(main, x, z), z)
            inst.rotation.y = rng.randf() * TAU
            inst.scale = Vector3.ONE * rng.randf_range(float(spec[2]), float(spec[3]))
            holder.add_child(inst)

static func _ground_y(main: Node3D, x: float, z: float) -> float:
    var space := main.get_world_3d().direct_space_state
    var q := PhysicsRayQueryParameters3D.create(Vector3(x, 30.0, z), Vector3(x, -10.0, z))
    var hit := space.intersect_ray(q)
    return hit.position.y if hit else 0.0
