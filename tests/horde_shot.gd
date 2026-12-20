extends SceneTree
## Screenshot of a horde marching on the castle (Enemies' MultiMesh rendering + gait/shader animation).
## Run (cloud): xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/horde_shot.gd -- [--n=320] [--out=shots]

func _init() -> void:
	await process_frame
	var n := 320; var out := "shots"
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "n": n = int(kv[1])
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
	var w := Node3D.new(); root.add_child(w)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies")
	B.manual = true
	B.start(0)
	if root.get_node_or_null("World") == null or not root.get_node("World").get("built_ok"):
		var env := WorldEnvironment.new(); env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_SKY
		env.environment.sky = Sky.new(); env.environment.sky.sky_material = ProceduralSkyMaterial.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.environment.ambient_light_energy = 0.8
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment.glow_enabled = true
		env.environment.tonemap_exposure = 0.9
		w.add_child(env)
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, -150, 0); sun.light_energy = 1.3; sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 120.0; w.add_child(sun)
		var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(500, 500); ground.mesh = pm
		var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.33, 0.45, 0.24); ground.material_override = gm; w.add_child(ground)
		var keep := MeshInstance3D.new(); var cyl := CylinderMesh.new(); cyl.top_radius = 9.6; cyl.bottom_radius = 9.6; cyl.height = 4.0; keep.mesh = cyl; keep.position.y = 2.0
		var km := StandardMaterial3D.new(); km.albedo_color = Color(0.55, 0.5, 0.45); keep.material_override = km; w.add_child(keep)
	E.attach(w)
	var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi", "kirin", "kenryu"]
	for i in n:
		var p: GamePath = B.paths[i % B.paths.size()]
		var s: float = p.ext_s + randf_range(-6.0, 34.0)
		E.spawn(kinds[i % kinds.size()], p, s, randf_range(-2.6, 2.6), {"grown": true})
	# let them march a little (gaits, lanes, heading)
	for k in 90:
		B.step(1.0 / 30.0)
	# status rims to check by eye: hit flash, burning, slowed, marked
	var q := 0
	for e in E.list:
		match q % 6:
			1: e.flash = 1.0
			2: e.burn_t = 5.0
			3: e.slow_mul = 0.5; e.slow_t = 5.0
			4: e.mark_amt = 0.3; e.mark_t = 5.0
		q += 1
	E.render()
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 50
	cam.look_at_from_position(Vector3(4, 16, 4), Vector3(14, 0, 40))
	root.size = Vector2i(1600, 900)
	for k in 8:
		B.step(1.0 / 60.0); E.render()
		for e in E.list: if e.flash > 0.0: e.flash = 1.0
		await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var path := out.path_join("horde.png")
	root.get_texture().get_image().save_png(path)
	# a close look at a few foes (paint, iron detail, status rims)
	var f0: Foe = E.list[40]
	cam.look_at_from_position(Vector3(f0.x - 5.0, f0.y + 3.5, f0.z - 5.0), Vector3(f0.x, f0.y + 0.6, f0.z))
	for k in 4:
		for e in E.list: if e.flash > 0.0: e.flash = 1.0
		E.render()
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("horde_close.png"))
	var far := 0
	for e in E.list: far += 1 if e.lod else 0
	print("SHOT saved ", path, " (", E.count, " foes, ", far, " drawn with their far mesh)")
	quit()
