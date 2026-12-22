class_name KsTowerMesh extends RefCounted
## What a tower costs to draw. Its shadow (drawn once for every sun cascade) comes from a light stand-in of each mesh, worked out by models_pack.gd
## (mesh meta "shadow"): colours, bevels and rivets don't show in a shadow. The picture itself uses the importer's LODs, a little earlier than usual.
const LOD_BIAS := 0.55

## for models_pack.gd
static func bake_shadow(mesh: Mesh) -> void:
	mesh.remove_meta(&"shadow")
	if mesh.get_surface_count() != 1 or mesh.surface_get_array_index_len(0) < 1500 * 3: return
	var arr := mesh.surface_get_arrays(0)
	var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var C: Variant = arr[Mesh.ARRAY_CUSTOM0]; var st: int = C.size() / P.size() if C else 0
	var at := {}; var rep := PackedInt32Array(); var to := PackedInt32Array(); to.resize(P.size())
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in P.size():
		var k: Array = [(P[v] * 200.0).round(), C.slice(v * st, v * st + st) if st else 0]   # points within 5 mm that turn together are one
		if not at.has(k): at[k] = rep.size(); rep.append(v); tool.add_vertex(P[v])
		to[v] = at[k]
	for t in range(0, ix.size(), 3):
		var a := to[ix[t]]; var b := to[ix[t + 1]]; var c := to[ix[t + 2]]
		if a != b and b != c and a != c: tool.add_index(a); tool.add_index(b); tool.add_index(c)
	var low := tool.generate_lod(0.25, maxi(1200, ix.size() / 3 / 9) * 3)
	if low.is_empty() or low.size() > ix.size() / 2: return
	for i in low.size(): low[i] = rep[low[i]]
	mesh.set_meta(&"shadow", KsHordeMesh._subset(arr, low, mesh.surface_get_format(0)))

## a tower's meshes, once it is put together
static func use(root: Node3D, mat: Material) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat; mi.lod_bias = LOD_BIAS
		if mi.mesh == null or not mi.mesh.has_meta(&"shadow"): continue
		var s := MeshInstance3D.new(); s.mesh = mi.mesh.get_meta(&"shadow"); s.material_override = mat; s.name = "shadow"
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(s)
