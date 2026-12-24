extends SceneTree
## A tower between the eye and the captain dissolves and comes back whole (Dec 24: leading a squad from an upgraded barracks showed only its roof and lanterns).
##   godot --headless --fixed-fps 60 --path . --script tests/see_past_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func fade(t: Object) -> float:
	var m: ShaderMaterial = t.model.mat
	var v: Variant = m.get_shader_parameter("fade")
	return float(v) if m.shader == t.INSIDE and v != null else 0.0
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var T := root.get_node("Towers"); var P := root.get_node("Possess"); var D: Dictionary = root.get_node("KsData").table("towers")
	await fr(10); G.dev_enter(0); await fr(60); G.dev.act("fill"); G.dev.close(); await fr(20)
	var i := 0
	for id in D.keys().filter(func(k): return D[k].br == "A"):
		var t: Object = T.list[i % T.list.size()]; i += 1
		t.form = id; t.vow = null; t.level = int(D[id].tier); t.enh = 12; t.branch = "A"; t.rebuild(); await fr(20)
		if P.active: P.exit("foot"); await fr(5)
		C.x = t.x * 1.25; C.z = t.z * 1.25; C.y = C.ground_y(C.x, C.z); await fr(5); C.start_leap(t, true); await fr(60)
		var a: float = atan2(C.x - t.x, C.z - t.z); var hid := 0
		C.cam_yaw = a; await fr(60); var f1 := fade(t)
		C.cam_yaw = a + PI; await fr(60); var f2 := fade(t)
		if f1 < 0.95: print("  ", Vector2(C.x - t.x, C.z - t.z), " ", a, " ", atan2(C.x - t.x, C.z - t.z), " ", C.cam_yaw)
		ok(P.active == t and f1 > 0.95 and f2 < 0.05, "%s: gone when it hides him (%.2f), whole when he looks at it (%.2f)" % [id, f1, f2])
	# he leaves the squad with the barracks dissolved, and goes away: whole again
	var q: Object = P.active; var b: float = atan2(C.x - q.x, C.z - q.z)
	C.cam_yaw = b; await fr(40); ok(fade(q) > 0.95, "dissolved once more"); P.exit("foot"); await fr(10)
	C.x = 0.0; C.z = 40.0; await fr(60); ok(fade(q) == 0.0 and C._ghosts.is_empty(), "he is away: it stands whole")
	# on foot beside a gun tower, then up into it: Possess has it, with its own clear middle
	var g: Object = T.list[0]; g.form = "tsutsu" if D.has("tsutsu") else D.keys().filter(func(k): return D[k].br != "A")[0]; g.branch = str(D[g.form].br); g.level = int(D[g.form].tier); g.rebuild(); await fr(20)
	var o := Vector2(g.x, g.z).normalized(); C.x = g.x + o.x * 4.2; C.z = g.z + o.y * 4.2; C.y = C.ground_y(C.x, C.z); C.cam_yaw = atan2(o.x, o.y); await fr(60)
	ok(fade(g) > 0.95, "on foot, back to a gun tower: it does not hide him (%.2f)" % fade(g))
	C.start_leap(g, true); await fr(40)
	ok(P.active == g and fade(g) == 0.0 and g.model.mat.shader == g.INSIDE and float(g.model.mat.get_shader_parameter("clear_r")) == 0.1, "up in it: seen from inside as before")
	P.exit("foot"); await fr(60); C.x = 0.0; C.z = 40.0; await fr(60); ok(g.model.mat.shader == g.SHADER, "and whole after he has left")
	# into the castle with one dissolved
	C.x = g.x + o.x * 4.2; C.z = g.z + o.y * 4.2; C.cam_yaw = atan2(o.x, o.y); await fr(60); var f3 := fade(g)
	C.leap_castle()
	await fr(90); print("  in the castle: ", C.in_castle(), " fade ", f3, " -> ", fade(g))
	if C.in_castle(): ok(f3 > 0.95 and fade(g) == 0.0, "from the castle every tower stands whole")
	# the Iron Colossus: his own shader is told the line from the eye to the captain, on foot only
	if C.in_castle(): C.pop_out(); await fr(60)
	var U := root.get_node("Units"); var line := func() -> Vector4: return U._mat_big.get_shader_parameter("clear_line")
	for t: Object in T.list: t.form = "okarakuri"; t.vow = null; t.branch = "A"; t.level = int(D.okarakuri.tier); t.rebuild()
	await fr(200)
	if P.active: P.exit("foot")
	C.mode = "idle"; C.x = 0.0; C.z = 40.0; C.y = C.ground_y(0.0, 40.0); await fr(60)
	ok(U._kinds.get("colossus") != null and U._kinds.values().filter(func(h): return h and h.pics[0].material_override == U._mat_big).size() == 1, "the Colossus alone wears the shader that dissolves")
	ok(absf(line.call().z - C.x) < 0.01 and absf(line.call().w - C.z) < 0.01, "on foot it knows where he stands (%s)" % line.call())
	C.leap_castle(); await fr(90)
	ok(C.in_castle() and line.call() == Vector4.ZERO, "in the castle nothing dissolves (%s)" % line.call())
	print("SEE PAST PASS" if fails == 0 else "SEE PAST FAIL"); quit(fails)
