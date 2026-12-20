extends SceneTree
## Renders the main scene to a PNG for a visual check.
## Run: xvfb-run godot --rendering-driver opengl3 --path . --script tests/shots.gd -- --out=shots
## (On Noah's PC, run it without xvfb-run and the driver flag.)

func _init() -> void:
	var out := "shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	for i in 8:
		await process_frame
	var path := out.path_join("main.png")
	root.get_texture().get_image().save_png(path)
	print("SHOT saved ", path)
	quit()
