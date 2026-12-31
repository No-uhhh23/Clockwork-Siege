extends SceneTree
## A form of the bow line against a horde that walks at him: foes felled a second, what a frame costs the CPU, and pictures.
##   godot --headless --render-thread safe --path . --script tests/quad_horde.gd -- --form=4 [--n=500] [--secs=8] [--hp=6] [--aim=1] [--speed=1|2|3] [--lv=40]
##   pictures: VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 ... -- --out=DIR --n=80
var G: Node; var B: Node; var E: Node; var C: Node
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
var o := {"form": "4", "n": "500", "secs": "8", "hp": "6", "aim": "1", "speed": "1", "lv": "40", "out": "", "realm": "3", "fire": "1"}
var _i := 0

var _t0 := -1; var _took := 0.0
class _End extends Node:
	var t
	func _process(_d: float) -> void:
		if t._t0 >= 0: t._took = (Time.get_ticks_usec() - t._t0) / 1000.0; t._t0 = -1

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() > 1: o[kv[0]] = kv[1]
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	root.size = Vector2i(1280, 720)
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out); root.disable_3d = true
	for i in 10: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false; S.settings().quality = "high"
	root.get_node("Perf").apply_settings()
	G.start_battle(int(o.realm) - 1, null)
	for i in 10: await process_frame
	seed(7)
	E.clear()
	C.player_input = false; C.look_from_gear = false
	C.arms.lv.bow = float(o.lv) / 2.0; C.arms.si.bow = int(o.form); C.arms.set_main(C, "bow", int(o.form))
	G.speed = int(o.speed) if "speed" in G else 1
	var P = B.paths[0]
	var at: float = P.L * 0.6
	horde(P, at)
	var f = E.list[0]
	C.x = -f.x; C.z = -f.z
	var pp: Vector3 = P.pos(at) if P.has_method("pos") else Vector3(f.x, 0, f.z)
	var dir := Vector2(-pp.x, -pp.z).normalized()
	C.x = pp.x + dir.x * 16.0; C.z = pp.z + dir.y * 16.0; C.y = C.ground_y(C.x, C.z)
	var home := Vector2(C.x, C.z)
	var ms: Array[float] = []; var felled := 0; var t0: float = C.sim_t; var shots := 0
	var fr := 0; var pics := 0
	C.inp.aim = o.aim == "1"
	# a frame's CPU as tests/surge_frames.gd has it: from its first physics tick (or its process) to the end of the last _process
	physics_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	process_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	var endn := _End.new(); endn.process_priority = 1 << 30; endn.process_mode = Node.PROCESS_MODE_ALWAYS; endn.t = self
	root.add_child(endn)
	Engine.max_fps = 60
	while C.sim_t - t0 < float(o.secs) + 1.5 and fr < 4000:
		fr += 1
		var on: bool = C.sim_t - t0 > 1.5
		paused = false; C.hp = C.hp_max; C.x = home.x; C.z = home.y; C.iframe_t = 1.0
		var c := root.get_node_or_null("Castle")
		if c and "hp" in c: c.hp = c.hp_max if "hp_max" in c else c.hp
		var k0: int = E.list.size()
		horde(P, at)
		if on: felled += E.list.size() - k0
		else: shots = C.arms.shots
		var best = null; var bd := 1e9
		for e in E.list:
			var d := Vector2(e.x - C.x, e.z - C.z).length()
			if e.alive and d < bd: bd = d; best = e
		if best:
			C.cam_yaw = lerp_angle(C.cam_yaw, atan2(best.x - C.x, best.z - C.z), 0.15)
			C.cam_pitch = lerpf(C.cam_pitch, clampf(atan2(best.y + 0.6 - (C.y + 2.2), maxf(bd, 2.0)), -0.5, 0.2), 0.15)
		C.inp.atk = o.fire == "1"
		_took = 0.0
		await process_frame
		if on and _took > 0.0: ms.append(_took)
		if o.out != "" and on and fr % 45 == 0 and pics < 4:
			root.disable_3d = false
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(o.out.path_join("horde%d_%d.png" % [int(o.aim), pics])); pics += 1
			root.disable_3d = true
			if pics == 4: break
	ms.sort()
	var T: float = maxf(0.1, C.sim_t - t0 - 1.5)
	print("QUAD HORDE form %s, %s foes, x%s, aim %s: %.1f felled a second, %.0f turns a second, frame CPU median %.2f ms, p95 %.2f, worst %.2f (%d frames)" % [o.form, o.n, o.speed, o.aim, felled / T, (C.arms.shots - shots) / T,
		ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms[-1], ms.size()])
	quit()

func horde(P, at: float) -> void:
	var guard := 0
	while E.list.size() < int(o.n) and guard < int(o.n) * 2:
		var e = E.spawn(KINDS[_i % KINDS.size()], P, at - randf_range(0.0, minf(at - 2.0, 60.0)), randf_range(-3.0, 3.0), {"grown": true})
		if e: e.hp *= float(o.hp); e.max_hp *= float(o.hp)
		_i += 1; guard += 1
