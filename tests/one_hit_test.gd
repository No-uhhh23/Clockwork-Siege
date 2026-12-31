extends SceneTree
## Noah, Dec 31, 2026: "mobs that are small enough to kill in 1 hit do not need a health bar".
## 1. Every weapon at every form, driven by the captain's own rig: a foe that Hud.one_hit leaves without a bar, with as much life as that allows, must
##    die of the first hit that touches it (small, armoured and warded ones).  2. Who has a bar: never big ones without, places go to those that need one.
##   godot --headless --fixed-fps 60 --path . --script tests/one_hit_test.gd [-- --lines=blade,bow]      (ONE HIT PASS / FAIL)
const DT := 1.0 / 60.0
var bad := 0
var C: Node; var E: Node; var G: Node; var B: Node; var S: Node; var A: Node; var H: Node
var cam: Camera3D

func want(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)

func _init() -> void:
	var lines := "blade,hammer,axe,bow,sling,spear"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--lines="): lines = a.substr(8)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	for n in [["C", "Captain"], ["E", "Enemies"], ["G", "Game"], ["B", "Battle"], ["S", "Save"], ["A", "Arms"], ["H", "Hud"]]: set(n[0], root.get_node(n[1]))
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false
	seed(int(OS.get_environment("SD")) if OS.get_environment("SD") else 7)
	G.start_battle(0)
	C.player_input = false; C.set_process(false); G.set_physics_process(false); G.set_process(false)
	cam = Camera3D.new(); main.add_child(cam)
	A.S()
	for k in A.ORDER: S.data.arms.got[k] = 1
	for k in lines.split(","):
		for lv in [0, 10, 20, 30, 40, 48]:
			S.data.arms.lv[k] = lv; S.data.arms.main = k; A.sync(); C.refresh_stats()
			var hit: Dictionary = C.arms.plain_hit(C); var line := ""
			for id in ["kohitsuji", "", "warded"]:
				var r := kills(k, id, hit); line += "  %s %d hits, %d not at once |" % [id if id else "armoured", r[0], r[1]]
				want(r[0] >= 4, "%s lv %d %s: too few hits (%d)" % [k, lv, id, r[0]]); want(r[1] == 0, "%s lv %d %s: %d foes without a bar outlived a hit" % [k, lv, id, r[1]])
			print("%-6s lv %2d %-22s hit %8.1f%s" % [k, lv, A.stage(k).name, hit.dmg, line])
	who()
	await led()
	print("ONE HIT ", "PASS" if bad == 0 else "FAIL")
	quit(int(bad > 0))

func by_trait(t: String, size: String) -> String:
	for d in E.defs.values():
		var tr: Variant = d.get("traits")
		if tr is Dictionary and tr.has(t) and d.size == size and not tr.has("kite"): return d.id
	return ""

## ten foes, one after the other, each with the most life that still goes without a bar: [struck, struck but not killed]
func kills(k: String, id: String, hit: Dictionary) -> Array:
	if id == "": id = by_trait("plated", "S")
	elif id == "warded": id = by_trait("warded", "M")
	var rng: bool = not A.melee(k); var struck := 0; var lived := 0; var tap := 0.0
	E.clear(); root.get_node("Combat").clear()
	var P = B.path_for(0); C.act = null; C.combo_n = 0
	var jav: bool = k == "spear" and int(S.data.arms.lv.spear) < 10   # two at a time, side by side: only aimed do they meet in one small foe
	var aim: float = C.arms.AIM_BONUS if jav else 1.0
	var t := 0.0; var rest := 0.0; var f: Foe = null; var hp0 := 0.0; var s0: float = P.L * 0.45
	while t < 24.0 and struck < 8:
		t += DT
		if rest > 0.0: rest -= DT; C.inp.atk = false; C.inp.atk_down = false; C.step(DT, DT); G.step_sim(DT); continue   # a hammer's ring still runs out: not the next foe's first hit
		if f == null or not f.alive:
			if rng: root.get_node("Combat").clear()   # the last one's shots don't count against the next
			f = E.spawn(id, P, s0, 0.0, {"hp_mul": 1.0})
			var plates := f.plate_max / f.max_hp
			var lo := 0.0; var hi: float = hit.dmg * 1.5
			for i in 40:   # the most life that Hud still leaves without a bar
				f.max_hp = (lo + hi) / 2.0; f.plate_max = f.max_hp * plates
				if H.one_hit(f, hit): lo = f.max_hp
				else: hi = f.max_hp
			f.max_hp = lo * 0.9999 * aim; f.hp = f.max_hp; f.plate_max = f.max_hp * plates; f.plates = f.plate_max; hp0 = f.hp + f.plates
			G.step_sim(DT)
			var dir := Vector2(f.tx, f.tz).normalized() if not is_nan(f.tx) else Vector2(-f.x, -f.z).normalized(); var d := 14.0 if rng else 2.2
			C.x = f.x + dir.x * d; C.z = f.z + dir.y * d; C.y = C.ground_y(C.x, C.z); C.vy = 0.0; C.air = false; C.mode = "idle"; C.ctl = true
		var c := Vector3(f.x, f.y + float(f.def.get("center", 0.6)) * f.scale, f.z)
		C.cam_yaw = atan2(f.x - C.x, f.z - C.z)
		cam.position = Vector3(C.x, C.y + 2.2, C.z); cam.look_at(c); C.camera = cam; C.aim_dir = -cam.global_basis.z
		C.iframe_t = 1.0; C.hp = C.hp_max; C.art.fury = 0.0; C.art.rage_t = 0.0
		var I: Dictionary = C.inp
		I.move = Vector2.ZERO; I.aim = jav
		if rng: I.atk = true; I.atk_held += DT; I.atk_down = t <= DT
		else:
			tap -= DT; I.atk = false
			if tap <= 0.0: tap = 0.16; I.atk_down = true; I.atk = true; I.atk_held = 0.0
		C.step(DT, DT)
		if C.gunfx: C.gunfx.hornets.clear()   # (the launchers' little side missiles are no plain hit)
		G.step_sim(DT)
		if f.hp + f.plates < hp0 - 1e-6 or not f.alive:
			if f.alive and not rng and not (C.act and C.act.get("hits", {}).has(f)):   # only grazed by a shockwave, not struck: another foe
				f.alive = false; E.clear(); f = null; rest = 0.8; continue
			if f.alive and rng and not A.stage(k).get("shell", false) and hp0 - f.hp - f.plates <= hit.dmg * 0.5 * aim:   # a shot that burst beside it (at most half), not one that hit it
				f.alive = false; E.clear(); f = null; continue
			struck += 1
			if f.alive: lived += 1; f.alive = false; E.clear()
			f = null; rest = 0.0 if rng else 0.8
		else: f.s = s0; f.lane0 = 0.0
	C.inp.atk = false
	return [struck, lived]

func who() -> void:
	S.data.arms.main = "blade"; S.data.arms.lv.blade = 0; A.sync(); C.refresh_stats()
	var hit: Dictionary = C.arms.plain_hit(C); var P = B.path_for(0); E.clear()
	seed(3)
	for i in 500:
		var f: Foe = E.spawn("kohitsuji", P, randf_range(0.2, 0.8) * P.L, randf_range(-3, 3), {})
		f.max_hp = hit.dmg * (0.5 if i % 10 else 3.0); f.hp = f.max_hp * 0.4; f.hurt_t = f.age   # hurt by a tower, all of them
	var mid: Vector3 = Vector3(E.list[250].x, 0, E.list[250].z); var o := mid * 2.0; var fwd := -mid.normalized()
	var got: Array = H.bar_foes(o, fwd)
	print("500 hurt foes, 50 of them bigger: ", got[0].size(), " bars")
	want(got[0].size() > 0 and got[0].size() <= 40, "how many bars")
	for f in got[0]: want(f.max_hp > hit.dmg, "a small one has a bar")
	# exactly the bigger ones among the 160 nearest
	var all: Array = KsHud.bars(E.list, PackedFloat64Array([o.x, o.z, fwd.x, fwd.z]), 140.0 * 140.0, 2.6, 1e9, 160)
	want(got[0] == all[0].filter(func(f): return f.max_hp > hit.dmg).slice(0, 40), "not the bigger ones among the nearest")
	for f in E.list: f.max_hp = hit.dmg * (0.5 if randf() < 0.4 else 3.0)   # more that need one than there are places: the nearest 40
	got = H.bar_foes(o, fwd); all = KsHud.bars(E.list, PackedFloat64Array([o.x, o.z, fwd.x, fwd.z]), 140.0 * 140.0, 2.6, 1e9, 160)
	var near := []
	for i in all[0].size(): if all[0][i].max_hp > hit.dmg: near.append(all[1][i])
	near.sort(); var far_: Array = Array(got[1]); far_.sort(); want(far_ == near.slice(0, 40), "not the nearest 40")
	for i in 500: E.list[i].max_hp = hit.dmg * (0.5 if i % 10 else 3.0)
	var big: Foe = E.list[1]
	for k in ["brute", "warlord", "boss", "titan", "dread", "lead"]:
		big.set(k, true); want(not H.one_hit(big, hit), "a %s has no bar" % k); big.set(k, false)
	want(H.one_hit(big, hit), "the small one has a bar")
	big.dmg_taken_mul = 0.2; want(not H.one_hit(big, hit), "a tough one has no bar"); big.dmg_taken_mul = 1.0
	H.tgt = null; H.cap_struck(big); want(H.tgt == null, "the bar of the struck foe came for a small one")
	var u := Time.get_ticks_usec()
	for i in 200: H.bar_foes(o, fwd)
	print("choosing the bars of 500 hurt foes: %.3f ms a frame" % ((Time.get_ticks_usec() - u) / 200000.0))
	for f in E.list: f.hurt_t = -99.0
	u = Time.get_ticks_usec()
	for i in 200: H.bar_foes(o, fwd)
	print("none hurt: %.3f ms" % ((Time.get_ticks_usec() - u) / 200000.0))

## Leading any automaton, with any weapon of his own: the hit is still his own weapon's, the same as on foot, and the life bars are drawn without an error
## (Dec 31: with a melee weapon in his hand and a ranged automaton led, a script error a frame froze the game)
func led() -> void:
	var n := 0; var o := Vector3(C.x, C.y + 3.0, C.z)
	E.clear()
	for i in 6: E.spawn("kohitsuji", B.path_for(0), B.path_for(0).L * 0.45, i - 3.0, {"brute": i == 0}).hurt_t = 99.0
	for k in A.ORDER:
		for lv in [0, 48]:
			C.set_pilot(""); S.data.arms.lv[k] = lv; S.data.arms.main = k; A.sync(); C.refresh_stats()
			var foot: Dictionary = C.arms.plain_hit(C)
			for a in root.get_node("KsData").table("auto_arms"):
				C.set_pilot(a, 3); n += 1
				if C.pilot == null: want(false, "no automaton " + a); continue
				var h: Dictionary = C.arms.plain_hit(C)
				want(h.has("dmg") and is_equal_approx(h.dmg, foot.dmg) and h.plate == foot.plate, "%s lv %d leading %s: %s, on foot %s" % [k, lv, a, h, foot])
				want(H.bar_foes(o, Vector3(E.list[0].x - o.x, 0, E.list[0].z - o.z).normalized()).size() == 2, "no bars leading " + a)
	C.set_pilot("")
	want(n > 100, "too few automatons (%d)" % n)
	print("leading an automaton: %d pairs" % n)
