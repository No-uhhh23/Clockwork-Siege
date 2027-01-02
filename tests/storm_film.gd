extends SceneTree
## Raijin's Twin Axes in the real game against a horde: the chain, a throw, then the storm he calls. Pictures, kills, and what a frame costs the CPU.
##   cost:     godot --headless --render-thread safe --path . --script tests/storm_film.gd -- [--n=400] [--part=storm|blows|throw] [--hp=3]
##   pictures: xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/storm_film.gd -- --out=DIR --n=70 [--every=6] [--size=1280x720]
## --from= --to= (s after the key) film only that stretch; --hour=12; --realm=3; --still=1: he stands still
var G: Node; var B: Node; var E: Node; var C: Node
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
var o := {"n": "400", "hp": "3", "part": "storm", "out": "", "every": "6", "size": "1280x720", "realm": "1", "from": "0", "to": "9", "pitch": "-0.12", "calm": "", "kinds": "", "quiet": "", "lv": "40"}
var _t0 := -1; var _took := 0.0
class _End extends Node:
	var t
	func _process(_d: float) -> void:
		if t._t0 >= 0: t._took = (Time.get_ticks_usec() - t._t0) / 1000.0; t._t0 = -1

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var wh: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(wh[0]), int(wh[1]))
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out); root.disable_3d = true
	for i in 10: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false; S.settings().quality = "high"
	if o.calm != "": S.settings().reduceFlash = true
	root.get_node("Perf").apply_settings()
	G.start_battle(int(o.realm) - 1, null)
	for i in 10: await process_frame
	S.data.capXp = 6000.0; C.refresh_stats(); seed(7); E.clear()
	if o.quiet != "": root.get_node("Hud").visible = false
	C.player_input = false; C.look_from_gear = false
	C.arms.lv.axe = float(o.lv) / 2.0; C.arms.si.axe = 4; C.arms.set_main(C, "axe", 4); C.set_look(7)
	var P = B.paths[0]; var at: float = P.L * 0.6
	var kinds: Array = KINDS if o.kinds == "" else Array(o.kinds.split(","))
	for i in int(o.n):
		var f = E.spawn(kinds[i % kinds.size()], P, at + randf_range(-20.0, 16.0), randf_range(-5.0, 5.0), {"grown": true})
		if f: f.max_hp *= float(o.hp); f.hp = f.max_hp
	for i in 20: await process_frame
	var far = E.list[0]; var near = E.list[0]   # he stands just in the way of the first of them
	for f in E.list:
		if f.s > far.s: far = f
		if f.s < near.s: near = f
	C.x = far.x; C.z = far.z; C.y = C.ground_y(C.x, C.z); C.yaw = atan2(near.x - far.x, near.z - far.z); C.cam_yaw = C.yaw; C.cam_pitch = float(o.pitch)
	physics_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	process_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	var e := _End.new(); e.process_priority = 1 << 30; e.process_mode = Node.PROCESS_MODE_ALWAYS; e.t = self; root.add_child(e)
	var ms := {"before": [], "storm": []}; var pic := 0; var k0: int = C.kills; var t := 0.0; var fr := 0; var last := ""; var said := []
	for i in 40: C.hp = C.hp_max; C.iframe_t = 1.0; await process_frame
	while t < float(o.to) and fr < 3000:
		paused = false; C.hp = C.hp_max
		var c := root.get_node_or_null("Castle")
		if c and "hp" in c: c.hp = maxf(float(c.hp), 5000.0)
		match o.part:
			"storm":
				if fr == 30: C.art.storm.charge = 100.0; C.inp.storm_hit = true
			"throw": if fr % 110 == 10: C.inp.aim_down = true
			"blows": if fr % 6 == 0: C.inp.atk_down = true
		if o.part != "storm" : C.iframe_t = 1.0
		var A = C.act
		var ph: String = A.ph if A != null and A.kind == "storm" else ("" if A == null else str(A.kind))
		if ph != last: said.append("%.2f %s y%.1f k%d" % [t, ph, C.y - C.ground_y(C.x, C.z), C.kills - k0]); last = ph
		if o.out != "": root.disable_3d = not (fr % int(o.every) == 0 and t >= float(o.from))
		await process_frame
		if o.out != "" and not root.disable_3d:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % pic), 0.92); pic += 1
		if _took > 0.0: ms["storm" if t > 0.5 else "before"].append(_took)
		t += 1.0 / 60.0 if o.out != "" else root.get_process_delta_time(); fr += 1
	for k in ms:
		var L: Array = ms[k]; L.sort()
		if L.size(): print("MS %s median %.2f p95 %.2f p99 %.2f max %.2f (%d frames)" % [k, L[L.size() / 2], L[int(L.size() * 0.95)], L[int(L.size() * 0.99)], L[-1], L.size()])
	print("PHASES ", " | ".join(said)); print("KILLS %d of %s, pictures %d, left %d" % [C.kills - k0, o.n, pic, E.list.size()])
	quit()
