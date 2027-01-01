extends SceneTree
## Trees that come down (scripts/world/felling.gd): cut, blown over, trampled; who stands under one; the captain's way is free, then barred again when it has grown back.
##   godot --headless --fixed-fps 60 --path . --script tests/fell_test.gd
var bad := 0
func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "BAD   ") + what); if not c: bad += 1
func fr(n: int) -> void:
	for i in n: await process_frame

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; await fr(5)
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies"); var A: Node = root.get_node("Arms")
	var S: Dictionary = root.get_node("Save").data; S.story = {"intro": 99}; S.unlocked = 12; S.capXp = 0
	var go := func(mi: int) -> void:
		root.get_node("UI").start_battle(mi, null); await fr(20)
		for i in 400: if G._loading_up(): await process_frame
		B.wave = 5; B.state = "wave"; B.hold_first = false; await fr(3)
	# his own weapons: how many strokes a tree takes, at level 1 and high up
	for lv in [0, 200000]:
		for w in ["staff", "blade", "axe", "hammer", "spear"]:
			S.capXp = lv; await go.call(0); A.S(); S.arms.got[w] = 1; S.arms.main = w if w != "staff" else S.arms.main; A.sync(); C.refresh_stats(); await fr(5)
			var F: KsFell = W.fell; var ts: Array = F.trees.filter(func(t): return t.kind == "pine" and t.up); var T: Dictionary = ts[0]; var n := 0; var way := Vector2(T.at.x, T.at.z).normalized()
			while T.up and n < 14:
				C.x = T.at.x - way.x * (T.r + 1.5); C.z = T.at.z - way.y * (T.r + 1.5); C.y = C.floor_at(C.x, C.z); C.yaw = atan2(way.x, way.y); C.cam_yaw = C.yaw; C.act = null; C.iframe_t = 9.0
				C.start_cut(true, C.yaw); n += 1
				for i in 90: if C.act != null: await process_frame
			ok(not T.up and n <= (6 if lv == 0 else 3) or not A.melee(w) and w != "staff", "%s, captain level %d: a pine (%.1f m, trunk %.2f m) is down after %d strokes" % [w, C.lv(), T.h, T.r, n])
	# a tower's shells, a titan's foot, a hammer's slam, the spear's whirl, a flying slash
	await go.call(0); var get1 := func(k: String) -> Dictionary: return W.fell.trees.filter(func(t): return t.kind == k and t.up)[0]
	var T1: Dictionary = get1.call("pine"); var n1 := 0
	while T1.up and n1 < 40: root.get_node("Ground").blast(T1.at.x + 0.8, T1.at.y + 0.2, T1.at.z, 1.6, "blast"); n1 += 1
	ok(not T1.up and n1 >= 3 and n1 < 8, "a small shell beside it: down after %d" % n1)
	T1 = get1.call("sakura"); root.get_node("Bosses")._footfall(null, T1.at + Vector3(1, 0, 0), 1.0, false); ok(not T1.up, "a titan's foot")
	var stand := func(T2: Dictionary) -> Vector2:
		var w2 := Vector2(T2.at.x, T2.at.z).normalized(); C.x = T2.at.x - w2.x * 2.2; C.z = T2.at.z - w2.y * 2.2; C.y = C.floor_at(C.x, C.z); C.yaw = atan2(w2.x, w2.y); return w2
	T1 = get1.call("pine"); stand.call(T1); C.art.ham_slam(0, 2.0); C.art.ham_slam(0, 2.0); ok(not T1.up, "the hammer's two smallest slams")
	T1 = get1.call("pine"); var w1: Vector2 = stand.call(T1)
	var sh: Object = root.get_node("Combat").new_proj(); sh.kind = "slash"; sh.dtype = "pierce"; sh.src = C.src; sh.speed = 30.0; sh.vx = w1.x * 30.0; sh.vz = w1.y * 30.0; sh.alive = true
	C.art.fly_slash({x = C.x, z = C.z, dx = w1.x, dz = w1.y, w = 4.0, range = 14.0, speed = 30.0, form = 1, dmg = 1.0, full = 99, shot = sh, skew = 0.1, pair = false, cuts = true}); await fr(60); ok(not T1.up, "a flying slash")
	# an automaton he drives walks them down; on foot he does not
	for who in ["foot", "auto"]:
		await go.call(0); if who == "auto": C.set_pilot("minigun", 3); await fr(20)
		for kd in ["pine", "sakura", "bamboo"]:
			T1 = W.fell.trees.filter(func(t): return t.kind == kd and t.up and W.fell.trees.all(func(o): return o == t or o.at.distance_to(t.at) > 2.6))[0]; var w3: Vector2 = stand.call(T1); C.cam_yaw = C.yaw; C.x -= w3.x; C.z -= w3.y; Input.action_press("cap_forward"); var n3 := 0; var held := 0
			while T1.up and n3 < 240: await process_frame; n3 += 1; held += 1 if T1.get("bent", 0.0) > 0.0 else 0
			Input.action_release("cap_forward")
			if who == "auto": ok(not T1.up and held >= 3 and held < 60, "the automaton pushes a %s over in %.2f s (%.1f m high)" % [kd, held / 60.0, T1.h]); var fw: Vector2 = W.fell.falling.back().way; ok(fw.dot(w3) > 0.8, "ahead of itself")
			else: ok(T1.up, "on foot a %s stands" % kd)
	T1 = W.fell.trees.filter(func(t): return t.kind == "pine" and t.up)[0]; var w4: Vector2 = stand.call(T1); for i in 6: W.fell.lean(T1.at.x - w4.x, T1.at.z - w4.y, 1.0, w4, 0.0, 1.0 / 60.0); await process_frame
	await fr(90); ok(T1.up and W.fell.bent.is_empty() and W.fell.shaking.is_empty(), "let go, it springs back"); C.set_pilot("")
	# the fall itself, and who stands under it: a tree with a road in its reach, and a foe held fast on that road
	S.capXp = 200000; await go.call(2); var F: KsFell = W.fell; var T := {}; var at := 0.0; var P: GamePath = null; var O := GamePath.Out.new()
	for z in F.trees:
		if not W.solids.near(z.at.x, z.at.z).any(func(o): return absf(o[0] - z.at.x) < 0.02): continue
		for p in B.paths: var n: Dictionary = p.nearest(z.at.x, z.at.z); if T.is_empty() and n.d > 2.5 and n.d < z.h * 0.8 and n.s > 8.0: T = z; P = p; at = n.s
	P.at(at, 0.0, O); var rp := Vector3(O.x, O.y, O.z); var way := Vector2(rp.x - T.at.x, rp.z - T.at.z).normalized(); C.x = 0.0; C.z = 20.0
	var foe: Object = E.spawn("kohitsuji", P, at, 0.0, {"hp_mul": 30.0}); foe.stun_t = 99.0; var hp0: float = foe.hp + foe.plates; await fr(2)
	ok(W.solids.deep(T.at.x, T.at.z, 0.4, T.at.y) > 0.1, "its trunk bars his way")
	F.blow(T.at.x - way.x, T.at.z - way.y, 3.0, 9.0); var t := 0.0; ok(not T.up and W.solids.deep(T.at.x, T.at.z, 0.4, T.at.y) < 0.01, "once it goes over it does not")
	var q: Dictionary = F.falling.filter(func(z): return z.T == T)[0]
	while root.get_node("Hud").intro is Object and root.get_node("Hud").intro.hold: await process_frame   # (a new foe's close-up holds time)
	while not q.hit and t < 12.0: await process_frame; t += 1.0 / 60.0
	t = q.t
	ok(q.hit and t > 0.8 and t < 3.2, "%.1f m of it land after %.1f s, %.0f degrees over" % [T.h, t, rad_to_deg(q.down)]); ok(foe.hp + foe.plates < hp0, "on a foe: %.0f of %.0f left" % [foe.hp + foe.plates, hp0])
	var tip: Vector3 = q.mi.transform * Vector3(0, T.h / T.s * 0.7, 0); ok(tip.y > W.height(tip.x, tip.z) - 0.4 and tip.y < W.height(tip.x, tip.z) + 2.6, "its crown lies on the land (%.1f m over it)" % (tip.y - W.height(tip.x, tip.z)))
	G.paused = true; var a0: float = q.lie; await fr(30); ok(is_equal_approx(a0, q.lie), "it waits while the battle is paused"); G.paused = false
	for i in 1200: if q.mi != null: await process_frame
	ok(q.mi == null and not F.falling.has(q), "and is gone after a while")
	B.wave += F.REGROW; await fr(500); ok(T.up and T.stump == null and W.solids.deep(T.at.x, T.at.z, 0.4, T.at.y) > 0.1 and F.growing.is_empty(), "%d waves later a new one stands there" % F.REGROW)
	ok((T.mm.multimesh.get_instance_transform(T.i) as Transform3D).is_equal_approx(Transform3D(T.b, T.at)) or DisplayServer.get_name() == "headless", "as tall as before")
	# all of them at once, in every realm: nothing may break, and it stays cheap
	for mi in [1, 3, 4, 7, 10, 11]:
		await go.call(mi); F = W.fell
		for z in F.trees: F.blow(z.at.x + 0.5, z.at.z, 1.0, 20.0)
		var t0 := Time.get_ticks_usec(); for i in 30: F.step(1.0 / 60.0)
		var us := (Time.get_ticks_usec() - t0) / 30.0; await fr(60); ok(F.trees.all(func(z): return not z.up) and us < 6000, "realm %d: %d trees down at once, %.2f ms a frame" % [mi + 1, F.trees.size(), us / 1000.0])
	G.to_title(); await fr(60); ok(W.fell != null and W.fell.trees.size() > 0, "behind the title too")
	print("FELL ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(1 if bad else 0)
