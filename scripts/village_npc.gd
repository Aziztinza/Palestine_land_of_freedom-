extends CharacterBody3D
class_name VillageNPC

@export var character_name: String = "أمينة"
@export_multiline var dialogue_lines: PackedStringArray = PackedStringArray([
    "مرحباً بك في قريتنا.",
    "تحتاج إحدى العائلات إلى المؤونة، ونأمل أن تساعدنا في إيصالها.",
    "ستجد صندوق المؤونة في ساحة القرية. شكراً لاهتمامك."
])
@export var interaction_distance: float = 3.0

func _ready() -> void:
    _build_visual()

func _build_visual() -> void:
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
    scarf.position.y = 1.88
    scarf.material_override = head_cover
    add_child(scarf)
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
