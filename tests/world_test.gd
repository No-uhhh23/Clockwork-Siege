extends SceneTree
## World + Nav + Cam test. Headless: builds all 12 maps, checks heights, plots, water, and that the GDScript Nav port traces the
## same routes V6.2 did (world.json "routes", exported from the running original). Prints WORLD PASS / FAIL.
##   godot --headless --path . --script tests/world_test.gd
## Screenshots (3 maps, strategic camera + a low view): xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/world_test.gd -- --shots=shots

func _init() -> void:
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	await process_frame
	var KsData = root.get_node("KsData")
	var World = root.get_node("World")
	var Nav = root.get_node("Nav")
	var Cam = root.get_node("Cam")
	var holder := Node3D.new()
	root.add_child(holder)
	var fails: Array = []
	var maps: Array = KsData.table("maps")
	var posts := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--posts="): posts = int(a.substr(8))
	var which := range(maps.size()) if shots == "" else [0, 3, 10]
	for i in which:
		var t0 := Time.get_ticks_msec()
		World.build(i, posts, holder)
		var ms := Time.get_ticks_msec() - t0
		var W = World
		var id: String = maps[i].id
		# heights: finite, plateau at the castle, plots on their pads
		var h0: float = W.height(0, 0)
		if absf(h0 - W.castle_h) > 0.05: fails.append("%s castle height %.3f vs %.3f" % [id, h0, W.castle_h])
		for x in [-500.0, -150.0, -60.0, 0.0, 37.5, 111.9, 300.0]:
			if not is_finite(W.height(x, x * 0.7)): fails.append("%s height NaN at %s" % [id, x])
		if W.plots.size() < 6: fails.append("%s plots %d" % [id, W.plots.size()])
		# nav: same routes as V6.2
		var want: Array = W.map.routes
		var got: Array = Nav.routes
		var worst := 0.0
		if posts > 0:
			pass   # bought posts block cells, so the routes rightly differ from the export (made with none)
		elif want.size() != got.size():
			fails.append("%s routes %d, V6.2 %d" % [id, got.size(), want.size()])
		else:
			for r in want.size():
				var a: Array = want[r].pts; var b: PackedVector2Array = got[r].pts
				if a.size() != b.size():
					worst = maxf(worst, 99.0); continue
				for k in a.size():
					worst = maxf(worst, Vector2(a[k][0], a[k][1]).distance_to(b[k]))
			if worst > 0.25: fails.append("%s routes differ from V6.2 by %.2f m" % [id, worst])
		var fl: Vector2 = Nav.flow(maps[i].spawns[0][0] * 0.8, maps[i].spawns[0][1] * 0.8)
		if fl == Vector2.ZERO: fails.append("%s no flow at spawn 0" % id)
		if W.paths.size() != got.size(): fails.append("%s World.paths %d vs routes %d" % [id, W.paths.size(), got.size()])
		print("%-8s build %4d ms (nav %4d ms)  plots %2d  routes %2d (V6.2 %2d, worst %.3f m)  props %2d  water %.2f" % [id, ms, Nav.ms, W.plots.size(), got.size(), want.size(), worst, W.props.size(), W.water_y])
		if shots != "":
			DirAccess.make_dir_recursive_absolute(shots)
			Cam.attach()
			Cam.reset(0, 4)
			Cam.camera.get_parent().remove_child(Cam.camera)
			holder.add_child(Cam.camera)
			Cam.camera.current = true
			for f in 40:
				await process_frame
			root.get_texture().get_image().save_png("%s/world_%s.png" % [shots, id])
			Cam.mode = "external"
			Cam.camera.position = Vector3(-38, W.height(-38, 52) + 7, 52)
			Cam.camera.look_at(Vector3(0, W.castle_h + 4, 0))
			for f in 10:
				await process_frame
			root.get_texture().get_image().save_png("%s/world_%s_low.png" % [shots, id])
			Cam.camera.queue_free(); Cam.camera = null
	# a post bought mid-battle (World.add_post): a plot at once, ground levelled, Nav blocks it, paths rebuilt
	if shots == "":
		World.build(1, 0, holder)
		var n0: int = World.plots.size()
		var t0 := Time.get_ticks_msec()
		var pl = World.add_post()
		var ms := Time.get_ticks_msec() - t0
		World.add_post()
		if pl == null or World.plots.size() != n0 + 2: fails.append("add_post: plots %d -> %d" % [n0, World.plots.size()])
		else:
			var dh: float = absf(World.height(pl.x + 2.0, pl.z) - World.height(pl.x - 2.0, pl.z))
			if dh > 0.05: fails.append("add_post: ground not level (%.2f m)" % dh)
			if not Nav.is_blocked(pl.x, pl.z): fails.append("add_post: Nav does not block the post")
			if World.paths.size() != Nav.routes.size(): fails.append("add_post: paths not rebuilt")
			if pl.ring == null or pl.pad == null: fails.append("add_post: no pad / ring")
		print("add_post  %d ms, plots %d -> %d" % [ms, n0, World.plots.size()])
	print("WORLD FAIL\n  " + "\n  ".join(fails) if fails.size() else "WORLD PASS")
	quit(1 if fails.size() else 0)
