extends SceneTree
## Pictures of the shoulder miniguns (bow line, form 5) in the real game: standing, firing seen from behind, before, beside and above, aimed.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/quad_shot.gd -- --out=/tmp/quad
##   [--form=4] [--looks=t0,t9,t12] [--only=rest,fire,aim]
var C: Node
var out := "/tmp/quad"
var side: Camera3D

func _init() -> void:
	var o := {"form": "4", "looks": "", "only": "rest,fire,aim"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() > 1: o[kv[0]] = kv[1]
	out = o.get("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	root.size = Vector2i(1280, 720)
	root.disable_3d = true
	for i in 30: await process_frame
	root.get_node("Game").dev_enter(0)
	for i in 20: await process_frame
	C = root.get_node("Captain")
	C.player_input = false; C.look_from_gear = false
	side = Camera3D.new(); side.fov = 40; main.add_child(side)
	root.get_node("Save").settings().quality = "high"; root.get_node("Perf").apply_settings()   # (a slow cloud machine steps the picture down)
	seed(7)
	var only: PackedStringArray = str(o.only).split(",")
	for L in str(o.looks).split(","):
		if L != "":
			C.rig.load_look(C.stage, C.arms.weapon_id(), "looks", L)
			C._root.add_child(C.rig.root); C._ps_on = false
		C.arms.si.bow = int(o.form); C.arms.lv.bow = 5.0 * int(o.form)
		C.arms.set_main(C, "bow", int(o.form))
		await _run(40)
		var tag := (L + "_" if L != "" else "")
		if "rest" in only:
			await _snap(tag + "rest_front", 0.6); await _snap(tag + "rest_back", PI - 0.5); await _snap(tag + "rest_game", NAN)
		C.inp.atk = true
		if "fire" in only:
			await _run(100)
			for v in [["back", PI - 0.25], ["front", 0.5], ["side", PI / 2]]:
				await _run(7); await _snap(tag + "fire_" + v[0], v[1])
			await _run(7); await _snap(tag + "fire_game", NAN)
		if "aim" in only:
			C.inp.aim = true
			await _run(100); await _snap(tag + "aim", NAN)
			await _run(5); await _snap(tag + "aim2", NAN)
			C.inp.aim = false
		C.inp.atk = false
		await _run(40)
	print("QUAD SHOTS saved in ", out)
	quit()

func _run(n: int) -> void:
	for i in n:
		C.hp = C.hp_max; root.get_node("Perf").tier = "high"; C.cam_pitch = 0.0
		await process_frame

func _snap(n: String, a: float) -> void:
	var was := root.get_camera_3d()
	if not is_nan(a):
		var c := Vector3(C.x, C.y + 1.75, C.z)
		side.global_position = c + Vector3(sin(C.yaw + a), 0.22, cos(C.yaw + a)) * 5.4
		side.look_at(c); side.current = true
	root.disable_3d = false
	await process_frame
	if not is_nan(a): side.current = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	root.disable_3d = true
	if not is_nan(a) and was: was.current = true
