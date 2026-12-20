extends SceneTree
## Screenshot: a gallery of towers firing at dummies (stub foes walking across their front): projectiles from the exported
## models, beams / lightning / tracers from the stand-in line drawer, the upgrade animation on the last tower.
## Run: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/towers_shot.gd [-- --out=shots]

const FORMS := [["rensha", null], ["kunikuzushi", null], ["raijin", null], ["hoo", null], ["kagami", null], ["odeppo", "raihou"], ["bohiya", null], ["kitsunebi", null], ["fujin", null], ["oishiyumi", null]]

func _init() -> void:
	var out := "shots"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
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
	var foe_ps: PackedScene = load("res://assets/models/enemies/" + Array(DirAccess.get_files_at("res://assets/models/enemies")).filter(func(f): return f.ends_with(".glb"))[0])
	var cols := 5; var sp := 30.0
	for i in FORMS.size():
		var x := (i % cols - (cols - 1) / 2.0) * sp; var z := floorf(i / float(cols)) * sp * 1.1
		var t: Tower = TW.build({"x": x, "y": 0.0, "z": z}, P.form_path(FORMS[i][0]), FORMS[i][1])
		t.yaw = PI; t.update_matrices()
		for k in 6:   # a file of dummies crossing in front (toward the camera)
			var e = stub.spawn(Vector3(x - 14 + k * 3.2, 0, z + 11 + (k % 2) * 2.5), {}, Vector3(1.6, 0, 0))
			var n := foe_ps.instantiate() as Node3D; w.add_child(n); e.node = n
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 42; cam.current = true
	cam.look_at_from_position(Vector3(0, 52, 112), Vector3(0, 2, 22))
	root.size = Vector2i(1920, 1080)
	var dt := 1.0 / 60.0
	for i in 150:
		stub.step(dt); C.update(dt); TW.update(dt)
		await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var path := out.path_join("towers_firing.png")
	root.get_texture().get_image().save_png(path)
	print("SHOT saved ", path, " (", TW.list.size(), " towers, ", C.projs.size(), " shots in the air, ", stub.kills, " dummies down)")
	quit()
