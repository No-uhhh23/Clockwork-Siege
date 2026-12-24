extends SceneTree
## A giant between the eye and the captain dissolves there: pictures of him under each giant (left: not seen through, right: as in the game),
## and what the shader is told (--headless: only that).
##   xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1280x720 --path . --script tests/see_giant_shots.gd -- --out=DIR
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	var out := "/tmp"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var dry := DisplayServer.get_name() == "headless"
	if not dry: RenderingServer.render_loop_enabled = false
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var P := root.get_node("Possess"); var W := root.get_node("World")
	var E := root.get_node("Enemies"); var B := root.get_node("Bosses"); var H := root.get_node("Hud"); var Bt := root.get_node("Battle")
	await fr(10); G.dev_enter(1); await fr(60); G.dev.close(); await fr(20)
	if P.active: P.exit("foot")
	root.get_node("Save").settings().intros = false
	for id in ["nio", "kikkosha", "daidara"]:
		if not E.defs.has(id): print("  no ", id); continue
		var p: Object = Bt.paths[0]
		var e: Object = E.spawn(id, p, p.L * 0.5, 0.0, {"scale": 0.8 if id != "kikkosha" else 0.0, "hp_mul": 40.0, "spd_mul": 0.001}); await fr(4)
		if e == null or B.inst.is_empty(): print("  not a giant: ", id); continue
		var set_him := func() -> void:   # he stands before it and looks away from it, so it is between the eye and him
			C.x = e.x + sin(e.yaw) * 5.0; C.z = e.z + cos(e.yaw) * 5.0; C.y = C.ground_y(C.x, C.z); C.cam_yaw = e.yaw; C.hp = C.hp_max
		for i in 50: set_him.call(); await fr(1)
		var m: ShaderMaterial = B._part_mat(false); var v: Vector4 = m.get_shader_parameter("clear_at")
		ok(v.w == 1.0 and Vector3(v.x, v.y, v.z).distance_to(Vector3(C.x, C.y + 1.1, C.z)) < 0.6, "%s: seen through towards him" % id)
		if not dry:
			await shot(out + "/%s_new.png" % id)
			var sp: Node = C.get_node("SeePast"); sp.set_process(false)
			for own in B._pmat: B._pmat[own].set_shader_parameter("clear_at", Vector4.ZERO)
			await shot(out + "/%s_old.png" % id); sp.set_process(true)
		H.intro.start(e); await fr(30); v = m.get_shader_parameter("clear_at"); ok(v.w == 0.0, "%s: whole in its own close-up" % id); H.intro.finish(); await fr(5)
		E.kill(e)
		if dry or id == "kikkosha": await fr(60); continue
		for i in 9:   # it falls round him, and round the eye
			await fr(28); await shot(out + "/%s_fall%d.png" % [id, i])
	# the castle does the same while he is close to it, and only then
	var Ca := root.get_node("Castle"); var wall: ShaderMaterial = load("res://shaders/ks_castle_holes.tres"); var w := func() -> float: var q: Variant = wall.get_shader_parameter("clear_at"); return q.w if q != null else 0.0
	C.x = Ca.outer_r() + 1.0; C.z = 0.0; C.y = C.ground_y(C.x, C.z); await fr(30); ok(w.call() == 1.0, "at the wall: seen through")
	C.x = Ca.outer_r() + 30.0; C.y = C.ground_y(C.x, C.z); await fr(30); ok(w.call() == 0.0, "out in the field: the castle stands whole")
	C.x = Ca.outer_r() + 1.0; C.y = C.ground_y(C.x, C.z); await fr(30); C.leap_castle(); await fr(90); ok(C.in_castle() and w.call() == 0.0, "and whole in the castle's own view")
	var clear := func() -> float: var q: Variant = wall.get_shader_parameter("clear_in"); return float(q) if q != null else 0.0
	ok(clear.call() == 0.0, "outside no house opens")
	print("SEE GIANT PASS" if fails == 0 else "SEE GIANT FAIL"); quit(fails)
func shot(to: String) -> void:
	RenderingServer.render_loop_enabled = true; await fr(2); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(to); RenderingServer.render_loop_enabled = false
