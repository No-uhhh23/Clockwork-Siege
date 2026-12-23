extends SceneTree
## The dares (scripts/game/dares.gd, scripts/hud/dare_hud.gd) in a real battle; with a window it also takes pictures (--out=).
## godot --headless --path . --fixed-fps 60 --script tests/dares_test.gd        ->  DARES PASS / FAIL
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
func wave(w: int) -> void:   # a wave that waits
	B.wave = w - 1; B.state = "between"; B.next_wave = W.make(1, w); B.start_wave(); B.spawners.clear(); E.clear(); W.siege.wd = {}; foes(1); await fr(2)
func set_dare(id: String, w: int, n: int) -> void:
	var D: RefCounted = G.dares; D._drop(); D.done = false; D.id = id; D._wave = w; D.need = n; D.pay = 25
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
	var D: RefCounted = G.dares
	# what is offered, and when
	D._offer(3); ok(D.id == "", "none before wave 4")
	D._offer(5); ok(D.id == "", "none on odd waves")
	var plots: Array = root.get_node("World").plots
	D._next = 0; D._offer(6); ok(D.id == "plunge" or D.id == "parry" or D.id == "great", "no tower dare without a tower: %s" % D.id)
	var ids: Array = root.get_node("KsData").table("vows").keys() if root.get_node("KsData").table("vows") is Dictionary else []
	for i in 3: T.build(plots[i], P.form_path(root.get_node("KsData").table("vows")[ids[i * 9]].form))
	await fr(30)
	print("  towers: ", D._towers())
	var seen := {}
	for w in range(4, 51, 2): B.next_wave = W.make(1, w); D._offer(w, 300.0); seen[D.id] = seen.get(D.id, 0) + 1; if D.id != "": ok(D.pay >= 20 and D.need > 0, "w%d %s, +%d" % [w, D.text(), D.pay])
	ok(seen.size() >= 3 and not seen.has(""), "they change: %s" % seen)
	# on foot: the plunge
	await wave(6); set_dare("plunge", 6, 2); var g0: float = L.gold
	slay(foes(1)[0]); ok(D.have == 0, "a cut on the ground does not count")
	C.act = {"kind": "plunge", "t": 0.0, "player": true, "y0": 2.0}
	slay(foes(1)[0]); await fr(3); ok(D.have == 1 and not D.done, "a landing does: %d/%d" % [D.have, D.need])
	ok(H.dare.visible, "shown under the strip"); await shot("half")
	C.act = {"kind": "plunge", "t": 0.0, "player": true, "y0": 2.0}
	slay(foes(1)[0]); ok(D.done and L.gold >= g0 + 25, "done, and paid (+%.0f)" % (L.gold - g0)); await fr(3); await shot("done")
	var g1: float = L.gold; C.act = {"kind": "plunge", "t": 0.0, "player": true, "y0": 2.0}; D._step(); ok(L.gold == g1, "paid once")
	var ms := Time.get_ticks_msec()
	while H.dare.visible and Time.get_ticks_msec() - ms < 15000: await process_frame
	ok(not H.dare.visible, "then it leaves")
	set_dare("parry", 6, 3); for i in 3: BusN.emit("captainParry", null)
	ok(D.done, "three parries")
	set_dare("parry", 8, 3); BusN.emit("captainParry", null); ok(D.have == 0, "not before its wave")
	# a real jump attack among this wave's foes
	set_dare("plunge", 6, 9); var hp: Array = []; var at := Vector3(C.x, C.y, C.z); var six: Array = []
	for i in 6: six.append(E.spawn("kohitsuji", B.paths[0], B.paths[0].L * 0.5 + i * 0.4, 0.0, {"spd_mul": 0.01}))
	await fr(20); for e in six: hp.append(roundi(e.hp))
	C.act = null; C.x = six[2].x; C.z = six[2].z; C.y = six[2].y + 4.0; C.air = true; C.vy = 0.0; C.start_plunge(); await fr(40)
	ok(D.have > 0, "a real jump attack with the first weapon breaks %d of 6 (hp %s)" % [D.have, hp]); C.act = null; C.x = at.x; C.z = at.z; C.y = at.y
	# a giant
	set_dare("great", 6, 1); slay(foes(1)[0]); ok(not D.done, "a sheep is no giant")
	for own in [0.1, 0.3]:   # a giant that a tower finishes
		set_dare("great", 6, 1); var big = E.spawn("kohitsuji", B.paths[0], B.paths[0].L * 0.5, 0.0, {"hp_mul": 1000.0, "spd_mul": 0.01, "brute": true, "titan": true, "scale": 3.0})
		var h0: float = big.hp; var tries := 0
		while h0 - big.hp < h0 * own and tries < 900: tries += 1; E.damage(big, h0 * 0.02, "blade", C.strike_src(), {}); await process_frame
		var mine: float = 100.0 * (h0 - big.hp) / h0; tries = 0
		while big.alive and tries < 900: tries += 1; E.damage(big, 1e9, "blade", null, {}); await process_frame
		ok(D.done == (own > 0.25) and not big.alive, "he took %.0f%% of a giant, a tower the rest: %s" % [mine, "counts" if D.done else "does not count"])
	# from towers
	var tw: Array = T.list.filter(func(t): return t.get("form"))
	if tw.size() >= 2:
		set_dare("hop", 6, 2)
		P.enter(tw[0]); await fr(20); P.on_kill(foes(1)[0]); P.on_kill(foes(1)[0]); ok(D.have == 1, "one tower counts once")
		await fr(3); ok(H.dare.visible, "shown in a tower too"); await shot("tower")
		P.enter(tw[1]); await fr(5); P.on_kill(foes(1)[0]); ok(D.done, "the second tower does it")
		set_dare("seat", 6, 2); P.on_kill(foes(1)[0]); ok(D.have == 1, "from inside a tower"); P.exit()
		slay(foes(1)[0]); ok(D.have == 1, "on foot does not count")
	else: ok(false, "no towers to test with")
	set_dare("parry", 6, 3); BusN.emit("waveClear", 6); ok(D.id == "" and D.have == 0, "left undone, it just goes")
	print("DARES PASS" if fails == 0 else "DARES FAIL (%d)" % fails); quit(1 if fails else 0)
