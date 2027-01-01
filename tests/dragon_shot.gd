extends SceneTree
## Pictures of the Dragon Launchers (sling line, form 5) in the real game: in his hands as he sees them, aimed, firing, and his body from outside.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/dragon_shot.gd -- --out=/tmp/dragon
##   [--realm=0] [--look=N: his outfit] [--only=aim,turn,fire,rest,nest,cost,cost3,pipe] [--w=1920 --h=1080] [--bare=1: no HUD]
var C: Node
var out := "/tmp/dragon"
var side: Camera3D

func _init() -> void:
	var o := {"realm": "0", "only": "aim,turn,fire,rest", "w": "1920", "h": "1080"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() > 1: o[kv[0]] = kv[1]
	out = o.get("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	root.size = Vector2i(int(o.w), int(o.h))
	root.disable_3d = true
	for i in 30: await process_frame
	root.get_node("Game").dev_enter(int(o.realm))
	for i in 20: await process_frame
	C = root.get_node("Captain")
	C.player_input = false; C.look_from_gear = false
	side = Camera3D.new(); side.fov = 24; main.add_child(side)
	root.get_node("Save").settings().quality = "high"; root.get_node("Perf").apply_settings()
	seed(7)
	if "pipe" in str(o.only):   # his next form: is its shader ready before it lies in his hands?
		var info := func() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
		C.arms.si.sling = 3; C.arms.lv.sling = 19.0; C.arms.set_main(C, "sling", 3); C.inp.aim = true
		root.disable_3d = false; await _run(12); root.get_node("Game").warm.captain(); await _run(16); C.inp.aim = false; await _run(8)
		var n0: int = info.call()
		C.arms.si.sling = 4; C.arms.lv.sling = 20.0; C.arms.set_main(C, "sling", 4); await _run(8); var n1: int = info.call()
		C.inp.aim = true; await _run(25); C.inp.aim = false
		print("PIPE compiled while drawing: %d as he takes them up, %d as he aims" % [n1 - n0, info.call() - n1]); root.disable_3d = true
	C.arms.si.sling = 4; C.arms.lv.sling = 20.0
	C.arms.set_main(C, "sling", 4)
	await _run(40)
	if o.has("look"): C.set_look(int(o.look)); await _run(40)
	var only: PackedStringArray = str(o.only).split(",")
	if o.has("bare"): for l in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	if "cost3" in only:   # third person: the picture with his weapon and the nest, and without them
		var L: Array = C.rig.weapon.find_children("*", "MeshInstance3D", true, false) + C.rig.gun_l.find_children("*", "MeshInstance3D", true, false) + C.tpa.M.back.find_children("*", "MeshInstance3D", true, false)
		root.disable_3d = false; var s3 := [0.0, 0.0]; await _run(2)
		for i in 4:
			for m in L: m.layers = 1 if i % 2 == 0 else 0
			await _run(2); var t := Time.get_ticks_usec(); await _run(3); s3[i % 2] += (Time.get_ticks_usec() - t) / 6000.0
		for m in L: m.layers = 1
		root.disable_3d = true; print("COST3 with them %.1f ms, without %.1f ms" % s3)
	if "rest" in only:
		for v in [["front", 0.6], ["back", PI - 0.5], ["side", PI / 2]]: await _snap("rest_" + v[0], v[1])
	if "nest" in only:   # a missile out of each of the nest's cells, just after they leave
		var e := {"x": C.x, "z": C.z + 30.0, "y": 0.0, "alive": true, "scale": 1.0, "def": {"center": 0.6}}
		for i in 14: C.gunfx._launch(e, 0.0, 1.0, i)
		await _run(1); await _snap("nest", PI - 0.5); C.gunfx.hornets.clear()
	C.inp.aim = true
	await _run(80)
	if "aim" in only: await _snap("aim", NAN)
	if "turn" in only:   # the sun from the other side
		C.yaw += 2.4; C.cam_yaw += 2.4
		await _run(60); await _snap("turned", NAN)
	if "cost" in only:   # the picture with the guns and without them, drawn in turn
		root.disable_3d = false; var sum := [0.0, 0.0]; await _run(2)
		for i in 4:
			C.arms.vm.W.visible = i % 2 == 0; await _run(2); var t := Time.get_ticks_usec(); await _run(3); sum[i % 2] += (Time.get_ticks_usec() - t) / 6000.0
		C.arms.vm.W.visible = true; root.disable_3d = true
		print("COST with the guns %.1f ms, without %.1f ms" % sum)
	if "fire" in only:
		C.inp.atk = true; await _run(4); await _snap("fire1", NAN)
		await _run(14); await _snap("fire2", NAN)
		C.inp.atk = false
	print("DRAGON SHOTS saved in ", out)
	quit()

func _run(n: int) -> void:
	for i in n:
		C.hp = C.hp_max; root.get_node("Perf").tier = "high"
		await process_frame

func _snap(n: String, a: float) -> void:
	var was := root.get_camera_3d()
	if not is_nan(a):
		var c := Vector3(C.x, C.y + 1.5, C.z)
		side.global_position = c + Vector3(sin(C.yaw + a), 0.3, cos(C.yaw + a)) * 5.4
		side.look_at(c); side.current = true
	root.disable_3d = false
	await process_frame
	if not is_nan(a): side.current = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	root.disable_3d = true
	if not is_nan(a) and was: was.current = true
