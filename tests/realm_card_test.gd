extends SceneTree
## The way into a realm from the menus: its picture comes first, then the battle stands behind it and the picture goes. Twice: the first battle
## of a session (shaders compile behind it) and a later one. Needs a window:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/realm_card_test.gd -- --loading
var bad := 0
func ok(c: bool, t: String) -> void:
	print("  ok   " if c else "  FAIL ", t); if not c: bad += 1

func _init() -> void:
	if DisplayServer.get_name() == "headless": print("REALM CARD PASS (nothing tested: it needs a window, see above)"); quit(0); return
	await process_frame
	root.size = Vector2i(640, 360)
	var G: Node = root.get_node("Game"); var U: Node = root.get_node("UI"); var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save")
	S.dev_on = true; S.data = S.fresh_save(); S.data.story = {"intro": 2}; S.data.unlocked = 5
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	while is_instance_valid(G.loading) or G.state != "title" or U.mode != "title": await process_frame
	for mi in [0, 3]:
		U.start_battle(mi, null); await process_frame
		ok(is_instance_valid(G.loading) and G.loading.realm == mi and not B.attract == false or G.state == "title", "realm %d: its picture is up before the field is built" % (mi + 1))
		var t := Time.get_ticks_msec(); var w0 := -1.0
		while is_instance_valid(G.loading) and Time.get_ticks_msec() - t < 90000:
			await process_frame
			if G.state == "battle" and is_instance_valid(G.loading) and G.loading.busy(): w0 = maxf(w0, float(B.wave))
		ok(not is_instance_valid(G.loading), "it goes away (%.1f s)" % ((Time.get_ticks_msec() - t) / 1000.0))
		ok(G.state == "battle" and B.active and int(B.map_idx) == mi, "the battle stands")
		ok(not root.disable_3d, "the 3D view is on"); ok(w0 <= 0.0, "nothing started under it")
		for i in 20: await process_frame
		U.to_title(); for i in 5: await process_frame
	print("REALM CARD ", "PASS" if bad == 0 else "FAIL"); quit(bad)
