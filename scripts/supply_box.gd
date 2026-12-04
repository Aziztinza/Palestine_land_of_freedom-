extends Area3D
class_name SupplyBox

var is_collected := false

func _ready() -> void:
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.0, 0.75, 0.75)
    body.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.55, 0.34, 0.16)
    material.roughness = 0.95
    body.material_override = material
    body.position.y = 0.38
    add_child(body)

    var band := MeshInstance3D.new()
    var band_mesh := BoxMesh.new()
    band_mesh.size = Vector3(1.02, 0.12, 0.78)
    band.mesh = band_mesh
    band.position.y = 0.4
    var band_material := StandardMaterial3D.new()
    band_material.albedo_color = Color(0.82, 0.72, 0.48)
    band.material_override = band_material
    add_child(band)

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
