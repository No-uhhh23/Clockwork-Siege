extends SceneTree
## Screenshots of the integrated game (cloud: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/game_shots.gd -- --out=shots/game):
## the title with its attract battle, realm 1 on foot, the developer's panel, and the castle's fall mid-cinematic.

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
