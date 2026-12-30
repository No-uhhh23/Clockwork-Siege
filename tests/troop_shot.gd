extends SceneTree
## Close pictures of the barracks warriors, automatons and pilot rigs in a realm's real light, with the troops' own material: for modelling
## and before / after sheets.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/troop_shot.gd -- --ids=sword,pike [--from=/dir/of/glb] [--out=shots/troops]
##   [--name=x] [--map=0] [--yaws=30,200 (a picture each, degrees from the front)] [--cols=4 (ids a row)] [--size=520x640 (a cell)] [--walk=0..6 (distance walked)]
##   [--stride=0..1.3 (how hard he walks)] [--strike=0..1] [--lod=0|1|2 (distance mesh)|3 (shadow shape)] [--el=12 (camera height, degrees)] [--fit=1 (0: one scale for all)]
##   [--focus=0.8 (look at this share of his height) --zoom=2] [--shader=res://shaders/ks_vertex_pbr.gdshader (the old look)]
##   [--upto=16000 (a lighter mesh made from the importer's LODs)]
## Ids: unit types (sword, acap_bow@1 ...), or pilot/<arms>@<grade> (the rig the captain drives, in its rest pose).

func _init() -> void:
	var o := {"ids": "sword", "from": "", "out": "shots/troops", "name": "troops", "map": "0", "yaws": "30,200", "cols": "4", "size": "520x640", "walk": "0", "stride": "0", "strike": "0", "lod": "0", "el": "12", "fit": "1", "focus": "0", "zoom": "1", "shader": "", "upto": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies", "Units"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	root.get_node("World").build(int(o.map), 0, holder)
	root.get_node("FX").manual = true
	var U = root.get_node("Units")
	var mat: ShaderMaterial = U._mat
	if o.shader != "": mat = ShaderMaterial.new(); mat.shader = load(o.shader); mat.set_shader_parameter("use_instance_custom", true)
	var ids: PackedStringArray = o.ids.split(","); var yaws: PackedStringArray = o.yaws.split(",")
	var sz: PackedStringArray = o.size.split("x"); var W0 := int(sz[0]); var H0 := int(sz[1])
	root.size = Vector2i(W0, H0)
	var cols := mini(int(o.cols), ids.size()); var rows := ceili(float(ids.size()) / cols)
	var sheet := Image.create(W0 * cols * yaws.size(), H0 * rows, false, Image.FORMAT_RGB8)
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 24; cam.current = true
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.42, 0.26); gm.roughness = 1.0
	var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); var fl := MeshInstance3D.new(); fl.mesh = pm; fl.material_override = gm; fl.position = Vector3(0, 60, 0); holder.add_child(fl)
	for i in ids.size():
		var id := ids[i]; var tris := 0; var nd: Node3D; var bb: AABB
		if id.begins_with("pilot/"):
			nd = _scene(id, o.from)
			if nd == null: print("no model ", id); continue
			for mi: MeshInstance3D in nd.find_children("*", "MeshInstance3D", true, false): if o.from != "": mi.material_override = load("res://shaders/ks_troop.tres")
			holder.add_child(nd); nd.position.y = 60.0
			var first := true
			for mi: MeshInstance3D in nd.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null or not mi.is_visible_in_tree(): continue
				for s in mi.mesh.get_surface_count(): tris += mi.mesh.surface_get_array_index_len(s) / 3
				var b: AABB = nd.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
				bb = b if first else bb.merge(b); first = false
		else:
			var mesh := _mesh(id, o.from)
			if mesh == null: print("no model ", id); continue
			if int(o.upto) > 0: mesh = KsHordeMesh.lod_upto(mesh, int(o.upto))
			for s in mesh.get_surface_count(): tris += mesh.surface_get_array_index_len(s) / 3
			if int(o.lod) > 0:
				var fm := KsHordeMesh._far_meshes(mesh)
				if int(o.lod) == 3 and mesh.has_meta(&"shadow"): fm = [mesh.get_meta(&"shadow")]
				if fm.size(): mesh = fm[mini(fm.size(), int(o.lod)) - 1]; tris = mesh.surface_get_array_index_len(0) / 3
			bb = mesh.get_aabb()
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D.IDENTITY); mm.set_instance_color(0, Color.WHITE)
			mm.set_instance_custom_data(0, Color(float(o.walk), roundf(float(o.stride) * 64.0) * 512.0, minf(0.999, float(o.strike)), 0.0))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; nd = mi; holder.add_child(nd); nd.position.y = 60.0
			var balls := KsBall.squad(id) if int(o.lod) == 0 else null
			if balls:   # what burns in his hands
				var hm: MultiMesh = mm.duplicate(); hm.mesh = balls; var h := MultiMeshInstance3D.new(); h.multimesh = hm; h.material_override = KsBall.squad_mat(id); nd.add_child(h); KsBall.step(5.3)
		var hh := bb.end.y; var R := maxf(hh, 1.0) * 0.62 if o.fit == "1" else 1.45
		var c := Vector3(0, 60.0 + hh * (float(o.focus) if float(o.focus) > 0 else 0.5), 0.0)
		if float(o.focus) <= 0: c += Vector3(bb.get_center().x, 0, bb.get_center().z) * 0.5
		if float(o.focus) <= 0 and o.fit == "1": R = maxf(R, bb.size.length() * 0.47)
		for v in yaws.size():
			var a := deg_to_rad(float(yaws[v])); var e := deg_to_rad(float(o.el)); var d := R / sin(deg_to_rad(12.0)) / float(o.zoom)
			cam.look_at_from_position(c + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * d, c)
			for k in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W0, H0), Vector2i(((i % cols) * yaws.size() + v) * W0, (i / cols) * H0))
		print("%s %d tris, box %s" % [id, tris, bb]); nd.queue_free()
	DirAccess.make_dir_recursive_absolute(o.out)
	var p: String = o.out + "/" + o.name + ".png"
	sheet.save_png(p); print("TROOP SHOT saved ", p); quit()

func _mesh(id: String, from: String) -> Mesh:
	if from == "" or not FileAccess.file_exists(from + "/" + id + ".glb"): return root.get_node("Enemies")._load_mesh("units", id)
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(from + "/" + id + ".glb", st) != OK: return null
	for g: GLTFMesh in st.get_meshes():
		g.mesh.generate_lods(60.0, 25.0, []); return g.mesh.get_mesh()
	return null

func _scene(id: String, from: String) -> Node3D:
	if from == "":
		var R: Object = (load("res://scripts/captain/cap_rig.gd") as GDScript).new(); R.load_look(1, "", "pilot", id.trim_prefix("pilot/")); return R.root
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(from + "/" + id + ".glb", st) != OK: return null
	return doc.generate_scene(st)
