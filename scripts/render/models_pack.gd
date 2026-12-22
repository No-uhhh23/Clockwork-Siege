extends SceneTree
## Packs the exported models (assets/models/<cat>/<id>.glb, as Godot imported them: vertex-PBR material, compressed vertices,
## LODs, skins, animations) into self-contained zstd-compressed scenes next to them (<id>.scn), then deletes the
## .glb and its .import. ~5x smaller than the GLBs, and Godot needs no import copy in .godot/imported.
## Loaders go through KsData.mpath() / KsData.model(), which take the .scn when it is there and the .glb otherwise, so a model
## re-exported from V6.2 works at once as a .glb and is packed again with this script.
## usage: godot --headless --path . --import, then
##        godot --headless --path . --script scripts/render/models_pack.gd -- [--cats=vows,towers] [--keep-glb] [--again: the packed ones too, to bake something new into them]
const ROOT := "res://assets/models/"

func _init() -> void:
	var cats: PackedStringArray = []
	var keep := false
	var again := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cats="): cats = a.substr(7).split(",")
		elif a == "--keep-glb": keep = true
		elif a == "--again": again = true
	if cats.is_empty(): cats = DirAccess.get_directories_at(ROOT)
	var b0 := 0
	var b1 := 0
	var n := 0
	var bad: Array = []
	for c in cats:
		var dir := ROOT + c + "/"
		for f in DirAccess.get_files_at(dir):
			var old := again and f.ends_with(".scn")
			if not f.ends_with(".glb") and not old: continue
			var src := dir + f
			var dst := dir + f.get_basename() + ".scn"
			var ps := load(src) as PackedScene
			if ps == null: bad.append(src); continue
			var inst := ps.instantiate()
			if c == "enemies" or c == "units":   # the distance meshes, worked out here instead of at a wave's start (KsHordeMesh)
				for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false): KsHordeMesh.bake_far(mi.mesh, 0.004 if c == "units" else 0.015); KsHordeMesh.bake_shadow(mi.mesh)
			elif c == "towers" or c == "vows":   # a light shape for the shadow alone
				for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false): KsTowerMesh.bake_shadow(mi.mesh)
			# the importer's position-only copy for shadows: Godot uses it only for shaders that leave the vertices alone, and ours never do
			for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false): if mi.mesh is ArrayMesh: (mi.mesh as ArrayMesh).shadow_mesh = null
			if c in ["looks", "fpv", "weapons", "story"]: for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false): mi.mesh = _slim(mi.mesh, c != "fpv")   # (first person: always close)
			if c == "fpv" and f.begins_with("arms"): _once(inst)
			if c == "units" and f.begins_with("acap_"):
				for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false): mi.mesh = _lighter(mi.mesh)
			var want := _count(inst)
			if c == "pilot": _share(inst, dir + "parts/")
			_internalize(inst, {})
			var out := PackedScene.new()
			if out.pack(inst) != OK or ResourceSaver.save(out, dst, ResourceSaver.FLAG_COMPRESS) != OK:
				bad.append(src); inst.free(); continue
			inst.free()
			# the packed scene must load and hold the same meshes
			var chk := (ResourceLoader.load(dst, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene)
			if chk == null: bad.append(dst); continue
			var ci := chk.instantiate()
			var ok := _count(ci) == want
			ci.free()
			if not ok: bad.append(dst + " (mesh count differs)"); continue
			b0 += FileAccess.get_file_as_bytes(src).size()
			b1 += FileAccess.get_file_as_bytes(dst).size()
			n += 1
			if not keep and not old:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(src))
				DirAccess.remove_absolute(ProjectSettings.globalize_path(src + ".import"))
		print("%s done" % c)
	print("MODELS PACK %d files: %.1f MB of GLB -> %.1f MB of .scn" % [n, b0 / 1048576.0, b1 / 1048576.0])
	for x in bad: print("FAILED ", x)
	quit(1 if bad.size() else 0)

## the imported scene's sub-resources point into .godot/imported: make them the new file's own (the shared material stays external)
func _internalize(v: Variant, seen: Dictionary) -> void:
	if v is Array:
		for x in v: _internalize(x, seen)
	elif v is Dictionary:
		for k in v: _internalize(v[k], seen)
	elif v is Node:
		# a node's own resources only (its owner, parent and other node links would loop)
		for p in (v as Node).get_property_list():
			if p.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY] and p.name != "script":
				var x: Variant = (v as Node).get(p.name)
				if not (x is Node): _internalize(x, seen)
		for ch in (v as Node).get_children(): _internalize(ch, seen)
	elif v is Object and not (v is Resource): return
	elif v is Resource:
		var r := v as Resource
		if seen.has(r): return
		seen[r] = true
		if r.resource_path.contains("::") or r.resource_path.contains(".godot/imported") or r.resource_path.ends_with(".glb"):
			r.resource_path = ""
		elif r.resource_path != "": return
		for p in r.get_property_list():
			if p.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY] and p.name != "script": _internalize(r.get(p.name), seen)
		if r is Mesh:
			for s in (r as Mesh).get_surface_count(): _internalize((r as Mesh).surface_get_material(s), seen)

## the HD captain: his rest-pose points (CUSTOM0) as half floats, no tangents, normals to a tenth of a degree: a third smaller; the rest and the LODs as they were
func _slim(m: Mesh, far := true) -> Mesh:
	if not (m is ArrayMesh) or m.get_surface_count() != 1 or not m.surface_get_material(0) or not m.surface_get_material(0).resource_path.ends_with("ks_captain.tres"): return m
	var arr: Array = m.surface_get_arrays(0)
	if not (arr[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array): return m
	var c: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var h := PackedByteArray(); h.resize(c.size() * 2)
	for i in c.size(): h.encode_half(i * 2, snappedf(c[i], 1.0 / 2048.0))
	arr[Mesh.ARRAY_CUSTOM0] = h
	arr[Mesh.ARRAY_TANGENT] = null   # his shader has no use for them
	var nm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in nm.size(): nm[i] = Vector3.octahedron_decode((nm[i].octahedron_encode() * 1023.0).round() / 1023.0)
	arr[Mesh.ARRAY_NORMAL] = nm
	var lods := {}
	var nv: int = arr[Mesh.ARRAY_VERTEX].size()
	for l: Dictionary in RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []) if far else []:
		var d: PackedByteArray = l.index_data
		var ix := PackedInt32Array()
		if nv > 65535: ix = d.to_int32_array()
		else:
			ix.resize(d.size() / 2)
			for i in ix.size(): ix[i] = d.decode_u16(i * 2)
		lods[float(l.edge_length)] = ix
	var fmt: int = m.surface_get_format(0)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods, (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (fmt & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	out.surface_set_material(0, m.surface_get_material(0))
	out.resource_name = m.resource_name
	return out

## his left arm is his right one mirrored: the same mesh, kept once
func _once(inst: Node) -> void:
	var seen := {}
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var k := hash(mi.mesh.surface_get_arrays(0))
		if seen.has(k): mi.mesh = seen[k]
		else: seen[k] = mi.mesh

## the squads' automatons (17 weapons x 4 grades) keep half their triangles: the full detail is for the rig the captain pilots, and squads are many.
## Their distance and shadow meshes are baked first, from the full model
func _lighter(mesh: Mesh) -> Mesh:
	if not mesh.has_meta(&"far") or KsHordeMesh._lods(mesh).is_empty(): return mesh
	var m := KsHordeMesh.lod_upto(mesh, int(mesh.surface_get_array_index_len(0) / 3 * 0.55), true)
	for k in [&"far", &"shadow"]: if mesh.has_meta(k): m.set_meta(k, mesh.get_meta(k))
	m.surface_set_material(0, mesh.surface_get_material(0))
	return m

## the 68 pilot rigs share most of their parts (a line's four grades and weapons, left and right limbs): each different mesh is saved once, as
## parts/<hash>.res, and the rigs point at it
func _share(inst: Node, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.resource_path.begins_with(dir): continue
		var parts: Array = []
		for s in mi.mesh.get_surface_count(): parts.append(mi.mesh.surface_get_arrays(s))
		var f := dir + var_to_bytes(parts).hex_encode().md5_text().left(16) + ".res"
		if not FileAccess.file_exists(f):
			var m := ArrayMesh.new()   # (without LODs: there is only ever one rig on screen, and always close)
			for s in parts.size(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[s], [], {}, mi.mesh.surface_get_format(s)); m.surface_set_material(s, mi.mesh.surface_get_material(s))
			if ResourceSaver.save(m, f, ResourceSaver.FLAG_COMPRESS) != OK: push_error("cannot save " + f); continue
		mi.mesh = load(f)

func _count(n: Node) -> int:
	var k := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh: k += (m as MeshInstance3D).mesh.get_surface_count()
	return k
