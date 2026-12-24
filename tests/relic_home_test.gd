extends SceneTree
## What a playthrough with real keys found (Dec 24): a relic he carries is home as soon as E takes him into the castle; wall sections that fall together
## give one title; a title never lies on the boss bars or on what is told. Pictures: xvfb-run ... --rendering-driver opengl3 ... -- --out=DIR
##   godot --headless --fixed-fps 60 --path . --script tests/relic_home_test.gd
var fails := 0; var out := ""
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func key(k: Key) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); await fr(4)
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n]); RenderingServer.render_loop_enabled = false
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	root.size = Vector2i(1920, 1080)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	if out != "": RenderingServer.render_loop_enabled = false; DirAccess.make_dir_recursive_absolute(out)
	var G := root.get_node("Game"); var H := root.get_node("Hud"); var C := root.get_node("Captain"); var L := root.get_node("Loot"); var U := root.get_node("UI"); var Cs := root.get_node("Castle"); var Bus_ := root.get_node("Bus"); var W := root.get_node("Walls")
	await fr(10); G.dev_enter(0); await fr(30)
	var home := [0]; Bus_.on("relicEnshrined", func(_a = null, _b = null, _c = null): home[0] += 1)
	var titles := [0]
	L.drop_relic(0.0, 30.0, str(L.RELIC_BY.keys()[0]))
	ok(L.relics.size() > 0, "a relic lies on the field")
	if L.relics.size(): L.pick_relic(L.relics[0])
	C.x = 0.0; C.z = Cs.wall_r() + 2.4; C.y = C.ground_y(C.x, C.z); C.cam_yaw = PI; await fr(20)
	ok(L.carried() != null, "he carries it, standing at the wall")
	await key(KEY_E); await fr(30)
	ok(C.in_castle() or U.choice_open, "E takes him in"); ok(L.carried() == null, "and the relic is home")
	print("  choice open: ", U.choice_open, " mouse ", Input.mouse_mode)
	if U.choice_open: await key(KEY_1); await fr(30)
	await shot("home")
	if C.in_castle(): await key(KEY_E); await fr(20)
	ok(C.ctl and not paused, "E takes him out again")
	# three sections fall in two seconds
	H.setField(true)
	for i in 3:
		W.open(W.segs[i]); await fr(40)
		var n := 0
		for c in H.banner_l.get_children():
			if c.has_meta("banner") and not c.is_queued_for_deletion() and c != H._pre: n += 1; titles[0] = maxi(titles[0], 0) + (1 if not c.has_meta("counted") else 0); c.set_meta("counted", true)
	ok(titles[0] == 1, "three sections, one title: %d" % titles[0])
	# a title over a full stack
	for c in H.banner_l.get_children(): c.queue_free()
	H.tell("Not enough gold to repair"); H.goal_l.visible = true
	H.boss_col.custom_minimum_size.y = 150.0   # (as high as three bars)
	H.banner("Defeated", "Iron Pond Turtle", "", "boss"); await fr(25)
	var b: Control = null
	for c in H.banner_l.get_children(): if c.has_meta("banner") and c != H._pre: b = c
	var t: Control = H.toasts.get_child(0) if H.toasts.get_child_count() else null
	ok(b != null and t != null and b.global_position.y - 14.0 >= t.global_position.y + t.size.y - 1.0, "the title stands under what is told: %s, %s" % [b.global_position.y if b else -1, t.get_global_rect() if t else ""]); await shot("title")
	Bus_.emit("heartLost", 2); await fr(5)
	print("  hint ", H.key_l.visible, H.key_l.get_global_rect(), " button ", H.ready_btn.visible, H.ready_btn.get_global_rect(), " foes ", H.ahead.get_global_rect())
	if H.key_l.visible and H.ready_btn.visible: ok(not H.key_l.get_global_rect().intersects(H.ready_btn.get_global_rect()), "the hint is clear of the drum's button")
	await shot("hint")
	print("RELIC HOME PASS" if fails == 0 else "RELIC HOME FAIL"); quit(fails)
