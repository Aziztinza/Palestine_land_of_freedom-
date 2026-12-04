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
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.34
    capsule.height = 1.55
    mesh.mesh = capsule
    mesh.position.y = 0.85
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.48, 0.24, 0.16)
    mesh.material_override = material
    add_child(mesh)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.7
    collision.shape = shape
    collision.position.y = 0.85
    add_child(collision)
