extends SceneTree
## Screenshots of the integrated game (cloud: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/game_shots.gd -- --out=shots/game):
## the title with its attract battle, the developer's panel, every plot filled (on foot + map view), and the castle's fall.

func _init() -> void:
	await process_frame
	var out := "shots/game"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle")
	await _wait(3.0); _shot(out, "title")
	G.dev_enter(0)
	await _wait(2.0); G.dev.open(); G.dev.tab = "towers"; G.dev.draw()
	await _wait(1.0); _shot(out, "dev")
	G.dev.act("fill"); G.dev.close()
	# the castle, the captain and a tower on every plot together: on foot, then the map view
	await _wait(3.0); _shot(out, "filled_foot")
	var C: Node = root.get_node("Captain")
	C.release_control()
	await _wait(2.5); _shot(out, "filled_map")
	C.take_control(G.camera)
	G.dev.act("n", [20]); G.dev.act("s", ["kohitsuji"]); G.dev.act("s", ["inu"])
	G.dev.opts.wall = false
	await _wait(4.0)
	B.gate = 0.0; B.defeat()
	await _wait(2.6); _shot(out, "breach")
	quit()

func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000: await process_frame

func _shot(out: String, n: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(n + ".png")); print("SHOT ", n)
