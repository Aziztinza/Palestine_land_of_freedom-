extends CharacterBody3D
class_name VillageNPC

@export var character_name: String = "أمينة"
@export_multiline var dialogue_lines: PackedStringArray = PackedStringArray([
    "مرحباً بك في قريتنا.",
    "نحتاج إلى إيصال صندوق المؤن إلى ساحة القرية.",
    "كل مساعدة صغيرة تصنع فرقاً."
])
@export var interaction_distance: float = 3.0

var player: Node3D
var dialogue_index := 0
var dialogue_label: Label
var name_label: Label
var active := false

func _ready() -> void:
    _build_visual()
    _build_labels()
    player = get_tree().get_first_node_in_group("player")

func _process(_delta: float) -> void:
    if player == null:
        player = get_tree().get_first_node_in_group("player")
    if player == null:
        return
    var near := global_position.distance_to(player.global_position) <= interaction_distance
    if near and not active:
        name_label.visible = true
    elif not near:
        name_label.visible = false
        dialogue_label.visible = false
        active = false

func interact() -> void:
    if dialogue_lines.is_empty():
        return
    active = true
    dialogue_label.text = character_name + ": " + dialogue_lines[dialogue_index]
    dialogue_label.visible = true
    dialogue_index = (dialogue_index + 1) % dialogue_lines.size()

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

func _build_labels() -> void:
    var ui := CanvasLayer.new()
    add_child(ui)
    name_label = Label.new()
    name_label.text = character_name + "  ·  اضغط E للتحدث"
    name_label.position = Vector2(20, 150)
    name_label.visible = false
    ui.add_child(name_label)
    dialogue_label = Label.new()
    dialogue_label.position = Vector2(20, 185)
    dialogue_label.custom_minimum_size = Vector2(560, 70)
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD
    dialogue_label.visible = false
    ui.add_child(dialogue_label)
