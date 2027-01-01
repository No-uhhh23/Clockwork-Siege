extends SceneTree
## "Weapon found": wherever he stands, the weapon rises from free ground (not in a boulder, house, tower or the castle's wall) and the eye sees it.
##   HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . --script tests/find_place_test.gd -- [--realms=7,9,12] [--n=40]
func fr(n := 1) -> void: for i in n: await process_frame
func _init() -> void:
	var realms := [5, 7, 9, 12]; var N := 30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--realms="): realms = Array(a.substr(9).split(",")).map(func(q): return int(q))
		if a.begins_with("--n="): N = int(a.substr(4))
	await fr(); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(20)
	var sd := 5
	for a in OS.get_cmdline_user_args(): if a.begins_with("--seed="): sd = int(a.substr(7))
	seed(sd)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var W := root.get_node("World"); var S := root.get_node("Save"); var H := root.get_node("Hud"); var A := root.get_node("Arms"); var K := root.get_node("Castle"); var P := root.get_node("Possess"); var M := root.get_node("Cam"); var T := root.get_node("Towers")
	S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; S.settings().hints = false; S.settings().tips = false
	var bad := 0; var n := 0; var turned := 0; var free := 0; var wet := 0; var waits := 0
	for realm in realms:
		G.dev_enter(realm - 1); await fr(60); G.dev.close()
		if G.story.on: G.story.finish()
		G.dev.act("fill"); await fr(10)
		if P.active: P.exit("foot")
		var Ro := []
		for p in W.map.props: if p.kind in ["rock", "basalt", "ember"]: for t in p.pts: if Vector2(t[0], t[2]).length() < 120: Ro.append(t)
		for i in N:   # in open country he keeps his way
			var a := randf() * TAU; var r := randf_range(28, 90); var p := Vector2(sin(a), cos(a)) * r; var fy := randf() * TAU; var q := p + Vector2(sin(fy), cos(fy)) * 2.2
			if W.solids.near(p.x, p.y).size() + W.solids.near(q.x, q.y).size() > 0 or W.wet_k(q.x, q.y) > 0 or T.list.any(func(t): return Vector2(t.x, t.z).distance_to(q) < 4.5) or absf(W.ground_y(p.x, p.y) - W.ground_y(q.x, q.y)) > 1.0: continue   # (ground_y: a bridge over the bed he stands in counts)
			free += 1
			if H.intro.find_way(p, fy, 2.2) != fy: bad += 1; print("BAD realm %d at %.1f %.1f: he turns for nothing" % [realm, p.x, p.y])
		for i in N:
			var a := randf() * TAU; var r: float = [K.outer_r() + randf_range(-2.0, 3.5), randf_range(25, 90)][i % 2]; var x := sin(a) * r; var z := cos(a) * r
			if i % 4 == 1 and Ro.size(): var t: Array = Ro.pick_random(); x = t[0] + sin(a) * 3.0; z = t[2] + cos(a) * 3.0
			if realm == 12 and i % 8 == 2: x = randf_range(-59, -49); z = randf_range(-10, -2)   # a dense field of basalt
			if i % 4 == 3: var tw = T.list.pick_random(); x = tw.x + sin(a) * 4.0; z = tw.z + cos(a) * 4.0
			C.x = x; C.z = z; C.y = C.ground_y(x, z); await fr(20); C.yaw = a + PI; var was: float = C.yaw
			S.data.arms.own.erase("horoku"); A.due = {"id": "horoku", "main": false}
			if not H.intro.start_find():
				waits += 1
				if A.due == null: bad += 1; print("BAD realm %d he %.1f %.1f: no scene, and nothing waits for him" % [realm, C.x, C.z])
				A.due = null; continue   # (among tall stones: it waits until he steps out)
			n += 1; wet += int(W.wet_k(H.intro.cur.x, H.intro.cur.z) > 0); turned += int(C.yaw != was); var c: Dictionary = H.intro.cur; var why := ""
			if W.solids.deep(c.x, c.z, 0.5, c.y) > 0.25: why = "in a stone or a house, %.2f m" % W.solids.deep(c.x, c.z, 0.5, c.y)
			for t in T.list: if Vector2(t.x - c.x, t.z - c.z).length() < 3.0: why = "in a tower"
			if Vector2(c.x, c.z).length() < K.wall_r() + 0.6 and Vector2(C.x, C.z).length() > K.wall_r(): why = "in the castle's wall"
			for k in 120:   # the eye never goes through a house, a boulder or a wall on its way
				await fr(); var q: Vector3 = M.camera.global_position
				if k > 2 and why == "" and W.solids.deep(q.x, q.z, 0.05, q.y) > 0.1: why = "the eye inside a stone or a house %d frames in" % k
			var e: Vector3 = M.camera.global_position; var d := Vector2(e.x - c.x, e.z - c.z); var l := d.length()
			if W.solids.cam_back(c.x, c.y + 0.9, c.z, d.x / l, d.y / l, l, (e.y - c.y - 0.9) / l) < l - 0.5: why += " hidden from the eye"
			if why != "": bad += 1; print("BAD realm %d he %.1f %.1f: %s" % [realm, C.x, C.z, why])
			H.intro.finish(); await fr(40)
	# a find due while he is in the castle waits until he steps out; calls he the next wave from inside, it is his without the scene
	var Ba := root.get_node("Battle"); var U := root.get_node("UI")
	S.data.arms.own.erase("horoku"); S.data.arms.own.erase("chakram"); Ba.sword_start = true; S.settings().intros = true; Ba.state = "between"; Ba.set("between_t", 60.0); C.x = 0.0; C.z = K.outer_r() + 6.0; C.y = C.ground_y(C.x, C.z); await fr(30)
	C.leap_castle(); await fr(90)
	var inside: bool = C.in_castle(); A.due = {"id": "horoku", "main": false}; await fr(150)
	if not inside or H.intro.cur != null or A.due == null: bad += 1; print("BAD in the castle %s: the find did not wait (cur %s due %s has %s on %s state %s)" % [inside, H.intro.cur, A.due, A.has("horoku"), H.intro.on(), Ba.state])
	C.pop_out(); var saw := false
	for k in 240: await fr(); saw = saw or H.intro.cur != null and H.intro.cur.id == "find"
	if not saw or C.in_castle(): bad += 1; print("BAD it never came when he stepped out")
	if H.intro.cur != null: H.intro.finish()
	await fr(60); C.leap_castle(); await fr(90); A.due = {"id": "chakram", "main": false}; await fr(60); Ba.state = "wave"; await fr(60)
	if not A.has("chakram") or H.intro.cur != null: bad += 1; print("BAD the next wave called from inside: not given")
	Ba.state = "between"; C.pop_out(); await fr(60); S.settings().intros = false
	# a new foe's close-up with a house between him and it: the eye cuts to it, it does not glide through the rooms
	var seen := 0; var E := root.get_node("Enemies")
	for realm in realms:
		G.dev_enter(realm - 1); await fr(60); G.dev.close()
		if G.story.on: G.story.finish()
		if P.active: P.exit("foot")
		var Ho := []
		for p in W.map.props + W.country: if p.kind in ["house", "hut", "ruinhouse", "ruinwall"]: for t in p.pts: if Vector2(t[0], t[2]).length() < 130 and Vector2(t[0], t[2]).length() > 30: Ho.append(t)
		Ho.shuffle()
		for t in Ho.slice(0, 14):
			var a := float(t[3]) + randf_range(-0.5, 0.5) + (PI if randf() < 0.5 else 0.0); var d := Vector2(sin(a), cos(a))
			C.x = t[0] + d.x * 5.0; C.z = t[2] + d.y * 5.0; C.y = C.ground_y(C.x, C.z); C.cam_yaw = a + PI; C.yaw = a + PI; await fr(40)
			E.clear() if E.has_method("clear") else null
			var f = E.spawn("ankylet", W.paths[0], W.paths[0].L * 0.5, 0.0, {}); await fr(2)
			if f == null: continue
			var at := Vector2(t[0] - d.x * 9.0, t[2] - d.y * 9.0)
			if W.solids.deep(at.x, at.y, 1.0, W.height(at.x, at.y)) > 0.0: f.alive = false; continue   # (foes walk on roads, not in houses)
			f.x = t[0] - d.x * 9.0; f.z = t[2] - d.y * 9.0; f.y = W.height(f.x, f.z)
			H.intro.start(f); seen += 1; var inn := 0
			for k in 60:
				await fr(); var q: Vector3 = M.camera.global_position
				if W.solids.deep(q.x, q.z, 0.05, q.y) > 0.1: inn += 1
			if inn > 1: bad += 1; print("BAD realm %d house at %.0f %.0f: the eye glides through it, %d frames" % [realm, t[0], t[2], inn])
			H.intro.finish(); f.alive = false; await fr(40)
	print("%d close-ups past a house; %d finds wait for a freer place" % [seen, waits])
	print("%d finds, he turned for %d (things in his way), %d out of water; in %d open places he keeps his way; %d bad" % [n, turned, wet, free, bad]); print("FIND PLACE ", "PASS" if bad == 0 and n > 20 and turned > 5 else "FAIL"); quit(bad)
