extends SceneTree
## What a huge horde costs to DRAW (the surge_profile's other half): the real battle (main scene) with an N-foe horde, the sim
## held still, one fixed camera. Prints triangles, draw calls and objects for the picture and for the shadow maps, with the
## share of the foes / troops / everything else (each hidden in turn), and the renderer's own GPU time. Saves a picture, so two
## builds can be compared: same seed, same frozen horde, same camera.
##   xvfb-run -a godot --rendering-driver vulkan --path . --script tests/draw_profile.gd -- [--n=400] [--realm=1] [--stage=0: put the castle at that stage] [--tier=high]
##     [--troops=60: that many barracks warriors and automatons in the middle of it]
##     [--towers=0: that many towers standing on the plots, all vows, +8 reinforced; a line without them] [--w=1280] [--h=720] [--view=field|high|foot|siege|all] [--out=shots/draw] [--frames=6]
## On a real card use --frames=120: the sim is held, so the card is never left waiting for the CPU (it clocks down and its times
## read high when it is).
## (on llvmpipe the GPU ms are a CPU rasteriser's: good for before / after, not a real card's figure)

var G: Node; var B: Node; var E: Node; var U: Node

const VIEWS := {"field": [Vector3(6, 17, -14), 0.0], "high": [Vector3(0, 46, -34), 0.0], "foot": [Vector3(-3, 2.6, -7), 1.0],
	"siege": [Vector3(8, 16, 24), 0.0]}   # siege: from behind the horde, the castle beyond it

func horde(n: int) -> void:
	var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
	for i in n:
		var p: GamePath = B.paths[i % B.paths.size()]
		E.spawn(kinds[(i / 6) % kinds.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})

## warriors of every line (one in six an automaton) spread through the horde
func _troops(n: int) -> void:
	var TW := root.get_node("Towers"); var p: Array = B.map.plots[0]
	var t: Tower = TW.create({"x": float(p[0]), "z": float(p[1]), "y": KsU.ground_y(p[0], p[1]), "i": 0}); t.choose("bushi", false)
	var kinds := ["sword", "spear", "pike", "archer", "gunner", "acap_odachi", "nodachi", "mage", "iai", "minigun", "ninja", "acap_minigun@2"]
	for i in n:
		var e: Foe = E.list[(i * 7) % E.list.size()]; var u := Unit.new(t, kinds[i % kinds.size()], i)
		u.cap = u.type.begins_with("acap"); u.x = e.x + 1.4; u.z = e.z + 1.0; u.y = KsU.ground_y(u.x, u.z); u.spawn_t = 1.0; u.yaw = i * 0.7; u.max_hp = 100; u.hp = 100; U.list.append(u)

func info() -> Dictionary:
	var vp := root.get_viewport_rid(); var r := {}
	for t in [["vis", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["shad", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]]:
		r[t[0]] = [RenderingServer.viewport_get_render_info(vp, t[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			RenderingServer.viewport_get_render_info(vp, t[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
	return r

func gpu(frames: int) -> float:
	var vp := root.get_viewport_rid(); var a: Array = []
	for i in frames:
		await process_frame
		if i > 0: a.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	a.sort()
	return a[a.size() / 2] if a.size() else 0.0

func line(nm: String, r: Dictionary, ms: float) -> void:
	print("DRAW %-22s picture %8.2fk tris %4d draws | shadows %8.2fk tris %4d draws | gpu %7.1f ms" % [nm, r.vis[0] / 1000.0, r.vis[1], r.shad[0] / 1000.0, r.shad[1], ms])

func _init() -> void:
	await process_frame
	var n := 400; var w := 1280; var h := 720; var realm := 1; var stage := 0; var tier := "high"; var view := "all"; var out := ""; var frames := 6; var nt := 0; var troops := 0
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"n": n = int(kv[1])
			"towers": nt = int(kv[1])
			"w": w = int(kv[1])
			"h": h = int(kv[1])
			"realm": realm = int(kv[1])
			"stage": stage = int(kv[1])
			"tier": tier = kv[1]
			"view": view = kv[1]
			"out": out = kv[1]
			"frames": frames = int(kv[1])
			"troops": troops = int(kv[1])
	root.size = Vector2i(w, h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0   # keep a real card at full clock
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); U = root.get_node("Units")
	var S := root.get_node("Save"); var P := root.get_node("Perf")
	S.data.story = {"intro": 1}
	S.settings().intros = false; S.settings().tips = false; S.settings().quality = tier
	P.apply_settings()
	G.start_battle(realm - 1, null)
	for i in 4: await process_frame
	if stage > 0:   # the castle at that stage, with works to match
		root.get_node("Castle").castle_stage(stage, {"cannon": clampi(stage / 6, 1, 6), "walls": clampi(stage / 3, 2, 12), "stakes": clampi(stage / 5, 1, 12)}, "gun")
	E.clear(); seed(7)
	var TW := root.get_node("Towers"); var vows: Array = root.get_node("KsData").table("vows").keys(); vows.sort()
	for i in mini(nt, root.get_node("World").plots.size()):   # towers of every branch, before the horde comes
		var v: String = vows[(i * 13) % vows.size()]
		var t = TW.build(root.get_node("World").plots[i], root.get_node("Possess").form_path(root.get_node("KsData").table("vows")[v].form), v)
		for j in 8: t.enhance()
	horde(n)
	for i in 40: B.update(1.0 / 30.0); E.update(1.0 / 30.0)
	if troops: _troops(troops)
	# freeze everything: the sim, the shaders' clock, the grass follows a still camera
	G.paused = true; Engine.time_scale = 0.0
	P.horde_step(1.0)
	P.set_process(false)
	var hud := root.get_node_or_null("Hud")
	if hud and "visible" in hud: hud.visible = false
	root.get_node("FX").manual = true   # no particles, no hurt / film-grain overlay: they differ from run to run
	var L: Variant = root.get_node("FX").look
	for x in ["hurt", "flash", "fade", "desat", "possess", "over", "vignette", "grain"]: if x in L: L.set(x, 0.0)
	L.update(0.0)
	for e in E.list: e.flash = 0.0
	var c := Vector3.ZERO; var k := 0
	for e in E.list: c += Vector3(e.x, e.y, e.z); k += 1
	c /= maxi(1, k)
	var dir := Vector3(c.x, 0, c.z).normalized()   # out from the castle to the horde
	var side := Vector3(dir.z, 0, -dir.x)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.far = 1200
	print("DRAW renderer %s '%s' %dx%d tier %s, %d foes, %d towers, realm %d, horde level %d" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(), w, h, tier, E.count, TW.list.size(), realm, P.hl])
	for v in (VIEWS.keys() if view == "all" else [view]):
		var o: Vector3 = VIEWS[v][0]
		var eye := c + side * o.x + dir * o.z; eye.y = root.get_node("World").height(eye.x, eye.z) + o.y
		cam.look_at_from_position(eye, c + Vector3(0, 0.6, 0) + dir * (-12.0 if v == "siege" else 6.0))
		cam.make_current()
		for i in 4: await process_frame; cam.make_current()
		var g0 := await gpu(frames)
		var all := info()
		print("VIEW %s" % v); line("everything", all, g0)
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			root.get_texture().get_image().save_png(out.path_join("%s.png" % v))
		if E.has_method("_casts"):   # the foes drawn, none of them casting a shadow
			var was: String = E._casters
			E._on_tier(null, P.QUALITY[tier].merged({"casters": "none"}, true)); E.render()
			for i in 2: await process_frame
			var g2 := await gpu(frames)
			line("foes, no foe shadows", info(), g2)
			E._on_tier(null, P.QUALITY[tier].merged({"casters": was}, true)); E.render()
		E.root3d.visible = false
		for i in 2: await process_frame
		var g1 := await gpu(frames)
		line("without the foes", info(), g1)
		E.root3d.visible = true
		if troops:
			U.root3d.visible = false
			for i in 2: await process_frame
			var g3 := await gpu(frames)
			line("without the troops", info(), g3)
			U.root3d.visible = true
		if nt > 0:
			TW.layer.visible = false
			for i in 2: await process_frame
			var g3 := await gpu(frames)
			line("without the towers", info(), g3)
			TW.layer.visible = true
	quit()
