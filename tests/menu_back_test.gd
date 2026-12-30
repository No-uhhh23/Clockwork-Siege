extends SceneTree
## Every menu off the title can be left: Esc does what its Back button does, and the codex keeps Back in view however far it is scrolled.
## godot --headless --path . --script tests/menu_back_test.gd   (BACK PASS / FAIL)
## With a real mouse and real keys (needs xdotool): xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path .
##   --script tests/menu_back_test.gd -- --real [--size=1920x1080] [--ui=1.6] [--out=DIR for pictures]
var U: Node
var fails := 0
var real := false
var out := ""

func ok(c: bool, what: String) -> void:
	print("ok   " if c else "FAIL ", what)
	if not c: fails += 1

func fr(n := 4) -> void: for i in n: await process_frame

func xd(a: Array) -> void: OS.execute("xdotool", PackedStringArray(a))

func esc() -> void:
	if real:
		xd(["keydown", "Escape"]); await create_timer(0.07).timeout; xd(["keyup", "Escape"]); await create_timer(0.25).timeout
	else:
		for down in [true, false]:
			var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.physical_keycode = KEY_ESCAPE; e.pressed = down
			Input.parse_input_event(e); await fr(2)
	await fr()

func at(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size / 2)

func click(c: Control) -> void:
	var p := Vector2(DisplayServer.window_get_position()) + root.get_screen_transform() * at(c)
	xd(["mousemove", str(int(p.x)), str(int(p.y))]); await create_timer(0.1).timeout
	xd(["mousedown", "1"]); await create_timer(0.06).timeout; xd(["mouseup", "1"]); await create_timer(0.3).timeout; await fr()

func find(t: String) -> Button:
	for b in U.root.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and (b.text.begins_with(t) or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(t))): return b
	return null

func seen(c: Control) -> bool:
	return c != null and c.is_visible_in_tree() and U.root.get_viewport_rect().encloses(c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))

func pic(n: String) -> void:
	if out == "": return
	await create_timer(0.6).timeout; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])

func _initialize() -> void:
	var size := Vector2i(1920, 1080); var ui := 1.0
	for a in OS.get_cmdline_user_args():
		if a == "--real": real = true
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
		if a.begins_with("--ui="): ui = float(a.substr(5))
	await process_frame
	root.size = size
	var S: Node = root.get_node("Save"); S.dev_on = true; S.data = S.fresh_save(); S.settings().ui = ui
	S.data.unlocked = 5; S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}
	for d in root.get_node("KsData").table("enemy_defs"): S.data.codex.enemies.append(d.id)
	U = root.get_node("UI"); U.apply_scale()
	if real:
		var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
		await create_timer(1.5).timeout; root.disable_3d = true
		U.title(); await fr(10)   # (Xvfb has no window manager: the first press only gives the window its focus and never becomes a click)
		xd(["mousemove", str(size.x * 5 / 8), str(size.y / 2)]); await fr(); xd(["click", "1"]); await create_timer(0.5).timeout
	U.title(); await fr(10)

	# the codex and the armory's long tabs: Back in view at the top and at the very bottom, Esc leads out
	for t in ["enemies", "bosses", "towers", "vows", "relics"]:
		if t == "relics": U.relics(t)
		else: U.codex(t)
		await fr(12)
		var sc: ScrollContainer = U.root.find_children("*", "ScrollContainer", true, false)[0]
		var b := find("Back"); var p0 := at(b) if b else Vector2.ZERO
		ok(seen(b), "%s: Back is in view" % t)
		var end := sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page
		sc.scroll_vertical = int(end); await fr()
		ok(end > 60.0 and sc.scroll_vertical > 60, "%s: scrolls (%d)" % [t, end])
		ok(seen(b) and at(b).is_equal_approx(p0), "%s: Back stays there at the bottom" % t)
		ok(seen(sc), "%s: the whole panel fits the screen" % t)
		await pic("tab_" + t)
		await esc(); ok(U.mode == "title", "%s: Esc leads to the title" % t)
	await esc(); ok(U.mode == "title", "Esc on the title does nothing")

	# the other menus off the title
	for q in [["campaign", func(): U.campaign(), "title"], ["settings", func(): U.settings(U.title), "title"], ["armory gear", func(): U.relics("gear"), "title"],
			["armory charms", func(): U.relics("charms"), "title"], ["armory relics", func(): U.relics("relics"), "title"], ["controls", func(): U.controls(U.title), "title"],
			["export code", func(): U.text_box("x", "y", U.title), "settings"], ["a yes/no question", func(): U.confirm("Sure?", func(): fails += 1, U.title), "title"],
			["save files", func(): U.Saves.open(), "title"]]:
		U.title(); q[1].call(); await fr(8); await pic(q[0].replace("/", "").replace(" ", "_"))
		await esc(); ok(U.mode == q[2], "%s: Esc leads to the %s (%s)" % [q[0], q[2], U.mode])
	U.title(); S.data.gear.slots.weapon = {"r": 2, "u": 7, "tok": 2, "tq": 0}; U.relics("gear"); await fr()
	var f: Node = U.forge("weapon", "Weapon")
	if f:
		await fr(); await esc(); ok(U.mode == "relics", "the Forge over the armory: Esc closes only the Forge")
		await esc(); ok(U.mode == "title", "and once more leaves the armory")

	if real:   # as a player: click Codex, wheel to the bottom, Esc; again, and out by the button
		for way in ["Esc", "Back"]:
			U.title(); await fr(10); await click(find("Codex"))
			for i in 50:
				if U.mode == "codex": break
				await create_timer(0.1).timeout
			await fr(); ok(U.mode == "codex", "a click on Codex opens it")
			var sc: ScrollContainer = U.root.find_children("*", "ScrollContainer", true, false)[0]
			var c := Vector2(DisplayServer.window_get_position()) + root.get_screen_transform() * at(sc)
			xd(["mousemove", str(int(c.x)), str(int(c.y))]); xd(["click", "--repeat", "25", "--delay", "15", "5"]); await create_timer(0.3).timeout
			ok(sc.scroll_vertical > 300, "the wheel scrolls it (%d)" % sc.scroll_vertical)
			if way == "Esc": await esc()
			else:
				await click(find("Back"))
				for i in 50:
					if U.mode == "title": break
					await create_timer(0.1).timeout
			ok(U.mode == "title", "%s leaves it from down there" % way)

	# in a battle Esc still pauses, and closes the pause menu and what hangs off it
	U.start_battle(0, null); await fr(5)
	for i in 600:
		if root.get_node("Battle").active and U.mode == "none": break
		await process_frame
	U.open_pause(); await fr(); ok(U.pause_open, "pause opens"); await esc(); ok(not U.pause_open and not paused, "Esc resumes")
	for q in ["settings", "controls"]:
		U.open_pause(); U.call(q, U.open_pause); await fr(); ok(find("Done" if q == "settings" else "Back").find_children("*", "Label", true, false).is_empty(), "%s in the pause menu makes no promise about Esc" % q)
		await esc(); ok(not U.pause_open and not paused and U.mode == "none", "%s in the pause menu: Esc goes back to the fight" % q)
	print("BACK PASS" if fails == 0 else "BACK FAIL (%d)" % fails)
	quit(1 if fails else 0)
