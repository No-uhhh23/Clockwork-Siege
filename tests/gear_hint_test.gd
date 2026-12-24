extends SceneTree
## Gear upgrades he holds stand beside his level until they are spent (Dec 24). Picture: xvfb-run ... --rendering-driver opengl3 ... -- --out=FILE.jpg
##   godot --headless --fixed-fps 60 --path . --script tests/gear_hint_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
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
	for s in slots: A.st(s).u = A.cap() - 5; A.st(s).tok = 5
	await fr(5); ok(F.lv_name.get_content_width() <= F.lv_name.size.x, "the longest fits: %s, %d of %d" % [F.lv_name.get_parsed_text(), F.lv_name.get_content_width(), F.lv_name.size.x])
	for s in slots: A.st(s).tok = 1; A.st(s).u = A.cap()
	await fr(5); ok(not "gear upgrade" in F.lv_name.get_parsed_text(), "at the realm's limit it asks for nothing: %s" % F.lv_name.get_parsed_text())
	print("GEAR HINT PASS" if fails == 0 else "GEAR HINT FAIL"); quit(fails)
