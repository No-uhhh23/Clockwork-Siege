extends SceneTree
## The sky of every realm, for judging its clouds (Forward+: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/sky_shot.gd -- --maps=0,1,2).
##   --out=DIR  --size=1600x900  --views=up,ahead,over,sun,back   --t=SECONDS (shader time can't be set: this waits)  --cost: what the sky costs to draw, no pictures
## Only the sky and its light are built, not the land: a realm takes a few seconds. One picture per view: DIR/sky<map>_<view>.png

func _init() -> void:
	var o := {"maps": "0,1,2,3,4,10", "out": "shots/sky", "size": "1600x900", "views": "up,ahead,over,sun"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W: Node = root.get_node("World")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	W.process_mode = Node.PROCESS_MODE_DISABLED
	root.get_node("Save").settings().quality = "high"; root.get_node("Perf").apply_settings()
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	RenderingServer.render_loop_enabled = false
	for mi in o.maps.split(","):
		var holder := Node3D.new(); root.add_child(holder); W.build(int(mi), 0, holder)
		for c in W.root.get_children(): if c is GeometryInstance3D: c.visible = false
		var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 62; cam.current = true; cam.position = Vector3(0, 6, 0)
		var s: Vector3 = W.sun.global_basis.z; var yaw := atan2(-s.x, -s.z)
		for v in o.views.split(","):
			var a: Vector2 = {"up": Vector2(0.55, yaw + 1.9), "ahead": Vector2(0.20, yaw + 2.6), "over": Vector2(1.35, yaw + 1.0), "sun": Vector2(asin(s.y) - 0.15, yaw + 0.25), "back": Vector2(0.45, yaw + PI)}[v]
			cam.rotation = Vector3(a.x, a.y, 0)
			for i in 2: await process_frame
			RenderingServer.render_loop_enabled = true
			if "--cost" in OS.get_cmdline_user_args():
				var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var t := []
				for i in 9: await RenderingServer.frame_post_draw; await process_frame; t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				t.sort(); print("SKY COST %s %-6s %.1f ms" % [mi, v, t[4]])
			else:
				await RenderingServer.frame_post_draw; await process_frame; root.get_texture().get_image().save_png(o.out.path_join("sky%s_%s.png" % [mi, v])); print("SKY ", mi, " ", v)
			RenderingServer.render_loop_enabled = false
		cam.current = false   # (the next realm clears this one away)
	quit()
