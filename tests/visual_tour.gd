extends SceneTree
## A look round one realm for judging its visuals (Forward+: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/visual_tour.gd -- --map=0).
##   --out=DIR  --size=1280x720  --stage=N (castle stage, 0 = none)  --views=walk,far,water,over,rock,grove,castle,sun  --nograss
##   --cost: no pictures; what the view costs to draw, whole and with one part of the world hidden at a time (compare two builds with it)
## One picture per view: DIR/m<map>_<view>.png. Views find their own spots (the lake or river, the biggest rock, a grove, a bridge).

func _init() -> void:
	var o := {"map": "0", "out": "shots/tour", "size": "1280x720", "stage": "12", "views": "walk,far,water,over,rock,grove,castle", "tier": "high"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W: Node = root.get_node("World"); var FX: Node = root.get_node("FX")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	root.get_node("Save").settings().quality = o.tier; root.get_node("Perf").apply_settings()   # (Auto would drop to Low in the cloud)
	W.build(int(o.map), 0, holder)
	if int(o.stage) > 0:
		var C: Node = root.get_node("Castle")
		C.castle_stage(int(o.stage), {"cannon": 2, "walls": 4, "stakes": 2, "gate": 1}, "gun")
	FX.manual = true
	if "--nograss" in OS.get_cmdline_user_args() and W.meadow: W.meadow.mmi.visible = false
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 55; cam.far = 3000.0; cam.current = true
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1]))
	DirAccess.make_dir_recursive_absolute(o.out)
	var d: Dictionary = W.map; RenderingServer.render_loop_enabled = false
	for v in o.views.split(","):
		var e := Vector3(20, 2.6, -46); var t := Vector3(60, 2.0, -110)
		match v:
			"walk": e = Vector3(8, 2.4, -52); t = Vector3(0, 7, 0)
			"far": e = Vector3(-30, 3.0, 40); t = Vector3(-110, 8, 130)
			"over": e = Vector3(0, 46, -62); t = Vector3(0, 0, 0)
			"castle": e = Vector3(17, 5, -27); t = Vector3(0, 9, 0)
			"peak": e = Vector3(-20, 3.0, -50); t = Vector3(-192, 60, -526) if W.region.base == "ash" else Vector3(-90, 9, -190)   # (the fire mountain)
			"sun": e = Vector3(20, 2.6, 30); t = e + W.sun.global_basis.z * 60.0
			"water":
				if W.lakes.size():
					var l: Array = W.lakes[0]; e = Vector3(l[0] + l[2] + 3.0, 2.6, l[1] + 2.0); t = Vector3(l[0] - 3.0, -1.0, l[1] - 2.0)
				elif W.bridges.size():
					var b: Dictionary = W.bridges[0]; var r: Vector2 = W.river_pt(W.rivers[0], 8.0); e = Vector3(r.x + 7.0, 4.0, r.y + 7.0); t = Vector3(b.x, 0.0, b.z)
				else: continue
			"rock":
				if d.rocks.is_empty(): continue
				var r: Array = d.rocks[0]; e = Vector3(r[0] * 0.9 + 3.0, 2.2, r[1] * 0.9); t = Vector3(r[0], 1.0, r[1])
			"country":   # the first thing beyond the banners, seen from the field's side
				if W.country.is_empty(): continue
				var q: Array = W.country[-2 if W.country.size() > 1 else 0].pts[0]; var n := Vector2(q[0], q[2]).normalized(); t = Vector3(q[0], 1.2, q[2]); e = Vector3(q[0] - n.x * 11.0 + n.y * 4.0, 2.4, q[2] - n.y * 11.0 - n.x * 4.0)
			"home":
				var hs: Array = W.map.props.filter(func(p): return p.kind in ["house", "hut", "ruinhouse"]); if hs.is_empty(): continue
				var q: Array = hs[0].pts[0]; var n := Vector2(q[0], q[2]).normalized(); t = Vector3(q[0], 1.6, q[2]); e = Vector3(q[0] - n.x * 13.0 + n.y * 5.0, 3.0, q[2] - n.y * 13.0 - n.x * 5.0)
			"grove":
				if d.groves.is_empty(): continue
				var g: Array = d.groves[0]; var u := Vector2(g[0], g[1]).normalized(); var p := Vector2(g[0], g[1]) - u * (float(g[2]) + 8.0); e = Vector3(p.x, 2.6, p.y); t = Vector3(g[0], 3.0, g[1])
		cam.look_at_from_position(Vector3(e.x, maxf(W.height(e.x, e.z), W.water_y if W.water_y != null else -99.0) + e.y, e.z), Vector3(t.x, W.height(t.x, t.z) + t.y, t.z))
		for i in 3: await process_frame   # (the grass and the sky follow the camera while nothing is drawn: one drawn frame a picture)
		RenderingServer.render_loop_enabled = true
		if "--cost" in OS.get_cmdline_user_args(): await _cost(W, "%s %s" % [o.map, v]); continue
		await RenderingServer.frame_post_draw; await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png(o.out.path_join("m%s_%s.png" % [o.map, v])); print("TOUR ", o.map, " ", v)
	quit()

func _cost(W: Node, nm: String) -> void:
	var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var kids: Array = W.root.get_children().filter(func(c): return c is GeometryInstance3D)
	var FAR := func(n: String) -> bool: return "far" in n and n.begins_with("props_")
	var part := func(p: String) -> Array:
		return kids.filter(func(c): return {"meadow": c.name == "meadow", "ground": c.name in ["terrain", "far_0", "far_1", "far_2"], "near plants": c.name.begins_with("props_") and not FAR.call(c.name), "far plants": FAR.call(c.name), "": false}[p])
	for p in ["", "meadow", "ground", "near plants", "far plants"]:
		var hid: Array = part.call(p).filter(func(c): return c.visible)
		W.set_process(p != "meadow")
		for c in hid: c.visible = false
		for i in 2: await RenderingServer.frame_post_draw; await process_frame
		var t := []
		for i in 3: await RenderingServer.frame_post_draw; await process_frame; t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		t.sort()
		var I := func(k: int, q: int) -> float: return RenderingServer.viewport_get_render_info(vp, k, q) / 1000.0
		print("TOUR COST %s  %-14s %7.0f ms  picture %6.0fk tris  shadows %6.0fk tris" % [nm, "all" if p == "" else "no " + p, t[1], I.call(0, 1), I.call(1, 1)])
		for c in hid: c.visible = true
