extends RefCounted
# Builds long modest clothing (long sleeves, full-length trousers or dress, shoes) as skinned
# copies of the CC0 Quaternius base body. The copies use the same skeleton, so they animate with it.

const UPPER := ["spine", "clavicle", "upperarm", "lowerarm", "pelvis"]
const LOWER := ["thigh", "calf"]
const SHOES := ["foot", "ball"]

static func _group(bone_name: String) -> int:
    var n := bone_name.to_lower()
    for k in SHOES:
        if n.begins_with(k): return 3
    for k in LOWER:
        if n.begins_with(k): return 2
    for k in UPPER:
        if n.begins_with(k): return 1
    return 0

static func _mat(c: Color, rough := 0.92) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = rough
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m

static func dress(model: Node, top_color: Color, bottom_color: Color, shoe_color: Color, loose: float) -> void:
    var skel: Skeleton3D = null
    var body: MeshInstance3D = null
    for n in model.find_children("*", "MeshInstance3D", true, false):
        var mi := n as MeshInstance3D
        if mi.mesh == null: continue
        var mat := mi.mesh.surface_get_material(0)
        if mat != null and String(mat.resource_name).find("Superhero") >= 0:
            body = mi
    if body == null:
        return
    skel = body.get_node_or_null(body.skeleton) as Skeleton3D
    if skel == null:
        return
    var mesh: ArrayMesh = body.mesh as ArrayMesh
    var mdt := MeshDataTool.new()
    if mdt.create_from_surface(mesh, 0) != OK:
        return
    var vcount := mdt.get_vertex_count()
    var vgroup := PackedInt32Array()
    vgroup.resize(vcount)
    for v in vcount:
        var bones := mdt.get_vertex_bones(v)
        var ws := mdt.get_vertex_weights(v)
        var best := 0.0
        var gw := [0.0, 0.0, 0.0, 0.0]
        for i in bones.size():
            var bn := skel.get_bone_name(bones[i]) if bones[i] < skel.get_bone_count() else ""
            gw[_group(bn)] += ws[i]
        var bi := 0
        for g in 4:
            if gw[g] > best:
                best = gw[g]; bi = g
        vgroup[v] = bi
    var colors := {1: top_color, 2: bottom_color, 3: shoe_color}
    var infl := {1: 0.012 + loose * 0.4, 2: 0.012 + loose, 3: 0.02}
    for g in [1, 2, 3]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var any := false
        for f in mdt.get_face_count():
            var idx := [mdt.get_face_vertex(f, 0), mdt.get_face_vertex(f, 1), mdt.get_face_vertex(f, 2)]
            if vgroup[idx[0]] != g or vgroup[idx[1]] != g or vgroup[idx[2]] != g:
                continue
            any = true
            for v in idx:
                st.set_bones(mdt.get_vertex_bones(v))
                st.set_weights(mdt.get_vertex_weights(v))
                st.set_uv(mdt.get_vertex_uv(v))
                st.set_normal(mdt.get_vertex_normal(v))
                st.add_vertex(mdt.get_vertex(v) + mdt.get_vertex_normal(v) * infl[g])
        if not any:
            continue
        var cm := st.commit()
        var inst := MeshInstance3D.new()
        inst.name = "ModestClothes%d" % g
        inst.mesh = cm
        inst.material_override = _mat(colors[g])
        body.get_parent().add_child(inst)
        inst.skeleton = inst.get_path_to(skel)
        inst.skin = body.skin
        inst.transform = body.transform
