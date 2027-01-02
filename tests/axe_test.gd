extends SceneTree
## The axes' blows (CapAxe): every one winds up, strikes and comes back without a jump of hand, axe or body, meets a foe in front of him,
## and a random fight (clicks, holds, throws, dodges, jumps, sprints, swaps of weapon; steps of 1/60 to 1/15 s) leaves nothing stuck.
## godot --headless --fixed-fps 60 --path . --script tests/axe_test.gd [-- --seed=1]
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
var bad := 0
func ok(c: bool, s: String) -> void:
	print(("  ok   " if c else "  FAIL ") + s); bad += int(not c)
func _init() -> void:
	await process_frame
	var CA: GDScript = load("res://scripts/captain/cap_axe.gd")   # (named here it would be compiled before the autoloads)
	var sd := 1
	for a in OS.get_cmdline_user_args(): if a.begins_with("--seed="): sd = int(a.substr(7))
	var S = load("res://scenes/captain/captain_test.tscn").instantiate(); S.playable = false
	root.add_child(S); await process_frame
	var C: Node = root.get_node("Captain"); C.set_process(false); var I: Dictionary = C.inp
	S.tower_stub.list.clear()
	for e in S.enemies.list: e.alive = false
	# 1. every blow, on its own
	for form in [1, 4]:
		C.arms.set_main(C, "axe", form)
		var two: bool = C.rig.weaponL != null
		for id in (["onetwo", "scissor", "cyclone", "tandem", "back", "doom", "doomR"] if two else ["hew", "rip", "reaper", "hook", "riser", "fell", "fellR"]):
			C.x = 0.0; C.z = 0.0; C.yaw = 0.0; C.vyaw = 0.0; C.cam_yaw = 0.0; C.act = null; C.y = 0.0; C.air = false; C.art.fury = 0.0; C.art.rage_t = 0.0
			S.enemies.list.clear()
			var e: Dictionary = S.add_dummy(Vector3(0, 0, 2.6)); e.hp = 1e9; e.max_hp = 1e9
			for i in 30: C.step(DT, DT)
			C._start.copy_from(C.P)
			C.act = { kind = "cut", M = CA.blow(id), idx = 0, last = false, t = 0.0, hits = {}, first = true, player = true, tgt = null, step = 0.0, quaked = false, fresh = false, sfx = true, flN = 0, echoed = false, bonus = 0.0 }
			var A: Dictionary = C.act; var h0: int = e.hits
			var ph: Vector3 = C.P.h; var pq: Quaternion = C.P.q; var jump := 0.0; var turn := 0.0; var low := 9.0; var n := 0
			while C.act == A and n < 200:
				C.step(DT, DT); n += 1
				jump = maxf(jump, C.P.h.distance_to(ph)); turn = maxf(turn, C.P.q.angle_to(pq)); ph = C.P.h; pq = C.P.q
				low = minf(low, C.blade_at(A, A.t)[1].y)
			ok(e.hits > h0 and jump < 0.45 and turn < 1.6 and n < 100 and low > -0.9 and is_finite(C.P.h.length()), "%-8s %2d frames, foe hit %d, hand <= %.2f and axe <= %.2f rad a frame, lowest edge %.2f" % [id, n, e.hits - h0, jump, turn, low])
	# 2. a random fight
	seed(sd); C.x = 0.0; C.z = 0.0
	var seen := {}; var hung := 0; var worst := 0; var still := 0.0
	for k in 9000:
		if k % 60 == 0:
			S.enemies.list = S.enemies.list.filter(func(e): return e.alive and Vector2(e.x - C.x, e.z - C.z).length() < 14.0)
			for i in 6 - mini(6, S.enemies.list.size()):
				var a := randf() * TAU; var e: Dictionary = S.add_dummy(Vector3(C.x + sin(a) * 4.0, 0, C.z + cos(a) * 4.0)); e.hp = randf_range(20.0, 900.0); e.max_hp = 900.0
		if randf() < 0.004: C.arms.set_main(C, ["axe", "axe", "axe", "blade", "hammer", "bow"].pick_random(), randi() % 5 if randf() < 0.8 else 0)
		if randf() < 0.004: C.arms.set_main(C, "axe", randi() % 5)
		I.atk_down = randf() < 0.12
		if I.atk_down: I.atk = true; I.atk_held = 0.0
		elif I.atk: I.atk_held += DT; I.atk = randf() < 0.93
		I.aim_down = randf() < 0.01; I.dodge_hit = randf() < 0.01; I.jump_hit = randf() < 0.01
		if randf() < 0.03: I.move = Vector2(randi_range(-1, 1), randi_range(-1, 1)); I.sprint = randf() < 0.5
		C.cam_yaw += randf_range(-0.05, 0.05)
		if randf() < 0.002: C.hurt(5.0)
		C.hp = maxf(C.hp, 60.0)
		var dt: float = [DT, DT, DT * 3.0, 1.0 / 15.0, 0.0].pick_random()
		C.step(dt, DT)
		if C.act and C.act.kind == "cut": seen[C.act.M.get("kind", "")] = true
		still = still + dt if C.art.fly_ax.size() else 0.0
		hung = maxi(hung, int(still > 2.0))
		if not is_finite(C.P.h.length()) or not is_finite(C.x): bad += 1; print("  FAIL not a number at step ", k); break
	I.atk = false; I.atk_down = false; I.aim_down = false; I.move = Vector2.ZERO; I.sprint = false; I.jump_hit = false; I.dodge_hit = false
	C.arms.set_main(C, "axe", 4)   # (a fight that ends with the bow up rightly hides what hangs in his hand)
	for i in 240: C.step(DT, DT)
	ok(C.act == null and C.art.fly_ax.is_empty() and C.rig.weapon.visible and hung == 0, "a random fight of 9000 steps leaves him free, the axes in his hands")
	ok(["hew", "rip", "reaper", "fell", "onetwo", "scissor", "doom"].all(func(x): return seen.has(x)), "blows seen: %s" % [seen.keys()])
	print("AXE ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	quit(int(bad > 0))
