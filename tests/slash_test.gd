extends SceneTree
## The slash of the charged dash (scripts/captain/cap_slash.gd): what its arc passes over is cut once, all across its width and at any step length;
## what lies outside is not; it flies on when he hops away and is gone after; the tip line of a dash has no zigzag.
##   godot --headless --fixed-fps 60 --path . --script tests/slash_test.gd
var bad := 0
func ok(b: bool, s: String) -> void:
	print(("ok   " if b else "FAIL ") + s)
	if not b: bad += 1
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var C: Node = root.get_node("Captain"); var E: Node = root.get_node("Enemies"); var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save"); var A: Node = root.get_node("Arms")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false
	seed(7); G.start_battle(0)
	C.player_input = false
	for n in [C, G]: n.set_process(false); n.set_physics_process(false)
	A.S(); S.data.arms.got["blade"] = 1; S.data.arms.main = "blade"
	var P: GamePath = B.path_for(0)
	for form in [1, 2, 3, 4]:
		S.data.arms.lv["blade"] = form * 10; A.sync()
		for hz: float in [144.0, 60.0, 20.0]:
			E.clear(); C.art.clear_slashes()
			var dt := 1.0 / hz; var w: float = C.arms.slash_of(C.arms.lv_e("blade")).w
			var c := P.L * 0.45; var foes := []
			for i in 6: foes.append(E.spawn("hitsuji", P, c, 0.0, {"hp_mul": 1e7}))
			G.step_sim(1.0 / 60.0)
			# five abreast from tip to tip, 6 m ahead (inside the width), and one well outside it
			C.yaw = 0.6; var d := Vector2(sin(C.yaw), cos(C.yaw))
			C.x = foes[0].x - d.x * 7.0; C.z = foes[0].z - d.y * 7.0; C.y = C.ground_y(C.x, C.z)
			var at := []
			for i in 6:
				var s: float = [-0.92, -0.5, 0.0, 0.5, 0.92, 1.45][i] * w
				at.append(Vector2(C.x + d.x * 7.0 + d.y * s, C.z + d.y * 7.0 - d.x * s))
			var hits := [0, 0, 0, 0, 0, 0]; var hp := []
			var put := func():
				for i in 6: foes[i].x = at[i].x; foes[i].z = at[i].y; foes[i].y = C.ground_y(at[i].x, at[i].y)
			put.call()
			for e in foes: hp.append(e.hp)
			C.art.fly_slash({ x = C.x + d.x, z = C.z + d.y, dx = d.x, dz = d.y, w = w, range = 14.0, speed = 30.0, form = form, dmg = 1.0, full = 99, shot = _shot(C, d), skew = 0.12 if form < 4 else 0.3, pair = form == 4, cuts = true })
			var near: Array = E.in_radius(at[2].x, at[2].y, w * 1.6)
			var n := 0
			while C.art.slashes.size() and n < 1000:
				C.art.step_slashes(dt); n += 1
				for i in 6: if foes[i].hp < hp[i]: hits[i] += 1; hp[i] = foes[i].hp
			ok(hits == [1, 1, 1, 1, 1, 0], "form %d at %d steps a second: cut %s (%d in reach), gone after %.2f s" % [form, int(hz), hits, near.size(), n * dt])
	# the real move: hold, let go, hop away in mid flight; and the white line's path
	E.clear()
	C.act = null; C.mode = "idle"; C.ctl = true; C.x = 0.0; C.z = 60.0; C.y = C.ground_y(0, 60); C.cam_yaw = 0.0; C.yaw = 0.0
	var thrown := false; var worst := 0.0
	for k in 170:
		var I: Dictionary = C.inp; I.atk_down = k == 2; I.atk = k >= 2 and k < 55; I.atk_held = (k - 2) / 60.0 if I.atk else 0.0
		C.step(1.0 / 60.0, 1.0 / 60.0); root.get_node("FX").update(1.0 / 60.0)
		if C.act != null and C.act.kind == "iaiDash":   # each point further along the dash than the one before
			var pts: Array = C.tip_line.pts
			for i in range(1, pts.size()): worst = maxf(worst, pts[i - 1].p.z - pts[i].p.z)
		if C.art.slashes.size() and not thrown: thrown = true;
	ok(thrown, "the held dash throws it"); ok(C.art.slashes.is_empty(), "it flies on when he leaves, and is gone again")
	ok(worst < 0.25, "the tip's line runs forward along the dash (most it turns back: %.2f m)" % worst)
	C.mode = "idle"; C.arms.swing_slash(C, 0.0, 1.0)
	for k in 8: root.get_node("FX").update(1.0 / 60.0)
	ok(C.art.slashes.size() == 2, "the heavenly pair throws two"); C.despawn()
	ok(C.art.slashes.is_empty(), "none is left when he is gone")
	# up and down a hill: each step's points go on from the height the last step's ended at (else the line is a stair)
	G.start_battle(11); C.player_input = false; E.clear(); A.sync()
	var hill := []
	for i in 72:
		var p := Vector2(sin(i * TAU / 72), cos(i * TAU / 72)) * (45.0 + 3.0 * (i % 9)); hill.append([C.ground_y(p.x, p.y + 14.0) - C.ground_y(p.x, p.y + 4.0), p])
	hill.sort_custom(func(u, v): return u[0] < v[0])
	for h in [hill[0], hill[71]]:
		for hz: float in [144.0, 60.0, 30.0]:
			C.act = null; C.mode = "idle"; C.ctl = true; C.x = h[1].x; C.z = h[1].y; C.y = C.ground_y(C.x, C.z); C.cam_yaw = 0.0; C.yaw = 0.0; C.tip_line.clear()
			var stair := 0.0; var steps := 0; var tip := 0.0
			for k in int(1.6 * hz):
				var I: Dictionary = C.inp; var t := k / hz; I.atk_down = k == 2; I.atk = k >= 2 and t < 0.92; I.atk_held = t if I.atk else 0.0
				var dash: bool = C.act != null and C.act.kind == "iaiDash"
				C.step(1.0 / hz, 1.0 / hz)
				if not dash or C.act == null: continue
				# the nine points of this step: the last at the tip, the first a ninth of the way on from where the last step left it
				var q: Array = C.tip_line.pts; var end: float = q[-1].p.y; steps += 1
				if steps > 2 and q.size() > 9: stair = maxf(stair, absf(q[-9].p.y - tip) - absf(end - tip) * 0.5)
				tip = end
			ok(steps > 3 and stair < 0.06, "a dash over %.1f m of hill at %d steps a second: no stair in the tip's line (%.2f m, %d steps)" % [h[0], int(hz), stair, steps])
	print("SLASH %s" % ("PASS" if bad == 0 else "FAIL %d" % bad)); quit(1 if bad else 0)
func _shot(C: Node, d: Vector2) -> Object:
	var p: Object = root.get_node("Combat").new_proj(); p.kind = "slash"; p.dtype = "pierce"; p.src = C.src; p.speed = 30.0; p.vx = d.x * 30.0; p.vz = d.y * 30.0; p.alive = true
	return p
