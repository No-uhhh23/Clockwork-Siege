extends SceneTree
## The golden ram among 400 foes (what a step costs with and without it, its burst included), from a tower's seat, among soldiers and in a lost battle.
## godot --headless --path . --fixed-fps 60 --script tests/ram_hard_test.gd        ->  RAM HARD PASS / FAIL
var fails := 0
var B: Node; var G: Node; var C: Node; var H: Node; var E: Node; var L: Node; var S: Node; var P: Node; var BusN: Node; var T: Node; var W: Node
var out := ""
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func foes(n: int) -> Array:
	var l := []
	for i in n:
		var p = B.paths[i % B.paths.size()]
		var e = E.spawn("kohitsuji", p, p.L * 0.5, 0.0, {"hp_mul": 1e6, "spd_mul": 0.01})
		if e: l.append(e)
	return l
func slay(e: Object) -> void: E.damage(e, 1e12, "blade", C.strike_src(), {})
## the golden ram loses its life at a set pace at most: blow after blow, a second between them. How many it took
func brk(e: Object) -> int:
	var n := 0
	while e.alive and n < 200: e.age += 1.0; n += 1; slay(e)
	return n
func wave(w: int) -> void:   # a wave that waits
	B.wave = w - 1; B.state = "between"; B.next_wave = W.make(1, w); B.start_wave(); B.spawners.clear(); E.clear(); W.siege.wd = {}; foes(1); await fr(2)
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.88); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
	if out != "": root.size = Vector2i(1920, 1080)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	B = root.get_node("Battle"); G = root.get_node("Game"); C = root.get_node("Captain"); H = root.get_node("Hud"); E = root.get_node("Enemies"); W = root.get_node("Waves")
	L = root.get_node("Loot"); S = root.get_node("Save"); P = root.get_node("Possess"); BusN = root.get_node("Bus"); T = root.get_node("Towers")
	for i in 3000:
		await process_frame
		if B.active and B.attract: break
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false; S.settings().tips = false
	S.data.unlocked = 5
	root.get_node("UI").start_battle(1, null)
	for i in 3000:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	if out != "": RenderingServer.render_loop_enabled = false   # drawn only for the pictures
	var R: RefCounted = G.gold_ram; R.on = true; var KD := root.get_node("KsData"); var V: Dictionary = KD.table("vows"); var ids := V.keys(); var plots: Array = root.get_node("World").plots
	B.gate_max = 1e9; B.gate = 1e9
	for i in 8: T.build(plots[i], P.form_path(V[ids[i * 9 + 2]].form))
	await fr(20)
	# 400 foes: the battle step's time over 150 steps, without it, with it, and the step it bursts in
	await wave(5); R._due = -1.0
	for i in 400: var p = B.paths[i % B.paths.size()]; E.spawn("ne", p, p.ext_s * 0.6 + (i % 40) * 1.5, randf_range(-2, 2), {"hp_mul": 1e6})
	await fr(60); B.manual = true; var ms := {}
	for k in ["warm", "off", "on", "off2", "on2"]:
		if k.begins_with("on") and R.e == null: R._earned = 5000.0; R.let_out()
		if k == "off2" and R.e != null: R.e.alive = false
		var a := []
		for i in 150:
			var t0 := Time.get_ticks_usec(); B.step(1.0 / 60.0); a.append((Time.get_ticks_usec() - t0) / 1000.0)
			if R.e != null and R.e.s > R.e.path.L - 60.0: R.e.s = R.e.path.ext_s
			if i % 10 == 0: await process_frame
		a.sort(); ms[k] = [snappedf(a[75], 0.01), snappedf(a[147], 0.01)]
	var t1 := Time.get_ticks_usec(); brk(R.e); var burst := (Time.get_ticks_usec() - t1) / 1000.0
	print("  step ms, middle and worst but two: ", ms, ", its burst %.2f ms" % burst); ok(burst < 4.0, "no hitch as it bursts"); ok(minf(ms.on[0], ms.on2[0]) < minf(ms.off[0], ms.off2[0]) * 1.15 + 0.3, "it costs nothing to speak of")
	B.manual = false
	# from a tower's seat: his own shots break it
	await wave(5); R._earned = 500.0; R.let_out(); var e: Foe = R.e; var t: Object = T.list[0]; var best := 1e9
	for i in B.paths.size():
		for q in range(0, B.paths[i].n, 8):
			for tw in T.list.slice(0, 8):
				var d: float = Vector2(B.paths[i].x[q] - tw.x, B.paths[i].z[q] - tw.z).length()
				if d < best and tw.branch != "A" and q * 0.25 < B.paths[i].L - 45.0: best = d; t = tw; e.path = B.paths[i]; e.s = q * 0.25
	P.enter(t); await fr(40); var b0: int = R.broken; var s0: float = e.s; R._stay = 1e9
	for i in 2400:
		if R.e == null: break
		var c: Vector3 = Vector3(e.x, e.y + 0.9, e.z) - root.get_camera_3d().global_position; P.yaw = atan2(c.x, c.z); P.pitch = asin(c.normalized().y)
		P.fake_input = {"lmb": i % 40 < 30}; e.s = s0; await process_frame
	P.fake_input = null; ok(R.broken == b0 + 1, "from the seat of a %s, %.0f m off: life left %.0f%%" % [t.form, best, 100.0 * maxf(0.0, e.hp) / e.max_hp]); P.exit("foot"); await fr(30)
	# the battle is lost with it out, and begins anew
	await wave(5); R.let_out(); ok(R.e != null, "out again"); B.defeat(); await fr(200); G.start_battle(1); await fr(120); ok(R.e == null and E.list.filter(func(q): return q.id == "golden").is_empty(), "lost with it alive: gone in the next battle")
	print("RAM HARD ", "PASS" if fails == 0 else "FAIL %d" % fails); quit(0 if fails == 0 else 1)
