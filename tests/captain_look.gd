extends SceneTree
## Close pictures of the captain in a realm's real light: for modelling him and for before / after sheets.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/captain_look.gd -- --looks=t0,t7 [--from=/dir (build_captain.js output)]
##   [--views=front,side,back,face,...] [--pose=guard (a key pose of data/cp.json)] [--weapon=] [--out=shots/cap] [--name=x] [--size=700x900] [--map=0]
##   [--t=0.3: seconds of cloth and springs] . One picture: a row per look, a column per view.
const VIEWS := { front = [0.35, 0.08, 1.02, 2.15], side = [1.5, 0.06, 1.02, 2.15], back = [3.5, 0.12, 1.02, 2.15], left = [-0.8, 0.08, 1.02, 2.15], face = [0.3, 0.0, 1.62, 0.42], face0 = [0.0, 0.0, 1.62, 0.4], face1 = [1.35, 0.0, 1.62, 0.42], chest = [0.25, 0.05, 1.32, 0.8],
	backc = [3.3, 0.1, 1.32, 0.85], hands = [0.4, 0.15, 1.1, 0.5], feet = [0.6, 0.25, 0.2, 0.75], hips = [0.4, 0.05, 0.85, 0.9], shoulder = [1.0, 0.2, 1.4, 0.65], game = [3.35, 0.24, 1.25, 4.6] }   # turn, up, height looked at, how much of him fits

func _init() -> void:
	var o := { looks = "t0", from = "", views = "front,side,back,face", pose = "guard", weapon = "", out = "shots/cap", name = "cap", size = "700x900", map = "0", t = "0.8" }
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W = root.get_node("World")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(int(o.map), 0, holder)
	root.get_node("FX").manual = true
	var sz: PackedStringArray = o.size.split("x"); var W0 := int(sz[0]); var H0 := int(sz[1])
	root.size = Vector2i(W0, H0); root.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 24; cam.current = true; cam.near = 0.02
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.42, 0.26); gm.roughness = 1.0
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); var fl := MeshInstance3D.new(); fl.mesh = pm; fl.material_override = gm; fl.position = Vector3(0, 60, 0); holder.add_child(fl)
	load("res://scripts/captain/cap_moves.gd").load_all()
	var CM = load("res://scripts/captain/cap_moves.gd"); var CR = load("res://scripts/captain/cap_rig.gd")
	CR.from_dir = o.from
	var looks: PackedStringArray = o.looks.split(","); var views: PackedStringArray = o.views.split(",")
	var sheet := Image.create(W0 * views.size(), H0 * looks.size(), false, Image.FORMAT_RGB8)
	for r in looks.size():
		var rig = CR.new(); var i := int(looks[r].substr(1))
		rig.load_look(5, o.weapon if o.weapon != "" else "w%d" % i, "looks", looks[r]); holder.add_child(rig.root)
		var tris := 0
		for mi in rig.root.find_children("*", "MeshInstance3D", true, false): for s in mi.mesh.get_surface_count(): tris += mi.mesh.surface_get_array_index_len(s) / 3
		for v in views.size():
			var vw: Array = VIEWS[views[v]]
			var ps: Variant = CM.CP[o.pose]
			for k in 3: rig.apply(ps, Vector3(0, 60, 0), 0.0)
			if rig.has_method("settle"): rig.settle(float(o.t))
			var sc: float = rig.scl; var c := Vector3(0, 60.0 + vw[2] * sc, 0.0)
			if String(views[v]).begins_with("face"): c = rig.g.global_transform * rig.skel.get_bone_global_pose(rig.bi["neck"]) * Vector3(0, 0.14, 0.02)
			if views[v] == "hands": c = rig.g.global_transform * rig.skel.get_bone_global_pose(rig.arms.R.hand).origin
			var d: float = vw[3] * sc * 0.5 / tan(deg_to_rad(12.0))
			cam.look_at_from_position(c + Vector3(sin(vw[0]) * cos(vw[1]), sin(vw[1]), cos(vw[0]) * cos(vw[1])) * d, c)
			for k in 2: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W0, H0), Vector2i(v * W0, r * H0))
		print("%s %d tris" % [looks[r], tris]); rig.root.queue_free()
	DirAccess.make_dir_recursive_absolute(o.out)
	sheet.save_jpg("%s/%s.jpg" % [o.out, o.name], 0.9); print("CAPTAIN LOOK saved ", o.out, "/", o.name, ".jpg"); quit()
