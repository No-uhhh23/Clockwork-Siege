extends SceneTree
## The fireworks (scripts/fx/hanabi.gd) against a night sky, every look at five ages: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/hanabi_shot.gd -- --out=DIR
func _init() -> void:
	var out := "shots/hanabi"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out); await process_frame
	root.size = Vector2i(1600, 900); root.get_node("World").process_mode = Node.PROCESS_MODE_DISABLED
	var h := Node3D.new(); root.add_child(h); root.get_node("World").build(0, 0, h); root.get_node("World").day.show(57.0)
	for c in root.get_node("World").root.get_children(): if c is GeometryInstance3D: c.visible = false
	var F := KsHanabi.new(); h.add_child(F); var cam := Camera3D.new(); h.add_child(cam); cam.current = true; cam.fov = 60; cam.position = Vector3(0, 30, 75); cam.far = 3000
	for i in KsHanabi.LOOKS.size(): F.fire(Vector3(-54 + 36 * (i % 4), 8 if i > 3 else 40, 0), 6.0, 15.0, i)
	var t := 0.0
	for at in [0.6, 1.3, 1.7, 2.3, 3.0, 4.2]:
		while t < at: F.step(0.05); t += 0.05
		await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/h%.1f.jpg" % [out, at], 0.92)
	print("HANABI done"); quit()
