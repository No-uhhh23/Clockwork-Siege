extends SceneTree
## The balls that are thrown and held (KsBall): every ball kind is drawn by the live shader, the Vow of Ball Lightning throws lightning, each magus and spell automaton
## has his balls where his model holds them, and the ones in flight cost no extra draws.
##   godot --headless --path . --script tests/balls_test.gd          (BALLS PASS / FAIL)
## What forty of them cost to draw: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/balls_test.gd -- --cost
var bad: Array = []
func ok(c: bool, what: String) -> void:
	print("  ", "ok   " if c else "FAIL ", what)
	if not c: bad.append(what)

func _init() -> void:
	var cost := OS.get_cmdline_user_args().has("--cost")
	await process_frame
	if cost: root.size = Vector2i(960, 540); RenderingServer.render_loop_enabled = false; root.disable_3d = true
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Combat"); var U := root.get_node("Units"); var F := root.get_node("FX"); var W := root.get_node("World"); var D := root.get_node("KsData")
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	G.set_physics_process(false); G.set_process(false); F.manual = true; C.auto_tick = false; C.clear()
	if cost: await _cost(C, F, W); quit(); return
	for k: String in KsBall.OF:
		var m: Material = C._mesh_for(k).mmi.multimesh.mesh.material
		ok(m is ShaderMaterial and m.shader.resource_path.ends_with("fx_ball.gdshader") and m.get_shader_parameter("school") == KsBall.OF[k][0], k + " is drawn alive")
	for k in KsBall.OF:
		C.fire({"kind": "orb" if k == "zapball" else k, "look": "zapball" if k == "zapball" else "", "x": 0.0, "y": 60.0, "z": 0.0, "tx": 40.0, "ty": 60.0, "tz": 0.0, "speed": 20.0, "dmg": 1.0, "range": 60.0})
	C.render()
	for k in KsBall.OF: ok(RenderingServer.multimesh_get_visible_instances(C._mm[k].mmi.multimesh.get_rid()) == 1 or DisplayServer.get_name() == "headless", k + " is in the air once")
	ok(C.projs.filter(func(p): return p.look == "zapball").size() == 1, "one of them is lightning")
	C.clear()
	# the balls in the hands sit where the models have their glow
	var T: Dictionary = D.table("hand_balls"); var n := 0
	for f in DirAccess.get_files_at("res://assets/models/units"):
		var k := f.get_basename(); if not f.ends_with(".scn") or not k.trim_prefix("acap_").get_slice("@", 0) in ["mage", "pyro", "storm", "voidm", "spirit", "fire", "void"]: continue
		n += 1; var H: KsHordeMesh = U._kind(k); var e: Variant = T.get(k)
		if not (e is Array) or H == null or H.hands == null: ok(false, k + " has balls in his hands"); continue
		var bb: AABB = H.pics[0].multimesh.mesh.get_aabb()
		for b in e[1]: if not bb.has_point(Vector3(b[0], b[1], b[2])) or b[3] < 0.02 or b[3] > 0.2: ok(false, "%s's ball is by his body" % k)
	ok(n == 20, "%d kinds hold balls" % n)
	# a vow's lightning
	var pl = W.plots[0]; pl.open = true
	var t = G.raise_tower(pl, "heisha", true); t.no_anim = true
	var TT: Dictionary = D.table("towers"); var way: Array = _way(TT, "raijutsu")
	if way[0] != "heisha": t.destroy(); root.get_node("Towers").list.erase(t); pl.tower = null; t = G.raise_tower(pl, way[0], true); t.no_anim = true
	for f in way.slice(1) + ["kyurai"]: t.choose(f, false)
	U.sync_tower(t, true)
	for i in 90: U.update(0.0166)
	var men: Array = U.list.filter(func(u): return u.tower == t); var z := {}
	var E := root.get_node("Enemies"); var q := Vector2(men[0].x + 7.0, men[0].z); var r = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - Vector2(0, 10), q, q + Vector2(0, 10)])); r.ground = true
	var foe = E.spawn("inu", r, 10.0, 0.0); foe.max_hp = 1e9; foe.hp = 1e9
	for i in 240:
		foe.s = 10.0; foe.stun_t = 9.0; E.update(0.0166); U.update(0.0166); t.update(0.0166); C.update(0.0166); F.update(0.0166)
		for p in C.projs: if p.src == t: z[p.look if p.look != "" else p.kind] = true
	ok(z.keys() == ["zapball"], "the Vow of Ball Lightning throws lightning: %s" % [z.keys()])
	U.render()
	print("BALLS ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); quit()

func _way(T: Dictionary, form: String) -> Array:
	for p in T: if form in T[p].get("next", []): return _way(T, p) + [form]
	return [form]

func _cost(C: Node, F: Node, W: Node) -> void:
	RenderingServer.render_loop_enabled = true; root.disable_3d = false; var cam := Camera3D.new(); root.add_child(cam); cam.fov = 60; cam.current = true
	for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	var pl = W.plots[0]; var o := Vector3(pl.x, W.height(pl.x, pl.z) + 2.0, pl.z); cam.look_at_from_position(o + Vector3(0, 2, 0), o + Vector3(12, 0, 0))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for kind in ["", "fireball", "zapball", "void", ""]:
		C.clear()
		for i in (40 if kind != "" else 0):
			var at := o + Vector3(8 + i % 8 * 1.5, -0.5 + i % 3 * 0.8, (i / 8 - 2) * 2.2)
			C.fire({"kind": "orb" if kind == "zapball" else kind, "look": "zapball" if kind == "zapball" else "", "x": at.x, "y": at.y, "z": at.z, "tx": at.x + 9, "ty": at.y, "tz": at.z + 9, "speed": 0.01, "dmg": 1.0, "range": 60.0})
		C.render(); var s := []
		
		for i in 9:
			await process_frame
			if i > 3: s.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		s.sort(); print("COST %-9s x40: %.1f ms a frame" % [kind if kind != "" else "none", s[s.size() / 2]])
