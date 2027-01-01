extends SceneTree
## The wheel on every sniper rifle, with a real mouse (xdotool, in a window of its own under Xvfb): looking down it, the wheel zooms in and out, stops at
## both ends, the turn of the mouse slows with it, a deeply zoomed shot still hits, letting go gives the normal view back and aiming again the zoom he left.
## Not aiming, or with another weapon, the wheel must do nothing.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --path . --script tests/scope_test.gd [-- --only=long,sniper,fifty,auto,tower,keep,bow] [--shots=DIR]
## Prints ok / FAIL a line and SCOPE PASS / FAIL. The parts can run side by side.

var C: Node; var G: Node; var P: Node; var B: Node; var W: Node; var E: Node; var K: Node; var Cs: Node; var Cb: Node
var fails := 0; var only: Array = []; var shots := ""; var foe: Variant = null; var done := false

func xd(a: Array) -> void: OS.execute("xdotool", PackedStringArray(a))
func fr(n := 1) -> void: for i in n: await process_frame
func secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await fr()
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func shot(n: String) -> void:
	if shots == "": return
	RenderingServer.render_loop_enabled = true
	await fr(4)
	root.get_texture().get_image().save_jpg(shots.path_join(n + ".jpg"), 0.88)
	RenderingServer.render_loop_enabled = false
func wheel(n: int) -> void:   # + = towards the screen: in
	for i in absi(n): xd(["click", "4" if n > 0 else "5"]); await fr(2)
	await secs(0.7)
func fov() -> float: return root.get_camera_3d().fov
func dir() -> Vector3: return -root.get_camera_3d().global_basis.z
func turned() -> float:   # how far 100 px of mouse turn the view, degrees
	var a := dir()
	for i in 5: xd(["mousemove_relative", "--", "20", "0"]); await fr(1)
	await fr(4); var d := rad_to_deg(a.angle_to(dir()))
	for i in 5: xd(["mousemove_relative", "--", "-20", "0"]); await fr(1)
	await fr(4); return d

func pin() -> void:
	if foe != null and foe.alive: foe.s = 10.0; foe.stun_t = 9.0; foe.kb_v = 0.0
	C.hp = C.hp_max; Cb.after(0.0, pin)
func put(p: Vector3) -> void:
	E.list.clear()
	var q := Vector2(p.x, p.z); var road = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - Vector2(10, 0), q, q + Vector2(10, 0)])); road.ground = true
	foe = E.spawn("uma", road, 10.0, 0.0); foe.stun_t = 9.0; foe.w_hz = 0.0; foe.w_ph = 0.0; foe.gait = foe.gait.duplicate(); foe.gait.weave = 0.0
	foe.max_hp = 1e12; foe.hp = 1e12; foe.plates = 0.0; foe.plate_max = 0.0; foe.smoke = false
	await fr(4)
func look() -> void:   # the crosshair onto the foe
	for i in 20:
		var cam := root.get_camera_3d(); var d := (Vector3(foe.x, foe.y + maxf(float(foe.def.center), 0.15) * foe.scale, foe.z) - cam.global_position).normalized()
		var f: Vector3 = dir() if P.active or K.active or C.aim_dir == Vector3.ZERO else C.aim_dir
		var y := angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); var p := asin(d.y) - asin(f.y)
		if K.active: K.yaw += y; K.pitch += p
		elif P.active and C.pilot == null: P.yaw += y; P.pitch += p
		else: C.cam_yaw += y; C.cam_pitch = clampf(C.cam_pitch + p * 0.8, -1.0, C.CAM_UP)
		await fr()

## a rifle that is up: base = its own fov, top = the most x
func rifle(n: String, base: float, lim: Vector2, loaded: Callable) -> void:
	var top := lim.y
	await look()
	var hip := fov()
	await wheel(3); ok(absf(fov() - hip) < 1.0, "%s, not aiming: the wheel leaves the view alone (%.1f -> %.1f)" % [n, hip, fov()])
	xd(["mousedown", "3"]); await secs(1.2)
	var f0 := fov(); ok(absf(f0 - base) < 0.8, "%s aims at its own zoom (%.1f, wanted %.1f)" % [n, f0, base])
	await look(); var s0 := await turned(); await shot(n + "_1")
	await wheel(3); var f1 := fov(); ok(absf(KsScope.x_of(f1) / KsScope.x_of(f0) - minf(pow(1.25, 3), top / KsScope.x_of(f0))) < 0.05, "%s: 3 notches in, %.1fx -> %.1fx" % [n, KsScope.x_of(f0), KsScope.x_of(f1)])
	await wheel(16); var f2 := fov(); ok(absf(KsScope.x_of(f2) - top) < 0.15, "%s: it stops at %.1fx" % [n, KsScope.x_of(f2)])
	var s2 := await turned(); ok(s2 > 0.0 and absf((s2 / f2) / (s0 / f0) - 1.0) < 0.6, "%s: 100 px turn %.2f deg at the usual zoom, %.2f closest" % [n, s0, s2])
	await look(); await shot(n + "_2")
	var t0 := Time.get_ticks_msec()
	while not loaded.call() and Time.get_ticks_msec() - t0 < 6000: await fr()
	await look(); var hp0: float = foe.hp; xd(["mousedown", "1"]); await secs(0.1); xd(["mouseup", "1"]); await secs(0.5)
	ok(foe.hp < hp0, "%s: a shot at the closest zoom hits" % n)
	await secs(0.6)
	await wheel(-24); ok(absf(KsScope.x_of(fov()) - lim.x) < 0.1, "%s: all the way out it stops at %.1fx" % [n, KsScope.x_of(fov())]); await shot(n + "_3")
	await wheel(5); var f4 := fov()
	xd(["mouseup", "3"]); await secs(1.2); ok(absf(fov() - hip) < 1.5, "%s: letting go gives the view back (%.1f)" % [n, fov()])
	xd(["mousedown", "3"]); await secs(1.2); ok(absf(fov() - f4) < 0.8, "%s: aiming again keeps his zoom (%.1f, %.1f)" % [n, f4, fov()])
	xd(["mouseup", "3"]); await secs(0.5)

func own(line: String, i: int) -> void:
	C.look_from_gear = false; C.arms.si[line] = i; C.arms.set_main(C, line, i)
	var a := 0.6; var r: float = Cs.outer_r() + 14.0
	C.x = sin(a) * r; C.z = cos(a) * r; C.y = C.ground_y(C.x, C.z)
	var q := Vector3(sin(a) * (r + 30.0), 0, cos(a) * (r + 30.0)); q.y = C.ground_y(q.x, q.z)
	await put(q); await secs(0.4)

func t_long() -> void: await own("spear", _stage("Rifled Long Gun")); await rifle("long", 32.0, KsScope.SIGHTS, func(): return C.arms.fireT <= 0.0); done = true
func t_sniper() -> void: await own("spear", _stage("Clockwork Sniper")); await rifle("sniper", 11.0, KsScope.SCOPE, func(): return C.arms.fireT <= 0.0); done = true
func t_fifty() -> void: await own("spear", _stage("Siegebreaker .50")); await rifle("fifty", 10.0, KsScope.SCOPE, func(): return C.arms.fireT <= 0.0); done = true
func _stage(n: String) -> int:
	var S: Array = C.arms.paths().spear.stages
	for i in S.size(): if S[i].name == n: return i
	return -1
func t_bow() -> void:
	await own("bow", 1); xd(["mousedown", "3"]); await secs(1.2); var f := fov()
	await wheel(5); ok(absf(fov() - f) < 0.5, "a bow: the wheel does nothing (%.1f -> %.1f)" % [f, fov()]); xd(["mouseup", "3"]); done = true
func t_auto() -> void:
	await own("spear", _stage("Clockwork Sniper"))   # (his own scoped rifle on his back must not get in the way)
	var pl = W.plots[0]; pl.open = true; P.enter(G.raise_tower(pl, "heisha", true)); await fr(10)
	C.set_pilot("sniper", 2); await fr(5)
	var a := atan2(C.x, C.z); var q := Vector3(C.x + sin(a) * 25.0, 0, C.z + cos(a) * 25.0); q.y = C.ground_y(q.x, q.z); await put(q)
	await rifle("auto", 41.0, KsScope.SIGHTS, func(): return C.pa.fireT <= 0.0); done = true
func t_tower() -> void:
	var id := ""; var T: Dictionary = root.get_node("KsData").table("towers")
	for k in T: if T[k].get("st", {}).get("kind") == "snipe" or str(T[k].get("role", "")).begins_with("Sniper"): if T[k].br != "A": id = k
	print("  tower ", id)
	var pl = W.plots[1]; pl.open = true; var t = G.raise_tower(pl, P.form_path(id)[0], true); t.no_anim = true
	for f in P.form_path(id).slice(1): t.choose(f, false)
	C.x = pl.x + 3; C.z = pl.z; P.enter(t); await secs(0.4)
	var a := atan2(t.x, t.z); var q := Vector3(t.x + sin(a) * 32.0, 0, t.z + cos(a) * 32.0); q.y = C.ground_y(q.x, q.z); await put(q)
	await rifle("tower", 22.0, KsScope.TOWER, func(): return t.cd <= 0.0); done = true
func t_keep() -> void:
	Cs.process_mode = Node.PROCESS_MODE_INHERIT
	var A := root.get_node("Arms"); A.grant("spear"); A.S().lv["spear"] = 400; Cs.set_stage(50); Cs.P.keep.tree = "gun"; Cs.P.keep.picks = {"gun": {"1": "a", "2": "a", "3": "a", "4": "a", "5": "a"}}; await fr(5)
	print("  keep tier ", Cs.keep_tier(), " enter ", K.enter()); await secs(0.4)
	if not K.active: ok(false, "manned the keep"); return
	K.pitch = -0.2; xd(["key", "z"]); await secs(0.5)
	ok(K.rifle, "Z takes his rifle on the keep: %s" % K.rifle_gun().ST.name)
	var q := Vector3(20, 0, Cs.outer_r() + 40.0); q.y = C.ground_y(q.x, q.z); await put(q)
	var ST: Dictionary = K.rifle_gun().ST
	await wheel(-10)
	xd(["mousedown", "3"]); await secs(1.0); ok(absf(fov() - float(ST.zoom)) < 0.8, "keep: its own zoom (%.1f)" % fov()); await look(); await shot("keep_1")
	await wheel(12); ok(absf(KsScope.x_of(fov()) - KsScope.SCOPE.y) < 0.2, "keep: in to %.1fx" % KsScope.x_of(fov()))
	await look(); await shot("keep_2")
	var hp0: float = foe.hp; xd(["mousedown", "1"]); await secs(0.1); xd(["mouseup", "1"]); await secs(1.0); ok(foe.hp < hp0, "keep: the shot hits")
	await wheel(-24); ok(absf(KsScope.x_of(fov()) - KsScope.SCOPE.x) < 0.1, "keep: out to %.1fx" % KsScope.x_of(fov())); await shot("keep_3")
	xd(["mouseup", "3"]); await secs(1.0); var h := fov(); ok(h > 60.0, "keep: letting go gives the view back (%.1f)" % h)
	await wheel(4); ok(fov() < h - 5.0, "keep, not aiming: the wheel still zooms the view (%.1f)" % fov()); done = true

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--shots="): shots = a.substr(8); DirAccess.make_dir_recursive_absolute(shots)
	RenderingServer.render_loop_enabled = false   # only the pictures are drawn: loading and waiting go several times faster
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	C = root.get_node("Captain"); G = root.get_node("Game"); P = root.get_node("Possess"); B = root.get_node("Battle"); W = root.get_node("World")
	E = root.get_node("Enemies"); K = root.get_node("Keep"); Cs = root.get_node("Castle"); Cb = root.get_node("Combat")
	await fr(20)
	var Sv: Node = root.get_node("Save")
	Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0); await fr(20)
	if G.story.on: G.story.finish()
	await fr(10)
	xd(["search", "--name", "Clockwork", "windowfocus"]); xd(["mousemove", "640", "360"]); await fr(5)
	Engine.max_fps = 60; RenderingServer.render_loop_enabled = false; B.between_t = 99999.0
	Cs.process_mode = Node.PROCESS_MODE_DISABLED
	pin()
	for n in ["long", "sniper", "fifty", "auto", "tower", "keep", "bow"]:
		if K.active: K.exit(); await secs(0.5)
		KsScope._want.clear(); KsScope._now.clear()   # (he keeps the zoom he chose: each part starts with none)
		if only.is_empty() or n in only: print(n); done = false; (P.exit("map") if P.active else null); await call("t_" + n); ok(done, "%s ran to its end" % n)   # (a script error stops a part without a word)
	print("SCOPE PASS" if fails == 0 else "SCOPE FAIL (%d)" % fails); quit(1 if fails else 0)
