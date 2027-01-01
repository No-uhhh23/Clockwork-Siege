extends SceneTree
## Trees coming down (scripts/world/felling.gd), filmed in the real game: he cuts one, a hammer's blow and a cannon's shell take others.
##   HOME=/tmp/h xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/fell_film.gd -- --map=0 --how=blade|blow|boss --every=8 --secs=4 --out=DIR
func _init() -> void:
	var o := {"map": "0", "how": "blade", "every": "8", "secs": "4", "out": "shots/fell", "size": "960x540", "lv": "30", "hour": "20", "tree": "0", "kind": "", "view": "side", "quality": "high"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	root.get_node("Save").settings().quality = o.quality; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); root.disable_3d = true
	for i in 5: await process_frame
	var S: Dictionary = root.get_node("Save").data; S.get_or_add("story", {}).intro = 99; S.unlocked = 12; S.capXp = 200000
	G.dev_enter(int(o.map)); for i in 30: await process_frame
	while G._loading_up(): await process_frame
	if G.dev.panel: G.dev.close()
	B.wave = int(o.hour); B.state = "wave"; B.spawners.clear(); root.get_node("Enemies").clear()
	var F: KsFell = W.fell; var ts: Array = F.trees.filter(func(t): return t.at.length() < 80.0 and t.at.length() > 24.0); ts = ts.filter(func(a): return a.kind != "bamboo" and (o.kind == "" or a.kind == o.kind))
	var room := func(a) -> float: return F.trees.reduce(func(m, b): return minf(m, b.at.distance_to(a.at)) if b != a else m, 99.0)
	ts.sort_custom(func(a, b): return room.call(a) > room.call(b))
	var T: Dictionary = ts[int(o.tree)]; var way := Vector2(T.at.x, T.at.z).normalized(); var side := Vector2(-way.y, way.x)
	# --view=own: as he sees it himself, a tree with a road in its reach, and the foes held fast on that road
	var own: bool = o.view == "own"; var P: GamePath = null; var at_s := 0.0
	if own:
		var k := 0
		for z in F.trees:
			for p in B.paths:
				var nr: Dictionary = p.nearest(z.at.x, z.at.z)
				if P != null or nr.d <= 2.5 or nr.d >= z.h * 0.8 or nr.s < 8.0 or (o.kind != "" and z.kind != o.kind): continue
				if k == int(o.tree): T = z; P = p; at_s = nr.s
				k += 1; break
		var O := GamePath.Out.new(); P.at(at_s, 0.0, O); way = Vector2(O.x - T.at.x, O.z - T.at.z).normalized(); side = Vector2(-way.y, way.x)
	print("TREES %d, this one %s, %.1f m high, trunk %.2f m" % [F.trees.size(), T.kind, T.h, T.r])
	C.x = T.at.x - way.x * (1.6 + T.r); C.z = T.at.z - way.y * (1.6 + T.r); C.y = C.floor_at(C.x, C.z); C.yaw = atan2(way.x, way.y); C.cam_yaw = C.yaw; C.cam_pitch = -0.05
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 60
	if own: cam.queue_free(); G.resume_control()
	root.get_node("Hud").show_hud(false); var foes := []
	for i in 10:
		var e: Object = root.get_node("Enemies").spawn("kohitsuji", P if own else B.paths[0], at_s + (i - 5) * 0.8 if own else 20.0, ((i % 3) - 1) * 0.9, {"hp_mul": 1.0}); foes.append(e); if own: e.stun_t = 99.0
	var n := int(float(o.secs) * 60.0); var t0 := Time.get_ticks_usec(); var far: float = T.h * 1.25 + 4.0
	for i in n:
		for q in foes.size() if not own else 0: if foes[q].alive and not F.falling.any(func(f): return f.hit): var p: Vector2 = Vector2(T.at.x, T.at.z) + way * (2.5 + q * T.h * 0.09) + side * ((q % 3) - 1) * 0.9; foes[q].x = p.x; foes[q].z = p.y; foes[q].y = W.height(p.x, p.y)
		if i == 12:
			if o.how == "blade": C.start_cut(true, C.yaw)
			elif o.how == "all":
				for z in F.trees: if z.at.distance_to(T.at) < 30.0 and F.falling.size() < 10: F.blow(z.at.x, z.at.z, 0.1, 9.0)
			elif o.how == "blow": root.get_node("FX").explosion(T.at.x - way.x * 1.2, T.at.y + 0.2, T.at.z - way.y * 1.2, 4.0, "blast"); F.blow(T.at.x - way.x * 1.2, T.at.z - way.y * 1.2, 5.0, 9.0)
		if o.how == "blade" and i in [40, 70, 100]: C.start_cut(true, C.yaw)
		if not own: var at: Vector2 = Vector2(T.at.x, T.at.z) + way * T.h * 0.35 + side * far; cam.global_position = Vector3(at.x, W.height(at.x, at.y) + 2.6, at.y); cam.look_at(Vector3(T.at.x + way.x * T.h * 0.4, T.at.y + T.h * 0.33, T.at.z + way.y * T.h * 0.4))
		if i % int(o.every) == 0:
			if not own: cam.current = true
			root.disable_3d = false; await process_frame
			if not own: cam.current = true
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [o.out, i], 0.92); print("DRAWS falling ", F.falling.size(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); root.disable_3d = true
		else: await process_frame
	print("FILMED, down %d, foes left %d" % [F.n_down, foes.filter(func(e): return e.alive).size()]); quit()
