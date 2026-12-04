extends Area3D
class_name SupplyBox

var is_collected := false

func _wood_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.96
    return material

func _add_plank(node_name: String, size: Vector3, pos: Vector3, material: Material) -> void:
    var plank := MeshInstance3D.new()
    plank.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    plank.mesh = mesh
    plank.position = pos
    plank.material_override = material
    add_child(plank)

func _ready() -> void:
    var wood := _wood_material(Color(0.43, 0.25, 0.12))
    var light_wood := _wood_material(Color(0.56, 0.36, 0.19))
    var dark_wood := _wood_material(Color(0.25, 0.15, 0.085))
    var canvas := _wood_material(Color(0.72, 0.65, 0.48))

    # Solid inner crate keeps the prop visually complete from every angle.
    _add_plank("CrateCore", Vector3(1.0, 0.72, 0.74), Vector3(0, 0.38, 0), wood)

    # Front and rear timber boards.
    for row in range(4):
        var y := 0.12 + float(row) * 0.18
        _add_plank("FrontBoard", Vector3(1.04, 0.15, 0.055), Vector3(0, y, -0.39), light_wood if row % 2 == 0 else wood)
        _add_plank("RearBoard", Vector3(1.04, 0.15, 0.055), Vector3(0, y, 0.39), wood if row % 2 == 0 else light_wood)
    # Side boards and lid slats.
    for side in [-1.0, 1.0]:
        for row in range(4):
            _add_plank("SideBoard", Vector3(0.055, 0.15, 0.74), Vector3(side * 0.51, 0.12 + float(row) * 0.18, 0), wood if row % 2 == 0 else light_wood)
    for plank_index in range(4):
        _add_plank("LidSlat", Vector3(0.24, 0.06, 0.78), Vector3(-0.36 + float(plank_index) * 0.24, 0.77, 0), light_wood if plank_index % 2 == 0 else wood)

    # Reinforced corner battens and broad canvas tie-down.
    for side in [-1.0, 1.0]:
        _add_plank("FrontCornerBrace", Vector3(0.09, 0.78, 0.08), Vector3(side * 0.47, 0.39, -0.405), dark_wood)
        _add_plank("SideCornerBrace", Vector3(0.08, 0.78, 0.09), Vector3(side * 0.535, 0.39, 0), dark_wood)
    _add_plank("CanvasTieFront", Vector3(0.12, 0.78, 0.025), Vector3(0.0, 0.39, -0.45), canvas)
    _add_plank("CanvasTieLid", Vector3(0.12, 0.025, 0.82), Vector3(0.0, 0.80, 0), canvas)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.2, 1.0, 1.0)
    collision.shape = shape
    collision.position.y = 0.5
    add_child(collision)

func collect() -> void:
    if is_collected:
        return
    is_collected = true
    queue_free()
