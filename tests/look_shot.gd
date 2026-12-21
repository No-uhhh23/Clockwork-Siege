extends SceneTree
## The render look vs V6.2: map + camera as tools/extract/shot_v62.js takes them (heights above the ground), same 50 deg fov.
## Run: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/look_shot.gd -- --out=shots/look/godot_map0.png [--map=0] [--cam=0,10,-64,0,1.5,-40]
##   [--nofoes --noink --nograss --neutral --sunonly --nosun --skyc=0..1 --amb=E --hold (keep the window up for an X screenshot)]
##   (--rendering-driver opengl3 is the Compatibility look the cloud can render; Forward+ on a real GPU adds SSAO and real glow.)

func _init() -> void:
	var out := "shots/look/godot.png"; var map := 0; var cam_s := "0,10,-64,0,1.5,-40"; var foes := true; var ink := true; var grass := true; var neutral := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--map="): map = int(a.substr(6))
		elif a.begins_with("--cam="): cam_s = a.substr(6)
		elif a == "--nofoes": foes = false
		elif a == "--noink": ink = false
		elif a == "--nograss": grass = false
		elif a == "--neutral": neutral = true   # V6.2 default grade, no vignette/grain (compare raw light)
	await process_frame
	var W = root.get_node("World"); var FX = root.get_node("FX")
	FX.look.ink_on = ink
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(map, 0, holder)
	FX.manual = true
	if not grass and W.meadow: W.meadow.mmi.visible = false
	if "--sunonly" in OS.get_cmdline_user_args():   # light terms one by one (with --neutral; compare V6.2 with its hemi/env or sun zeroed)
		RenderingServer.global_shader_parameter_set("ks_amb_on", 0.0)
		W.env.environment.ambient_light_energy = 0.0; W.env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; W.env.environment.ambient_light_color = Color.BLACK; W.env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if "--nosun" in OS.get_cmdline_user_args(): W.sun.visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--amb="): W.env.environment.ambient_light_energy = float(a.substr(6))
		if a.begins_with("--skyc="): W.env.environment.ambient_light_sky_contribution = float(a.substr(7))
	if neutral:
		W.env.environment.adjustment_color_correction = KsLook.lut({})
		FX.look.vignette = 0.0; FX.look.grain = 0.0; FX.look.update(0.0)
	var c := cam_s.split(",")
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 50; cam.current = true
	var cx := float(c[0]); var cz := float(c[2]); var lx := float(c[3]); var lz := float(c[5])
	cam.look_at_from_position(Vector3(cx, W.height(cx, cz) + float(c[1]), cz), Vector3(lx, W.height(lx, lz) + float(c[4]), lz))
	root.size = Vector2i(1280, 720)
	for i in 6: await process_frame
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	root.get_texture().get_image().save_png(out)
	print("LOOK SHOT saved ", out)
	if "--hold" in OS.get_cmdline_user_args():
		for i in 400: await process_frame
	quit()
