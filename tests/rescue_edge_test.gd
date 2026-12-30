extends SceneTree
## The captain falls at the far edge of the land, in every realm: the eye stays over the ground through the whole rescue,
## also while it glides over a hill and when a blow shakes it.
##   godot --headless --fixed-fps 60 --path . --script tests/rescue_edge_test.gd [-- --from=0 --to=12 --n=6]   (RESCUE EDGE PASS / FAIL)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	var from := 0; var to := 12; var N := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from = int(a.substr(7))
		elif a.begins_with("--to="): to = int(a.substr(5))
		elif a.begins_with("--n="): N = int(a.substr(4))
	await process_frame; root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var B := root.get_node("Battle"); var W := root.get_node("World"); C.player_input = false
	var R := RandomNumberGenerator.new(); R.seed = 11 + from; var bad := 0; var falls := 0
	for m in range(from, to):
		G.dev_enter(m); await fr(20); G.dev.close()
		for i in N:
			var a := R.randf() * TAU; var r := R.randf_range(130.0, 159.0); falls += 1
			C.x = sin(a) * r; C.z = cos(a) * r; C.y = C.floor_at(C.x, C.z); C.cam_yaw = R.randf() * TAU; B.hearts = 3; C._take(); await fr(20); C.iframe_t = 0.0
			var K := root.get_node("Cam"); var way := i % 3   # (0: a plain fall, 1: while the view still glides over from beyond a hill, 2: with a blow that knocks the eye down)
			if way == 1: var g := Vector3(sin(a + 0.35) * r, 0, cos(a + 0.35) * r); g.y = W.height(g.x, g.z) + 2.0; K.glide_from(g, Vector3(C.x, C.y + 1.0, C.z), 0.6)
			C.knock_out()
			var low := INF; var at := ""
			while C.mode == "down":
				if way == 2 and int(C.rescue.u * 60.0) % 40 == 5: K.push(0, -1, 0, 0.8); K.shake(0.8)
				await process_frame
				var c: Vector3 = C.camera.global_position; var h := c.y - maxf(C.ground_y(c.x, c.z), W.height(c.x, c.z))
				if h < low: low = h; at = "%.2f s, the eye %.0f m out, he %.0f m" % [C.rescue.u, Vector2(c.x, c.z).length(), Vector2(C.x, C.z).length()]
			if low < 0.3: bad += 1; print("  FAIL way ", way, " realm %d (%.0f, %.0f): the eye %.2f m over the ground at %s" % [m + 1, sin(a) * r, cos(a) * r, low, at])
	print("RESCUE EDGE %s: %d falls, %d bad" % ["PASS" if bad == 0 else "FAIL", falls, bad]); quit(bad)
