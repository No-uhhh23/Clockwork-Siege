extends SceneTree
## Noah, Dec 31, 2026: the Fire-Pot Mortar (sling line, level 30) needs "more splash damage / a wider area of effect".
## One pot lobbed by the captain's own rig at a foe with others pinned 1-8 m to its side: who is hurt and set alight must match the blast that is drawn
## (Bus "blast", the size FX.explosion and the ground's burn mark get), it must reach 5 m, and stay narrower than the Dragon Launchers' after it.
##   godot --headless --fixed-fps 60 --path . --script tests/firepot_test.gd [-- --splash=3.6]        (seconds; FIREPOT PASS / FAIL)
## Pictures: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --audio-driver Dummy --path . --script tests/firepot_test.gd -- --shots=/tmp/shots [--splash=3.6]
const DT := 1.0 / 60.0
const SIDE := [0.0, 1.5, 3.0, 4.0, 5.0, 6.5, 8.0]
var burst := []   # [at, r, kind]

func snap(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame; await process_frame
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false

func _init() -> void:
	var shots := ""; var want := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--splash="): want = float(a.substr(9))
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var C: Node = root.get_node("Captain"); var E: Node = root.get_node("Enemies"); var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle")
	var S: Node = root.get_node("Save"); var A: Node = root.get_node("Arms"); var F: Node = root.get_node("FX"); var Cb: Node = root.get_node("Combat")
	S.data.story = {"intro": 1, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.settings().intros = false; S.settings().tips = false; S.settings().hints = false
	var St: Array = A.PATHS.sling.stages
	if want > 0.0: St[3].splash = want
	seed(7)
	G.start_battle(0)
	C.player_input = false; C.set_process(false); G.set_physics_process(false); G.set_process(false)
	F.manual = true
	root.get_node("Bus").on("blast", func(at = null, r = null, k = null): burst.append([at, r, k]))
	var cam := Camera3D.new(); main.add_child(cam); var view := Camera3D.new(); main.add_child(view); view.fov = 50
	if shots != "":
		root.get_node("Cam").process_mode = Node.PROCESS_MODE_DISABLED; F.k = 1.0
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not F.is_ancestor_of(l): l.visible = false
		root.size = Vector2i(1280, 720); DirAccess.make_dir_recursive_absolute(shots)
		for i in 30: await process_frame
		RenderingServer.render_loop_enabled = false
	root.get_node("Perf").tier = "high"   # (the cloud counts as a lite machine, which skips a third of the ground marks)
	A.S(); S.data.arms.got.sling = 1; S.data.arms.lv.sling = 30; S.data.arms.main = "sling"; A.sync()
	E.clear(); Cb.clear(); F.clear(); burst.clear()
	var P = B.path_for(0); var s0: float = P.L * 0.45
	var foes := []
	for d in SIDE: foes.append(E.spawn("hitsuji", P, s0 - d, 0.0, {"hp_mul": 1e7}))
	G.step_sim(DT)
	var foe = foes[0]
	var dir := Vector2(foe.tx, foe.tz).normalized() if not is_nan(foe.tx) else Vector2(-foe.x, -foe.z).normalized()
	C.x = foe.x + dir.x * 16.0; C.z = foe.z + dir.y * 16.0; C.y = C.ground_y(C.x, C.z); C.vy = 0.0; C.air = false; C.mvx = 0.0; C.mvz = 0.0; C.act = null; C.mode = "idle"; C.ctl = true
	C.refresh_stats()
	var RS: Dictionary = C.arms.ranged_stats()
	var t := 0.0; var after := 0.0; var pics := [0.05, 0.15, 0.35, 0.8, 1.6]; var fired := false
	var hurt := {}
	while t < 8.0 and after < 2.0:
		var c := Vector3(foe.x, foe.y + float(foe.def.center) * foe.scale, foe.z)
		C.cam_yaw = atan2(foe.x - C.x, foe.z - C.z)
		cam.position = Vector3(C.x, C.y + 2.2, C.z); cam.look_at(c); C.camera = cam; C.aim_dir = -cam.global_basis.z
		C.iframe_t = 1.0; C.hp = C.hp_max; C.inp.move = Vector2.ZERO; C.inp.aim = true
		fired = fired or C.arms.shots > 0 or burst.size() > 0
		C.inp.atk = t > 0.5 and not fired; C.inp.atk_down = C.inp.atk and not fired
		C.step(DT, DT); G.step_sim(DT); F.update(DT)
		for i in foes.size(): foes[i].s = s0 - SIDE[i]; foes[i].lane0 = 0.0; foes[i].stun_t = 9.0; foes[i].kb_v = 0.0
		paused = false
		if burst.size() == 1 and hurt.is_empty():
			var at: Vector3 = burst[0][0]
			for i in foes.size(): hurt[i] = [Vector2(foes[i].x - at.x, foes[i].z - at.z).length(), foes[i].max_hp - foes[i].hp, foes[i].burn_t > 0.0]
		if burst.size(): after += DT
		t += DT
		if shots != "" and burst.size() and pics.size() and after >= pics[0]:
			var g := Vector3(foe.x, foe.y, foe.z)
			view.look_at_from_position(g + Vector3(-dir.y, 0, dir.x) * -11.0 + Vector3(dir.x, 0, dir.y) * 9.0 + Vector3(0, 11, 0), g); view.current = true
			await snap(shots.path_join("pot_%.1f_%03d.png" % [RS.splash, roundi(pics[0] * 100)]))
			pics.pop_front()
	var bad := []; var Gr: Node = root.get_node("Ground"); var scorch := 0.0
	for j in Gr.n: if burst.size() and Vector2(Gr.buf[j * 16] - burst[0][0].x, Gr.buf[j * 16 + 2] - burst[0][0].z).length() < 0.5: scorch = maxf(scorch, Gr.buf[j * 16 + 3])
	if burst.is_empty(): bad.append("no burst")
	else:
		var r: float = burst[0][1]
		print("  %s: damage %.0f, blast %.2f m drawn, %.2f m in his stats, kind %s, %d bursts" % [C.arms.stage().name, C.dmg_base * RS.dmg, r, RS.splash, burst[0][2], burst.size()])
		if absf(r - RS.splash) > 0.01: bad.append("drawn size")
		print("  burn mark %.1f m across, burst %.1f m over the ground" % [scorch, burst[0][0].y - KsU.ground_y(burst[0][0].x, burst[0][0].z)])
		if scorch < r * 1.5: bad.append("burn mark too small")
		if burst[0][2] != "fire": bad.append("not a fire burst")
		var far := 0.0
		for i in hurt:
			var h: Array = hurt[i]
			print("    foe %.1f m from the burst: %5.1f%% of the damage, burning %s" % [h[0], 100.0 * h[1] / (C.dmg_base * RS.dmg), h[2]])
			if h[1] > 0.0: far = maxf(far, h[0])
			if h[0] < r - 0.1 and (h[1] <= 0.0 or not h[2]): bad.append("missed at %.1f m" % h[0])
			if h[0] > r + 1.5 and h[1] > 0.0: bad.append("hurt outside at %.1f m" % h[0])   # (a foe's own body counts)
		if r < 5.0 or far < 4.0: bad.append("too narrow: blast %.1f m, reached %.1f m" % [r, far])
	if St[3].splash >= St[4].splash: bad.append("wider than the Dragon Launchers")
	print("FIREPOT %s %s" % ["PASS" if bad.is_empty() else "FAIL", bad])
	quit(1 if bad.size() else 0)
