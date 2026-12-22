extends SceneTree
## Combat's shot step: the GDScript reference (Combat.step, track_bigs) against the C++ one (KsShots) on a real horde, with
## shots of every kind (homing, arcs, shells, top attack, wobble, hugging, trails, tracers, the captain's, piercing, wave
## rounds, end blasts) and big foes. Each step the same shots are run both ways from the same state and seed; every call
## back into GDScript (hits, bursts, trails...) and every shot field must match.
##   godot --headless --path . --script tests/shots_test.gd -- [--n=300] [--steps=300] [--map=0]
var Rec: GDScript
var E: Node

static func num(v: Variant) -> float:
	match typeof(v):
		TYPE_NIL: return -1.0
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT: return float(v)
		TYPE_OBJECT: return float(v.get_instance_id() % 1000003) if v else -1.0
		TYPE_VECTOR3: return v.x * 1.31 + v.y * 7.7 + v.z * 13.3
		TYPE_DICTIONARY: return float(v.size() * 1000 + (hash(v.keys().map(func(k): return k.get_instance_id() if k is Object else hash(k))) % 1000))
		_: return float(hash(v) % 1000003)

var FIELDS: Array = []
func clone(R: Object, p: Object) -> Object:
	var q: Object = R.new_proj()
	for f in FIELDS:
		var v: Variant = p.get(f)
		if v is Dictionary: v = (v as Dictionary).duplicate()
		q.set(f, v)
	return q

func shoot(R: Object, foes: Array) -> void:
	var e: Foe = foes[randi() % foes.size()]
	var a := randf() * TAU; var d := randf_range(4, 30)
	var o := {"x": e.x + cos(a) * d, "y": e.y + randf_range(1, 6), "z": e.z + sin(a) * d, "target": e, "speed": randf_range(15, 70),
		"dmg": 10.0, "radius": randf_range(0.1, 0.6), "range": randf_range(10, 40)}
	var r := randf()
	if r < 0.12: o.homing = 6.0
	elif r < 0.2: o.homing = 4.0; o.grav = 9.8; o.speed = randf_range(15, 30)
	elif r < 0.3: o.shell = true
	elif r < 0.36: o.top_attack = true; o.homing = 2.0
	elif r < 0.44: o.grav = 12.0; o.speed = randf_range(18, 30); o.land = ["stick", "skip", null][randi() % 3]
	elif r < 0.5: o.wob = randf_range(0.5, 3)
	elif r < 0.55: o.hug = 0.4
	elif r < 0.6: o.wave = {"r": 3.0, "core": 1.0, "k": 0.5, "fl": 2.0, "max": 6, "hr": 1}; o.manual = true
	if randf() < 0.2: o.trail = ["fire", "smoke", "rocket"][randi() % 3]
	if randf() < 0.3: o.tracer = [1, 0.8, 0.4]
	if randf() < 0.15: o.manual = true
	if randf() < 0.15: o.pierce = [3, 60][randi() % 2]
	if randf() < 0.1: o.end_blast = {"r": 2.0}
	if randf() < 0.1: o.spin_v = 5.0
	if randf() < 0.05: o.life = randf_range(0.05, 0.3)
	if randf() < 0.05: o.st = {"detect": true}
	if randf() < 0.1: o.erase("target"); o.tx = e.x; o.ty = e.y; o.tz = e.z
	R.fire(o)

func _init() -> void:
	await process_frame
	var n := 300; var steps := 300
	var map_i := 0
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		if kv[0] == "n": n = int(kv[1])
		elif kv[0] == "steps": steps = int(kv[1])
		elif kv[0] == "map": map_i = int(kv[1])
	if not ClassDB.class_exists(&"KsShots"):
		print("SHOTS FAIL: extension not loaded"); quit(1); return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); E = root.get_node("Enemies")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	G.start_battle(map_i, null)
	for i in 10: await process_frame
	G.paused = true
	E.quiet = true; root.get_node("Sfx").quiet = true
	var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi", "hebi", "uwabami", "kuroushi", "senzanko", "tori"]
	Rec = load("res://tests/shots_rec.gd"); var R: Object = Rec.new(); R.E = E
	for pr in R.Proj.new().get_property_list():
		if pr.usage & PROPERTY_USAGE_SCRIPT_VARIABLE: FIELDS.append(pr.name)
	var NS: Object = ClassDB.instantiate(&"KsShots")
	var W := root.get_node("World")
	var dt := 1.0 / 30.0
	var worst := {}; var tg := 0; var tc := 0; var calls := 0; var psteps := 0; var tbg := 0; var tbc := 0
	var counts := {}
	E.clear()
	for st in steps:
		var i := 0
		while E.list.size() < n and i < n * 2:
			var gp: GamePath = B.paths[i % B.paths.size()]
			E.spawn(kinds[(i + st) % kinds.size()], gp, gp.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
			i += 1
		if st % 25 == 0:
			for k in E.list.size():
				var e: Foe = E.list[k]
				if k % 9 == st % 9: e.scale = 1.6 if e.scale < 1.3 else 1.0
				e.untargetable = k % 31 == st % 31
				if k % 17 == 0: e.smoke = true; e.reveal_t = 0.0
		B.update(dt); E.update(dt)
		# track_bigs both ways (the C++ calls Combat._hull_foe for foes whose scale / boss / def changed)
		var t0 := Time.get_ticks_usec(); R.track_bigs(); tbg += Time.get_ticks_usec() - t0
		var bg_a: Array = R.bigs; var br_a: float = R.big_r; var big_a: Array = E.list.map(func(e): return e.big)
		for e in E.list: e.big = 0
		t0 = Time.get_ticks_usec(); var tb: Variant = NS.track(E.list, Foe, R); tbc += Time.get_ticks_usec() - t0
		var big_b: Array = E.list.map(func(e): return e.big)
		if tb == null: worst["track_null"] = 1.0
		else:
			var bad := 0.0
			if tb[0].size() != bg_a.size(): bad = 1e9
			else:
				for k in bg_a.size(): if not is_same(bg_a[k], tb[0][k]): bad = 1e9
			bad = maxf(bad, absf(float(tb[1]) - br_a))
			for k in big_a.size(): if big_a[k] != big_b[k]: bad = 1e9
			worst["track"] = maxf(worst.get("track", 0.0), bad)
		counts["bigs"] = counts.get("bigs", 0) + bg_a.size()
		# new shots, then the same shots both ways
		var live: Array = E.list.filter(func(e): return e.alive)
		if live.is_empty(): continue
		for k in 25: shoot(R, live)
		var A: Array = R.projs.filter(func(p): return p.alive)
		var Bs: Array = A.map(func(p): return clone(R, p))
		R.pidx.clear()
		for k in A.size(): R.pidx[A[k]] = k; R.pidx[Bs[k]] = k
		seed(st * 7 + 1); R.rec.clear()
		t0 = Time.get_ticks_usec()
		for p in A: if p.alive: R.step(p, dt)
		tg += Time.get_ticks_usec() - t0
		var ra: Array = R.rec.duplicate()
		seed(st * 7 + 1); R.rec.clear()
		t0 = Time.get_ticks_usec()
		NS.begin(R, W, E._nat if E._gnat else null, Foe, R.bigs, R.big_r)
		for p in Bs: if p.alive: NS.step(p, dt)
		tc += Time.get_ticks_usec() - t0
		var rb: Array = R.rec
		psteps += A.size(); calls += ra.size()
		for c in ra: counts[c[0]] = counts.get(c[0], 0) + 1
		var dc := 0.0
		if ra.size() != rb.size(): dc = 1e9
		else:
			for k in ra.size():
				if ra[k].size() != rb[k].size() or ra[k][0] != rb[k][0]: dc = 1e9; break
				for j in range(1, ra[k].size()): dc = maxf(dc, absf(num(ra[k][j]) - num(rb[k][j])))
		if dc > 0 and OS.get_environment("DBG") != "":
			for k in mini(ra.size(), rb.size()):
				if str(ra[k]) != str(rb[k]): print("DBG st=%d call %d: %s | %s" % [st, k, ra[k], rb[k]]); break
			if ra.size() != rb.size(): print("DBG st=%d calls %d vs %d" % [st, ra.size(), rb.size()])
		worst["calls"] = maxf(worst.get("calls", 0.0), dc)
		for k in A.size():
			for f in FIELDS:
				var d := absf(num(A[k].get(f)) - num(Bs[k].get(f)))
				if d > worst.get(f, 0.0):
					worst[f] = d
					if OS.get_environment("DBG") != "": print("DBG st=%d shot %d %s: %s vs %s" % [st, k, f, A[k].get(f), Bs[k].get(f)])
		R.projs.assign(R.projs.filter(func(p): return p.alive))   # (KsShots holds this same array)
		await process_frame
	E.quiet = false; root.get_node("Sfx").quiet = false
	print("SHOTS %d shot-steps (%.0f a step), %d calls back: %s" % [psteps, psteps / float(steps), calls, counts])
	print("SHOTS step: GDScript %.1f us, C++ %.1f us a shot (callbacks are the same stubs both ways)" % [tg / float(psteps), tc / float(psteps)])
	print("SHOTS track_bigs: GDScript %.3f ms, C++ %.3f ms a step" % [tbg / 1000.0 / steps, tbc / 1000.0 / steps])
	var ok := true
	for k in worst:
		if worst[k] > 0: print("SHOTS   max diff %-10s %s" % [k, str(worst[k])])
		if worst[k] > 1e-6: ok = false
	print("SHOTS ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
