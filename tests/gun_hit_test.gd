extends SceneTree
## Noah, Dec 30, 2026: a gun's hit "should look like i shot them", nothing burning on the foe or the ground afterwards.
## Every gun the captain carries (musket, miniguns, arquebus, rifles, .50), fired by his own rig at a pinned foe with a second one close by: each hit
## must be drawn (KsHitFx), no fireball (Bus "blast"), no flame particle, no burning foe; a round's splinters must still hurt the foe beside its target.
##   godot --headless --path . --script tests/gun_hit_test.gd [-- --only=bow20]                       (seconds; GUN HIT PASS / FAIL)
## Pictures: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --audio-driver Dummy --path . --script tests/gun_hit_test.gd -- --shots=/tmp/shots --only=bow20 [--foe=komainu]
const DT := 1.0 / 60.0
const GUNS := [["bow", 10], ["bow", 20], ["bow", 30], ["bow", 40], ["spear", 10], ["spear", 20], ["spear", 30], ["spear", 40]]
var blasts := 0

func snap(dir: String, nm: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame; await process_frame
	root.get_texture().get_image().save_png(dir.path_join(nm + ".png"))
	RenderingServer.render_loop_enabled = false

func _init() -> void:
	var only: Array = []; var shots := ""; var kind := "hitsuji"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--foe="): kind = a.substr(6)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var C: Node = root.get_node("Captain"); var E: Node = root.get_node("Enemies"); var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle")
	var S: Node = root.get_node("Save"); var A: Node = root.get_node("Arms"); var F: Node = root.get_node("FX"); var Cb: Node = root.get_node("Combat")
	S.data.story = {"intro": 1, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.settings().intros = false; S.settings().tips = false; S.settings().hints = false
	seed(7)
	G.start_battle(0)
	C.player_input = false; C.set_process(false); G.set_physics_process(false); G.set_process(false)
	F.manual = true
	root.get_node("Bus").on("blast", func(_a = null, _b = null, _c = null): blasts += 1)
	var cam := Camera3D.new(); main.add_child(cam); var close := Camera3D.new(); main.add_child(close); close.fov = 42
	if shots != "":
		root.get_node("Cam").process_mode = Node.PROCESS_MODE_DISABLED; F.k = 1.0
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not F.is_ancestor_of(l): l.visible = false
		root.size = Vector2i(1280, 720); DirAccess.make_dir_recursive_absolute(shots)
		for i in 30: await process_frame
		RenderingServer.render_loop_enabled = false
	A.S()
	for k in A.ORDER: S.data.arms.got[k] = 1
	var bad: Array = []; var n := 0
	for g in GUNS:
		var id: String = g[0] + str(g[1])
		if only.size() and id not in only: continue
		n += 1
		S.data.arms.lv[g[0]] = g[1]; S.data.arms.main = g[0]; A.sync()
		paused = false; E.clear(); Cb.clear(); F.clear()
		var P = B.path_for(0); var s0: float = P.L * 0.45
		var foe = E.spawn(kind, P, s0, 0.0, {"hp_mul": 1e7}); var by = E.spawn("hitsuji", P, s0, 0.45, {"hp_mul": 1e7})
		var pins := [[foe, foe.s, foe.lane0], [by, by.s, by.lane0]]
		G.step_sim(DT)
		var dir := Vector2(foe.tx, foe.tz).normalized() if not is_nan(foe.tx) else Vector2(-foe.x, -foe.z).normalized()
		C.x = foe.x + dir.x * 12.0; C.z = foe.z + dir.y * 12.0; C.y = C.ground_y(C.x, C.z); C.vy = 0.0; C.air = false; C.mvx = 0.0; C.mvz = 0.0; C.act = null; C.mode = "idle"; C.ctl = true
		C.refresh_stats(); KsHitFx.count = 0; blasts = 0
		var flames := 0; var burnt := false; var t := 0.0; var taken := 0; var seen := 0; var quiet_t := 0.0
		var secs := 4.0
		while t < secs + 0.6:
			var c := Vector3(foe.x, foe.y + float(foe.def.center) * foe.scale, foe.z)
			C.cam_yaw = atan2(foe.x - C.x, foe.z - C.z)
			cam.position = Vector3(C.x, C.y + 2.2, C.z); cam.look_at(c); cam.current = true; C.camera = cam; C.aim_dir = -cam.global_basis.z
			C.iframe_t = 1.0; C.hp = C.hp_max
			C.inp.move = Vector2.ZERO; C.inp.aim = true; C.inp.atk = t < secs
			if t == 0.0: C.inp.atk_down = true
			if C.inp.atk: C.inp.atk_held += DT
			if int(t / DT) % 10 == 0: await process_frame   # (KsHitFx looks up the eye once a frame)
			C.step(DT, DT); G.step_sim(DT); F.update(DT)
			for q in pins: q[0].s = q[1]; q[0].lane0 = q[2]; q[0].stun_t = 9.0; q[0].kb_v = 0.0
			paused = false
			OS.delay_msec(4)   # (FX.impact limits a foe's hits by the real clock)
			for e in E.list: e.set_meta("fx_t", -9.0)
			flames = maxi(flames, F.flame.live())
			burnt = burnt or foe.burn_t > 0.0 or by.burn_t > 0.0
			t += DT
			if shots != "":
				var r: float = maxf(0.6, float(foe.def.rad) * foe.scale); var sd := Vector3(-dir.y, 0, dir.x)
				close.look_at_from_position(c + Vector3(dir.x, 0, dir.y) * r * 4.2 + sd * r * 2.4 + Vector3(0, r * 0.9, 0), c); close.current = true
				if KsHitFx.count > seen and taken < 4 and t > 1.2 + taken * 0.5: taken += 1; await snap(shots, "%s_hit%d" % [id, taken]); cam.fov = 30; cam.current = true; await snap(shots, "%s_eye%d" % [id, taken])
				if quiet_t == 0.0 and t > secs + 0.4: quiet_t = t; await snap(shots, "%s_after" % id)
			seen = KsHitFx.count
		# the splinters still thin the crowd: a round bursting beside him hurts him, without a fireball
		var h0: float = by.hp
		Cb.splash({"splash": 1.0, "dmg": 100.0, "splash_frac": 0.35, "dtype": "pierce", "kind": "bullet", "fx": {"quiet": true}, "src": C.src}, by.x + 0.4, by.y + 0.4, by.z, foe)
		var hurt: bool = by.hp < h0
		var ok: bool = KsHitFx.count > 0 and foe.hp < foe.max_hp and blasts == 0 and flames == 0 and not burnt and hurt
		print("  %-8s %-20s %s hits drawn %3d, fireballs %3d, flames %3d, burning %s, foe beside it hurt %s" % [id, C.arms.stage().name, "ok  " if ok else "FAIL", KsHitFx.count, blasts, flames, burnt, hurt])
		if not ok: bad.append(id)
	print("GUN HIT %s: %d guns %s" % ["PASS" if bad.is_empty() and n > 0 else "FAIL", n, bad])
	quit(1 if bad.size() else 0)
