extends SceneTree
## The katana's lines of light (CapBlade, CapTipLine, CapWaves): every cut of the last two forms sends its slashes out however fast he clicks, at any frame rate; a line ends in
## a point at both ends and never holds a corner; nothing is left over when he is gone.
##   godot --headless --fixed-fps 60 --path . --script tests/blade_lines_test.gd
var bad := 0
func ok(b: bool, s: String) -> void:
	print(("ok   " if b else "FAIL ") + s)
	if not b: bad += 1
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var C: Node = root.get_node("Captain"); var E: Node = root.get_node("Enemies"); var G: Node = root.get_node("Game"); var S: Node = root.get_node("Save"); var A: Node = root.get_node("Arms")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false
	seed(7); G.start_battle(0); C.player_input = false; E.clear()
	for n in [C, G]: n.set_process(false); n.set_physics_process(false)
	A.S(); S.data.arms.got["blade"] = 1; S.data.arms.main = "blade"
	var most := 0
	var only := OS.get_cmdline_user_args()   # (-- 4: one form alone, to run them side by side)
	for form in ([0, 1, 2, 3, 4] if only.is_empty() else [int(only[0])]):
		S.data.arms.lv["blade"] = form * 10; A.sync()
		for hz: float in [144.0, 60.0, 20.0]:
			for gap: float in [0.09, 0.16, 0.45]:   # s between his clicks
				C.act = null; C.mode = "idle"; C.ctl = true; C.x = 0.0; C.z = 60.0; C.y = C.ground_y(0, 60); C.yaw = 0.0; C.cam_yaw = 0.0; C.combo_n = 0; C.art.clear_waves(); C.tip_line.clear(); C.tip_line_l.clear()
				var cuts := []; var flew := 0; var t := 0.0; var click := 0.0; var corner := 1.0; var blunt := 0; var heavy := 0
				while t < 5.0:
					var I: Dictionary = C.inp; I.move = Vector2.ZERO; click -= 1.0 / hz
					I.atk_down = click <= 0.0 and t < 3.0; I.atk = I.atk_down; I.atk_held = 0.0
					if I.atk_down: click = gap
					var was: Variant = C.act; C.step(1.0 / hz, 1.0 / hz); t += 1.0 / hz
					if was != null and was.kind == "cut" and not is_same(was, C.act):
						cuts.append(was); heavy += int(was.M.get("heavy", 0))
					for L in [C.tip_line, C.tip_line_l]:
						for s in L._on:
							if not s.blade.visible: continue
							var o: Vector4 = s.blade.mat.get_shader_parameter("open"); var len_: float = s.blade.mat.get_shader_parameter("len")
							if o.y > len_ + 1e-3 or o.x < 0.0 or o.z <= 0.0 or o.w <= 0.0: blunt += 1
							corner = minf(corner, _corner(s.blade.mat.get_shader_parameter("pts")))
					var fresh := false
					for w in C.art.waves:
						if w.cut and not w.has("seen"): w.seen = true; fresh = true
						var out: PackedVector3Array = w.pts.duplicate()   # as it is at the end of its way
						for i in out.size(): out[i] -= w.back[i] * w.v * w.life
						corner = minf(corner, minf(_corner(w.pts), _corner(out)))
						if w.blade and w.blade.visible:
							var o: Vector4 = w.blade.mat.get_shader_parameter("open")
							if o.y > w.len + 1e-3 or o.x < 0.0 or o.z <= 0.0 or o.w <= 0.0: blunt += 1
					flew += int(fresh)   # (both blades' slashes leave in the same step)
					most = maxi(most, C.art.waves.size())
				var want := cuts.size() if form >= 3 else 0
				ok(cuts.size() >= 5 and (flew == want or form == 2) and blunt == 0 and corner > 0.5, "form %d, %d steps a second, a click every %.2f s: %d cuts, %d flew, sharpest bend %.2f, blunt ends %d" % [form, int(hz), gap, cuts.size(), flew, corner, blunt])
	ok(most <= 24, "at most %d flying cuts at once" % most)
	# far off in mid-swing: hop away, then gone
	var I: Dictionary = C.inp; I.atk = false; I.atk_down = false
	for k in 90: C.step(1.0 / 60.0, 1.0 / 60.0)
	ok(C.art.waves.is_empty() and C.tip_line._on.is_empty() and C.tip_line_l._on.is_empty(), "all of them have died away"); C.despawn()
	ok(C.art.waves.is_empty() and C.tip_line == null, "none is left when he is gone")
	print("BLADE LINES %s" % ("PASS" if bad == 0 else "FAIL %d" % bad)); quit(1 if bad else 0)
## the sharpest bend between two neighbouring steps of a line (cosine)
func _corner(P: PackedVector3Array) -> float:
	var c := 1.0
	for i in range(1, P.size() - 1):
		var a := P[i] - P[i - 1]; var b := P[i + 1] - P[i]
		if a.length() > 1e-3 and b.length() > 1e-3: c = minf(c, a.normalized().dot(b.normalized()))
	return c
