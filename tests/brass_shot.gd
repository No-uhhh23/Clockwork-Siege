extends SceneTree
## The empty cases the miniguns throw, in the real game: aimed (one gun, the pair), the pair out of first person, and the ones lying on the
## ground. Also checks that no case comes near the crosshair or up against the eye, and what the cases cost. Prints BRASS PASS / FAIL.
##   xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/brass_shot.gd -- --out=/tmp/brass
##   (cloud: VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json; headless: the checks alone)
var C: Node
var out := ""
var fails := []
var ran := 0

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	if DisplayServer.get_name() == "headless": out = ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	root.size = Vector2i(1280, 720)
	root.disable_3d = true
	for i in 30: await process_frame
	root.get_node("Game").dev_enter(0)
	for i in 20: await process_frame
	C = root.get_node("Captain")
	C.player_input = false
	C.look_from_gear = false
	seed(7)
	await _go("one_aimed", 2, true, Vector2.ZERO)
	await _go("one_running", 2, true, Vector2(0, 1))
	await _go("pair_aimed", 3, true, Vector2.ZERO)
	await _go("pair_third", 3, false, Vector2.ZERO)
	await _go("four_aimed", 4, true, Vector2.ZERO)
	await _go("four_third", 4, false, Vector2.ZERO)
	if ran != 6: fails.append("only %d of 6 parts ran" % ran)
	print("BRASS PASS" if fails.is_empty() else "BRASS FAIL: " + ", ".join(fails))
	quit(0 if fails.is_empty() else 1)

func _go(tag: String, form: int, aim: bool, move: Vector2) -> void:
	C.arms.si.bow = form
	C.arms.set_main(C, "bow", form)
	C.inp.aim = aim; C.inp.atk = true; C.inp.move = move
	var close := 99.0
	var cross := 99.0
	var most := 0
	for i in 150:
		C.hp = C.hp_max; root.get_node("Perf").tier = "high"   # (the cloud counts as a lite machine: no cases there)
		C.cam_pitch = 0.0
		await process_frame
		var cam: Camera3D = C.camera
		var n := 0
		if aim and C.arms.aimK > 0.9:
			for o in C.gunfx.cases:
				if o.t < 0.0: continue
				n += 1
				var q: Vector3 = cam.global_transform.affine_inverse() * o.p
				if q.z > -0.02 or q.length() > 2.0: continue
				close = minf(close, q.length())
				cross = minf(cross, Vector2(q.x, q.y).length() / -q.z / tan(deg_to_rad(cam.fov) / 2.0))
		most = maxi(most, n)
		if i in [90, 120, 149]: await _snap("%s_%d" % [tag, i])
	print("%s: nearest to the eye %.2f m, nearest to the crosshair %.2f of half the view, %d cases at most" % [tag, close, cross, most])
	if aim and most < 4: fails.append(tag + " throws no cases")
	if aim and cross < 0.45: fails.append(tag + " throws them near the crosshair")
	if aim and close < 0.2: fails.append(tag + " throws them at his eye")
	ran += 1
	var u := Time.get_ticks_usec()
	for i in 20: C.gunfx._brass_step(1e-5)
	u = Time.get_ticks_usec() - u
	print("%s: one step of the cases %.3f ms, %d in the air, %d at rest" % [tag, u / 20000.0, C.gunfx.cases.filter(func(o): return o.t >= 0.0 and o.lie < 0.0).size(), C.gunfx.cases.filter(func(o): return o.t >= 0.0 and o.lie >= 0.15).size()])
	C.inp.atk = false; C.inp.aim = false; C.inp.move = Vector2.ZERO
	for i in 20: await process_frame

func _snap(n: String) -> void:
	if out == "": return
	root.disable_3d = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	root.disable_3d = true
