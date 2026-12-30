extends SceneTree
## Pictures of the aimed pairs firing in the real game (both guns must flash):
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/twin_aim_shot.gd -- --out=/tmp/twin
func _init() -> void:
	var out := "/tmp/twin"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	root.size = Vector2i(1280, 720)
	root.disable_3d = true
	for i in 30: await process_frame
	root.get_node("Game").dev_enter(0)
	for i in 20: await process_frame
	var C: Node = root.get_node("Captain")
	C.player_input = false; C.look_from_gear = false
	seed(7)
	for g in [["bow", 3, [100, 101, 103]], ["sling", 4, [100, 130]]]:
		C.arms.si[g[0]] = g[1]
		C.arms.set_main(C, g[0], g[1])
		C.inp.aim = true; C.inp.atk = true
		var last := -1; var n := 0
		for i in 400:
			C.hp = C.hp_max; C.cam_pitch = 0.0
			await process_frame
			if i < 90 or C.arms.shots == last: last = C.arms.shots; continue   # (a picture just after a shot)
			last = C.arms.shots
			root.disable_3d = false
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%d.png" % [g[0], n]))
			root.disable_3d = true
			n += 1
			if n == 2: break
		C.inp.atk = false; C.inp.aim = false
		for i in 20: await process_frame
	print("TWIN SHOTS saved in ", out)
	quit()
