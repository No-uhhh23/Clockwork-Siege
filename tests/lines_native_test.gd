extends SceneTree
## FX.bolt, FX.beam and FxRibbons.add in C++ (KsFx) against their GDScript: the same dice must write the same rows; and what one costs.
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/lines_native_test.gd
## And the leaps of chain lightning (KsShots.leap against Combat._hop): the same foes lose the same life, whole fields of them.
## Headless it compares only how many dice were thrown (the dummy renderer keeps no rows to read back). The same for piercing rounds (KsShots.blows against Combat.ray).
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var F := root.get_node("FX"); var nat: Object = F._nf; var bad := 0; var n := 0
	if nat == null: print("LINES FAIL: no C++"); quit(1); return
	F.pri = 1; F.k = 1.0
	var R: RefCounted = F.rib
	var see := DisplayServer.get_name() != "headless"; main.process_mode = Node.PROCESS_MODE_DISABLED
	var took := [0, 0]
	for rep in (70 if see else 400):
		var a := [randf_range(-40, 40), randf_range(0, 9), randf_range(-40, 40)]; var b := [randf_range(-40, 40), randf_range(0, 9), randf_range(-40, 40)]
		if rep % 5 == 0: b = [a[0] + randf(), a[1] + 0.2, a[2] + randf()]
		var c := [randf() * 4, randf() * 4, randf() * 4]; var kind := rep % 7; var sd := randi()
		var rows := []
		for side in 2:
			seed(sd); F._nf = null if side == 0 else nat; R.nat = null if side == 0 else nat; F.lights.clear()
			nat.lights_clear(); nat.lights_cap = 8
			if see:
				var z := PackedFloat32Array(); z.resize(R.cap * 20); R.mm.visible_instance_count = -1; RenderingServer.multimesh_set_buffer(R.rid, z)
				R.q = 0; R.n = 0; R.ends.fill(0.0); nat.clear(R.id)
			var t0 := Time.get_ticks_usec()
			match kind:
				0: F.bolt(a[0], a[1], a[2], b[0], b[1], b[2], c, 0.15, 0.16, 2)
				1: F.bolt(a[0], a[1], a[2], b[0], b[1], b[2], c, 0.11, 0.18, 1)
				2: F.beam(a[0], a[1], a[2], b[0], b[1], b[2], 0.18, c, 0.14, 0.4, 0.2, 1.0)
				3: F.beam(a[0], a[1], a[2], b[0], b[1], b[2], 0.3, c, 0.14, 0.0, 0.0, 1.6)
				4: F.rib.add([a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2]], 0.1, c, 0.3, true, 0.0, {"delay": 0.1}, null, 1.0)
				5: F.rib.add([a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2], 1, 2, 3], 0.1, c, 0.3, 2)
				6: F.rib.add([a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2], 1, 2, 3], 0.1, c, 0.3, false, 0.1, null, null, 0.0, 3.0)
			took[side] += Time.get_ticks_usec() - t0
			rows.append([randi(), RenderingServer.multimesh_get_buffer(R.rid) if see else PackedFloat32Array()])   # the next die: the same only if both threw as many
		n += 1
		if rows[0][0] != rows[1][0]: bad += 1; print("  kind %d: another number of dice" % kind)
		elif see:
			var far := 0.0; var full := 0
			for i in rows[0][1].size():
				far = maxf(far, absf(rows[0][1][i] - rows[1][1][i]))
				if rows[0][1][i] != 0.0: full += 1
			if far > 1e-3 or full == 0: bad += 1; print("  kind %d: rows %.5f apart, %d numbers written" % [kind, far, full])
	F._nf = nat; R.nat = nat; F.pri = 0
	print("LINES %d cases, %d differ; GDScript %.1f us a line, C++ %.1f" % [n, bad, took[0] / float(n), took[1] / float(n)])
	await _field()
	bad += _arcs(false) + _arcs(true)
	print("LINES ", "PASS" if bad == 0 else "FAIL"); quit(0 if bad == 0 else 1)

var t: Tower
func _field() -> void:
	var G := root.get_node("Game"); var TW := root.get_node("Towers"); var W := root.get_node("World")
	current_scene.process_mode = Node.PROCESS_MODE_INHERIT
	var S := root.get_node("Save"); S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	G.start_battle(4, null)
	for i in 20: await process_frame
	paused = true
	t = TW.create(W.plots[0]); t.choose("onmyo", false)

## arcs of lightning, or (rays) piercing rounds (KsShots.blows against Combat.ray's own loop)
func _arcs(rays: bool) -> int:
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var CB := root.get_node("Combat")
	var KS: Script = load("res://scripts/combat/ks.gd"); var was: bool = KS.spread; KS.spread = true
	var out := []; var us := []
	for nat in [false, true]:
		seed(7); E.clear(); CB.clear(); CB.native_hops = nat or rays; CB.native_rays = nat or not rays; root.get_node("FX").budget = 0.0; t.stars = 0; t.xp = 0.0; t.kills = 0; t.dmg_total = 0.0
		var all := []
		for i in 160:
			var p: GamePath = B.paths[i % B.paths.size()]
			var e: Foe = E.spawn(["kohitsuji", "ne", "kamekozo", "inu", "usagi", "ohitsuji", "tora"][i % 7], p, p.ext_s + 30.0 + (i % 40), (i % 5) - 2.0, {"grown": true}); all.append(e)
		G.step_sim(1.0 / 30)
		all = all.filter(func(e): return e.alive)
		var t0 := Time.get_ticks_usec()
		var gone := 0
		for k in 120:
			if rays:
				var a := k * 0.7; var f: Foe = all[(k * 7) % all.size()]
				gone += CB.ray(t, f.x - cos(a) * 20.0, f.y + 1.0, f.z - sin(a) * 20.0, cos(a), sin(a), 45.0, 1.4, all[0].max_hp * (0.1 if k % 3 else 0.6), "pierce", {"shred": 0.3}, {}, [3, 2.6, 1.6], {"y": f.y + 0.6, "d": 20.0}).size()
			else: CB.chain(t, all[(k * 7) % all.size()], 6, all[0].max_hp * (0.1 if k % 3 else 0.6), 7.0, 0.85, "magic", {}, {})
		for i in 12: CB._hop_step(0.03)
		us.append(Time.get_ticks_usec() - t0)
		out.append([all.map(func(e): return [snappedf(e.hp, 0.01) if e.alive else -1.0, e.plates]), t.kills, snappedf(t.dmg_total, 0.1), CB._hops.size(), gone])
	for i in out[0][0].size(): if out[0][0][i] != out[1][0][i]: print("  foe %d (%s): %s / %s" % [i, E.list[i].id if i < E.list.size() else "", out[0][0][i], out[1][0][i]])
	KS.spread = was; CB.native_hops = true; CB.native_rays = true
	var same: bool = out[0] == out[1]; var hurt: int = out[0][0].filter(func(v): return v[0] < 0.0).size()
	print(("ROUNDS 120 piercing rounds" if rays else "ARCS 120 arcs") + " over 160 foes: %s (%d died, %.0f dealt | %d died, %.0f dealt); GDScript %.1f ms, C++ %.1f" % ["the same" if same else "DIFFER", hurt, out[0][2], out[1][0].filter(func(v): return v[0] < 0.0).size(), out[1][2], us[0] / 1000.0, us[1] / 1000.0])
	return 0 if same and hurt > 0 else 1
