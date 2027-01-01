extends SceneTree
## Close pictures of foe models in a realm's real light, with the foes' own material (ks_mob): for modelling and before / after sheets.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/mob_shot.gd -- --ids=kohitsuji,ne,inu [--from=/dir/of/glb] [--out=shots/mobs]
##   [--map=0] [--menace=0.3] [--yaw=35] [--views=3 (turns of the model)] [--walk=0.4] [--lod=0|1|2 (distance mesh)|3 (shadow shape)] [--size=1600x900] [--name=x]
##   [--face=height,forward,distance]: the last view is its face close up
##   --from: GLB files not imported yet (tools/models/build.js output); without it the game's own models (assets/models/enemies).
##   Bosses and giants work too (--ids=gasha,nio): body and moving parts at their pivots, always at full menace.
## One picture per run: a row per id, a column per view, every model fitted to its cell.

func _init() -> void:
	var o := {"ids": "kohitsuji,ne,inu", "from": "", "out": "shots/mobs", "map": "0", "menace": "0.3", "yaw": "35", "views": "3", "walk": "0.4", "lod": "0", "size": "1600x900", "name": "mobs"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W = root.get_node("World")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(int(o.map), 0, holder)
	root.get_node("FX").manual = true
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/ks_mob.gdshader"); mat.set_shader_parameter("menace", float(o.menace))
	if root.get_node("Enemies").has_method("setup_mat"): root.get_node("Enemies").setup_mat(mat)
	var ids: PackedStringArray = o.ids.split(","); var views := int(o.views)
	var sz: PackedStringArray = o.size.split("x"); var W0 := int(sz[0]); var H0 := int(sz[1])
	root.size = Vector2i(W0, H0)
	# each cell is its own viewport picture: one camera looks at each model in turn, far above the field (no trees in the way, same light)
	var sheet := Image.create(W0 * views, H0 * ids.size(), false, Image.FORMAT_RGB8)
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 26; cam.current = true
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.42, 0.26); gm.roughness = 1.0
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); var fl := MeshInstance3D.new(); fl.mesh = pm; fl.material_override = gm; fl.position = Vector3(0, 60, 0); holder.add_child(fl)
	for r in ids.size():
		var mesh := _mesh(ids[r], o.from)
		if mesh == null: print("no model ", ids[r]); continue
		var tris := 0
		for s in mesh.get_surface_count(): tris += mesh.surface_get_array_index_len(s) / 3
		if int(o.lod) > 0:
			var fm := KsHordeMesh._far_meshes(mesh)
			if int(o.lod) == 3 and mesh.has_meta(&"shadow"): fm = [mesh.get_meta(&"shadow")]
			if fm.size(): mesh = fm[mini(fm.size(), int(o.lod)) - 1]; tris = mesh.surface_get_array_index_len(0) / 3
		var bb := mesh.get_aabb(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = 1
		var big := FileAccess.file_exists("res://assets/models/bosses/%s.json" % ids[r])
		var fx := 0.0
		if big: fx = 1024.0 + (2048.0 if root.get_node("Enemies").defs[ids[r]].get("g", {}).get("ownGlow", false) else 0.0)
		pm.size = Vector2.ONE * maxf(60.0, bb.size.length() * 6.0)
		mm.set_instance_transform(0, Transform3D.IDENTITY); mm.set_instance_color(0, Color.WHITE); mm.set_instance_custom_data(0, Color(float(o.walk), fx * 1024.0, 0.0, 0.0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.position = Vector3(0, 60.0 - minf(0.0, bb.position.y), 0); holder.add_child(mi)
		var c := mi.position + bb.get_center(); var R := bb.size.length() * 0.5
		for v in views:
			var a := deg_to_rad(float(o.yaw) + v * 360.0 / views); var d := R / sin(deg_to_rad(13.0)) * 0.86
			cam.look_at_from_position(c + Vector3(sin(a) * cos(0.32), sin(0.32), cos(a) * cos(0.32)) * d, c)
			if o.has("face") and v == views - 1:   # --face=height,forward,distance: the last view looks its face in the eye from below
				var q: PackedStringArray = o.face.split(","); var at := mi.position + Vector3(0, float(q[0]), float(q[1])); var b := deg_to_rad(float(o.yaw) * 0.7)
				cam.look_at_from_position(at + Vector3(sin(b) * cos(0.2), -0.12, cos(b) * cos(0.2)) * float(q[2]), at)
			for k in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W0, H0), Vector2i(v * W0, r * H0))
		print("%s %d tris" % [ids[r], tris]); mi.queue_free()
	DirAccess.make_dir_recursive_absolute(o.out)
	var p: String = o.out + "/" + o.name + ".png"
	sheet.save_png(p); print("MOB SHOT saved ", p); quit()

func _mesh(id: String, from: String) -> Mesh:
	var bdir := "res://assets/models/bosses/"
	if FileAccess.file_exists(bdir + id + ".json"): return _boss(id, from)
	if from == "": return root.get_node("Enemies")._load_mesh("enemies", id)
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(from + "/" + id + ".glb", st) != OK: return null
	for g: GLTFMesh in st.get_meshes():
		g.mesh.generate_lods(60.0, 25.0, []); return g.mesh.get_mesh()
	return null

## a boss: its body and parts, resting on their pivots, as one mesh (a surface each)
func _boss(id: String, from: String) -> Mesh:
	var sc: Node
	if from == "": sc = root.get_node("Bosses")._model(id)
	else:
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		if doc.append_from_file(from + "/" + id + ".glb", st) != OK: return null
		sc = doc.generate_scene(st)
	var out := ArrayMesh.new()
	for mi in sc.find_children("*", "", true, false):
		var m: Mesh = mi.mesh if mi is MeshInstance3D else (mi.mesh.get_mesh() if mi is ImporterMeshInstance3D else null)
		if m == null: continue
		var xf: Transform3D = mi.transform; var q: Node = mi.get_parent()
		while q is Node3D: xf = q.transform * xf; q = q.get_parent()
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in P.size(): P[i] = xf * P[i]
			a[Mesh.ARRAY_VERTEX] = P
			var C0: Variant = a[Mesh.ARRAY_CUSTOM0]   # spin centres move with the part
			if C0 != null and C0.size() == P.size() * 4:
				for i in P.size(): C0[i * 4] += xf.origin.x; C0[i * 4 + 1] += xf.origin.y; C0[i * 4 + 2] += xf.origin.z
				a[Mesh.ARRAY_CUSTOM0] = C0
			var fl := 0
			for c in 4: if a[Mesh.ARRAY_CUSTOM0 + c] != null: fl |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
	sc.free()
	return out
