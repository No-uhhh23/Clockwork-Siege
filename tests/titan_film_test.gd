extends SceneTree
## Every titan's entrance (TitanFilm) through the real game loop: the fight holds still, the eye never goes under the land, the titan stands on its ridge at
## the end, then everything is as it was; also skipped, cut short by a new battle, with the titan gone, and two titans one after the other.
##   godot --headless --fixed-fps 60 --path . --script tests/titan_film_test.gd -- [--part=0..3]   (0-2: five titans each, 3: the rest; run side by side)
var fails := 0
func ok(c: bool, what: String) -> void:
	if not c: fails += 1
	print("  ok   " if c else "  FAIL ", what)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	var S := root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.settings().intros = true; S.settings().tips = false
	root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var P := root.get_node("Possess"); var H := root.get_node("Hud"); var E := root.get_node("Enemies")
	var B := root.get_node("Battle"); var Bo := root.get_node("Bosses"); var Cm := root.get_node("Cam"); var W := root.get_node("World"); var Wv := root.get_node("Waves")
	var part := -1
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = int(a.get_slice("=", 1))
	var i := 0; var F: Node
	for id: String in Wv.TITANS:
		if part >= 0 and i / 5 != part: i += 1; continue
		if i % 5 == 0:
			G.dev_enter([1, 8, 11][i / 5]); await fr(60); G.dev.close(); S.settings().intros = true; await fr(20)   # (the Developer's World plays without close-ups)
			if P.active: P.exit("foot")
			F = H.intro.film; E.clear(); Bo.clear()
			for k in 30: E.spawn(Wv.ENEMY_DEFS[k % 6].id, B.path_for(B.paths[0].gi), 100.0 + k * 2.0, 0.0)
			await fr(20); H.intro.reset()
		var path: Object = B.paths[(i * 7) % B.paths.size()]; var e: Foe = E.spawn(id, path, maxf(0.0, path.ext_s - 70.0), 0.0, {"scale": Wv.titan_scale(id, 7)}); i += 1
		var n := 0
		while F.boss == null and n < 200: await fr(1); n += 1
		ok(F.boss == e, "%s: its entrance begins (after %d frames)" % [id, n])
		if F.boss != e: continue
		var s0: float = e.s; var hp: float = C.hp; var low := 99.0; var jump := 0.0; var was := Vector3.INF; var frames := 0; var sim: float = E.sim_t; var high := -99.0; var hid := true; var seen := false
		while F.boss == e and frames < 900:
			await fr(1); frames += 1
			if F.boss != e: break
			var c: Vector3 = Cm.camera.global_position
			low = minf(low, c.y - W.height(c.x, c.z))
			if was != Vector3.INF and absf(F.t - F.HILL - F.CLIMB) > 0.1: jump = maxf(jump, was.distance_to(c))
			was = c; var b: Dictionary = Bo.inst[e.uid]
			if F.t < F.HILL and b.root.visible: hid = false
			if F.t > F.HILL + F.CLIMB + 0.3: seen = b.root.visible; high = b.root.position.y - W.ground_y(b.root.position.x, b.root.position.z)
			if E.root3d.visible: ok(false, "the crowd is out of the picture"); break
		ok(absf(frames / 60.0 - F.DUR) < 0.4, "%s: runs %.1f s" % [id, frames / 60.0])
		ok(low > 0.5 and jump < 1.6, "%s: the eye stays over the land (%.1f m) and moves smoothly (%.2f m a frame at most)" % [id, low, jump])
		ok(hid and seen and absf(high) < 0.3, "%s: unseen behind the hill, then stands on the ridge (%.2f m off the ground)" % [id, high])
		ok(E.sim_t - sim < 0.05 and C.hp >= hp, "%s: the fight held still (%.3f s, life %.1f to %.1f)" % [id, E.sim_t - sim, hp, C.hp])
		await fr(4)
		ok(E.root3d.visible and not H.intro.hold and not Cm.film.is_valid() and Bo.film == null and e.alive and e.s >= s0 and e.s < path.ext_s, "%s: all as it was, it walks on from %.0f m (was %.0f)" % [id, e.s, s0])
		ok(Bo.inst[e.uid].root.position.distance_to(Vector3(e.x, e.y, e.z)) < 1.0, "%s: back on its road" % id)
		E.kill(e); await fr(90)
	if part >= 0 and part != 3: print("TITAN FILM PASS" if fails == 0 else "TITAN FILM FAIL %d" % fails); quit(fails); return
	G.dev_enter(1); await fr(60); G.dev.close(); S.settings().intros = true; await fr(20)
	if P.active: P.exit("foot")
	F = H.intro.film; E.clear(); Bo.clear(); await fr(20); H.intro.reset()
	# skipped
	var wait := func():
		for k in 400:
			if F.boss != null: return
			await fr(1)
		ok(false, "an entrance begins")
	var mk := func(id: String) -> Foe: return E.spawn(id, B.paths[0], 50.0, 0.0, {"scale": 1.0})
	var e1: Foe = mk.call("raijin"); await fr(100)
	await wait.call()
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true
	# still swinging his sword as it starts: five presses a second do not skip it, one after a pause does, and the titan stands there
	var last := -1.0
	while F.boss != null and F.t < 2.3:
		if F.t - last > 0.2: last = F.t; root.push_input(ev.duplicate())
		await fr(1)
	ok(F.boss != null, "presses of a fight going on do not skip it")
	while F.boss != null and F.t < 2.9: await fr(1)
	root.push_input(ev); await fr(3)
	ok(F.boss == null and not H.intro.hold and E.root3d.visible, "a click skips it")
	ok(Bo.inst[e1.uid].root.visible, "the titan is there after the skip")
	ok(Bo.inst[e1.uid].root.find_children("*", "VisualInstance3D", true, false).all(func(v): return v.layers == 1), "and off the film's own light layer")
	for at in [[0.8, KEY_ESCAPE], [2.05, KEY_SPACE]]:   # while it is still behind the hill
		E.kill(e1); await fr(90); e1 = mk.call("raijin"); await fr(100); await wait.call()
		while F.boss != null and F.t < at[0]: await fr(1)
		var ky := InputEventKey.new(); ky.keycode = at[1]; ky.physical_keycode = at[1]; ky.pressed = true; root.push_input(ky); await fr(3)
		ok(F.boss == null and Bo.inst[e1.uid].root.visible, "skipped at %.1f s it is there" % at[0])
	# two at once: one after the other
	E.kill(e1); await fr(90); var a: Foe = mk.call("gasha"); var b2: Foe = mk.call("nio"); var met := {}
	for k in 1600:
		await fr(1)
		if F.boss != null: met[F.boss.id] = true
	ok(met.size() == 2 and a.alive and b2.alive, "two titans: both are shown (%s)" % [met.keys()])
	E.kill(a); E.kill(b2); await fr(90)
	# the titan is gone while it is on the screen; a new battle begins in the middle of it
	var c1: Foe = mk.call("mukuro")
	await wait.call()
	await fr(200); E.kill(c1); await fr(700); ok(F.boss == null and not H.intro.hold, "the titan dies behind the picture: it ends")
	mk.call("ozaru")
	await wait.call()
	await fr(240); G.dev_enter(2); await fr(120)
	ok(H.intro.film.boss == null and not Cm.film.is_valid() and Bo.film == null, "a new battle cuts it off")
	S.settings().intros = false; E.spawn("kagebo", B.paths[0], 50.0, 0.0); await fr(200); ok(H.intro.film.boss == null, "close-ups off: no entrance")
	print("TITAN FILM PASS" if fails == 0 else "TITAN FILM FAIL %d" % fails); quit(fails)
