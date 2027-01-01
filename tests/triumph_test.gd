extends SceneTree
## The celebration after a won realm (scripts/game/triumph.gd): whatever he was doing when the last boss fell, it starts, ends in the results, and leaves nothing behind.
##   godot --headless --fixed-fps 60 --path . --script tests/triumph_test.gd
var bad := 0
var G: Node; var B: Node; var C: Node; var UI: Node; var K: Node; var T: Node; var W: Node

func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "BAD   ") + what); if not c: bad += 1
func fr(n: int) -> void:
	for i in n: await process_frame
func key(code := KEY_E) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = d; Input.parse_input_event(e); await process_frame
func click() -> void:
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = Vector2(300, 300); e.pressed = d; Input.parse_input_event(e); await process_frame
func battle(mi: int) -> void:
	UI.start_battle(mi, null); await fr(20)
	for i in 400:
		if not G._loading_up(): break
		await process_frame
	B.wave = 49; B.state = "between"; B.between_t = 99.0; B.spawners.clear(); root.get_node("Enemies").clear(); await fr(5)
## nothing of it may be left
func clean(what: String) -> void:
	await fr(3)
	ok(not T.on and not C.staged.is_valid() and T.fire.busy() == 0 and G.find_children("*", "KsStorySet", true, false).is_empty() and not G.cine._bars_on and T._hint.modulate.a == 0.0 and K.mode != "cine", "%s: all gone (camera %s)" % [what, K.mode])

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; await fr(5)
	G = root.get_node("Game"); B = root.get_node("Battle"); C = root.get_node("Captain"); UI = root.get_node("UI"); K = root.get_node("Cam"); T = G.triumph; W = root.get_node("World")
	var S: Node = root.get_node("Save"); S.data.story = {"intro": 99}; S.data.unlocked = 12; S.data.capXp = 200000
	var Ca: Node = root.get_node("Castle"); var Ps: Node = root.get_node("Possess")
	var how := {
		"on foot": func(): pass,
		"fallen": func(): C.iframe_t = 0.0; C.knock_out(); await fr(20); ok(C.mode == "down", "he lies there"),
		"in a tower": func(): C.enter_tower(root.get_node("Towers").list[0], true); await fr(20); ok(Ps.is_on(), "he is in the tower (%s, %s)" % [C.mode, Ps.is_on()]),
		"in the castle": func(): C.leap_castle(null, false); await fr(90); ok(C.in_castle(), "he is in the castle (%s)" % C.mode),
		"as an automaton": func(): C.set_pilot("nodachi"); await fr(5); ok(C.pilot != null, "he leads one"),
		"in the air": func(): C.air = true; C.y += 6.0; C.vy = 3.0; await fr(3),
		"at three times the speed": func(): G.speed = 3}
	var i := 0
	for n: String in how:
		if OS.get_cmdline_user_args().has("--one") and i > 0: break
		await battle([0, 3, 6, 11][i % 4]); i += 1
		if root.get_node("Towers").list.is_empty():
			var V: Dictionary = root.get_node("KsData").table("vows")
			for q in mini(6, W.plots.size()): root.get_node("Towers").build(W.plots[q], Ps.form_path(V[V.keys()[q * 7]].form))
		var Un: Node = root.get_node("Units"); await fr(5)
		# one of his soldiers stands right where the eye will be, one right in front of him
		var near: Array = Un.list.slice(0, 2); var st: Array = T.stand(); T._stood = -1
		for q in near.size(): near[q].x = st[0] * (st[2] + [3.0, -3.0][q]); near[q].z = st[1] * (st[2] + [3.0, -3.0][q])
		await how[n].call(); B.wave = 50; B.stats.wavesCleared = 50; B.victory()
		var s := 0
		while not T.on and s < 200: await process_frame; s += 1
		if not T.on: print("   ", [C.rig != null, C.rescue != null, W.get("built_ok"), G.camera != null, G.state, B.state, B.attract, G.bot.on, UI.mode, B.active])
		ok(T.on and C.mode == "idle" and C.pilot == null and not Ps.is_on() and not C.ctl and UI.mode != "result", "%s: it starts after %.1f s (%s)" % [n, s / 60.0, C.mode])
		var R := Vector2(C.x, C.z).length(); ok(R > Ca.outer_r() + 6.0 and R < 75.0 and absf(C.y - C.floor_at(C.x, C.z)) < 0.05 and W.solids.deep(C.x, C.z, 0.45, C.y) < 0.02, "%s: he stands free, %.0f m out" % [n, R])
		for u in Un.list: if u.alive and absf((Vector3(u.x, 0, u.z) - T._d * T._r).dot(T._side)) < 6.5 and (Vector3(u.x, 0, u.z) - T._d * T._r).dot(T._d) > -9.0 and (Vector3(u.x, 0, u.z) - T._d * T._r).dot(T._d) < 12.0: ok(false, "a soldier in the picture")
		var posts: Array = T._moved.duplicate()
		if i % 2:   # to its end by itself
			while T.on and not T.shown and s < 1400: await process_frame; s += 1
			ok(T.shown and UI.mode == "result" and absf(T.t - T.SHOW) < 0.1 and W.day.hour > 56.9, "%s: the results by themselves at %.1f s, hour %.0f" % [n, T.t, W.day.hour])
		else:
			# he is still fighting as it begins: clicks, W, D, space and a held key; none of it is meant for this
			while T.t < 6.0: await key([KEY_W, KEY_D, KEY_SPACE, KEY_E][randi() % 4]); await click(); await fr(randi() % 14)
			ok(T.on and not T.shown, "%s: the last blows of his fight do not skip it (%.1f s)" % [n, T.t]); await fr(45); await key(); ok(T.shown and UI.mode == "result" and W.day.hour > 56.9, "%s: any key brings them (%.1f s, hour %.0f)" % [n, T.t, W.day.hour])
		await fr(120); ok(T.on and UI.mode == "result", "it goes on behind them")
		match i % 4:
			0: UI.clear(); B.continue_free(); G.resume_control(); ok(posts.size() > 0, "%d soldiers made room" % posts.size()); await process_frame; T.stop(); ok(posts.all(func(q): return not is_instance_valid(q[0]) or Vector2(q[0].x - q[1], q[0].z - q[3]).length() < 1.0), "and are back at their posts"); await clean(n + ", endless"); await fr(30); ok(C.ctl and C.alive() and B.state == "between", "he walks on (%s, %s)" % [C.mode, B.state])
			1: G.to_title(true); await clean(n + ", campaign")
			2: UI.start_battle(1, null); await fr(30); await clean(n + ", next realm"); ok(W.day.hour < 2.0, "and there it is morning")
			3: G.to_title(); await clean(n + ", title")
	# a calm key after the first seconds, and one who keeps pressing because he wants on
	await battle(0); B.wave = 50; B.victory(); while not T.on: await process_frame
	while T.t < T.FIRST - 0.3: await process_frame
	await key(); ok(not T.shown, "never in the first seconds"); await fr(50); await key(); ok(T.shown, "a calm key at %.1f s" % T.t); await fr(5)
	await battle(0); B.wave = 50; B.victory(); while not T.on: await process_frame
	while not T.shown and T.t < 11.0: await key(KEY_SPACE); await fr(6)
	ok(T.t < T.PRESSED + 2.0 and T.shown, "who keeps pressing gets his results at %.1f s" % T.t)
	# left in the middle of it, and won twice at once
	await battle(0); B.wave = 50; B.victory(); await fr(150); ok(T.on, "on"); G.to_title(); await clean("left in the middle"); await fr(200); ok(UI.mode != "result", "no results over the title")
	await battle(0); B.wave = 50; B.victory(); await fr(20); G.to_title(); await fr(200); ok(not T.on, "left before it began: it does not come")
	print("TRIUMPH ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(1 if bad else 0)
