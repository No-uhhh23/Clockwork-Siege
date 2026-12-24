extends SceneTree
## Out in the field a refused key says why (Hud.tell), a remark stays away (Hud.toast), and only the newest is on the screen.
##   godot --headless --fixed-fps 60 --path . --script tests/tell_test.gd      Pictures: xvfb-run ... --rendering-driver opengl3 ... -- --out=DIR
var fails := 0
var out := ""
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func shown() -> Array:
	var H := root.get_node("Hud"); var L := []
	for c in H.toasts.get_children():
		if c.is_visible_in_tree() and not c.is_queued_for_deletion(): L.append(c.get_child(0).get_parsed_text())
	return L
func press(a: String) -> void:
	for d in [true, false]:
		var e := InputEventAction.new(); e.action = a; e.pressed = d; Input.parse_input_event(e)
		for i in 3: await process_frame
func shot(n: String) -> void:
	if out == "": return
	for i in 24: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n]); RenderingServer.render_loop_enabled = false
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	root.size = Vector2i(1920, 1080)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	if out != "": RenderingServer.render_loop_enabled = false; DirAccess.make_dir_recursive_absolute(out)
	var G := root.get_node("Game"); var H := root.get_node("Hud"); var W := root.get_node("World"); var C := root.get_node("Captain"); var L := root.get_node("Loot"); var B := root.get_node("Battle")
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 30: await process_frame
	ok(H.field, "he stands in the field")
	H.toast("a remark"); ok(shown().is_empty(), "a remark stays away there")
	var pl = W.plots[0]; pl.open = true; var t = G.raise_tower(pl, "yagura", true)
	for i in 5: await process_frame
	C.x = t.x + 4.0; C.z = t.z + 4.0; C.y = C.ground_y(C.x, C.z); L.gold = 0; root.get_node("Save").dev_on = false
	for i in 20: await process_frame
	G.dev.opts.gold = false; L.gold = 0; await press("g_enhance"); ok(str(shown()).contains("gold"), "G without the gold says why: %s" % [shown()]); await shot("no_gold")
	C.toast("Iron Stomp ready in 3 s"); await process_frame
	ok(shown() == ["Iron Stomp ready in 3 s"], "only the newest shows: %s" % [shown()])
	root.get_node("Bus").emit("checkKept", 10); await process_frame; ok(str(shown()).contains("again here"), "the safe wave is told"); await shot("wave10")
	H.setField(false); H.toast("a remark"); H.toast("another"); for i in 3: await process_frame
	ok(shown().size() == 3, "inside the castle every remark shows: %s" % [shown()]); H.setField(true)
	print("TELL PASS" if fails == 0 else "TELL FAIL"); quit(fails)
