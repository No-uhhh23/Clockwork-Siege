extends SceneTree
## Every boss's own shot (scripts/bosses/boss_shots.gd): its kind is its own, it leaves from the part that throws it and not from the middle of
## the body, comes down where the ring was, hurts once, is struck away with the boss, and leaves nothing behind.
##   godot --headless --fixed-fps 60 --path . --script tests/boss_shots_test.gd
## Pictures (wind-up, send-off, flight, landing; a row a boss):
##   xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --path . --script tests/boss_shots_test.gd -- --out=/tmp/x [--only=gasha,mukuro]
const DT := 1.0 / 60.0
const W := 480
const H := 400
var bad := 0
var B: Node; var E: Node; var Bo: Node; var F: Node; var C: Node
var cam: Camera3D

func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL  ", what)

func step() -> void:
	Bo.g_tick(DT)
	for e in E.list: if e.boss_state is Dictionary: e.dist += 0.4 * DT; Bo.update_boss(e, DT); if e.boss_state.has("atk_cd"): e.boss_state.atk_cd = 9.0
	E.sim_t += DT
	Bo.render()
	if Bo.g_shots.size(): Bo._draw_shots()
	F.update(DT)

func _init() -> void:
	var o := {"only": "", "out": ""}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	B = root.get_node("Battle"); E = root.get_node("Enemies"); Bo = root.get_node("Bosses"); F = root.get_node("FX"); C = root.get_node("Captain")
	root.get_node("Towers").auto_tick = false; root.get_node("Combat").auto_tick = false; B.manual = true; Bo.manual = true; F.manual = true
	Bo.set_process(false); E.quiet = true
	B.start(0); B.state = "wave"
	var pics: bool = o.out != ""; var all: Dictionary = Bo.Shots.FAR; var ids: Array = Array(o.only.split(",")) if o.only != "" else all.keys(); var sheet: Image
	if pics:
		root.size = Vector2i(W, H); root.disable_3d = true; F.k = 1.0; sheet = Image.create(W * 4, H * ids.size(), false, Image.FORMAT_RGB8)
		cam = Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.far = 900.0; cam.current = true
		for n in ["Hud"]: root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var kinds := {}
	for id: String in all: kinds[all[id].kind] = true
	check(kinds.size() == all.size(), "no two bosses share a shot")
	for id: String in ids:
		E.clear(); Bo.clear(); root.get_node("Frac").clear(); F.clear(); root.get_node("Loot").clear()
		var p: GamePath = B.path_for(0); var e: Foe = E.spawn(id, p, p.L * 0.45, 0.0, {}); var k := e.scale
		for i in 5: step()
		var fwd := Vector3(sin(e.yaw), 0, cos(e.yaw)); var side := Vector3(cos(e.yaw), 0, -sin(e.yaw))
		var to := Vector3(e.x, 0, e.z) + (fwd * 26.0 + side * 5.0); to.y = KsU.ground_y(to.x, to.z)
		C.x = to.x; C.z = to.z; C.y = to.y
		var got := [0, 0]   # aims, hits
		check(Bo.hurl(e, 1.0, 3.6, func(): got[0] += 1; return to, func(): got[1] += 1), id + ": it throws")
		check(not Bo.hurl(e, 1.0, 3.6, Callable(), Callable()), id + ": one at a time")
		var row := ids.find(id); var FA: Dictionary = all[id]; var off: float = FA.wind + FA.rel * FA.strike; var from := Vector3.ZERO; var lead: Variant = null; var t := 0.0; var snap := 0
		while t < off + 1.25:
			step(); t += DT
			if lead == null and Bo.g_shots.size():
				lead = Bo.g_shots[0]; from = lead.a
				check(Bo.g_shots.size() == int(FA.n), id + ": %d in the volley" % FA.n)
			if pics and snap < 4 and t >= [off - 0.1, off + 0.1, off + 0.55, off + 1.07][snap]:
				var a: Vector3 = Vector3(e.x, e.y + float(e.def.center) * k, e.z); var at: Vector3 = a; var d: float = (19.0 + float(e.def.center) * k * 1.9)
				if snap == 2: at = lead.at; d = 13.0
				elif snap == 3: at = to + Vector3(0, 1.5, 0); d = 15.0
				var v: Vector3 = (fwd * (0.75 if snap < 2 else 0.35) + side * 0.8 + Vector3(0, 0.28, 0)).normalized() * d
				await shot(at + v, at, sheet, Vector2i(snap * W, row * H)); snap += 1
		var mid := Vector3(e.x, e.y + float(e.def.center) * k, e.z)
		print("%-9s %-9s leaves %5.1f m from its middle, %4.1f m up; aimed %d, hit %d" % [id, FA.kind, from.distance_to(mid), from.y - e.y, got[0], got[1]])
		check(from.distance_to(mid) > 3.0, id + ": not out of its middle")
		check(got[0] == 1 and got[1] == 1, id + ": aimed once, landed once")
		check(Bo.g_shots.is_empty() and e.boss_state.hurl == null, id + ": done and at rest")
		# struck out of the wind-up; and a boss gone with its shot in the air
		Bo.hurl(e, 1.0, 3.6, func(): got[0] += 1; return to, func(): pass)
		for i in 10: step()
		e.stun_t = 1.0; step(); check(e.boss_state.hurl == null and got[0] == 1, id + ": a stunned boss throws nothing")
		e.stun_t = 0.0; Bo.hurl(e, 1.0, 3.6, func(): return to, func(): got[1] += 1)
		for i in int((off + 0.3) / DT): step()
		check(Bo.g_shots.size() > 0, id + ": in the air"); E.kill(e)
		for i in 70: step()
		check(Bo.g_shots.is_empty(), id + ": its last shot still lands")
	await process_frame; await process_frame
	check(Bo.root3d.find_children("*", "MultiMeshInstance3D", true, false).filter(func(n): return n.has_meta(&"s")).is_empty(), "no shot left lying in the scene")
	if pics: DirAccess.make_dir_recursive_absolute(o.out); sheet.save_jpg(o.out + "/boss_shots.jpg", 0.9)
	print("BOSS SHOTS ", "PASS" if bad == 0 else "FAIL"); quit(bad)

func shot(from: Vector3, at: Vector3, sheet: Image, to: Vector2i) -> void:
	from.y = maxf(from.y, KsU.ground_y(from.x, from.z) + 1.5)
	cam.look_at_from_position(from, at); cam.make_current(); root.disable_3d = false
	for i in 3: await process_frame
	var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, W, H), to); root.disable_3d = true
