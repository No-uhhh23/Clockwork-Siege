extends SceneTree
## Do shots close to a point at the shooter's end? Rounds flown at 60, 30 and 20 steps a second (and three steps a frame, as at x3): the steps of one trail must meet end to
## end in place AND age, so they make one tail. Flashes, held beams and lightning must carry their point at the mouth.
##   godot --headless --path . --script tests/trail_tip_test.gd          (TRAIL PASS / FAIL)
## Pictures of each shot seen by a man who has stepped sideways: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/trail_tip_test.gd -- --shots=/tmp/shots
class Spy extends FxRibbons:
	var log: Array = []
	func seg(ax: float, ay: float, az: float, bx: float, by: float, bz: float, w0: float, w1: float, col: Array, life: float,
			k0 := 1.0, k1 := 1.0, jitter := 0.0, seed := 0.0, j := 0, flags := 0.0, delay := 0.0) -> void:
		log.append({"a": Vector3(ax, ay, az), "b": Vector3(bx, by, bz), "w0": w0, "w1": w1, "life": life, "jit": jitter, "x": seed, "z": flags, "born": fx.now + delay})
		super(ax, ay, az, bx, by, bz, w0, w1, col, life, k0, k1, jitter, seed, j, flags, delay)

var bad: Array = []
var out := ""
func ok(c: bool, what: String) -> void:
	print("  ", "ok   " if c else "FAIL ", what)
	if not c: bad.append(what)

func _init() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shots="): out = a.substr(8)
	await process_frame
	if out != "": root.size = Vector2i(960, 540); RenderingServer.render_loop_enabled = false; root.disable_3d = true
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Combat"); var F := root.get_node("FX"); var E := root.get_node("Enemies"); var W := root.get_node("World")
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0)
	for i in 30: await process_frame
	if G.dev: G.dev.close()
	if G.story.on: G.story.finish()
	F.k = 1.0; F.manual = true; G.set_physics_process(false); G.set_process(false)
	for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	E.clear(); C.clear(); F.clear(); C.auto_tick = false
	var from := Vector3(0, 0, 0); var pl = W.plots[0]; from = Vector3(pl.x, W.height(pl.x, pl.z) + 9.0, pl.z)
	var to := from + Vector3(40, -7.5, 12); var d := (to - from).normalized(); var side := d.cross(Vector3.UP).normalized()
	if out != "": await _pictures(C, F, from, to, d, side); quit(); return
	var spy := Spy.new(F, F.rib.mmi.get_parent(), 9000); F.rib = spy; F._nf = null; spy.nat = null   # (the spy reads the GDScript lines; lines_native_test proves the C++ ones alike)
	for mode in [[1, 1], [2, 1], [3, 1], [1, 3], [1, 2]]:   # [frames to a step, steps to a frame]
		F.clear(); C.clear(); spy.log.clear()
		C.fire(_round(from, to))
		var dt: float = mode[0] / 60.0
		for i in 40:
			if i % int(mode[0]) == 0: for q in int(mode[1]): C.update(dt)
			F.update(1.0 / 60 * mode[1])
		var L: Array = spy.log.filter(func(s): return s.z < 0.0); var gap := 0.0; var late := 0.0; var far := 0.0
		for i in range(1, L.size()):
			gap = maxf(gap, L[i].a.distance_to(L[i - 1].b)); late = maxf(late, absf((L[i].born + L[i].z) - L[i - 1].born)); far = maxf(far, absf(L[i].x - L[i].a.distance_to(from)))
		ok(L.size() >= 5 and gap < 0.01 and late < 0.003 and far < 0.6, "%d frames a step, %d steps a frame: %d pieces, gap %.4f m, age step %.4f s, distance out by %.2f m" % [mode[0], mode[1], L.size(), gap, late, far])
	for t in ["rocket", "smoke"]:
		for his in [true, false]:
			F.clear(); C.clear(); var r := _round(from, to); r.kind = "rocket"; r.speed = 30.0; r.erase("tracer"); r.trail = t; r.manual = his
			var p = C.fire(r); ok(p.trail == ("own_" + t if his else t), "%s smoke, his own %s: %s" % [t, his, p.trail])
			for i in 12: C.update(1.0 / 60); F.update(1.0 / 60)
	F.clear(); C.clear(); spy.log.clear()
	C.ray(null, from.x, from.y, from.z, d.x, d.z, 40.0, 0.6, 0.0, "pierce", {}, null, [1, 2, 3], {"y": to.y, "d": 41.0, "rings": 0.6})
	var firsts: Array = spy.log.filter(func(s): return s.a.distance_to(from) < 0.01)
	ok(firsts.size() == 2 and firsts.all(func(s): return s.z > 10.0 and absf(s.x) < 0.01), "a ray's flash has its point at the mouth")
	ok(FxRibbons.open_at(0.0, 40.0, 0.0) == 0.0 and FxRibbons.open_at(3.0, 40.0, 0.0) == 1.0 and FxRibbons.open_at(1.4, 40.0, 0.5) == 0.0 and FxRibbons.open_at(20.0, 40.0, 0.5) == 1.0, "the point starts at the mouth and runs after the shot")
	spy.log.clear(); F.beam(0, 9, 0, 20, 9, 0, 0.2, [1, 1, 1])
	ok(spy.log.size() == 1 and spy.log[0].z == 0.0, "a beam that is no shot stays as it was")
	spy.log.clear(); F.beams.hold("t", from, to, [[0.2, [1, 2, 3]]], [1, 2, 3], 1.0); F.beams.update(1.0 / 60)
	var x0: float = spy.log[0].x; ok(spy.log[0].z > 10.0 and absf(x0) < 0.01, "a held beam comes out of a point"); spy.log.clear()
	for i in 4: F.beams.update(1.0 / 60)
	for i in 3: spy.log.clear(); F.beams.update(1.0 / 60)
	ok(spy.log.size() == 1 and spy.log[0].x < -1.0, "a held beam that goes out closes from the mouth on")
	for i in 20: F.beams.update(1.0 / 60)
	ok(F.beams.held.is_empty() and F.beams.n == 0, "and is gone")
	spy.log.clear(); F.bolt(from.x, from.y, from.z, to.x, to.y, to.z, [1.6, 2.6, 4.2], 0.16, 0.18, 0)
	ok(spy.log[0].w0 == 0.0 and spy.log[spy.log.size() - 1].w1 > 0.05, "lightning swells out of a point")
	print("TRAIL ", "PASS" if bad.is_empty() else "FAIL " + str(bad)); quit(0 if bad.is_empty() else 1)

func _round(a: Vector3, b: Vector3) -> Dictionary:
	return {"kind": "bullet", "x": a.x, "y": a.y, "z": a.z, "tx": b.x, "ty": b.y, "tz": b.z, "speed": 110.0, "dmg": 1.0, "manual": true, "range": 90.0, "tracer": [3, 2.2, 1], "scl": 1.8}

func _pictures(C: Node, F: Node, from: Vector3, to: Vector3, d: Vector3, side: Vector3) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0: l.visible = false
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 60; cam.current = true
	var snap := func(n: String) -> void:
		root.disable_3d = false; RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(n), 0.92); RenderingServer.render_loop_enabled = false; root.disable_3d = true
	for kind in ["ray", "rail", "bullets", "rocket", "small", "bolt", "streak", "held"]:
		F.clear(); C.clear()
		for i in 34:
			if i == 0:
				match kind:
					"ray": C.ray(null, from.x, from.y, from.z, d.x, d.z, 40.0, 0.6, 0.0, "pierce", {}, null, [1, 2, 3], {"y": to.y, "d": 41.0, "rings": 0.6})
					"rail": C.ray(null, from.x, from.y, from.z, d.x, d.z, 40.0, 0.6, 0.0, "pierce", {}, null, [1.8, 3, 5.5], {"y": to.y, "d": 41.0, "rail": 1.4})
					"bolt": F.bolt(from.x, from.y, from.z, to.x, to.y, to.z, [1.6, 2.6, 4.2], 0.16, 0.18, 3)
					"streak": F.streak(from.x, from.y, from.z, to.x, to.y, to.z, [6, 4.4, 2], 240, 0.09, 0.5)
					"small": C.fire({"kind": "rocket", "x": from.x, "y": from.y, "z": from.z, "tx": to.x, "ty": to.y, "tz": to.z, "speed": 30.0, "dmg": 1.0, "manual": true, "range": 90.0, "trail": "rocket"})
					"rocket": C.fire({"kind": "krocket", "x": from.x, "y": from.y, "z": from.z, "tx": to.x, "ty": to.y, "tz": to.z, "speed": 62.0, "dmg": 1.0, "manual": true, "range": 90.0, "trail": "krocket"})
			if kind == "bullets" and i % 5 == 0 and i < 20: C.fire(_round(from, to))
			if kind == "held" and i < 20: F.beams.hold("t", from, to, [[0.3, [4, 2.2, 0.4]], [0.55, [1.3, 0.42, 0.06]]], [2.9, 1.3, 0.3], 1.0)
			C.update(1.0 / 60); F.update(1.0 / 60)
			var at: Array = {"ray": [2, 7, 12], "rail": [2, 8, 14], "bullets": [8, 17, 24], "rocket": [10, 20, 33], "small": [10, 20, 33], "bolt": [1, 4, 8], "streak": [6, 15, 33], "held": [12, 24, 26]}[kind]
			if i in at:   # his eye: at the gun, and a stride or two aside as he runs on
				var s: float = [0.5, 2.2, 3.4][at.find(i)]; var eye: Vector3 = from - d * 1.6 + side * s + Vector3.UP * 0.55
				cam.look_at_from_position(eye, eye + d * 20.0 - side * 5.0 - Vector3.UP * 0.5)
				await snap.call("%s_%d.jpg" % [kind, at.find(i)])
	print("PICTURES in ", out)
