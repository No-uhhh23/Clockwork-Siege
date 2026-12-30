extends SceneTree
## The axe in a real battle, through his own camera, a picture every 2 frames (hit pauses included, as Game does them):
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --resolution 800x450 --script tests/axe_battle_film.gd -- --out=/tmp/ab [--form=1] [--secs=5] [--throw]
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
func _init() -> void:
	await process_frame
	var o := { out = "/tmp/ab", form = "1", secs = "5", seed = "4" }
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	seed(int(o.seed))
	var w := Node3D.new(); root.add_child(w)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var C: Node = root.get_node("Captain"); var G: Node = root.get_node("Game")
	B.manual = true; B.start(0); E.attach(w)
	for n in [G, B, E]: n.set_process(false); n.set_physics_process(false)
	var p: GamePath = B.paths[0]
	var kinds := ["kohitsuji", "hitsuji", "inu", "hitsuji", "usagi"]
	for i in 70: E.spawn(kinds[i % 5], p, p.ext_s + randf_range(10.0, 34.0), randf_range(-2.6, 2.6), {"grown": true})
	for k in 60: B.step(1.0 / 30.0)
	var f: Variant = E.nearest_n(0, 0, 400, 1)
	var tgt: Vector3 = Vector3(f[0].x, 0, f[0].z)
	var dir := tgt.normalized(); var at := tgt - dir * 7.0
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	C.player_input = false; C.set_process(false)
	C.look_from_gear = false; C.spawn(w, at, 3); C.take_control(cam); C.set_look(6); C.arms.set_main(C, "axe", int(o.form))
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw
	var shot := 0; var t0 := Time.get_ticks_msec()
	for k in int(float(o.secs) * 60.0) + 30:
		if k == 30 and o.has("throw"): C.inp.aim_down = true
		elif k >= 30 and k % 6 == 0: C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
		var dt := DT
		if G.hit_stop_t > 0.0: G.hit_stop_t -= DT; dt = 0.0
		C.step(dt, DT); B.step(dt); C.inp.atk = false; C.inp.atk_down = false; C.inp.aim_down = false
		var K: Node = root.get_node("Cam")
		if K.has_method("step"): K.step(DT)
		if k < 24 or k % 2: continue
		E.render()
		RenderingServer.render_loop_enabled = true   # needs --fixed-fps
		await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % shot), 0.92); shot += 1
	print("FILMED %d in %d ms, kills %d" % [shot, Time.get_ticks_msec() - t0, C.kills])
	quit()
