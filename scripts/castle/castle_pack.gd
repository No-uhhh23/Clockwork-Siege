extends SceneTree
## Packs the castle GLBs that tools/extract/export_castle.js wrote into compressed Godot scenes (assets/castle/*.scn): vertex
## attributes compressed (16-bit positions / octahedral normals / 16-bit UVs), the file zstd-compressed. ~5x smaller than the GLBs,
## so all 50 relic stages fit in the repo. Every surface gets shaders/ks_castle_piece.tres (the castle shader without the breach holes).
## The perimeter files keep sector 0 only (wall_0_*, and spikes_0 split out of the merged ring by angle): the other 7 sectors are
## the same section turned, so CastleView draws turned copies (~8x smaller). Works are kept at the WORKS_AT stages only.
## usage: godot --headless --path . --script scripts/castle/castle_pack.gd -- --src=/tmp/cexp/castle [--only=stage_50,perim_0_1]

## the castle's stone, wood and gold (its own copy: the stage's copy has the breach holes)
const KS_MAT := preload("res://shaders/ks_castle_piece.tres")
const OUT := "res://assets/castle/"
## the works' dressing is kept at these stages (CastleView scales the nearest one of the same tier to the stage)
const WORKS_AT := [1, 3, 5, 8, 11, 15, 19, 20, 25, 29, 30, 35, 39, 40, 45, 50]

func _init() -> void:
	var src := "/tmp/cexp/castle"
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--src="): src = a.substr(6)
		elif a.begins_with("--only="): only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var n := 0
	var bytes := 0
	for f in DirAccess.get_files_at(src):
		var base := f.get_basename()
		if f.ends_with(".json"):
			if (only.is_empty() or only.has(base)) and not base.ends_with(".protos"):
				DirAccess.copy_absolute(src + "/" + f, ProjectSettings.globalize_path(OUT + f))
			continue
		if not f.ends_with(".glb") or (not only.is_empty() and not only.has(base)): continue
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(src + "/" + f, st) != OK:
			push_error("castle_pack: can't read " + f); continue
		var scene := doc.generate_scene(st)
		var root := Node3D.new()
		root.name = base
		if base.begins_with("keep_") or base == "dragon" or base == "asc" or base == "banners" or base.begins_with("gold_"):
			# the keep's weapon keeps its hierarchy (weapon > head > cradle turn with the aim)
			var wpn: Node3D = scene.find_child("weapon" if base.begins_with("keep_") else base, true, false)
			for mi in wpn.find_children("*", "MeshInstance3D", true, false): 
				var same: bool = mi.name in [&"base", &"head_mesh"] if base.begins_with("keep_") else mi.get_parent().name in [&"gold_6", &"gold_7"]
				mi.mesh = _shared(mi.mesh) if same else _compress(mi.mesh)
			wpn.get_parent().remove_child(wpn)
			scene.free(); root.free()
			root = wpn; root.name = base
			for q in root.find_children("*", "", true, false): q.owner = root
			bytes += _save(root, base)
			n += 1
			continue
		var is_perim := base.begins_with("perim_")
		if base.begins_with("works_") and not WORKS_AT.has(int(base.split("_")[1])):
			scene.free(); root.free(); continue
		if base.begins_with("kitp"):
			# the kit's prototypes: one shared mesh resource each (assets/castle/kitp/<id>.res, <id>_det.res)
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "kitp"))
			for pn in scene.find_children("p_*", "", true, false):
				var id := String(pn.name).substr(2)
				for mi in pn.find_children("*", "MeshInstance3D", true, false):
					var path := OUT + "kitp/%s%s.res" % [id, "_det" if String(mi.name).begins_with("kit_det") else ""]
					ResourceSaver.save(_compress(mi.mesh), path, ResourceSaver.FLAG_COMPRESS)
					bytes += FileAccess.get_file_as_bytes(path).size(); n += 1
			scene.free(); root.free(); continue
		var kit_xf := Transform3D.IDENTITY
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			# the outer wall: only section 0 is kept (CastleView turns copies of it to the other 7 sectors)
			if is_perim and String(mi.name).begins_with("wall_") and not String(mi.name).begins_with("wall_0_"): continue
			var xf: Transform3D = (mi as Node3D).global_transform if mi.is_inside_tree() else _world_xf(mi, scene)
			if String(mi.name) == "kit": kit_xf = xf
			if String(mi.name) == "spikes":
				var parts := _split_sectors(mi.mesh)
				for j in parts.size():
					if parts[j] == null or (is_perim and j > 0): continue
					_add(root, "spikes_%d" % j, parts[j], xf)
			else:
				_add(root, String(mi.name), _compress(mi.mesh), xf)
		scene.free()
		if base.begins_with("stage_"): _add_protos(root, _json(src + "/" + base + ".json").get("protos"), kit_xf, "")
		if base.begins_with("works_") or is_perim:
			var wp := _json(src + "/" + base + ".protos.json")
			for piece: String in wp: _add_protos(root, wp[piece], Transform3D.IDENTITY, piece + "_")
		bytes += _save(root, base); n += 1
	print("CASTLE PACK %d files, %.1f MB" % [n, bytes / 1e6])
	quit()

func _save(root: Node3D, base: String) -> int:
	var ps := PackedScene.new()
	ps.pack(root)
	var path := OUT + base + ".scn"
	var err := ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	root.free()
	if err != OK: push_error("castle_pack: save failed " + path); return 0
	var sz := FileAccess.get_file_as_bytes(path).size()
	print("%s  %.2f MB" % [base, sz / 1e6])
	return sz

## the kit prototypes a stage copies: a MultiMesh per prototype (and one for its fine relief) over the shared kitp/ meshes
func _add_protos(root: Node3D, P: Variant, kit_xf: Transform3D, pre: String) -> void:
	if not (P is Dictionary): return
	for id in P:
		for det in [false, true]:
			var path := OUT + "kitp/%s%s.res" % [id, "_det" if det else ""]
			if not ResourceLoader.exists(path): continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = load(path)
			var L: Array = P[id]
			mm.instance_count = L.size()
			for i in L.size():
				var M: Array = L[i]
				var b := Basis(Vector3(M[0], M[3], M[6]), Vector3(M[1], M[4], M[7]), Vector3(M[2], M[5], M[8]))
				mm.set_instance_transform(i, kit_xf * Transform3D(b, Vector3(M[9], M[10], M[11])))
			var mi := MultiMeshInstance3D.new()
			mi.name = pre + ("kit_det_p_" if det else "kitp_") + String(id)
			mi.multimesh = mm
			if det: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi); mi.owner = root

func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}

func _world_xf(n: Node, top: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur := n
	while cur != null and cur != top:
		if cur is Node3D: xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf

func _add(root: Node3D, nm: String, mesh: Mesh, xf: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.name = nm
	m.mesh = mesh
	m.transform = xf
	if nm.ends_with("kit_det") or nm.begins_with("spikes"):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if nm.ends_with("kit_det") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(m)
	m.owner = root

## the keep weapons' turntables and yokes and the golden roofs' crest are the same in many files: each different one is stored
## once, kitp/w_<hash>.res (the hash rounds to 2 mm, so float noise between stages doesn't make copies)
func _shared(src: Mesh) -> ArrayMesh:
	var arr := src.surface_get_arrays(0)
	var q := PackedInt32Array()
	for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		for a in 3: q.append(roundi(v[a] * 500.0 + 0.137))
	var path := OUT + "kitp/w_%x.res" % (hash(q) ^ hash(arr[Mesh.ARRAY_COLOR]))
	if not _made.has(path): ResourceSaver.save(_compress(src), path, ResourceSaver.FLAG_COMPRESS); _made[path] = true
	return load(path)
var _made := {}

func _compress(src: Mesh) -> ArrayMesh:
	var im := ImporterMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var fmt: int = src.surface_get_format(s) & ~Mesh.ARRAY_FORMAT_BLEND_SHAPE_MASK
		var flags := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		# keep the custom channels' formats (the spin data)
		for c in 4:
			var sh: int = Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			flags |= fmt & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << sh)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, KS_MAT, "", flags)
	im.generate_lods(60.0, 25.0, [])   # distance meshes: the renderer picks one by its size on screen, for the picture and the shadows
	return im.get_mesh()

## the spike ring as 8 meshes, one per 45-degree sector (by each triangle's centre), like V6.2's spikeOn[j]
func _split_sectors(src: Mesh) -> Array:
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var lists: Array = []
	for j in 8: lists.append(PackedInt32Array())
	for t in range(0, idx.size(), 3):
		var c := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
		var j := posmod(roundi(atan2(c.z, c.x) / (TAU / 8.0)), 8)
		lists[j].append(idx[t]); lists[j].append(idx[t + 1]); lists[j].append(idx[t + 2])
	var out: Array = []
	for j in 8:
		if lists[j].is_empty(): out.append(null); continue
		var a2 := arr.duplicate()
		a2[Mesh.ARRAY_INDEX] = lists[j]
		var m := ArrayMesh.new()
		var tmp := ArrayMesh.new()
		tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		m = _compress(tmp)
		out.append(m)
	return out
