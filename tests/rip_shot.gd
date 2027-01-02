extends SceneTree
## Pictures of the Siegebreaker ripping foes apart: one round down a row of them, seen from the side, a strip of moments.
##   xvfb-run -a godot --rendering-driver vulkan --path . --script tests/rip_shot.gd -- [--out=/tmp/rip.jpg] [--ids=uma,inu,golem,nio] [--at=0.08,0.25,0.5,0.9,1.5,2.6] [--map=0]
func _init() -> void:
	var o := {"out": "/tmp/rip.jpg", "ids": "uma,inu,golem,uma,saru,ironmace,inu,uma", "at": "0.09,0.25,0.5,0.9,1.5,2.6", "map": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	root.size = Vector2i(960, 540); RenderingServer.render_loop_enabled = false; root.disable_3d = true
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Combat"); var F := root.get_node("FX"); var E := root.get_node("Enemies"); var W := root.get_node("World"); var Fr := root.get_node("Frac")
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}
	for k in ["hints", "tips", "intros"]: Sv.settings()[k] = false
	root.get_node("Perf").tier = "high"
	G.dev_enter(int(o.map))
	for i in 30: await process_frame
	if G.dev: G.dev.close()
	if G.story.on: G.story.finish()
	paused = false; F.k = 1.0; F.manual = true; G.set_physics_process(false); G.set_process(false); C.auto_tick = false
	for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	for h in root.find_children("*", "CanvasLayer", true, false): h.visible = false
	E.clear(); C.clear(); F.clear(); seed(3)
	var at := Vector3(0, 0, 40); var foes: Array = []; var ids: PackedStringArray = o.ids.split(",")
	for i in ids.size():
		if not E.defs.has(ids[i]): print("no such foe ", ids[i]); continue
		Fr.ready_now(ids[i], "hi")
		var p := at + Vector3(i * 2.6 - ids.size() * 1.3, 0, [0.0, 0.5, -0.4][i % 3]); var q := Vector2(p.x, p.z)
		var road = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - Vector2(10, 0), q, q + Vector2(10, 0)])); road.ground = true
		var e = E.spawn(ids[i], road, 10.0, 0.0); e.x = p.x; e.z = p.z; e.y = W.height(p.x, p.z); e.stun_t = 99.0; e.hp = 5.0; e.max_hp = 5.0; e.plates = 0.0; e.yaw = -1.57; foes.append(e)
	E._native().grid_build(E.list); E._gnat = true
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 50.0
	cam.look_at_from_position(Vector3(-6, W.height(0, 40) + 6.5, 61), Vector3(1, W.height(0, 40) + 2.0, 40)); cam.make_current()
	var S: Dictionary = root.get_node("KsData").table("arms_paths").spear.stages[4]; var ax := -30.0; var bx := 18.0
	C.fire({"kind": "bullet", "x": ax, "y": W.height(-12, 40) + 2.6, "z": 40.0, "tx": bx, "ty": W.height(bx, 40), "tz": 40.0, "speed": 340.0, "dmg": 1e6, "pierce": 999, "range": 266.0, "manual": true, "wave": S.wave, "src": root.get_node("Captain").src, "tracer": [0.5, 2.4, 3.2]})
	var times: PackedFloat64Array = o.at.split_floats(","); var t := 0.0; var sheet := Image.create(960 * 2, 540 * ceili(times.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in times.size():
		while t < times[i]: C.update(1.0 / 60); F.update(1.0 / 60); t += 1.0 / 60
		E.render(0.0) if E.has_method("render") and E.get_method_argument_count("render") == 1 else null
		print("t ", t, " ", Time.get_ticks_msec()); root.disable_3d = false; RenderingServer.render_loop_enabled = true; cam.make_current()
		for j in 3: await process_frame
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
		RenderingServer.render_loop_enabled = false; root.disable_3d = true
	sheet.save_jpg(o.out, 0.9); print("RIP alive ", foes.filter(func(e): return e.alive).size(), " of ", foes.size()); quit()
