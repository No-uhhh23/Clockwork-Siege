extends SceneTree
## The golden ram (scripts/game/gold_ram.gd) in a real battle; with a window it also takes pictures (--out=).
## godot --headless --path . --fixed-fps 60 --script tests/ram_test.gd        ->  RAM PASS / FAIL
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
	while e.alive and n < 200: e.age += 1.0; n += 1; slay(e); await process_frame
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
	var R: RefCounted = G.gold_ram; R.on = true
	B.gate_max = 1e7; B.gate = 1e7
	# when it comes
	var on := range(1, 51).filter(func(w): return R._wave(w)); ok(on[0] == 5 and on.all(func(w): return w % 2 == 1 and w < 50), "waves %s" % [on])
	await wave(4); ok(R._due < 0.0, "none in wave 4")
	var plots: Array = root.get_node("World").plots; var KD := root.get_node("KsData"); var V: Dictionary = KD.table("vows"); var ids := V.keys()
	for i in 6: T.build(plots[i], P.form_path(V[ids[i * 9]].form))
	# every road, at x1 and x3: it runs to the end, slips away, harms nothing, and the wave does not wait for it
	var roads: int = B.paths.size(); var n := 0
	for sp in [1.0, 3.0]:
		G.speed = sp
		for i in ([0, roads / 2] if sp == 1.0 else range(0, roads, maxi(1, roads / 4))):
			await wave(5); R._earned = 500.0; R._due = -1.0; var b0: float = B.stats.batter; var s0: int = R.slipped; var g0: float = L.gold; var h0: float = B.hearts; var hits := 0.0
			C.x = 200.0; R.let_out(); var e: Foe = R.e; if e == null: ok(false, "none came out"); continue
			if e.path != B.paths[i]: e.path = B.paths[i]; e.s = maxf(0.0, B.paths[i].ext_s - R.BACK)
			var t := 0.0; var off := 0.0; var o := GamePath.Out.new(); var hp0 := e.hp; var tgt := 0; var vmax := 0.0; var turns := 0; var d0: float = R.dir; var wrong := 0.0
			while R.e == e and t < 90.0:
				await process_frame; t += sp / 60.0
				if R.e == null: break
				if t < 0.2: continue
				vmax = maxf(vmax, absf(R.v))
				if R.dir != d0: turns += 1; d0 = R.dir; wrong = 0.0
				wrong += sp / 60.0
				if wrong > 1.5 and absf(FoeMath.ang_diff(e.yaw, atan2(e.tx * R.dir, e.tz * R.dir))) > 1.2: ok(false, "it looks where it drives: %.2f rad off at %.0f of %.0f m, v %.1f, dir %.0f, reel %.1f" % [FoeMath.ang_diff(e.yaw, atan2(e.tx * R.dir, e.tz * R.dir)), e.s, e.path.L, R.v, R.dir, R._reel]); wrong = -1e9
				e.path.at(e.s, e.lane, o); off = maxf(off, Vector2(e.x - o.x, e.z - o.z).length())
				for q in T.list: if q.target == e: tgt += 1
			var left: float = Vector2(e.x, e.z).length(); n += 1
			ok(R.slipped == s0 + 1 and B.stats.batter == b0 and B.hearts == h0, "x%d road %d: gone after %.0f s, %.0f m from the middle, life %d%%, off the road %.1f m, aimed at %d, coins %+.0f" % [sp, i, t, left, 100 * e.hp / hp0, off, tgt, L.gold - g0]); ok(tgt == 0, "no tower turned to it"); ok(vmax > 11.0 and turns >= 3 and t > 40.0, "up and down: %d turns, %.0f m/s" % [turns, vmax]); ok(off < 6.0, "stayed on the road")
	G.speed = 1.0
	# the wave ends while it is out; it runs on into the break and may be broken there
	await wave(5); R._earned = 500.0; R.let_out(); var r: Foe = R.e; for q in E.list.duplicate(): if q != r: slay(q)
	await fr(90); ok(B.state == "between" and r.alive and R.e == r, "the wave is over, it runs on: %s" % B.state)
	ok(R.pay >= 40, "it carries %d" % R.pay); var g1: float = L.gold; var b1: int = R.broken; slay(r); ok(r.alive and r.hp > 0.85 * r.max_hp, "one blow does not break it, however hard: %d%% left" % (100 * r.hp / r.max_hp)); var nb: int = await brk(r); ok(nb >= 10, "%d such blows, a second apart" % nb); ok(R._spilt == 3, "three spills"); ok(R.broken == b1 + 1 and R.e == null, "it bursts"); C.x = r.x; C.z = r.z; await fr(500); ok(L.gold - g1 >= R.pay * 0.9, "%d coins home: %+.0f of %d" % [R.COINS, L.gold - g1, R.pay])
	slay(r); ok(R.broken == b1 + 1, "only once")
	# by itself, 8 s into the wave, and never a second one
	await wave(5); ok(R._due > 0.0 and R.e == null, "on its way"); await fr(500); ok(R.e != null, "there it is"); R.let_out(); ok(E.list.filter(func(q): return q.id == "golden").size() == 1, "only one")
	# he cannot be pinned by it, and it goes when the battle does
	C.x = R.e.x; C.z = R.e.z; await fr(30); ok(R.e == null or R.e.blocker == null, "not pinned")
	if R.e == null: R.let_out()
	G.to_title(); await fr(60); ok(not Engine.is_editor_hint(), "left with it alive")
	for i in 3000:
		await process_frame
		if B.active and B.attract: break
	root.get_node("UI").start_battle(0, null)
	for i in 3000:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	ok(R.e == null, "a new battle begins without it")
	print("RAM ", "PASS" if fails == 0 else "FAIL %d" % fails); quit(0 if fails == 0 else 1)
