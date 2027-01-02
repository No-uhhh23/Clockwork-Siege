extends SceneTree
## The Siegebreaker .50's round (Noah, Dec 31, 2026): it never bounces. Fired by his own weapon code at a pinned row of foes, level, downhill and steeply down, it must keep
## its line to the ground, strike all within a metre of it (over, under, left, right), leave its big mark there and be gone. Both shot steps (C++, GDScript) and x3 steps.
##   godot --headless --path . --script tests/rail_round_test.gd          (RAIL PASS / FAIL)
## Pictures of the mark: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/rail_round_test.gd -- --shots=DIR
var bad := 0; var out := ""
var C: Node; var E: Node; var W: Node; var F: Node; var G: Node; var Gr: Node
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: bad += 1

func foe(id: String, p: Vector3) -> Object:
	var q := Vector2(p.x, p.z); var road = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - Vector2(10, 0), q, q + Vector2(10, 0)])); road.ground = true
	var e = E.spawn(id, road, 10.0, 0.0); e.x = p.x; e.y = p.y; e.z = p.z; e.max_hp = 1e9; e.hp = 1e9; e.stun_t = 99.0; return e

func round_(stage: String, a: Vector3, b: Vector3) -> Object:
	var S: Dictionary = {}
	for s in root.get_node("KsData").table("arms_paths").spear.stages: if s.name == stage: S = s
	return C.fire({"kind": "bullet", "x": a.x, "y": a.y, "z": a.z, "tx": b.x, "ty": b.y, "tz": b.z, "speed": float(S.speed), "dmg": 100.0, "pierce": int(S.pierce), "range": 266.0,
		"manual": true, "wave": S.get("wave"), "src": root.get_node("Captain").src, "tracer": [0.5, 2.4, 3.2]})

func _init() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shots="): out = a.substr(8)
	await process_frame
	if out != "": root.size = Vector2i(1280, 720); RenderingServer.render_loop_enabled = false; root.disable_3d = true
	root.add_child(load("res://scenes/main.tscn").instantiate())
	G = root.get_node("Game"); C = root.get_node("Combat"); F = root.get_node("FX"); E = root.get_node("Enemies"); W = root.get_node("World"); Gr = root.get_node("Ground")
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; Sv.settings().hints = false; Sv.settings().tips = false; Sv.settings().intros = false
	root.get_node("Perf").tier = "high"
	G.dev_enter(0)
	for i in 30: await process_frame
	if G.dev: G.dev.close()
	if G.story.on: G.story.finish()
	paused = false; F.k = 1.0; F.manual = true; G.set_physics_process(false); G.set_process(false)
	for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	C.auto_tick = false
	var o := _open(); var gy: float = W.height(o.x, o.z)
	if out != "": await _pictures(o); quit(); return
	for nat in [true, false]:
		C.native_on = nat
		for gun in ["Siegebreaker .50", "Clockwork Sniper"]:
			for dt in [1.0 / 60, 1.0 / 20]:
				for up in [2.0, 9.0, 30.0]:   # his shoulder, a tower, the keep
					E.clear(); C.clear(); F.clear(); Gr.clear()
					var a := o + Vector3(0, up, 0); a.y = gy + up; var b := o + Vector3(24, 0, 0); b.y = W.height(b.x, b.z)
					var d := (b - a).normalized(); var side := d.cross(Vector3.UP).normalized(); var over := side.cross(d)
					var hits: Array = []; var c := a.lerp(b, 0.6)
					if gun.begins_with("Siege"):
						for off in [Vector3.ZERO, side * 1.1, -side * 1.1, over * 1.1, -over * 1.1]: hits.append(foe("uma", c + off - Vector3(0, 0.4, 0)))
					else: hits.append(foe("uma", c - Vector3(0, 0.4, 0)))
					var far_: Variant = foe("uma", c + side * 6.0)
					var p := round_(gun, a, b); var v0 := Vector3(p.vx, p.vy, p.vz); var turned := 0.0; var n := 0; var low := 9.0; var last := a
					E._native().grid_build(E.list); E._gnat = true
					while p.alive and n < 200:
						C.update(dt); n += 1; turned = maxf(turned, rad_to_deg(v0.angle_to(Vector3(p.vx, p.vy, p.vz))))
						last = Vector3(p.x, p.y, p.z); low = minf(low, p.y - W.height(p.x, p.z))
					var got := hits.filter(func(q): return q.hp < 1e9).size()
					var tag := "%s %s dt %.3f from %.0f m up" % ["C++" if nat else "GD ", gun, dt, up]
					ok(turned < 0.01, "%s: turned %.3f deg" % [tag, turned])
					ok(not p.alive and last.distance_to(b) < 1.2 , "%s: ends %.2f m from where it was aimed" % [tag, last.distance_to(b)])
					ok(got == hits.size() and far_.hp == 1e9, "%s: %d of %d struck, the one 6 m off %s" % [tag, got, hits.size(), "spared" if far_.hp == 1e9 else "STRUCK"])
					ok(Gr.n >= (4 if gun.begins_with("Siege") else 1), "%s: %d marks" % [tag, Gr.n])
	# who it kills is ripped apart where he stands, a great foe too; who stands in its burst dies of that; a boss goes his own way
	E.clear(); C.clear(); F.clear(); var a := o + Vector3(0, 2, 0); a.y = gy + 2.0; var b := o + Vector3(24, 0, 0); b.y = W.height(b.x, b.z)
	var V := {"small": foe("uma", a.lerp(b, 0.4) - Vector3(0, 0.6, 0)), "great": foe("golem", a.lerp(b, 0.7) - Vector3(0, 0.6, 0)), "beside the burst": foe("uma", b + Vector3(0, 0, 2.9))}
	for k in V: V[k].hp = 5.0; V[k].plates = 0.0
	E._native().grid_build(E.list); E._gnat = true; var p2 := round_("Siegebreaker .50", a, b); var i2 := 0
	C.track_bigs() if C.has_method("track_bigs") else null
	while p2.alive and i2 < 200: C.update(1.0 / 60); i2 += 1
	for i in 12: C.update(1.0 / 60)   # the blows of the burst come over the next steps
	for k in V: ok(not V[k].alive and V[k].has_meta("fr_rip"), "%s: dead %s, ripped apart %s" % [k, not V[k].alive, V[k].has_meta("fr_rip")])
	ok(root.get_node("Frac").owed == 0 and F._rips.size() >= 3, "nobody lies waiting to break open; %d bodies' scrap to throw" % F._rips.size())
	for i in 4: F.update(1.0 / 60)
	ok(F._rips.is_empty(), "the scrap is thrown within four frames")
	print("RAIL ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(0 if bad == 0 else 1)

func _open() -> Vector3:   # a stretch of open, dry, rockless ground, nearly level
	for r in range(30, 80, 4):
		for i in 24:
			var a := TAU * i / 24.0; var o := Vector3(cos(a) * r, 0, sin(a) * r); var good := true; var h0: float = W.height(o.x, o.z)
			for j in 15:
				var x := o.x + j * 2.0
				if W.wet_at(x, o.z, 1.5) or C._rock_hit(x, W.height(x, o.z) + 0.4, o.z) or absf(W.height(x, o.z) - h0) > 0.8: good = false; break
			if good: return o
	return Vector3(40, 0, 40)

func _pictures(o: Vector3) -> void:
	E.clear(); C.clear(); F.clear(); Gr.clear()
	var hud := root.find_children("*", "CanvasLayer", true, false)
	for h in hud: h.visible = false
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 60.0
	var b := o + Vector3(14, 0, 0); b.y = W.height(b.x, b.z); var a := o + Vector3(0, 4, 0); a.y = W.height(o.x, o.z) + 5.0
	var at := b + Vector3(-9, 5.5, 6); cam.look_at_from_position(at, b + Vector3(0, 0.6, 0)); cam.make_current()
	foe("uma", b + Vector3(-3, 0, 3))
	round_("Siegebreaker .50", a, b); var t := 0.0
	for w in [0.12, 0.4, 1.2, 6.0]:
		while t < w: C.update(1.0 / 60); F.update(1.0 / 60); t += 1.0 / 60
		root.disable_3d = false; RenderingServer.render_loop_enabled = true; cam.make_current()
		for i in 3: await process_frame
		root.get_texture().get_image().save_jpg(out.path_join("mark_%.1f.jpg" % w), 0.9)
		RenderingServer.render_loop_enabled = false; root.disable_3d = true
