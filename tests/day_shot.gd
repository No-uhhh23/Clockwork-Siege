extends SceneTree
## The day over a realm (scripts/world/daylight.gd): one picture for each hour and view (Forward+: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/day_shot.gd).
##   --storm=1  the realm's bad weather at its height (KsWeather); --flash=0.8 lightning
##   --foes=120   an army on the road from the last boss's gate, and that boss  (view: fight, his eyes on them)
##   --maps=0  --hours=1,20,41,50,57  --views=gate,walk,over,sun  --size=960x540  --out=DIR   ->  DIR/d<map>_<hour>_<view>.png

func _init() -> void:
	var o := {"maps": "0", "hours": "1,20,41,50,57", "views": "gate,walk", "size": "960x540", "out": "shots/day", "foes": "0", "storm": "0", "flash": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W: Node = root.get_node("World"); var Wv: Node = root.get_node("Waves")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	root.get_node("Save").settings().quality = "high"; root.get_node("Perf").apply_settings(); W.day_on = false
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	RenderingServer.render_loop_enabled = false
	for mi in o.maps.split(","):
		var holder := Node3D.new(); root.add_child(holder); 
		var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var nf := int(o.foes)
		if nf:
			B.manual = true; B.start(int(mi)); E.attach(holder)
			var gi: float = W.map.gates[Wv.boss_gate(int(mi), 50)].a; var gd := Vector2(cos(gi), sin(gi)); var ps: Array = Array(B.paths)
			var O: GDScript = load("res://scripts/enemies/game_path.gd"); var side := func(p) -> float: var u = O.Out.new(); p.at(p.ext_s + 8.0, 0.0, u); return Vector2(u.x, u.z).normalized().dot(gd)
			ps.sort_custom(func(p, q): return side.call(p) > side.call(q))
			var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "kirin", "kenryu"]
			for i in nf: var p = ps[i % 2]; E.spawn(kinds[i % kinds.size()], p, p.ext_s + randf_range(6.0, 50.0), randf_range(-3.0, 3.0), {"grown": true})
			for i in 40: B.step(1.0 / 30.0)
			E.render()
		else: W.build(int(mi), 0, holder)
		root.get_node("Castle").castle_stage(12, {"cannon": 2, "walls": 4, "stakes": 2, "gate": 1}, "gun"); root.get_node("FX").manual = true
		var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 60; cam.far = 3000.0; cam.current = true
		var g: float = W.map.gates[Wv.boss_gate(int(mi), 50)].a; var d := Vector3(cos(g), 0, sin(g))
		for h in o.hours.split(","):
			if float(h) > 0.0: W.day.show(float(h))
			W.wx.force = float(o.storm); W.wx.k = float(o.storm); W.wx._bolt = 99.0; W.wx.flash = float(o.flash); W.wx.step(0.016, null)
			for v in o.views.split(","):
				var e := d * 24.0 + Vector3(0, 3, 0); var t := d * 80.0 + Vector3(0, 9, 0)
				match v:
					"fight":
						var q: Array = E.list.map(func(f): return Vector3(f.x, 0, f.z)); var m := Vector3.ZERO
						for z in q: m += z / q.size()
						e = m * 0.45 + Vector3(0, 3.4, 0); t = m * 1.3 + Vector3(0, 5, 0)
					"walk": e = d * 46.0 + Vector3(0, 2.4, 0); t = Vector3(0, 8, 0)
					"over": e = d * -62.0 + Vector3(0, 42, 0); t = Vector3.ZERO
					"sun": e = d * 24.0 + Vector3(0, 3, 0); t = e + W.sun.global_basis.z * 60.0
				cam.look_at_from_position(Vector3(e.x, W.height(e.x, e.z) + e.y, e.z), Vector3(t.x, W.height(t.x, t.z) + t.y, t.z))
				for i in 3: await process_frame
				RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; await process_frame; RenderingServer.render_loop_enabled = false
				root.get_texture().get_image().save_png(o.out.path_join("d%s_%s_%s.png" % [mi, h, v])); print("DAY ", mi, " ", h, " ", v, "  shadows %dk tris" % (RenderingServer.viewport_get_render_info(root.get_viewport_rid(), 1, 1) / 1000))
		cam.current = false
	quit()
