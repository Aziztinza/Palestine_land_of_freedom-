extends CharacterBody3D
class_name VillageNPC
const ModestClothing := preload("res://scripts/modest_clothing.gd")

@export var character_name: String = "أمينة"
@export_multiline var dialogue_lines: PackedStringArray = PackedStringArray([
    "مرحباً بك في قريتنا.",
    "تحتاج إحدى العائلات إلى المؤونة، ونأمل أن تساعدنا في إيصالها.",
    "ستجد صندوق المؤونة في ساحة القرية. شكراً لاهتمامك."
])
@export var interaction_distance: float = 3.0

func _ready() -> void:
    _build_visual()

func _add_traditional_head_cover() -> void:
    var cover_material := StandardMaterial3D.new()
    cover_material.albedo_color = Color(0.16, 0.20, 0.16)
    cover_material.roughness = 0.96
    var scarf := MeshInstance3D.new()
    var scarf_mesh := SphereMesh.new()
    scarf_mesh.radius = 0.24
    scarf_mesh.height = 0.20
    scarf.mesh = scarf_mesh
    scarf.position = Vector3(0, 1.73, 0.02)
    scarf.scale = Vector3(1.25, 0.62, 1.18)
    scarf.material_override = cover_material
    add_child(scarf)
    var veil_back := MeshInstance3D.new()
    var veil_mesh := SphereMesh.new()
    veil_mesh.radius = 0.25
    veil_mesh.height = 0.56
    veil_back.mesh = veil_mesh
    veil_back.position = Vector3(0, 1.47, 0.12)
    veil_back.scale = Vector3(1.0, 1.15, 0.55)
    veil_back.material_override = cover_material
    add_child(veil_back)

func _build_visual() -> void:
    var imported_path := "res://assets/characters/amina/Superhero_Female_FullBody.gltf"
    if ResourceLoader.exists(imported_path):
        var imported_scene := load(imported_path) as PackedScene
        if imported_scene != null:
            var imported_model := imported_scene.instantiate()
            imported_model.name = "RiggedAminaBase"
            imported_model.position.y = 0.0
            add_child(imported_model)
            ModestClothing.dress(imported_model, Color(0.42, 0.14, 0.18), Color(0.42, 0.14, 0.18), Color(0.10, 0.07, 0.05), 0.07)
            _add_traditional_head_cover()
            return

    var outfit := StandardMaterial3D.new()
    outfit.albedo_color = Color(0.42, 0.30, 0.20)
    outfit.roughness = 0.95
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.58, 0.39, 0.28)
    skin.roughness = 0.9
    var head_cover := StandardMaterial3D.new()
    head_cover.albedo_color = Color(0.16, 0.20, 0.16)
    head_cover.roughness = 1.0
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.31
    torso_mesh.height = 0.95
    torso.mesh = torso_mesh
    torso.position.y = 1.08
    torso.material_override = outfit
    add_child(torso)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position.y = 1.72
    head.material_override = skin
    add_child(head)
    var scarf := MeshInstance3D.new()
    var scarf_mesh := SphereMesh.new()
    scarf_mesh.radius = 0.235
    scarf_mesh.height = 0.20
    scarf.mesh = scarf_mesh
    scarf.position = Vector3(0, 1.84, 0.015)
    scarf.scale = Vector3(1.25, 0.62, 1.18)
    scarf.material_override = head_cover
    add_child(scarf)
    var veil_back := MeshInstance3D.new()
    var veil_mesh := SphereMesh.new()
    veil_mesh.radius = 0.25
    veil_mesh.height = 0.56
    veil_back.mesh = veil_mesh
    veil_back.position = Vector3(0, 1.57, 0.12)
    veil_back.scale = Vector3(1.0, 1.15, 0.55)
    veil_back.material_override = head_cover
    add_child(veil_back)
    var waist_sash := MeshInstance3D.new()
    var sash_mesh := TorusMesh.new()
    sash_mesh.inner_radius = 0.25
    sash_mesh.outer_radius = 0.30
    waist_sash.mesh = sash_mesh
    waist_sash.position.y = 0.78
    waist_sash.rotation_degrees.x = 90.0
    waist_sash.material_override = head_cover
    add_child(waist_sash)
    for side in [-1.0, 1.0]:
        var arm := MeshInstance3D.new()
        var arm_mesh := CapsuleMesh.new()
        arm_mesh.radius = 0.11
        arm_mesh.height = 0.72
        arm.mesh = arm_mesh
        arm.position = Vector3(side * 0.36, 1.12, 0)
        arm.rotation_degrees.z = side * -8.0
        arm.material_override = outfit
        add_child(arm)
        var leg := MeshInstance3D.new()
        var leg_mesh := CapsuleMesh.new()
        leg_mesh.radius = 0.13
        leg_mesh.height = 0.72
        leg.mesh = leg_mesh
        leg.position = Vector3(side * 0.15, 0.40, 0)
        leg.material_override = head_cover
        add_child(leg)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.7
    collision.shape = shape
    collision.position.y = 0.85
    add_child(collision)
