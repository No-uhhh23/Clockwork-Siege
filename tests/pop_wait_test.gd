extends SceneTree
## A choice that comes up by itself in the middle of a fight can't be clicked before he has seen it (UI.READ): clicks as fast as he shoots,
## a button held down, number keys, at x1 and x3. One he opens himself with U is not slowed down.
##   godot --headless --path . --script tests/pop_wait_test.gd [-- --speed=3]   (POP PASS / FAIL)
##   real mouse: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . --script tests/pop_wait_test.gd -- --real [--out=DIR]
var fails := 0
var real := false
var speed := 1.0
var out := ""
var G: Node; var C: Node; var U: Node; var W: Node; var B: Node; var H: Node

func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await process_frame
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; root.push_input(e)
	await fr(1)
func mouse(p: Vector2, down: bool) -> void:
	if real:
		var q := root.get_screen_transform() * p
		OS.execute("xdotool", ["mousemove", str(int(q.x)), str(int(q.y)), "mousedown" if down else "mouseup", "1"])
	else:
		var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true)
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = p; e.global_position = p; root.push_input(e, true)
	await process_frame
func cards() -> Array: return U.root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())
func at(b: Control) -> Vector2: return b.get_global_transform_with_canvas() * (b.size / 2)
func shot(n: String) -> void:
	if out == "": return
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)

## clicks on the first card as fast as he can until it is taken; returns [ms since it could first be seen, clicks]
func hammer(opened: Callable) -> Array:
	var t0 := Time.get_ticks_msec(); var n := 0; var seen := -1; var p := Vector2(960, 540)
	while Time.get_ticks_msec() - t0 < 6000:
		if opened.call():
			var bs := cards()
			if bs.size(): p = at(bs[0])
			if seen < 0 and bs.size() and alpha(bs[0]) > 0.02: seen = Time.get_ticks_msec()
		elif seen >= 0: return [Time.get_ticks_msec() - seen, n]
		await mouse(p, true); await mouse(p, false); n += 1
	return [-1, n]
func alpha(c: CanvasItem) -> float:
	var a := 1.0; var q: Node = c
	while q is CanvasItem: a *= q.modulate.a; q = q.get_parent()
	return a
func late(r: Array, what: String) -> void: ok(r[0] >= 600 and r[0] < 1100, "%s: picked %d ms after it came into view (%d clicks)" % [what, r[0], r[1]])

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a == "--real": real = true
		if a.begins_with("--speed="): speed = float(a.substr(8))
		if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); C = root.get_node("Captain"); U = root.get_node("UI"); W = root.get_node("World"); B = root.get_node("Battle"); H = root.get_node("Hud")
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(0)
	for i in 900:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	G.dev.close(); H.guide.l_end(true); H.guide.visible = false
	if real: root.disable_3d = true
	B.rights = 9; W.plots[0].open = true
	var t: Tower = G.raise_tower(W.plots[0], "yagura", true); U.tw.snooze[t] = 1e9
	await secs(0.5); await fr(30)
	while U.choice_open: await key(KEY_ESCAPE); await fr(5)
	Engine.time_scale = speed
	var open := func(): return U.choice_open

	# a tower's cards come up while he shoots
	t.kp = float(t.kill_level()[t.level + 1]); U.tw.snooze.erase(t)
	late(await hammer(open), "tower cards"); ok(t.level == 2, "and it is the card under the mouse")
	U.tw.snooze[t] = 1e9; await secs(1.2); Engine.time_scale = speed
	# the button held down from before, let go over a card long after
	t.kp = float(t.kill_level()[t.level + 1]); await mouse(Vector2(960, 540), true); U.tw.snooze.erase(t)
	while not U.choice_open: await process_frame
	await fr(4); var p := at(cards()[0]); await shot("waiting")
	if out: await secs(0.7); await shot("waiting_seen")
	await secs(1.6); await shot("ready"); await mouse(p, false); await fr(5)
	ok(U.choice_open and t.level == 2, "a button held from before picks nothing when it is let go")
	await key(KEY_ESCAPE); ok(not U.choice_open, "Esc leaves it"); await secs(1.0)
	# pressed just before the wait ends, let go just after
	U.tw.snooze.erase(t)
	while not U.choice_open: await process_frame
	while U._choice_from - Time.get_ticks_msec() > 60: await process_frame
	await mouse(p, true); await secs(0.3); await mouse(p, false); await fr(5)
	ok(U.choice_open and t.level == 2, "a press begun too early picks nothing either")
	await key(KEY_ESCAPE); await secs(1.0)
	# number keys
	U.tw.snooze.erase(t)
	while not U.choice_open: await process_frame
	var t0 := Time.get_ticks_msec()
	while U.choice_open and Time.get_ticks_msec() - t0 < 5000: await key(KEY_1)
	ok(t.level == 3 and Time.get_ticks_msec() - t0 >= 1000, "key 1 picks after %d ms, the view's way there included" % (Time.get_ticks_msec() - t0))
	U.tw.snooze[t] = 1e9; await secs(1.2)
	# opened by himself: only the view's way to the tower, as before
	t.kp = float(t.kill_level()[t.level + 1]); U.tw.upgrade_choice(t); t0 = Time.get_ticks_msec()
	while U.choice_open and Time.get_ticks_msec() - t0 < 5000: await key(KEY_ESCAPE if U._choice_from <= Time.get_ticks_msec() else KEY_1)
	ok(t.level == 3 and Time.get_ticks_msec() - t0 < 750, "opened by himself: ready after %d ms" % (Time.get_ticks_msec() - t0))
	await secs(1.0)
	# its vow, then the castle's own questions
	U.tw.snooze.erase(t); late(await hammer(open), "vows"); ok(t.level == 4, "sworn"); await secs(1.2)
	var Ca: Node = root.get_node("Castle")
	for q in [["ascension cards", func(): root.get_node("CastleCards").offer()], ["castle works", func(): Ca.offer_works()], ["keep's weapon", func(): Ca.offer_tree()]]:
		q[1].call()
		if not U.choice_open: print("  (", q[0], ": nothing to ask)"); continue
		late(await hammer(open), q[0]); await secs(0.5)
		while U.choice_open: await key(KEY_ESCAPE); await fr(5)
		await secs(0.7)
	# one after another: the next question is not answered by the clicks for the last
	U.choice("One", "", [{"name": "a"}, {"name": "b"}], func(_i): U.choice("Two", "", [{"name": "a"}, {"name": "b"}], func(_j): pass, {"pop": true}), {"pop": true})
	late(await hammer(func(): return U.choice_open and U.root.find_children("*", "Label", true, false).any(func(l): return l.text == "One")), "first of two")
	late(await hammer(open), "second of two")
	# the end of a battle: its buttons come in last, and nothing unseen can be pressed
	var hit := [0]; var R: Control = U._results(false, Color.WHITE); var go := Button.new(); go.text = "Start over"; go.pressed.connect(func(): hit[0] += 1)
	R.head("m_castle", "Defeat", "x"); R.buttons([go]); await fr(3)
	late(await hammer(func(): return hit[0] == 0), "results")
	Engine.time_scale = 1.0
	print("POP PASS" if fails == 0 else "POP FAIL %d" % fails); quit(mini(1, fails))
