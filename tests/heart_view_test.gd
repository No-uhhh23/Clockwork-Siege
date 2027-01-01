extends SceneTree
## The fallen warden's heart: its close-up circles it in plain sight, wherever the warden fell (at the wall, beside a tower, among boulders).
##   HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . --script tests/heart_view_test.gd -- [--realms=5,12] [--n=24]      -> HEART VIEW PASS / FAIL
func fr(n := 1) -> void: for i in n: await process_frame
func _init() -> void:
	var realms := [5, 12]; var N := 24
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--realms="): realms = Array(a.substr(9).split(",")).map(func(q): return int(q))
		if a.begins_with("--n="): N = int(a.substr(4))
	await fr(); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(20); seed(7)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var S := root.get_node("Save"); var H := root.get_node("Hud"); var K := root.get_node("Castle"); var HB := root.get_node("HeartBoss")
	var E := root.get_node("Enemies"); var B := root.get_node("Battle"); var T := root.get_node("Towers"); var Cam := root.get_node("Cam"); var P := root.get_node("Possess"); var W := root.get_node("World")
	S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; S.settings().hints = false; S.settings().tips = false
	var bad := 0; var n := 0; var worst := 0.0; var sum := 0.0; var turn := 0.0
	for realm in realms:
		G.dev_enter(realm - 1); await fr(60); G.dev.close()
		if G.story.on: G.story.finish()
		S.settings().intros = true; G.dev.act("fill"); await fr(10)
		if P.active: P.exit("foot")
		var Ro := []
		for p in W.map.props: if p.kind in ["rock", "basalt", "ember"]: for t in p.pts: if Vector2(t[0], t[2]).length() < 120: Ro.append(t)
		for i in N:
			var a := randf() * TAU; var r: float = [K.outer_r() + randf_range(0.5, 6.0), randf_range(25, 80)][i % 2]; var x := sin(a) * r; var z := cos(a) * r
			if i % 4 == 1 and Ro.size(): var t: Array = Ro.pick_random(); x = t[0] + sin(a) * 3.0; z = t[2] + cos(a) * 3.0
			if i % 4 == 3: var tw = T.list.pick_random(); x = tw.x + sin(a) * 4.0; z = tw.z + cos(a) * 4.0
			if T.list.any(func(t): return Vector2(t.x - x, t.z - z).length() < 3.4): continue   # (no warden stands in a tower)
			var b := a + randf_range(-0.6, 0.6); var far := r + 7.0 if i % 3 else maxf(K.outer_r() + 1.0, r - 7.0)   # he stands near it, outside or towards the castle
			C.x = sin(b) * far; C.z = cos(b) * far; C.y = C.ground_y(C.x, C.z); C.cam_yaw = b; C.yaw = b; await fr(30)
			var e: Object = E.spawn("ne", B.paths[0], 30.0, 0.0, {}); e.heart_boss = 2; e.x = x; e.z = z; e.y = W.height(x, z); B.hearts = 2 + i % 2
			HB.drop(e); E.damage(e, 1e9, "true", null); await fr()
			if H.intro.cur == null or str(H.intro.cur.get("id")) != "heart": print("  no close-up at %d" % i); bad += 1; continue
			var seen := 0; var hid := 0; var f := 0; var a0 := INF; var turned := 0.0
			while H.intro.cur != null and f < 400:
				await fr(); f += 1
				if f < 36 or H.intro.cur == null or HB.drops.is_empty(): continue   # (the eye is on its way, or cuts)
				var eye: Vector3 = Cam.camera.global_position; var o: Vector3 = HB.drops[0].m.position; seen += 1
				if Cam._through(eye, o): hid += 1
				var an := atan2(eye.x - o.x, eye.z - o.z); turned += 0.0 if a0 == INF else absf(angle_difference(a0, an)); a0 = an
			var k := hid / maxf(1.0, seen); n += 1; sum += k; worst = maxf(worst, k); turn += turned
			if k > 0.1: bad += 1; print("BAD realm %d at %.1f %.1f (%.1f m from the middle, ring %.1f): hidden %d%% of the scene" % [realm, x, z, r, K.outer_r(), k * 100])
			while HB.drops.size(): await fr()
	print("%d hearts, %d badly seen, hidden %.0f%% on average, the eye turns %.1f rad" % [n, bad, 100.0 * sum / maxf(1, n), turn / maxf(1, n)])
	print("HEART VIEW PASS" if bad <= n / 12 and n > 0 else "HEART VIEW FAIL"); quit(0 if bad <= n / 12 and n > 0 else 1)
