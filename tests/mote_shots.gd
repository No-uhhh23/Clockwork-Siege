extends SceneTree
## Pictures of the light motes near and far, and of an explosion with its embers: they are small bright points, never flat diamonds across the view.
##   xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1280x720 --path . --script tests/mote_shots.gd -- --out=DIR
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	var out := "/tmp"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var P := root.get_node("Possess"); var F := root.get_node("FX"); var W := root.get_node("World")
	await fr(10); G.dev_enter(2); await fr(60); G.dev.close(); await fr(20)
	if P.active: P.exit("foot")
	C.x = 0.0; C.z = 40.0; C.y = C.ground_y(0.0, 40.0); C.cam_yaw = 0.0; await fr(60)
	seed(7)
	var c: Vector3 = C.camera.global_position; var b: Basis = C.camera.global_basis
	for i in 60:
		var d := 3.0 + 14.0 * randf(); var p: Vector3 = c - b.z * d + b.x * (randf() - 0.5) * d * 1.5 + b.y * (randf() - 0.3) * d * 0.8; var s: float = [0.12, 0.3, 0.6, 1.0][i % 4]
		F.add.add(p.x, p.y, p.z, 0, 0, 0, 2.0, s, s, [[3.0, 2.2, 1.0], [3.0, 1.0, 0.7], [1.0, 2.4, 3.0]][i % 3], 0.9, null)
	await fr(12); await shot(out + "/motes.png")
	await fr(150); F.explosion(C.x + 1.0, C.y, C.z + 9.0, 4.0, "fire"); await fr(9); await shot(out + "/blast.png")
	quit()
func shot(to: String) -> void:
	RenderingServer.render_loop_enabled = true; await fr(2); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(to); RenderingServer.render_loop_enabled = false
