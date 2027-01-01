extends SceneTree
## The katana's blade lines and the cuts that fly out from them, in a real battle through his own camera:
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --resolution 1280x720 --script tests/blade_film.gd -- --out=/tmp/bl
## --q=medium|high|low (how it is drawn), --form=0..4 (the sword's form), --clicks=8, --gap=14 (steps between clicks), --every=3, --from=, --steps=, --dash (hold and let go instead), --field=, --foes=, --pitch=, --rise=
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
func _init() -> void:
	await process_frame
	var o := { out = "/tmp/bl", form = "4", clicks = "8", gap = "14", every = "3", from = "0", steps = "110", seed = "4", field = "0", foes = "40", back = "9", pitch = "" }
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	seed(int(o.seed))
	RenderingServer.render_loop_enabled = false
	var w := Node3D.new(); root.add_child(w)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var C: Node = root.get_node("Captain"); var G: Node = root.get_node("Game"); var FX: Node = root.get_node("FX")
	root.get_node("Save").settings().quality = o.get("q", "medium"); root.get_node("Perf").apply_settings()   # (Auto would drop to Low in the cloud)
	B.manual = true; B.start(int(o.field)); E.attach(w)
	for n in [G, B, E]: n.set_process(false); n.set_physics_process(false)
	var p: GamePath = B.paths[0]
	var kinds := ["kohitsuji", "hitsuji", "inu", "hitsuji", "usagi"]
	for i in int(o.foes): E.spawn(kinds[i % 5], p, p.L * 0.4 + randf_range(0.0, 14.0), randf_range(-3.0, 3.0), {"grown": true, "hp_mul": float(o.get("hp", "1"))})
	G.step_sim(DT)
	var f: Variant = null
	for e in E.list: if f == null or e.s > f.s: f = e
	var tgt := Vector3(f.x, 0, f.z) if f != null else Vector3(0, 0, 60)
	var dir := (-Vector3(f.tx, 0, f.tz) if f != null and not is_nan(f.tx) else tgt).normalized(); var at := tgt - dir * float(o.back)
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	C.player_input = false; C.set_process(false)
	C.look_from_gear = false; C.spawn(w, at, 3); C.take_control(cam); C.set_look(6)
	var S: Node = root.get_node("Save"); var A: Node = root.get_node("Arms")
	A.S(); S.data.arms.got["blade"] = 1; S.data.arms.main = "blade"; S.data.arms.lv["blade"] = int(o.form) * 10; A.sync(); C.arms.set_main(C, "blade", int(o.form))
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw
	if o.pitch != "": C.cam_pitch = float(o.pitch)
	print("form %d, weapon %s" % [C.arms.stage_idx("blade"), C.rig.weapon_id])
	var shot := 0; var held := 48 if o.has("dash") else 2; var cuts := 0; var flown := 0; var last: Variant = null
	for k in 30 + int(o.steps):
		var I: Dictionary = C.inp; var j := k - 30
		var n := 0 if o.has("dash") else maxi(0, j) / int(o.gap)
		var q := j - n * int(o.gap)
		I.atk_down = j >= 0 and q == 0 and n < int(o.clicks); I.atk = j >= 0 and q < held and n < int(o.clicks); I.atk_held = q * DT if I.atk else 0.0
		var dt := DT
		if G.hit_stop_t > 0.0: G.hit_stop_t -= DT; dt = 0.0
		C.step(dt, DT); G.step_sim(dt); FX.update(dt)
		if C.act != null and not is_same(C.act, last) and C.act.kind == "cut": cuts += 1; last = C.act
		flown = maxi(flown, C.art.waves.size())
		var K: Node = root.get_node("Cam")
		if K.has_method("step"): K.step(DT)
		if o.has("nofilm") or j < int(o.from) or j % int(o.every): continue
		E.render()
		RenderingServer.render_loop_enabled = true   # needs --fixed-fps
		await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % shot), 0.92); shot += 1
	print("FILMED %d, cuts %d, most waves at once %d, kills %d" % [shot, cuts, flown, C.kills])
	quit()
