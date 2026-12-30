extends SceneTree
## The C++ extension (native/, KsCrowd + KsFoeStep) against the GDScript reference, on a real 400-foe horde: each step the
## same foe state is run through both and every written field compared; then both are timed.
##   godot --headless --path . --script tests/native_test.gd -- [--n=400] [--steps=200] [--map=0]
## PASS = the extension is loaded and the largest difference stays under 1e-4 (float32 storage rounding only).

const P2_F := ["lane", "lunge_cd", "lunge_t", "flank", "sep", "x", "z", "tx", "tz", "yaw", "hmx", "hmz", "vxs", "vzs", "bend", "lean", "v_prev",
	"pitch_a", "recoil", "pitch", "roll", "dive_t", "dive_cd", "rear_t", "flinch", "tw_t", "tw", "tw_dir", "tw_y", "tele_w", "atk_t", "atk_y",
	"thrust_t", "dist", "y", "em_t", "_lx", "_lz", "_lyaw", "_lsc"]
const P1_F := ["_sp", "age", "at_wall", "bleed_hemo", "bleed_n", "bleed_t", "block_t", "blocker", "burn_t", "burst_cd", "burst_t", "charm_t",
	"charm_tick", "crowd_v", "dist", "doom_acc", "doom_t", "flash", "haste_t", "hop_cd", "hop_t", "hp", "kb_heat", "kb_v", "lunge_t", "mark_amt",
	"mark_t", "mech_t", "poison_dps", "poison_t", "press_t", "reveal_t", "rot_n", "rot_t", "s", "slow_mul", "slow_t", "smoke", "smoke_until",
	"spawn_t", "stagger_t", "step_acc", "stun_t", "thrust_t", "tuck", "tuck_cd", "tuck_t", "u_atk_t", "unwind", "v", "v_want", "voice_t",
	"wall_t", "hole_k", "in_hole", "past_outer", "outer_sec", "alive", "sg"]
const CROWD_F := ["x", "z", "s", "sep", "cdx", "cdz", "follow_v", "herd_v", "press_t"]
var G: Node; var B: Node; var E: Node

func horde(n: int) -> void:
	var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi", "hebi", "uwabami", "kuroushi", "senzanko", "tori"]
	var i := 0
	while E.list.size() < n and i < n * 2:
		var p: GamePath = B.paths[i % B.paths.size()]
		E.spawn(kinds[i % kinds.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
		i += 1

func snap(fields: Array) -> Array:
	var out := []
	for e in E.list:
		var row := []
		for f in fields: row.append(e.get(f))
		out.append(row)
	return out

## Comparable number for any field value (objects / dictionaries by identity).
static func num(v: Variant) -> float:
	match typeof(v):
		TYPE_NIL: return -1.0
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT: return float(v)
		TYPE_OBJECT: return float(v.get_instance_id() % 1000003) if v else -1.0
		_: return float(hash(v) % 1000003)

## Pass 1 needs statuses and foes at the wall to cover its branches: sprinkle them over the horde.
func stir() -> void:
	var L: float
	for e in E.list:
		var r := randf()
		if r < 0.04: e.burn_t = 2.0; e.burn_dps = 3.0
		elif r < 0.08: e.poison_t = 2.0; e.poison_dps = 2.0
		elif r < 0.12: e.bleed_t = 2.0; e.bleed_n = 2; e.bleed_per = 1.5
		elif r < 0.16: e.rot_t = 2.0; e.rot_n = 1; e.rot_per = 2.0
		elif r < 0.20: e.slow_t = 1.0; e.slow_mul = 0.6
		elif r < 0.24: e.mark_t = 1.0; e.mark_amt = 0.2
		elif r < 0.30: e.stun_t = 0.5
		elif r < 0.50:
			L = e.path.L - e.wall_off
			e.s = L - randf() * 12.0

## Every horde slot's live rows (n first), kind by kind.
func _slots() -> Array:
	var out := []
	for k in E._kinds:
		if E._kinds[k].is_empty(): continue
		for S in E._kinds[k].H.slots:
			var r := PackedFloat32Array([S.n]); r.append_array(S.buf.slice(0, S.n * 20))
			out.append(r)
	return out

func put(s: Array, fields: Array) -> void:
	for i in s.size():
		var e: Foe = E.list[i]
		for j in fields.size(): e.set(fields[j], s[i][j])

func diff(a: Array, b: Array, fields: Array, worst: Dictionary) -> void:
	for i in a.size():
		for j in fields.size():
			var x := num(a[i][j]); var y := num(b[i][j])   # (some fields may hold nothing)
			if (is_inf(x) and is_inf(y)) or (is_nan(x) and is_nan(y)): continue
			var d := absf(x - y)
			if d > worst.get(fields[j], 0.0): worst[fields[j]] = d

func _init() -> void:
	await process_frame
	var n := 400; var steps := 200
	var map_i := 0
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		if kv[0] == "n": n = int(kv[1])
		elif kv[0] == "steps": steps = int(kv[1])
		elif kv[0] == "map": map_i = int(kv[1])
	if not ClassDB.class_exists(&"KsCrowd"):
		print("NATIVE FAIL: extension not loaded"); quit(1); return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	G.start_battle(map_i, null)
	for i in 10: await process_frame
	E.clear(); horde(n)
	for i in 20: await process_frame
	G.paused = true
	var C: Crowd = root.get_node("Units").crowd
	var dt := 1.0 / 30.0
	var worst := {}; var t_gd := 0; var t_c := 0; var pairs := 0
	for st in steps:
		horde(n)
		B.update(dt); root.get_node("Waves").siege.update(dt); E.update(dt)
		var s0 := snap(CROWD_F)
		var UL: Array = root.get_node("Units").list
		var u0 := UL.map(func(u): return [u.x, u.z])   # troops and the captain are pushed too: restore them as well
		var CP := root.get_node("Captain"); var c0 := [CP.x, CP.z]
		C.native_on = false
		var t0 := Time.get_ticks_usec(); (C._foes(E.list, dt) if OS.get_environment("NFOES") != "" else C.update(dt)); t_gd += Time.get_ticks_usec() - t0
		var a := snap(CROWD_F); var pa := C.pairs
		put(s0, CROWD_F)
		for i in UL.size(): UL[i].x = u0[i][0]; UL[i].z = u0[i][1]
		CP.x = c0[0]; CP.z = c0[1]
		C.native_on = true
		t0 = Time.get_ticks_usec(); (C._native().step_foes(E.list, dt, E) if OS.get_environment("NFOES") != "" else C.update(dt)); t_c += Time.get_ticks_usec() - t0
		var b := snap(CROWD_F); pairs += C.pairs
		if pa != C.pairs: worst["pairs"] = maxf(worst.get("pairs", 0.0), absf(pa - C.pairs))
		diff(a, b, CROWD_F, worst)
		await process_frame
	print("NATIVE crowd: GDScript %.2f ms, C++ %.2f ms a step (%d foes, %d pairs a step)" % [t_gd / 1000.0 / steps, t_c / 1000.0 / steps, E.count, pairs / steps])
	# Enemies pass 2: after each real step, run pass 2 again from the same state both ways (same RNG seed) and compare
	var t2g := 0; var t2c := 0
	for st in steps:
		horde(n)
		B.update(dt); root.get_node("Waves").siege.update(dt); E.update(dt)
		var s0 := snap(P2_F)
		seed(st + 1)
		var t0 := Time.get_ticks_usec()
		for e in E._mv: E._pass2(e, dt, E._o)
		t2g += Time.get_ticks_usec() - t0
		var a := snap(P2_F)
		put(s0, P2_F)
		seed(st + 1)
		t0 = Time.get_ticks_usec(); E._native().pass2(E._mv, dt, E._ctx, E._ctx.world); t2c += Time.get_ticks_usec() - t0
		diff(a, snap(P2_F), P2_F, worst)
		root.get_node("Units").update(dt)
		await process_frame
	print("NATIVE foe pass 2: GDScript %.2f ms, C++ %.2f ms a step" % [t2g / 1000.0 / steps, t2c / 1000.0 / steps])
	# Enemies pass 1: same state, same seed, GDScript loop vs KsFoeStep.pass1 (damage, FX and sounds are called back twice: test only)
	var t1g := 0; var t1c := 0; var W: Object = B.castle()
	E.clear(); horde(n); E.quiet = true; root.get_node("Sfx").quiet = true
	# KsU.spread postpones a step's extra sparks and splits, so the second run of a step would roll fewer dice than the first
	KsU.spread = false
	for st in steps:
		horde(n)
		if st % 20 == 0: stir()
		B.update(dt); root.get_node("Waves").siege.update(dt)
		var s0 := snap(P1_F); var L0: Array = E.list.duplicate()
		var sec0 := []
		if W: for sc in W.sec: sec0.append(sc.duplicate())
		var WL: Node = root.get_node_or_null("Walls"); var seg0 := []
		if WL: for sg in WL.segs: seg0.append(sg.duplicate())
		var gate0: float = B.gate
		var SG: Object = root.get_node("Waves").siege   # its batter bucket / stand / relief: spent by the first run, so rewind it too
		var SGF := ["bucket", "bucket_t", "hurt", "stood", "stand", "relief", "reached"]
		var sg0 := SGF.map(func(k): return SG.get(k))
		var side := func() -> String:
			var UL: Array = root.get_node("Units").list
			var hp := 0.0; var al := 0
			for u in UL:
				hp += float(u.get("hp")); al += 1 if u.get("alive") else 0
			return "units %d alive %d hp %.2f foes %d gate %.2f" % [UL.size(), al, hp, E.list.size(), B.gate]
		var side0: String = side.call()
		seed(st + 7)
		var L1 := L0.duplicate(); var mv1: Array[Foe] = []
		var cap: Node = root.get_node("Captain"); var bo: Node = root.get_node("Bosses")
		var t0 := Time.get_ticks_usec()
		var n1 := 0; var in1 := 0
		for e in L1:
			if not e.alive: continue
			n1 += 1
			if E.at_castle(e): in1 += 1
			if E._pass1(e, dt, W, bo, cap): mv1.append(e)
		t1g += Time.get_ticks_usec() - t0
		var a := snap(P1_F)
		var side1: String = side.call()
		put(s0, P1_F)
		if W: for i in sec0.size(): W.sec[i].merge(sec0[i], true)
		if WL: for i in seg0.size(): WL.segs[i].merge(seg0[i], true)
		B.gate = gate0
		for k in SGF.size(): SG.set(SGF[k], sg0[k])
		seed(st + 7)
		var L2 := L0.duplicate(); var mv2: Array[Foe] = []
		t0 = Time.get_ticks_usec()
		var cs: Dictionary = W.stop_snap() if W else {}
		var r: PackedInt32Array = E._native().pass1(L2, dt, E.sim_t, E.freeze, E, W, cs, bo, cap, mv2)
		t1c += Time.get_ticks_usec() - t0
		var b := snap(P1_F)
		if OS.get_environment("DBG") != "": print("DBGS st=%d | %s | %s | %s" % [st, side0, side1, side.call()])
		if r[0] != n1 or r[1] != in1 or mv1.size() != mv2.size(): worst["p1_counts"] = maxf(worst.get("p1_counts", 0.0), absf(r[0] - n1) + absf(r[1] - in1) + absf(mv1.size() - mv2.size()))
		for i in s0.size():
			for j in P1_F.size():
				a[i][j] = num(a[i][j]); b[i][j] = num(b[i][j])
		if OS.get_environment("DBG") != "":
			for i in s0.size():
				var fs := []
				for j in P1_F.size():
					if absf(num(a[i][j]) - num(b[i][j])) > 1e-4: fs.append("%s %s->%s/%s" % [P1_F[j], s0[i][j], a[i][j], b[i][j]])
				if fs.size():
					var e: Foe = L0[i]
					print("DBG1 st=%d i=%d %s boss=%s blk=%s hop=%s burst=%s alive0=%s burn=%s poi=%s bl=%s rot=%s doom=%s mech=%s charm=%s at_wall=%s s=%s L=%s | %s" % [st, i, e.id, e.boss, s0[i][P1_F.find("blocker")], e._hopper, e._burst, s0[i][P1_F.find("alive")], s0[i][P1_F.find("burn_t")], s0[i][P1_F.find("poison_t")], s0[i][P1_F.find("bleed_t")], s0[i][P1_F.find("rot_t")], s0[i][P1_F.find("doom_t")], e._mech, s0[i][P1_F.find("charm_t")], s0[i][P1_F.find("at_wall")], s0[i][P1_F.find("s")], e.path.L - e.wall_off, ", ".join(fs)])
					if i > 0:
						var p: Foe = L0[i - 1]
						print("DBG1   prev %s at_wall=%s stun=%s wall_t=%s alive=%s->%s/%s hp=%s->%s/%s" % [p.id, s0[i-1][P1_F.find("at_wall")], s0[i-1][P1_F.find("stun_t")], s0[i-1][P1_F.find("wall_t")], s0[i-1][P1_F.find("alive")], a[i-1][P1_F.find("alive")], b[i-1][P1_F.find("alive")], s0[i-1][P1_F.find("hp")], a[i-1][P1_F.find("hp")], b[i-1][P1_F.find("hp")]])
					break
			var wj := P1_F.find("wall_t"); var nd := 0
			for i in s0.size():
				if absf(a[i][wj] - b[i][wj]) > 1e-4:
					nd += 1
					if nd <= 3: print("DBG st=%d i=%d %s gd=%s c=%s before=%s at_wall=%s stun=%s" % [st, i, L0[i].id, a[i][wj], b[i][wj], s0[i][wj], s0[i][P1_F.find("at_wall")], s0[i][P1_F.find("stun_t")]])
			if nd: print("DBG st=%d n=%d" % [st, nd])
		diff(a, b, P1_F, worst)
		E.update(dt); root.get_node("Units").update(dt)
		await process_frame
	E.quiet = false; root.get_node("Sfx").quiet = false
	KsU.spread = true
	print("NATIVE foe pass 1: GDScript %.2f ms, C++ %.2f ms a step" % [t1g / 1000.0 / steps, t1c / 1000.0 / steps])
	# the grid + queries: GDScript grid from a real step, the C++ grid built from the same foes; many random queries compared
	E.native_grid = false
	var nq := 0; var bad := 0; var tqg := 0; var tqc := 0
	var modes := ["first", "last", "strong", "close"]
	for st in 40:
		horde(n)
		E.update(dt)
		E._native().grid_build(E._mv)
		for q in 60:
			var x := randf_range(-60, 60); var z := randf_range(-60, 60); var r := randf_range(2, 30)
			var t0 := Time.get_ticks_usec(); var a: Array = E.in_radius(x, z, r); tqg += Time.get_ticks_usec() - t0
			t0 = Time.get_ticks_usec(); var b: Array = E._native().in_radius(x, z, r); tqc += Time.get_ticks_usec() - t0
			nq += 1
			if a.size() != b.size(): bad += 1
			else:
				for i in a.size(): if not is_same(a[i], b[i]): bad += 1; break
			var ex: Array = a.slice(0, 3) if q % 3 == 0 else []
			var o := {"detect": q % 2 == 0, "exclude": ex, "inner": q % 7 == 0, "min_r": 3.0 if q % 5 == 0 else 0.0, "ground": q % 4 == 0}
			var m: String = modes[q % 4]
			t0 = Time.get_ticks_usec(); var fa: Variant = E.find(x, z, r, m, o); tqg += Time.get_ticks_usec() - t0
			t0 = Time.get_ticks_usec(); var fb: Variant = E._native().find(x, z, r, m, o); tqc += Time.get_ticks_usec() - t0
			nq += 1
			if not is_same(fa, fb): bad += 1
		root.get_node("Units").update(dt)
		await process_frame
	E.native_grid = true
	worst["queries"] = float(bad)
	print("NATIVE queries: %d compared, %d differ; GDScript %.1f us, C++ %.1f us a query" % [nq, bad, tqg / float(nq), tqc / float(nq)])
	# Enemies.render: the per-foe loop both ways from the same foes; every slot's rows compared
	var trg := 0; var trc := 0
	for st in 60:
		horde(n)
		E.update(dt)
		var l0: Array = E.list.map(func(e): return e.lod)
		E.native_draw = false
		var t0 := Time.get_ticks_usec(); E.render(); trg += Time.get_ticks_usec() - t0
		var a := _slots()
		for i in l0.size(): E.list[i].lod = l0[i]
		E.native_draw = true
		t0 = Time.get_ticks_usec(); E.render(); trc += Time.get_ticks_usec() - t0
		var b := _slots()
		var dm := 0.0
		if a.size() != b.size(): dm = 1e9
		else:
			for i in a.size():
				if a[i].size() != b[i].size(): dm = 1e9; break
				for j in a[i].size(): dm = maxf(dm, absf(a[i][j] - b[i][j]))
		worst["render"] = maxf(worst.get("render", 0.0), dm)
		await process_frame
	print("NATIVE render: GDScript %.2f ms, C++ %.2f ms a frame (incl. flush)" % [trg / 1000.0 / 60, trc / 1000.0 / 60])
	var ok := true
	for k in worst:
		print("NATIVE   max diff %-9s %s" % [k, str(worst[k])])
		if worst[k] > 1e-4: ok = false
	print("NATIVE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
