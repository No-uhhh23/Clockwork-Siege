extends SceneTree
## Renders a grid of exported V6.2 models to a PNG, to check the export + vertex-PBR shader by eye.
## Run: godot --path . --script tests/gallery.gd -- --cat=towers [--ids=a,b,c] [--cols=6] [--sp=9] [--out=shots]
## (cloud: xvfb-run -a godot --rendering-driver opengl3 ...)

func _init() -> void:
	var cat := "towers"; var ids: PackedStringArray = []; var cols := 6; var sp := 9.0; var out := "shots"
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2: continue
		match kv[0]:
			"cat": cat = kv[1]
			"ids": ids = kv[1].split(",")
			"cols": cols = int(kv[1])
			"sp": sp = float(kv[1])
			"out": out = kv[1]
	if ids.is_empty():
		for f in DirAccess.get_files_at("res://assets/models/" + cat):
			if f.ends_with(".glb") or f.ends_with(".scn"): ids.append(f.get_basename())
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.32, 0.36, 0.42)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.55, 0.6, 0.7); env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment.glow_enabled = true
	w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, -35, 0); sun.light_energy = 1.4; sun.shadow_enabled = true; w.add_child(sun)
	var i := 0
	for id in ids:
		var ps := load(KsU.mpath("res://assets/models/%s/%s.glb" % [cat, id])) as PackedScene
		if ps == null: continue
		var n := ps.instantiate() as Node3D
		n.position = Vector3((i % cols - (cols - 1) / 2.0) * sp, 0, floor(i / float(cols)) * sp)
		w.add_child(n); i += 1
	var rows := ceili(i / float(cols))
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 40
	var cx := 0.0; var cz := (rows - 1) * sp / 2.0; var span := maxf(cols, rows) * sp
	cam.look_at_from_position(Vector3(cx, span * 0.5, cz + span * 0.8), Vector3(cx, 1.5, cz))
	root.size = Vector2i(1600, 900)
	for k in 6: await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var path := out.path_join("gallery_%s.png" % cat)
	root.get_texture().get_image().save_png(path)
	print("SHOT saved ", path, " (", i, " models)")
	quit()
