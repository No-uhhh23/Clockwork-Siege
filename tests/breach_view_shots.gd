extends SceneTree
## The captain fighting inside the castle wall (a breach), seen from four sides at two heights: the houses the eye stands in dissolve.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 960x540 --path . --script tests/breach_view_shots.gd -- --out=DIR [--stage=21] [--old]
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	var dir := "/tmp/bv"; var stage := 21; var old := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): dir = a.substr(6)
		if a.begins_with("--stage="): stage = int(a.substr(8))
		if a == "--old": old = true
	DirAccess.make_dir_recursive_absolute(dir)
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); RenderingServer.render_loop_enabled = false; await fr(10)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var Ca := root.get_node("Castle"); var P := root.get_node("Possess"); var B := root.get_node("Battle")
	G.dev_enter(1); await fr(40); G.dev.close(); Ca.castle_stage(stage); await fr(90)
	if P.active: P.exit("foot")
	var Wl := root.get_node("Walls"); var n := 0
	for side in 4:
		for inner in [1.5, 5.0]:
			var sg: Dictionary = Wl.segs[(1 + side * 2) % Wl.segs.size()]; var a: float = PI / 2.0 - sg.a; var r: float = Ca.wall_r() - inner
			if not sg.hole: Wl.open(sg); await fr(60)
			C.ctl = true; C.cam_yaw = a + (PI if side % 2 else 0.6); C.cam_pitch = 0.15
			for i in 45:
				C.mode = "idle"; C.x = sin(a) * r; C.z = cos(a) * r; C.y = C.floor_at(C.x, C.z); await fr(1)
				if old: C.get_node("SeePast").inside = 0.0
			RenderingServer.render_loop_enabled = true
			for i in 2: C.x = sin(a) * r; C.z = cos(a) * r; await fr(1)
			root.get_texture().get_image().save_png("%s/%d.png" % [dir, n]); RenderingServer.render_loop_enabled = false
			print("VIEW %d side %d, %.1f m inside, r now %.1f of %.1f, inside %.2f, in_castle %s" % [n, side, inner, Vector2(C.x, C.z).length(), Ca.wall_r(), C.get_node("SeePast").inside, C.in_castle()]); n += 1
	quit()
