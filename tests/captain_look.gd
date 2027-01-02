extends SceneTree
## Close pictures of the captain in a realm's real light: for modelling him and for before / after sheets.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/captain_look.gd -- --looks=t0,t7 [--from=/dir (build_captain.js output)]
##   [--views=front,side,back,face,...] [--pose=guard (a key pose of data/cp.json)] [--weapon=] [--out=shots/cap] [--name=x] [--size=700x900] [--map=0]
##   [--t=0.3: seconds of cloth and springs] . One picture: a row per look, a column per view.
const VIEWS := { front = [0.35, 0.08, 1.02, 2.15], side = [1.5, 0.06, 1.02, 2.15], back = [3.5, 0.12, 1.02, 2.15], left = [-0.8, 0.08, 1.02, 2.15], face = [0.3, 0.0, 1.62, 0.42], face0 = [0.0, 0.0, 1.62, 0.4], face1 = [1.35, 0.0, 1.62, 0.42], faceL = [-0.55, 0.05, 1.62, 0.42], nose = [0.45, 0.0, 1.62, 0.17], faceb = [3.5, 0.15, 1.62, 0.5], chest = [0.25, 0.05, 1.32, 0.8],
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
	if o.has("pieces"): await _pieces(o, holder, cam, CR); return
	var looks: PackedStringArray = o.looks.split(","); var views: PackedStringArray = o.views.split(",")
	var sheet := Image.create(W0 * views.size(), H0 * looks.size(), false, Image.FORMAT_RGB8)
	for r in looks.size():
		var rig = CR.new(); var i: int = CR.look_tiers(looks[r])[0]
		rig.load_look(5, o.weapon if o.weapon != "" else "w%d" % i, "looks", looks[r]); holder.add_child(rig.root)
		var tris := 0
		for mi in rig.root.find_children("*", "MeshInstance3D", true, false): for s in mi.mesh.get_surface_count(): tris += mi.mesh.surface_get_array_index_len(s) / 3
		for v in views.size():
			var vw: Array = VIEWS[views[v]]
			var ps: Variant = CM.CP[o.pose]
			for k in 3: rig.apply(ps, Vector3(0, 60, 0), 0.0)
			if rig.has_method("settle"): rig.settle(float(o.t))
			var sc: float = rig.scl; var c := Vector3(0, 60.0 + vw[2] * sc, 0.0)
			if String(views[v]).begins_with("face") or views[v] == "nose": c = rig.g.global_transform * rig.skel.get_bone_global_pose(rig.bi["neck"]) * (Vector3(0, 0.14, 0.02) if views[v] != "nose" else Vector3(0, 0.105, 0.08))
			if views[v] == "hands": c = rig.g.global_transform * rig.skel.get_bone_global_pose(rig.arms.R.hand).origin
			var d: float = vw[3] * sc * 0.5 / tan(deg_to_rad(12.0))
			cam.look_at_from_position(c + Vector3(sin(vw[0]) * cos(vw[1]), sin(vw[1]), cos(vw[0]) * cos(vw[1])) * d, c)
			for k in 2: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W0, H0), Vector2i(v * W0, r * H0))
		print("%s %d tris" % [looks[r], tris]); rig.root.queue_free()
	DirAccess.make_dir_recursive_absolute(o.out)
	sheet.save_jpg("%s/%s.jpg" % [o.out, o.name], 0.9); print("CAPTAIN LOOK saved ", o.out, "/", o.name, ".jpg"); quit()

## single pieces (katanas, first-person arms) on their own: --pieces=weapons/w3,fpv/arms0 ; views are turn:up:height:fits
func _pieces(o: Dictionary, holder: Node3D, cam: Camera3D, CR) -> void:
	var ids: PackedStringArray = o.pieces.split(","); var views: PackedStringArray = o.views.split(","); var sz := root.size
	var sheet := Image.create(sz.x * ids.size(), sz.y * views.size(), false, Image.FORMAT_RGB8)
	for i in ids.size():
		var n: Node3D = CR._get_model(ids[i].get_slice("/", 0), ids[i].get_slice("/", 1))[0]; holder.add_child(n); CR.skin(n); n.position = Vector3(0, 61, 0)
		if ids[i].begins_with("fpv"):
			n.find_child("L", true, false).visible = false; n.find_child("up", true, false).visible = false; n.find_child("hand", true, false).transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(0, 0.32, 0))
		for v in views.size():
			var q := views[v].split_floats(":"); var c := Vector3(0, 61 + q[2], 0); var d := q[3] * 0.5 / tan(deg_to_rad(12.0))
			cam.look_at_from_position(c + Vector3(sin(q[0]) * cos(q[1]), sin(q[1]), cos(q[0]) * cos(q[1])) * d, c)
			for k in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, sz.x, sz.y), Vector2i(i * sz.x, v * sz.y))
		n.free()
	DirAccess.make_dir_recursive_absolute(o.out); sheet.save_jpg("%s/%s.jpg" % [o.out, o.name], 0.9); print("PIECES saved"); quit()
