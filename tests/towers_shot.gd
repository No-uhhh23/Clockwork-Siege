extends SceneTree
## Screenshot: a gallery of towers firing at dummies (stub foes walking across their front): projectiles from the exported
## models, beams / lightning / tracers from the stand-in line drawer, the upgrade animation on the last tower.
## Run: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/towers_shot.gd [-- --out=shots]

const FORMS := [["rensha", null], ["raijin", null], ["hoo", null], ["kunikuzushi", null], ["kagami", null], ["bohiya", null]]
## --set=specials: the vow specials (chain reaper, black sun, hunter beams, void mirror, thunder beast) and a TITAN tower
const DRESS := [["heisha", null], ["onmyo", null], ["tane", null], ["kaen", null], ["ozutsu", null], ["raijin", null]]
const SPECIALS := [["kusarigama", "shinigami"], ["tokiyomi", "mannen"], ["hoo", "tensei"], ["kagami", "kokukyou"], ["raijin", "raijuu"], ["rensha", null, "titan"]]

func _init() -> void:
	var out := "shots"
	var dress := false; var forms := FORMS; var name := "towers_firing.png"; var steps := 100
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a == "--set=specials": forms = SPECIALS; name = "towers_specials.png"
		if a.begins_with("--steps="): steps = int(a.substr(8))
		if a == "--set=dress": forms = DRESS; name = "towers_dress.png"; dress = true
	await process_frame
	var stub: Node = load("res://tests/towers_stub_enemies.gd").new(); root.add_child(stub)
	var C: Node = root.get_node("Combat"); var TW: Node = root.get_node("Towers"); var P: Node = root.get_node("Possess")
	C.E = stub; C.auto_tick = false; TW.auto_tick = false; P.auto_tick = false
	for n in ["Enemies", "Battle", "Waves", "Captain"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.42, 0.5, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.6, 0.62, 0.7); env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment.glow_enabled = true
	w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -30, 0); sun.light_energy = 1.3; sun.shadow_enabled = true; w.add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.33, 0.45, 0.25); g.material_override = gm; w.add_child(g)
	var foe_ps: PackedScene = load("res://assets/models/enemies/" + Array(DirAccess.get_files_at("res://assets/models/enemies")).filter(func(f): return f.ends_with(".glb") or f.ends_with(".scn"))[0])
	var cols := 3; var sp := 26.0
	for i in forms.size():
		var x := (i % cols - (cols - 1) / 2.0) * sp; var z := floorf(i / float(cols)) * sp * 1.1
		var t: Tower = TW.build({"x": x, "y": 0.0, "z": z}, P.form_path(forms[i][0]), forms[i][1])
		t.yaw = PI; t.update_matrices()
		if forms[i].size() > 2: t.enh = Tower.GOD_AT; t.compute_stats(); root.get_node("Loot").gold = 1e9; TW.ascend_god(t)
		elif dress: t.enh = 4 + i * 4; t.compute_stats(); t.build_modules()   # --dress: reinforcement dressing at +4..+24
		for k in 6:   # a file of dummies crossing in front (toward the camera)
			var e = stub.spawn(Vector3(x - 9 + k * 3.2, 0, z + 9 + (k % 2) * 2.5), {}, Vector3(1.6, 0, 0))
			var n := foe_ps.instantiate() as Node3D; n.scale = Vector3.ONE * 1.6; w.add_child(n); e.node = n
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 42; cam.current = true
	cam.look_at_from_position(Vector3(0, 30, 62), Vector3(0, 3, 16))
	root.size = Vector2i(1920, 1080)
	var dt := 1.0 / 60.0
	for i in steps:
		stub.step(dt); C.update(dt); TW.update(dt)
		await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var path := out.path_join(name)
	root.get_texture().get_image().save_png(path)
	print("SHOT saved ", path, " (", TW.list.size(), " towers, ", C.projs.size(), " shots in the air, ", stub.kills, " dummies down)")
	quit()
