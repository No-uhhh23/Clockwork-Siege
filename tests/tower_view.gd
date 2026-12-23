extends SceneTree
## Is the view clear when he fires from inside a tower? Every form and vow a captain can sit in, its parts turning, looked at through the game's own camera
## (Possess.cam_pose) in many directions: how much of the picture round the crosshair the tower itself covers.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/tower_view.gd [-- --ids=shiki,raiden] [--dress=0,24] [--part=1/4 (every 4th tower, from the 1st)]
##   [--out=/tmp/shots: a picture of each worst view] [--size=320x180] [--old: as it was before Dec 23, 2026] [--dirs=8] [--limit=1.5 (% of the middle that may be covered)] [--zoom=1: while he aims with the right button]
## Prints: id, dress, worst and mean % covered within 9% of the screen's height of the crosshair ("mid"), within 20% ("near"), and of the whole picture. FAIL when a "mid" is over the limit.

func _init() -> void:
	var o := {"ids": "", "dress": "0,24", "part": "1/1", "out": "", "size": "320x180", "dirs": "8", "limit": "1.5", "zoom": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); o[kv[0]] = kv[1] if kv.size() == 2 else "1"
	await process_frame
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies", "Hud", "UI"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	root.get_node("FX").manual = true
	var P = root.get_node("Possess"); var D = root.get_node("KsData"); var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows")
	var sz: PackedStringArray = o.size.split("x"); var w := int(sz[0]); var h := int(sz[1]); root.size = Vector2i(w, h)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0, 1, 0); root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.9, 0.6, 0); root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 75; cam.current = true
	var ids: Array = Array(o.ids.split(",")) if o.ids != "" else T.keys() + V.keys()
	ids = ids.filter(func(id): return T[id if T.has(id) else V[id].form].br != "A")
	var pt: PackedStringArray = o.part.split("/"); var TW: GDScript = load("res://scripts/towers/tower.gd"); var bad := []; var n := 0
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out)
	for i in ids.size():
		if i % int(pt[1]) != int(pt[0]) - 1: continue
		var id: String = ids[i]; var vow := V.has(id); var form: String = V[id].form if vow else id
		for dr in o.dress.split(","):
			var t = TW.new({"x": 0.0, "y": 0.0, "z": 0.0}); t.form = form; t.vow = id if vow else null; t.level = 4 if vow else int(T[form].tier); t.enh = int(dr); t.no_anim = true
			t.rebuild(); P.active = t; P._rig = {}; P.zoom = float(o.zoom); P.yaw = 0.0; P.pitch = 0.0
			if not o.has("old") and t.has_method("see_through"): t.possessed = true; t.see_through(true); P._set_fade(t, minf(1, P.zoom * 1.25))
			var worst := [0.0, 0.0, 0.0]; var sum := [0.0, 0.0, 0.0]; var c := 0; var keep: Image = null
			for pi in [-0.55, -0.3, -0.1, 0.2]:
				for d in int(o.dirs):
					P.yaw = d * TAU / int(o.dirs) + pi; P.pitch = pi; t.yaw = P.yaw; t.pitch = clampf(-pi * (0.6 if t.model.out.get("float") else 1.0), -0.9, 0.7)
					if t.mods and t.mods_spin: t.mods.rotation.y = d * 0.37 + pi
					t.update_matrices()
					var eye: Vector3 = P.cam_pose(t); cam.fov = lerpf(75, 22.0 if t.st.get("kind") == "snipe" else 75 / 2.3 if P.gun_sight(t) else 75 / 1.6, P.zoom); cam.look_at_from_position(eye, eye + Vector3(sin(P.yaw) * cos(pi), sin(pi), cos(P.yaw) * cos(pi)) * 20)
					await process_frame
					await RenderingServer.frame_post_draw
					await process_frame
					var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var b := im.get_data(); var q := [0, 0, 0]; var tot := [0, 0, 0]
					for y in range(0, h, 2): for x in range(0, w, 2):
						var r := Vector2(x - w * 0.5, y - h * 0.5).length() / h; var j := (y * w + x) * 3
						var on := 0 if b[j] < 40 and b[j + 1] > 215 and b[j + 2] < 40 else 1
						if r < 0.09: q[0] += on; tot[0] += 1
						if r < 0.2: q[1] += on; tot[1] += 1
						q[2] += on; tot[2] += 1
					c += 1
					for k in 3:
						var f: float = 100.0 * q[k] / tot[k]; sum[k] += f
						if f > worst[k]:
							worst[k] = f
							if k == 1: keep = im
			n += 1
			print("VIEW %-12s +%-2s %-7s mid %5.1f %5.1f  near %5.1f %5.1f  all %5.1f %5.1f" % [id, dr, t.st.get("kind"), worst[0], sum[0] / c, worst[1], sum[1] / c, worst[2], sum[2] / c])
			if worst[0] > float(o.limit): bad.append("%s+%s" % [id, dr])
			if o.out != "" and keep: keep.save_png("%s/%s_%s.png" % [o.out, id, dr])
			P.active = null; t.model.root.queue_free()
	print("TOWER VIEW %s: %d checked, blocked: %s" % ["PASS" if bad.is_empty() else "FAIL", n, bad]); quit()
