extends SceneTree
## A tower's search asks "can my barrel be laid on this foe?" in C++ (KsFoeStep.lays): the answers must be Tower.can_aim's, for every shooting tower and vow.
##   godot --headless --render-thread safe --path . --script tests/aim_search_test.gd -- [--part=0/3] [--only=ozutsu]
func _init() -> void:
	await process_frame
	var asked := 0; var none := 0; var bad := 0; var gd_us := 0; var nat_us := 0
	var part := [0, 1]; var only: Array = []; var secs := 2.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--secs="): secs = float(a.substr(7))
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var W := root.get_node("World"); var TW := root.get_node("Towers"); var Cb := root.get_node("Combat"); var P := root.get_node("Possess"); var D := root.get_node("KsData"); var S := root.get_node("Save"); var FX := root.get_node("FX")
	S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; for k in ["intros", "tips", "hints"]: S.settings()[k] = false
	S.settings().quality = "high"; root.get_node("Perf").apply_settings()
	G.start_battle(8, null)
	for i in 120: await process_frame
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var ids: Array = T.keys() + V.keys(); var ix := -1
	const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
	var rows := []
	G.set_physics_process(false)
	for id in ids:
		var form: String = id if T.has(id) else str(V[id].form)
		if (T[form].br == "A" and only.is_empty()) or int(T[form].tier) < 2: continue
		if (only.size() and not id in only) or (only.is_empty() and id == "tensei"): continue
		ix += 1
		if ix % part[1] != part[0]: continue
		seed(7)
		for pl in W.plots:
			if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		E.clear(); Cb.clear(); B.spawners = []; B.wave = 35; B.wave_data = root.get_node("Waves").make(8, 35); B.state = "wave"; B.gate = B.gate_max
		for i in 4:
			var pl = W.plots[i]; pl.open = true
			var t = G.raise_tower(pl, P.form_path(form)[0], true); t.no_anim = true
			for f in P.form_path(form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
			t.no_anim = false; t.enh = 8; t.compute_stats()
		for q in 160:
			var p = B.paths[q % B.paths.size()]
			E.spawn(KINDS[q % KINDS.size()], p, randf_range(p.length * 0.3, p.length * 0.95) if "length" in p else p.ext_s + randf_range(10, 90), randf_range(-2.6, 2.6), {"grown": true})
		B.gate = B.gate_max; G.step_sim(1.0 / 30.0)
		for i in 4:
			var t = W.plots[i].tower
			for md in ["first", "last", "strong", "close"]:
				for r in [9.0, 20.0, 45.0, 90.0]:
					var ex := {}
					for j in 3:   # the best, then the best without it, and so on
						var o := {"detect": true, "ground": false, "min_r": 4.0 * j, "exclude": ex, "aim": t}
						var u := Time.get_ticks_usec(); var want: Variant = E.find(t.x, t.z, r, md, o); gd_us += Time.get_ticks_usec() - u
						var o2: Dictionary = o.duplicate(); u = Time.get_ticks_usec(); o2["lay"] = t._lay(); var got: Variant = E.find(t.x, t.z, r, md, o2); nat_us += Time.get_ticks_usec() - u
						asked += 1; none += int(want == null)
						if want != got: bad += 1; if bad < 6: print("DIFF ", id, " ", md, " ", r, " ", want, " ", got)
						if want != null: ex = ex.duplicate(); ex[want] = true
	var nd := 0; var nq := 0   # the nearest ones (Enemies.nearest_n), both ways
	for i in 400:
		var x := randf_range(-60, 60); var z := randf_range(-60, 60); var ex: Variant = null
		if i % 3: var l: Array = E.nearest_n(x, z, 12.0, 2, null, true); ex = l if i % 3 == 1 else {}; if i % 3 == 2: for o in l: ex[o] = true
		var got: Array = E.nearest_n(x, z, 30.0, 6, ex, i % 2 == 0); E._gnat = false
		var want: Array = []; for e in E._nat.in_radius(x, z, 30.0): if not (ex != null and ex.has(e)) and not e.untargetable and (i % 2 == 0 or not e.smoke or e.reveal_t > 0.0): want.append(e)
		E._gnat = true
		want.sort_custom(func(a, b): return Vector2(a.x - x, a.z - z).length_squared() < Vector2(b.x - x, b.z - z).length_squared())
		nq += got.size(); want.resize(mini(6, want.size()))
		if got.map(func(e): return snappedf(Vector2(e.x - x, e.z - z).length(), 0.001)) != want.map(func(e): return snappedf(Vector2(e.x - x, e.z - z).length(), 0.001)): nd += 1
	print("nearest foes: %d given, %d of 400 answers differ" % [nq, nd]); bad += nd; if nq < 400: bad += 1
	print("%d searches, %d found nothing, %d differ; %.1f us each in GDScript's own question, %.1f in C++" % [asked, none, bad, gd_us / float(asked), nat_us / float(asked)])
	print("AIM_SEARCH ", "PASS" if bad == 0 and asked > 100 else "FAIL"); quit(0 if bad == 0 else 1)
