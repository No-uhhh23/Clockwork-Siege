extends SceneTree
## Gear upgrades he holds stand beside his level until they are spent (Dec 24). Picture: xvfb-run ... --rendering-driver opengl3 ... -- --out=FILE.jpg
##   godot --headless --fixed-fps 60 --path . --script tests/gear_hint_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func Kit_check() -> void:
	var K: GDScript = load("res://scripts/ui/kit.gd")
	ok(K.vow_name("Vow of a Hundred Barrels") == "A Hundred Barrels" and K.vow_name("Vow of the Inferno") == "Inferno" and K.vow_name("Vow of Ash") == "Ash", "a vow's name starts with a capital")
func _init() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	root.size = Vector2i(1280, 720)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	if out != "": RenderingServer.render_loop_enabled = false
	var G := root.get_node("Game"); var H := root.get_node("Hud"); var A := root.get_node("Armory")
	await fr(10); G.dev_enter(0); await fr(30)
	var F: Control = H.foot; var slots: Array = A.SLOTS.map(func(q): return q[0])
	for s in slots: A.st(s).tok = 0; A.st(s).u = 0
	A.st(slots[-1]).r = 0   # (only what he wears has a next look)
	await fr(5); ok("look in" in F.lv_name.get_parsed_text() and not "gear upgrade" in F.lv_name.get_parsed_text(), "none in hand: %s" % F.lv_name.get_parsed_text())
	A.st(slots[0]).tok = 1; await fr(5); ok("1 gear upgrade " in F.lv_name.get_parsed_text(), "one: %s" % F.lv_name.get_parsed_text())
	A.st(slots[1]).tok = 2; await fr(5); ok("3 gear upgrades" in F.lv_name.get_parsed_text(), "three: %s" % F.lv_name.get_parsed_text())
	print("  text ", F.lv_name.get_content_width(), " of ", F.lv_name.size.x, ", ", F.lv_name.get_content_height(), " high")
	ok(F.lv_name.get_content_width() <= 268, "it fits the badge")
	if out != "":
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		root.get_texture().get_image().save_jpg(out)
	for s in slots: A.st(s).r = 0; A.st(s).u = A.cap() - 5; A.st(s).tok = 5
	await fr(5); ok(F.lv_name.get_content_width() <= F.lv_name.size.x, "the longest fits: %s, %d of %d" % [F.lv_name.get_parsed_text(), F.lv_name.get_content_width(), F.lv_name.size.x])
	for s in slots: A.st(s).tok = 1; A.st(s).u = A.cap()
	await fr(5); ok(not "gear upgrade" in F.lv_name.get_parsed_text(), "at the realm's limit it asks for nothing: %s" % F.lv_name.get_parsed_text())
	# one find, one note; a vow's name starts with a capital
	for s in slots: A.st(s).u = 0; A.st(s).tok = 0
	Kit_check()
	var L := root.get_node("Loot"); var C := root.get_node("Captain"); root.get_node("Battle").wave = 30
	for k in 2:   # the first is within what the realm gives, the second over it: then it must not say he has one more
		for c in H.cards.get_children(): c.queue_free()
		C.x = -30.0; await fr(3); L.drop_gear(0.0, 30.0, "tok_" + slots[1]); await fr(5); C.x = L.gears[0].x; C.z = L.gears[0].z; await fr(60)
		var said: Array = H.cards.get_children().map(func(c): return " ".join(c.find_children("*", "RichTextLabel", true, false).map(func(l): return l.get_parsed_text())))
		var told: String = H.toasts.get_child(0).get_child(0).get_parsed_text() if H.toasts.get_child_count() and H.toasts.get_child(0).get_child_count() and H.toasts.get_child(0).get_child(0) is RichTextLabel else str(H.toasts.get_child_count())
		if k == 0: ok(L.gears.is_empty() and A.st(slots[1]).tok == 1 and said.size() == 1 and "Upgrade +1" in said[0], "one gear upgrade picked up, one note: %s" % [said])
		else: ok(A.st(slots[1]).tok == 1 and said.is_empty() and H.toasts.get_child_count() > 0, "one too many: no gear note, but told what became of it: %s %s" % [said, told])
		while A.room(slots[1]) > 0: A.note_find(slots[1])
	# weapon upgrades that come together: one card that counts on; after a pause a new one starts at 1
	var up := func() -> Array: return H.cards.get_children().filter(func(c): return not c.is_queued_for_deletion() and "Weapon Upgrade" in str(c.get_meta("txt", ""))).map(func(c): return c.get_meta("txt"))
	for c in H.cards.get_children(): c.queue_free()
	H._ups.at = -9999; await fr(3)
	H.weapon_ups(1, 1); H.weapon_ups(1, 2); await fr(5); H.weapon_ups(1, 3); await fr(5)
	ok(up.call().size() == 1 and "+3 Weapon Upgrades" in up.call()[0] and "3 in hand" in up.call()[0], "three weapon upgrades, one card: %s" % [up.call()])
	H._ups.at = Time.get_ticks_msec() - 3500; H.weapon_ups(1, 4); await fr(5)
	ok("+1 Weapon Upgrade[" in up.call()[-1] and "4 in hand" in up.call()[-1], "later on it counts anew: %s" % [up.call()])
	print("GEAR HINT PASS" if fails == 0 else "GEAR HINT FAIL"); quit(fails)
