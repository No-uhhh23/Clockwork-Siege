extends SceneTree
## The day over a realm (scripts/world/daylight.gd): the right hour for every wave, moving only in the quiet, the realm's own light at noon, a battle taken up again,
## endless nights, the short modes, and the opening story handing the light back.  godot --headless --path . --script tests/day_test.gd
var bad := 0

func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "BAD   ") + what); if not c: bad += 1

func _init() -> void:
	await process_frame
	var W: Node = root.get_node("World"); var B: Node = root.get_node("Battle"); var K: GDScript = load("res://scripts/world/daylight.gd")
	for n in ["Captain", "Towers", "Combat", "Possess", "Enemies"]: root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	B.manual = true; W.process_mode = Node.PROCESS_MODE_DISABLED
	for mi in 12:
		B.start(mi); var r: Dictionary = W.region; var D: Variant = W.day; var sky: ShaderMaterial = W.env.environment.sky.sky_material
		var was := {}; for k in ["c_top", "c_hor", "c_env_hor", "c_sun", "sun_dir", "night", "mid_k", "cloud_lit", "cloud_dark", "c_mid"]: was[k] = sky.get_shader_parameter(k)
		var s0: Transform3D = W.sun.transform; var e0: float = W.sun.light_energy; var f0: Color = W.env.environment.fog_light_color; var a0: Color = W.env.environment.ambient_light_color
		D.step(0.016, B); var fine: bool = is_equal_approx(D.hour, 1.0)
		D.show(20.0)
		var same := true
		for k in was: var n: Variant = sky.get_shader_parameter(k); if not (absf(n - was[k]) < 1e-4 if n is float else (n as Vector3).distance_to(was[k]) < 1e-3): same = false; print("   ", k, was[k], n)
		if not (s0.is_equal_approx(W.sun.transform) and absf(e0 - W.sun.light_energy) < 1e-4 and f0.is_equal_approx(W.env.environment.fog_light_color) and a0.is_equal_approx(W.env.environment.ambient_light_color)): same = false; print("   ", s0, W.sun.transform, f0, a0, W.env.environment.ambient_light_color)
		var flat := 0.0; for v: Vector3 in D._keys[1].sh: flat = maxf(flat, v.length())
		ok(fine and same and (flat < 1e-4 or r.base == "ash"), "%s: morning at wave 1, its own light at noon" % r.base)
		# a whole day and the next, in small steps: no jump, no number that is not one, sun always up, light never out
		var low := 9.0; var jump := 0.0; var last: Vector3 = W.sun.global_basis.z; var dim := 9.0; var nan := false
		var h := 1.0
		while h < 230.0:
			D.show(h); var d: Vector3 = W.sun.transform.basis.z; low = minf(low, d.y); dim = minf(dim, W.sun.light_energy); nan = nan or not d.is_finite() or not is_finite(W.sun.light_energy)
			for k in ["c_top", "c_hor", "c_sun", "cloud_lit"]: nan = nan or not (sky.get_shader_parameter(k) as Vector3).is_finite()
			if h > 1.0 and W.sun.light_energy > 0.35 * e0: jump = maxf(jump, last.angle_to(d))
			last = d; h += 0.05
		ok(not nan and low > 0.36 and dim > 0.05 and jump < 0.06, "%s: two days and nights (lowest %.2f, dimmest %.2f, biggest step %.3f)" % [r.base, low, dim, jump])
	# waves
	B.start(0); var D: Variant = W.day; B.wave = 19; B.state = "wave"; D.step(0.1, B); ok(absf(D.hour - 19.0) < 1e-3, "taken up at wave 19: %.2f at once" % D.hour)
	for i in 50: D.step(0.05, B)
	ok(absf(D.hour - 19.0) < 1e-3, "still while the wave is fought")
	B.state = "between"; var t := 0.0
	while absf(D.hour - 20.0) > 1e-3 and t < 30.0: D.step(0.05, B); t += 0.05
	ok(t > 1.0 and t < 6.0, "the break carries it on in %.1f s" % t)
	B.wave = 50; B.state = "wave"; D.step(0.1, B); ok(absf(D.hour - 50.0) < 1e-3, "blood-red at the last wave"); B.state = "victory"; t = 0.0
	while absf(D.hour - 57.0) > 1e-3 and t < 30.0: D.step(0.05, B); t += 0.05
	ok(t > 4.0 and t < 9.0, "won: night falls in %.1f s" % t)
	B.wave = 153; B.state = "wave"; D.step(0.1, B); ok(absf(D.hour - 159.0) < 1e-3, "endless waves go on")
	ok(absf(D.of_wave(6, 6) - 50.0) < 1e-4 and absf(D.of_wave(1, 6) - 1.0) < 1e-4, "a Trial's six waves are a whole day")
	# the short modes: a Trial's six waves with their breaks, its end and a lost one, and Boss Run's: the light only ever glides
	var N: GDScript = load("res://scripts/net/ks_net.gd"); var had: Variant = N.rival
	for M: Array in [["a Trial", load("res://scripts/net/trial.gd").new(), 6], ["Boss Run", load("res://scripts/net/boss_run.gd").new(), 10]]:
		for end in ["victory", "defeat"]:
			B.start(0); D = W.day; D.step(0.016, B); N.rival = M[1]; M[1].on = true; var most := 0.0; var late := 0.0
			for i in 70: D.step(0.016, B)
			var go := func(s: float) -> float:
				var m := 0.0
				for i in int(s * 60.0): var h0: float = D.hour; D.step(1.0 / 60.0, B); m = maxf(m, absf(D.hour - h0))
				return m
			for w in range(1, int(M[2]) + 1):
				B.wave = w; B.state = "wave"; most = maxf(most, go.call(3.0)); late = maxf(late, absf(D.hour - D.of_wave(w, int(M[2]))))
				if w < int(M[2]): B.state = "between"; most = maxf(most, go.call(8.0))
			var h1: float = D.hour; M[1].on = false; B.state = end; most = maxf(most, go.call(12.0))
			ok(most <= 0.05 and late < 0.05 and absf(h1 - 50.0) < 0.01 and absf(D.hour - (57.0 if end == "victory" else 50.0)) < 0.01, "%s to its %s: biggest step %.3f h, in time within %.2f h, %.1f then %.1f" % [M[0], end, most, late, h1, D.hour])
			N.rival = had
		M[1].free()
	B.attract = true; B.wave = 9; var hb: float = D.hour; D.step(0.1, B); ok(absf(D.hour - hb) < 1e-3, "nothing behind the title"); B.attract = false
	# the story
	B.start(0); D = W.day; D.step(0.1, B); var morning: Transform3D = W.sun.transform; var sky: ShaderMaterial = W.env.environment.sky.sky_material; var top: Vector3 = sky.get_shader_parameter("c_top")
	var S: Node3D = load("res://scripts/game/story_set.gd").new(); root.add_child(S); S.setup(W); S.mood("night"); D.step(0.1, B)
	ok((sky.get_shader_parameter("c_top") as Vector3).distance_to(top) > 0.01, "the story has the light"); S.restore()
	ok(W.sun.transform.is_equal_approx(morning) and (sky.get_shader_parameter("c_top") as Vector3).distance_to(top) < 1e-4, "and hands it back")
	S.free(); print("DAY ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(1 if bad else 0)
