extends SceneTree
## The spike ring outside the castle's wall, close. Run (cloud):
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --rendering-driver vulkan --path . --script tests/spikes_shot.gd -- [--out=shots]
## [--name=new] [--map=N] [--grades=0,1,2,3,4] [--wall=1] (the wall's material) [--stage=20] [--views=stand,close,side,far] [--tier=high] [--ward=0..10] (the spirit ward) [--size=1280x720]
func _init() -> void:
	await process_frame
	var o := {"out": "shots", "name": "new", "map": "0", "grades": "0,1,2,3,4", "wall": "1", "stage": "20", "views": "stand", "tier": "high", "size": "1280x720", "ward": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(o.out)
	root.get_node("Save").settings().quality = o.tier
	root.get_node("Perf").apply_settings()
	root.get_node("FX").manual = true
	root.get_node("World").build(int(o.map))
	var W: Node = root.get_node("World")
	var C: Node = root.get_node("Castle")
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 55; cam.far = 2000; cam.current = true
	var sz: PackedStringArray = String(o.size).split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	root.disable_3d = true
	for gs: String in String(o.grades).split(","):
		C.castle_stage(int(o.stage), {"walls": 8 + int(o.wall), "stakes": 8 + int(gs), "cannon": 3}, "gun")
		if int(o.ward) > 0: C.P.asc = {"ward": int(o.ward)}; C.sync_asc()
		var r: float = C.outer_r()
		for v: String in String(o.views).split(","):
			var at := func(ang: float, rad: float, up: float) -> Vector3:
				var p := Vector3(cos(ang) * rad, 0, sin(ang) * rad)
				p.y = W.ground_y(p.x, p.z) + up
				return p
			match v:
				"stand": cam.look_at_from_position(at.call(0.95, r + 6.5, 2.3), at.call(0.72, r + 0.6, 0.9))
				"close": cam.look_at_from_position(at.call(0.86, r + 3.4, 1.5), at.call(0.76, r + 0.7, 0.6))
				"side": cam.look_at_from_position(at.call(0.98, r + 1.9, 1.1), at.call(0.7, r + 0.9, 0.6))
				"top": cam.look_at_from_position(at.call(0.8, r + 3.0, 5.0), at.call(0.75, r + 0.6, 0.0))
				"ward": cam.look_at_from_position(at.call(0.75, r + 8.0, 6.0), at.call(0.75, r + 2.6, 0.9))
				"line": cam.look_at_from_position(at.call(0.95, r + 3.3, 2.2), at.call(0.6, r + 3.2, 1.0))
				"far": cam.look_at_from_position(at.call(0.95, r + 24.0, 9.0), at.call(0.75, r, 1.0))
			for k in 3: await process_frame
			root.disable_3d = false   # (software Vulkan takes seconds a picture: 3D is drawn only for the two frames that are kept)
			for k in 2: await process_frame
			print("DRAWN %s g%s: %dk triangles, shadows %dk, %d draws" % [v, gs, root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
			root.get_texture().get_image().save_png("%s/%s_%s_g%s.png" % [o.out, o.name, v, gs])
			root.disable_3d = true
	quit()
