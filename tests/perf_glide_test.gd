extends SceneTree
## A glide between two quality tiers in the real game: it ends on just what a hard apply_tier gives (world, foes, troops, ink, castle, renderer),
## and no frame of it moves the world by more than a small step. godot --headless --fixed-fps 60 --path . --script tests/perf_glide_test.gd
func fr(n := 1) -> void: for i in n: await process_frame
func snap(W: Node) -> Dictionary:
	var c := 0
	for p in W.props:
		var m: MultiMesh = p.mm.multimesh; c += m.visible_instance_count if m.visible_instance_count >= 0 else m.instance_count
	var E := root.get_node("Enemies"); var U := root.get_node("Units"); var L = root.get_node("FX").look
	return {"meadow": W.meadow.n_on, "props": c, "fine": W.ground_mats[0].get_shader_parameter("fine"), "tier": W.meadow_tier, "birds": KsBirds.on,
		"foes": [E._mat.get_shader_parameter("detail"), E.lod_d, E._casters], "troops": [U._mat.get_shader_parameter("detail"), U._casters],
		"ink": [L._ink.visible, L._ink_mat.get_shader_parameter("ink_k")], "castle": load("res://scripts/castle/castle_view.gd").PIECE_MAT.get_shader_parameter("detail"),
		"view": [root.msaa_3d, root.mesh_lod_threshold, snappedf(root.scaling_3d_scale, 0.001)]}
func _init() -> void:
	await fr(); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var S := root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().quality = "auto"
	var G := root.get_node("Game"); var P := root.get_node("Perf"); var W := root.get_node("World"); G.dev_enter(0); await fr(40)
	P.tier = "high"; P.apply_tier(); var bad := 0; var us := 0; var n := 0
	for t in ["medium", "low", "lite", "low", "medium", "high", "ultra", "high"]:
		var up: bool = P.idx(t) > P.idx(P.key()); P.set_tier(t, "probe" if up else "lag")
		var was := snap(W); var step := [0, 0]
		for i in (170 if up else 60):
			var t0 := Time.get_ticks_usec(); P._glide(1.0 / 60.0); us += Time.get_ticks_usec() - t0; n += 1
			var now := snap(W); step = [maxi(step[0], absi(now.meadow - was.meadow)), maxi(step[1], absi(now.props - was.props))]; was = now
			if i % 6 == 0: await fr()
		await fr(40); var a := snap(W); P.apply_tier(); await fr(40); var b := snap(W)
		var ok: bool = str(a) == str(b) and not P.gliding(); if not ok: bad += 1
		print("  %s %-6s most in one frame: %d clumps, %d props; %s" % ["ok  " if ok else "FAIL", t, step[0], step[1], a if ok else "%s should be %s" % [a, b]])
	print("PERF GLIDE %s, %.2f ms a frame of glide" % ["PASS" if bad == 0 else "FAIL %d" % bad, us / 1000.0 / n])
	quit(0 if bad == 0 else 1)
