extends SceneTree
## Game.swarm: the swarm comes, is sized and paid, its foes and hunters leave the road for him, ram him, claw at his tower and find the road again.
## godot --headless --path . --fixed-fps 60 --script tests/swarm_test.gd        ->  SWARM PASS / FAIL
## Pictures: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . --fixed-fps 60 --script tests/swarm_test.gd -- --out=DIR [--map=3]
var fails := 0
var B: Node; var C: Node; var E: Node; var G: Node; var P: Node; var W: Node; var S: Node; var Sw: RefCounted; var bus: Node; var out := ""; var map := 3
var told := {}
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func shot(n: String) -> void:
	if out == "": return
	var FX := root.get_node("FX")
	for i in 8: await fr(3); FX.update(0.05)   # (each step of the effects costs a second on the software renderer: only these)
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
func wave(w: int) -> void:
	E.clear(); B.spawners.clear(); B.wave = w - 1; B.state = "between"; B.next_wave = W.make(map - 1, w); B.start_wave(); B.gate = B.gate_max; C.hp = C.hp_max; await fr(2)
func quiet() -> void: B.spawners.clear(); E.clear(); W.siege.wd = {}; Sw._due = -1.0; Sw._due_h = -1.0
func one(id: String, at: float, lead: bool) -> Foe:   # a foe on the road, `at` m from the wall
	var p: GamePath = B.paths[0]; var e: Foe = E.spawn(id, p, p.L - at, 0.0, {"hp_mul": 1e6, "spd_mul": 1.0, "grown": true}); e.hunt_r = 0.0; e.swarm = true; e.lead = lead; return e
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
		if a.begins_with("--map="): map = int(a.substr(6))
	root.size = Vector2i(320, 180) if out == "" else Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	B = root.get_node("Battle"); C = root.get_node("Captain"); E = root.get_node("Enemies"); G = root.get_node("Game"); P = root.get_node("Possess"); W = root.get_node("Waves"); S = root.get_node("Save"); bus = root.get_node("Bus")
	for i in 3000:
		await process_frame
		if B.active and B.attract: break
	Sw = G.swarm
	if out != "": root.get_node("FX").manual = true; RenderingServer.render_loop_enabled = false   # (needs --fixed-fps; shot() switches it on)
	ok(not Sw.comes(map - 1, 9), "no swarm in the battle behind the title")
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = false; S.data.unlocked = 12
	root.get_node("UI").start_battle(map - 1, null)
	for i in 3000:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	if out != "": RenderingServer.render_loop_enabled = false; root.size = Vector2i(1280, 720)
	G.dares.on = false; G.omens.on = false; G.gold_ram.on = false; seed(11)
	for ev in ["swarm", "swarmBroken", "hunters"]: bus.on(ev, func(a = null, _b = null, _c = null): told[ev] = told.get(ev, 0) + 1; told[ev + "_n"] = a)
	ok(range(1, 51).filter(func(w): return Sw.at(0, w)) == [9, 14, 22, 29, 34, 39, 44, 49], "its waves in the first realm")
	ok(not W.siege.is_surge(map - 1, 9) and W.siege.is_surge(map - 1, 3), "a swarm's wave is not a surge as well")
	var n := 0; var T: Dictionary = root.get_node("KsData").table("towers")
	for pl in root.get_node("World").plots:
		if n >= 6: break
		pl.open = true; var t: Object = G.raise_tower(pl, "yagura", true); t.choose(T.yagura.next[n % T.yagura.next.size()], false); n += 1
	# --- he stands on the road
	var p: GamePath = B.paths[0]; var q := p.at(p.L - 26.0, 0.0, GamePath.Out.new())
	await wave(8); quiet(); C.x = q.x; C.z = q.z; one("kohitsuji", 60.0, false).s = p.ext_s
	var e := one("inu", 40.0, true); var hp0: float = C.hp; var off := 0.0; var rams := 0
	C.x = q.x - q.tz * 9.0; C.z = q.z + q.tx * 9.0
	for i in 420:
		await process_frame
		if not Sw.hunters.has(e): continue
		off = maxf(off, p.nearest(e.x, e.z).d)
		if Sw.hunters[e].get("rush", 0.0) > 0.0: rams += 1
		if C.hp < hp0: break
	ok(off > 4.0, "a leader leaves the road for him (%.1f m)" % off); ok(rams > 0 and C.hp < hp0 * 0.95, "it rams him: %.0f of %.0f left" % [C.hp, hp0])
	var s0 := e.s; C.hurt(1e9); await fr(4)
	ok(not Sw.hunters.has(e), "with him gone it lets go"); C.mode = "idle"; Sw.hunt_on = false
	await fr(200)
	ok(e.em_t >= e.em_d and p.nearest(e.x, e.z).d < 6.0, "and is on the road again (%.1f m from it), %.0f m further" % [p.nearest(e.x, e.z).d, e.s - s0]); Sw.hunt_on = true
	# --- at his tower
	for i in 900:
		if C.mode != "down": break
		await process_frame
	quiet(); one("kohitsuji", 60.0, false).s = p.ext_s; var tw: Object = Sw.strongest(); var nr := {}
	for g in B.paths: var z: Dictionary = g.nearest(tw.x, tw.z); if nr.is_empty() or z.d < nr.d: nr = z; nr.p = g
	P.enter(tw); C.mode = "tower"; await fr(5); Sw.up = true; Sw.left = 99
	for i in 10: var f: Foe = E.spawn("inu", nr.p, clampf(nr.s - 12.0 - i * 0.5, nr.p.ext_s + 1.0, nr.p.L - 6.0), 0.0, {"hp_mul": 1e6, "spd_mul": 1.0, "grown": true}); f.hunt_r = 0.0; f.swarm = true
	var d0: float = tw.dur; await fr(420)
	ok(tw.dur < d0 and tw.dur > 0.0, "they claw at the tower he sits in: %.0f of %.0f left" % [tw.dur, d0]); await shot("tower")
	await fr(600); var hl: int = Sw.hunters.keys().filter(func(x): return x.id == "inu").size(); ok(hl == 0 and E.list.size() >= 10, "and run on after a while: %d still there" % hl)
	Sw.up = false; Sw.left = 0; P.exit("foot"); C.mode = "idle"; await fr(20)
	# --- a whole swarm
	Sw.k = 1.0; await wave(9); ok(Sw._due > 0.0, "it is due in wave 9"); quiet(); one("kohitsuji", 60.0, false).s = p.ext_s; tw.res = 0.0; B.od_left = 0; Sw._earned = 400.0
	C.x = q.x; C.z = q.z; Sw.call_in(); var N: int = Sw.sent
	ok(N >= 60 and told.get("swarm") == 1, "the horn: %d foes" % N); ok(B.od_left == 1 and Sw.strongest().res >= 70.0, "an overdrive is all but ready in the strongest tower")
	await fr(30); await shot("horn")
	var most := 0; var hunted := 0; var seen := {}
	for i in 60 * 16:
		C.hp = C.hp_max; B.gate = maxf(B.gate, B.gate_max * 0.7); await process_frame
		most = maxi(most, E.list.size()); hunted = maxi(hunted, Sw.hunters.size())
		if out != "" and i in [420, 540, 660]:
			var tg: Foe = null
			for x: Foe in E.list: if x.swarm and (tg == null or Vector2(x.x - C.x, x.z - C.z).length() < Vector2(tg.x - C.x, tg.z - C.z).length()): tg = x
			if tg: C.cam_yaw = atan2(tg.x - C.x, tg.z - C.z); await fr(4)
			await shot("run%d" % i)
	ok(most >= N * 0.8 and hunted >= 8, "%d on the field, %d of them after him" % [most, hunted])
	ok(E.list.all(func(x): return is_finite(x.x) and is_finite(x.y) and absf(x.y - root.get_node("World").ground_y(x.x, x.z)) < 9.0), "each stands on the ground")
	W.siege.swarm_lost = 0.4; B.gate = B.gate_max * 0.5; Sw.front = 9; var gold: float = root.get_node("Loot").gold; var k0: float = Sw.k
	B.spawners.clear()
	for x in E.list.duplicate(): if x.swarm: E.damage(x, 1e12, "true", C.src)
	await fr(40)
	ok(told.get("swarmBroken") == 1 and not Sw.up, "it is broken"); ok(root.get_node("Loot").gold >= gold + 100, "paid"); ok(B.gate >= B.gate_max * 0.65, "half of what it broke is mended (%.0f%%)" % (100.0 * B.gate / B.gate_max))
	ok(Sw.left == 0 and Sw.k < k0, "the next is a little smaller after one that hurt (%.2f, then %.2f)" % [k0, Sw.k]); await shot("broken")
	Sw.k = 3.3; var run: Dictionary = B.run_now(); ok(is_equal_approx(run.swarm, 3.3), "its size is saved with the run")
	await wave(7); ok(Sw._due < 0.0 and Sw._due_h > 0.0, "wave 7 brings hunters, no swarm"); B.spawners.clear(); E.clear(); one("kohitsuji", 60.0, false).s = p.ext_s; Sw._due_h = 0.01; await fr(90)
	ok(told.get("hunters") == 1 and E.list.any(func(x): return x.lead), "the hunters are out")
	E.clear(); print("SWARM PASS" if fails == 0 else "SWARM FAIL (%d)" % fails); quit(fails)
