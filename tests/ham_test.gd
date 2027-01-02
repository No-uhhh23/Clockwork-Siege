extends SceneTree
## The hammer's blows (CapHam) and the engines of the Great Warhammer (HamJets): every blow winds up, strikes and comes back without a jump of hand,
## hammer or body and meets a foe; the chain goes sweep, gyre, fall, vault, sweep; the engines burn for that hammer only, in its blows only;
## and a random fight (clicks, holds, blocks, dodges, jumps, sprints, swaps of weapon; steps of 1/60 to 1/15 s) leaves nothing stuck.
## godot --headless --fixed-fps 60 --path . --script tests/ham_test.gd [-- --seed=1]
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
var bad := 0
func ok(c: bool, s: String) -> void:
	print(("  ok   " if c else "  FAIL ") + s); bad += int(not c)
func _init() -> void:
	await process_frame
	var CA: GDScript = load("res://scripts/captain/cap_ham.gd")   # (named here it would be compiled before the autoloads)
	var sd := 1
	for a in OS.get_cmdline_user_args(): if a.begins_with("--seed="): sd = int(a.substr(7))
	var S = load("res://scenes/captain/captain_test.tscn").instantiate(); S.playable = false
	root.add_child(S); await process_frame
	var C: Node = root.get_node("Captain"); C.set_process(false); var I: Dictionary = C.inp
	S.tower_stub.list.clear()
	for e in S.enemies.list: e.alive = false
	# 1. every blow, on its own
	for form in [0, 4]:
		C.arms.set_main(C, "hammer", form)
		for id in ["sweep", "sweepR", "gyre", "fall"]:
			_reset(C, S)
			var e: Dictionary = S.add_dummy(Vector3(0, 0, 2.6)); e.hp = 1e9; e.max_hp = 1e9
			for i in 30: C.step(DT, DT)
			C._start.copy_from(C.P)
			C.act = { kind = "cut", M = CA.blow(id), idx = 0, last = false, t = 0.0, hits = {}, first = true, player = true, tgt = null, step = 0.0, quaked = false, fresh = false, sfx = true, flN = 0, echoed = false, bonus = 0.0 }
			var A: Dictionary = C.act; var h0: int = e.hits
			var ph: Vector3 = C.P.h; var pq: Quaternion = C.P.q; var jump := 0.0; var turn := 0.0; var n := 0; var fire := 0.0
			while C.act == A and n < 200:
				C.step(DT, DT); n += 1
				jump = maxf(jump, C.P.h.distance_to(ph)); turn = maxf(turn, C.P.q.angle_to(pq)); ph = C.P.h; pq = C.P.q
				if C.art.jets: fire = maxf(fire, C.art.jets.power)
			ok(e.hits > h0 and jump < 0.45 and turn < 1.6 and n < 100 and is_finite(C.P.h.length()) and (fire > 0.9) == (form == 4), "form %d %-7s %2d frames, foe hit %d, hand <= %.2f and hammer <= %.2f rad a frame, engines %.1f" % [form, id, n, e.hits - h0, jump, turn, fire])
	# 2. the chain, and how the body moves all through it
	_reset(C, S)
	for i in 5: var e: Dictionary = S.add_dummy(Vector3(i - 2, 0, 2.6)); e.hp = 1e9; e.max_hp = 1e9
	for i in 30: C.step(DT, DT)
	var chain := []; var was = null; var pp: Vector3 = C.P.h; var pq2: Quaternion = C.P.q; var mj := 0.0; var mt := 0.0
	for k in 220:
		I.atk_down = k % 10 == 0; I.atk = I.atk_down; I.atk_held = 0.0
		C.step(DT, DT)
		if C.act and not is_same(C.act, was): chain.append(C.act.M.kind if C.act.kind == "cut" else C.act.kind)
		was = C.act
		if k > 2: mj = maxf(mj, C.P.h.distance_to(pp)); mt = maxf(mt, C.P.q.angle_to(pq2))
		pp = C.P.h; pq2 = C.P.q
	ok(chain.slice(0, 7) == ["sweep", "gyre", "fall", "hamKick", "sweepR", "gyre", "fall"], "chain %s" % [chain])
	ok(mj < 0.6 and mt < 1.7, "no jump all through it: hand <= %.2f, hammer <= %.2f rad a frame" % [mj, mt])
	# he falls in mid-swing: the engines go out with him
	for i in 60:
		if C.art.jets and C.art.jets.power > 0.9: break
		I.atk_down = i % 10 == 0; I.atk = I.atk_down; C.step(DT, DT)
	var lit: float = C.art.jets.power if C.art.jets else 0.0
	I.atk = false; I.atk_down = false; C.knock_out(); C.step(DT, DT)
	ok(lit > 0.9 and C.mode == "down" and C.art.jets.power == 0.0 and not C.art.jets.visible and not C.art.jets._trails.visible, "he falls in mid-burn (%.1f): the engines go out" % lit)
	for i in 900:
		if C.mode != "down": break
		C.step(DT, DT)
	# 2. a random fight
	seed(sd); C.x = 0.0; C.z = 0.0
	var seen := {}; var hung := 0; var worst := 0; var still := 0.0
	for k in 9000:
		if k % 60 == 0:
			S.enemies.list = S.enemies.list.filter(func(e): return e.alive and Vector2(e.x - C.x, e.z - C.z).length() < 14.0)
			for i in 6 - mini(6, S.enemies.list.size()):
				var a := randf() * TAU; var e: Dictionary = S.add_dummy(Vector3(C.x + sin(a) * 4.0, 0, C.z + cos(a) * 4.0)); e.hp = randf_range(20.0, 900.0); e.max_hp = 900.0
		if randf() < 0.004: C.arms.set_main(C, ["hammer", "hammer", "axe", "blade", "bow"].pick_random(), randi() % 5 if randf() < 0.8 else 0)
		if randf() < 0.004: C.arms.set_main(C, "hammer", randi() % 5)
		I.atk_down = randf() < 0.12
		if I.atk_down: I.atk = true; I.atk_held = 0.0
		elif I.atk: I.atk_held += DT; I.atk = randf() < 0.93
		I.aim_down = randf() < 0.01; I.aim = I.aim_down or (I.aim and randf() < 0.9); I.dodge_hit = randf() < 0.01; I.jump_hit = randf() < 0.01
		if randf() < 0.03: I.move = Vector2(randi_range(-1, 1), randi_range(-1, 1)); I.sprint = randf() < 0.5
		C.cam_yaw += randf_range(-0.05, 0.05)
		if randf() < 0.002: C.hurt(5.0)
		C.hp = maxf(C.hp, 60.0)
		var dt: float = [DT, DT, DT * 3.0, 1.0 / 15.0, 0.0].pick_random()
		C.step(dt, DT)
		if C.act: seen[C.act.M.get("kind", "") if C.act.kind == "cut" else C.act.kind] = true
		still = still + dt if C.act and C.act.kind == "hamKick" else 0.0
		hung = maxi(hung, int(still > 1.0))
		if not is_finite(C.P.h.length()) or not is_finite(C.x): bad += 1; print("  FAIL not a number at step ", k); break
	I.atk = false; I.atk_down = false; I.aim_down = false; I.aim = false; I.move = Vector2.ZERO; I.sprint = false; I.jump_hit = false; I.dodge_hit = false
	for i in 240: C.step(DT, DT)
	ok(C.act == null and C.rig.weapon.visible and hung == 0 and absf(C.y) < 0.05 and (C.art.jets == null or C.art.jets.power < 0.01 and C.art.jets._gas.is_empty() and not C.art.jets.visible), "a random fight of 9000 steps leaves him free and the engines out")
	ok(["sweep", "sweepR", "gyre", "fall", "hamKick", "hamCharge", "hamLeap"].all(func(x): return seen.has(x)), "blows seen: %s" % [seen.keys()])
	C.arms.set_main(C, "blade", 0); C.step(DT, DT)
	ok(C.art.jets == null or not C.art.jets.visible, "no engines on another weapon")
	print("HAM ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	quit(int(bad > 0))
func _reset(C: Node, S: Node) -> void:
	C.x = 0.0; C.z = 0.0; C.yaw = 0.0; C.vyaw = 0.0; C.cam_yaw = 0.0; C.act = null; C.y = 0.0; C.air = false; C.combo_n = 0
	S.enemies.list.clear()
