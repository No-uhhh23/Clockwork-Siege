extends SceneTree
## An automaton he drives, fighting in a real battle, through his own camera (or --cam=side), a picture every --every frames:
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --resolution 1280x720 --script tests/auto_film.gd -- --out=/tmp/af --auto=pike@3
## --do=combo|whirl|stomp|special|charge, --aim, --field=0..11, --foes=N, --every=2, --secs=2.2, --back=4 (m to the first foes), --tough=8 (their life), --stat (numbers, no pictures), --part=0/2 (half the pictures: two runs side by side)
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
func _init() -> void:
	await process_frame
	var o := { out = "/tmp/sl", auto = "pike@3", do = "combo", secs = "2.2", seed = "4", field = "0", foes = "50", every = "2", back = "4", pitch = "", part = "0/1", tough = "8", cam = "game" }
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
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	C.player_input = false; C.set_process(false)
	C.look_from_gear = false; C.spawn(w, at, 3); C.take_control(cam); C.set_look(6)
	C.set_pilot(str(o.auto).get_slice("@", 0), int(str(o.auto).get_slice("@", 1)))
	root.get_node("Arms").S(); var S: Node = root.get_node("Save"); S.data.arms.got["blade"] = 1; S.data.arms.lv["blade"] = 40; S.data.arms.main = "blade"; root.get_node("Arms").sync()
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw
	if o.pitch != "": C.cam_pitch = float(o.pitch)
	for e in E.list: e.hp *= float(o.tough); e.max_hp *= float(o.tough)
	var eye: Camera3D
	if o.cam == "side": eye = Camera3D.new(); eye.fov = 50; w.add_child(eye); eye.current = true
	var shot := 0; var t0 := Time.get_ticks_msec()
	for k in 30 + int(float(o.secs) * 60.0):
		var I: Dictionary = C.inp
		var gun: bool = not C.pilot.A.get("melee", false)
		I.atk = false; I.atk_down = false; I.aim = o.has("aim")
		if str(o.do) == "combo":
			if gun: I.atk = k >= 30; I.atk_down = k == 30; I.atk_held = (k - 30) * DT
			else: I.atk_down = k >= 30 and k % 8 == 0; I.atk = I.atk_down; I.atk_held = 0.0
		elif k == 30:
			match str(o.do):
				"whirl", "stomp": C.start_pilot_move(C.pilot.st[o.do])
				"special": C.pa.special()
				"charge": I.dodge = true
		var dt := DT
		if G.hit_stop_t > 0.0: G.hit_stop_t -= DT; dt = 0.0
		C.step(dt, DT); G.step_sim(dt); FX.update(dt)
		var K: Node = root.get_node("Cam")
		if K.has_method("step"): K.step(DT)
		if o.has("stat") or k < 30 or k % int(o.every): continue
		shot += 1
		if (shot - 1) * int(str(o.part).get_slice("/", 1)) / maxi(1, int(float(o.secs) * 60.0) / int(o.every)) != int(str(o.part).get_slice("/", 0)): continue
		if eye: eye.position = Vector3(C.x, C.y + 2.2, C.z) + Vector3(dir.z, 0.1, -dir.x) * 8.0 - dir * 2.0; eye.look_at(Vector3(C.x, C.y + 1.6, C.z) + dir)
		E.render()
		RenderingServer.render_loop_enabled = true   # needs --fixed-fps
		await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % (shot - 1)), 0.92)
	print(o.auto)
	print("FILMED %d in %d ms, kills %d" % [shot, Time.get_ticks_msec() - t0, C.kills])
	quit()
