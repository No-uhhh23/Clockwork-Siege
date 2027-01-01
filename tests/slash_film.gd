extends SceneTree
## The held dash slash (the iai draw) in a real battle, through his own camera, a picture every --every frames:
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --resolution 1280x720 --script tests/slash_film.gd -- --out=/tmp/sl
## --form=1..4 (the sword's form), --field=0..11, --foes=N, --every=2, --secs=1.3 (from letting go), --from=frames to skip after it, --back=20 (m to the first foes), --hold=0.8 (s held), --hill=up|down|side
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
func _init() -> void:
	await process_frame
	var o := { out = "/tmp/sl", form = "1", secs = "1.3", seed = "4", field = "0", foes = "50", every = "2", back = "12", hold = "0.8", pitch = "", from = "0" }
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	seed(int(o.seed))
	RenderingServer.render_loop_enabled = false
	var w := Node3D.new(); root.add_child(w)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var C: Node = root.get_node("Captain"); var G: Node = root.get_node("Game"); var FX: Node = root.get_node("FX")
	B.manual = true; B.start(int(o.field)); E.attach(w)
	for n in [G, B, E]: n.set_process(false); n.set_physics_process(false)
	var p: GamePath = B.paths[0]
	var kinds := ["kohitsuji", "hitsuji", "inu", "hitsuji", "usagi"]
	for i in int(o.foes): E.spawn(kinds[i % 5], p, p.L * 0.4 + randf_range(0.0, 14.0), randf_range(-3.0, 3.0), {"grown": true})
	G.step_sim(DT)
	var f: Variant = null
	for e in E.list: if f == null or e.s > f.s: f = e
	var tgt := Vector3(f.x, 0, f.z) if f != null else Vector3(0, 0, 60)
	var dir := (-Vector3(f.tx, 0, f.tz) if f != null and not is_nan(f.tx) else tgt).normalized(); var at := tgt - dir * float(o.back)
	if o.has("hill"):   # the steepest climb (--hill=up), fall (down) or side slope (side) within 90 m, no foes in the way
		var best := -1.0; var H := func(a: Vector2) -> float: return C.ground_y(a.x, a.y)
		for i in 4000:
			var q := Vector2.from_angle(randf() * TAU) * randf_range(45.0, 95.0); var v := Vector2.from_angle(randf() * TAU); var n := v.orthogonal()
			var k: float = (H.call(q + v * 18.0) - H.call(q)) * (1.0 if o.hill == "up" else -1.0) if o.hill != "side" else absf(H.call(q + v * 9.0 + n * 7.0) - H.call(q + v * 9.0 - n * 7.0))
			if k > best and k < 9.0: best = k; at = Vector3(q.x, 0, q.y); dir = Vector3(v.x, 0, v.y)
		print("hill %s %.1f m at %s" % [o.hill, best, at])
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	C.player_input = false; C.set_process(false)
	C.look_from_gear = false; C.spawn(w, at, 3); C.take_control(cam); C.set_look(6)
	var lv := int(o.form) * 5
	C.arms.lv["blade"] = lv; C.arms.set_main(C, "blade", int(o.form))
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw
	if o.pitch != "": C.cam_pitch = float(o.pitch)
	print("form %d stage %d katana_k %.2f lv %.1f weapon %s" % [int(o.form), C.arms.stage_idx("blade"), C.art.katana_k(), C.arms.lv_e("blade"), C.rig.weapon_id])
	var shot := 0; var t0 := Time.get_ticks_msec()
	var held := int(float(o.hold) * 60.0)
	for k in 30 + held + int(float(o.secs) * 60.0):
		var I: Dictionary = C.inp
		I.atk_down = k == 30; I.atk = k >= 30 and k < 30 + held; I.atk_held = (k - 30) * DT if I.atk else 0.0
		var dt := DT
		if G.hit_stop_t > 0.0: G.hit_stop_t -= DT; dt = 0.0
		C.step(dt, DT); G.step_sim(dt); FX.update(dt)
		var K: Node = root.get_node("Cam")
		if K.has_method("step"): K.step(DT)
		if o.has("nofilm") or k < 30 + held + int(o.from) or (k - held) % int(o.every): continue
		E.render()
		RenderingServer.render_loop_enabled = true   # needs --fixed-fps
		await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % shot), 0.92); shot += 1
	print("FILMED %d in %d ms, kills %d" % [shot, Time.get_ticks_msec() - t0, C.kills])
	quit()
