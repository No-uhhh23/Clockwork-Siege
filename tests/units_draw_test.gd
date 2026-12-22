extends SceneTree
## The warriors' drawing in C++ (KsFoeStep.render_units) against Units.render's own loop: the same field drawn both ways from the same
## state every few steps of a battle; every row of every list and every warrior's gait must match exactly. The same for KsInterp's C++.
##   godot --headless --path . --script tests/units_draw_test.gd
const F := ["ph", "gv", "gw", "gd", "lod", "_gt", "_gx", "_gz", "_lx", "_lz", "lunge_t", "attacks", "x", "y", "z", "yaw", "spawn_t"]

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var U := root.get_node("Units"); var TW := root.get_node("Towers")
	var S := root.get_node("Save"); S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	if not ClassDB.class_exists(&"KsFoeStep"): print("UNITS DRAW PASS (no extension: nothing to compare)"); quit(); return
	seed(5); G.start_battle(2, null)
	for i in 10: await process_frame
	G.paused = true; E.clear()
	var bi := 0
	for p in root.get_node("World").get("plots"):
		var t: Tower = TW.create(p); t.choose("heisha", false)
		for lv in 3:
			var o: Array = t.options()
			if o.size(): t.kp = 1e5; t.choose(o[[bi, bi / 3, bi][lv] % o.size()], false)
		t.enh = 12; t.compute_stats(); bi += 1
	var kinds := ["kohitsuji", "ushi", "tora", "inu", "ohitsuji"]
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 60
	var ia := KsInterp.new(); var ib := KsInterp.new(); ib.native_on = false; var C := root.get_node("Combat"); var im := 0
	var bad := 0; var rows := 0; var most := 0; var dead := 0
	for step in 600:
		while E.list.size() < 120:
			var p: GamePath = B.paths[step % B.paths.size()]
			E.spawn(kinds[E.list.size() % kinds.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
		ia.capture(E.list, U.list, C.projs); ib.capture(E.list, U.list, C.projs)
		B.gate = B.gate_max; E.update(1 / 60.0)
		for nm in G.SIM_SYS:
			var s := root.get_node_or_null(nm)
			if s and s.has_method("update"): s.update(1 / 60.0)
		if step % 6: continue
		var all: Array = E.list + U.list + C.projs   # drawn between two steps (KsInterp): the same places both ways, and back again
		var p0 := _places(all); var al := (step % 7) * 0.15
		ia.apply(al); var pa := _places(all); if all.size(): all[0].x += 0.5
		ia.restore(); var ra := _places(all)
		for i in all.size(): for k in 5: if k < p0[i].size(): all[i].set(["x", "y", "z", "yaw", "dist"][k], p0[i][k])
		ib.apply(al); var pb := _places(all); if all.size(): all[0].x += 0.5
		ib.restore(); var rb := _places(all)
		for i in all.size(): for k in 5: if k < p0[i].size(): all[i].set(["x", "y", "z", "yaw", "dist"][k], p0[i][k])
		if pa != pb or ra != rb: bad += 1; print("interp differs at step ", step)
		if pa != p0: im += 1
		if U.list.size() > 8 and step % 60 == 0: var v: Unit = U.list[step / 60 % U.list.size()]; v.dead = true; v.alive = false; v.death_t = 0.4; v.stand_t = 1.0
		var a := step * 0.01
		cam.look_at_from_position(Vector3(cos(a) * 30, 3 + step % 40, sin(a) * 30), Vector3.ZERO); cam.make_current()
		await process_frame
		U.draw_t = step / 60.0
		var was: Array = U.list.map(func(u): return F.map(func(k): return u.get(k)))
		seed(step); U.native_draw = false; U.render()
		var A := _rows(U); var fa: Array = U.list.map(func(u): return F.map(func(k): return u.get(k)))
		for i in was.size(): for k in F.size(): U.list[i].set(F[k], was[i][k])
		seed(step); U.native_draw = true; U.render()
		var N := _rows(U); var fn: Array = U.list.map(func(u): return F.map(func(k): return u.get(k)))
		var n := 0
		for k in A:
			n += A[k][0]
			if not N.has(k) or N[k][0] != A[k][0]: bad += 1; print("list ", k, " ", A[k][0], " ", N.get(k, [0])[0]); continue
			for i in A[k][0] * 20: if not _same(A[k][1][i], N[k][1][i], k, i): bad += 1
		for i in fa.size(): for k in F.size() :
			var x: float = fa[i][k]; var y: float = fn[i][k]
			if x != y and not (is_nan(x) and is_nan(y)): bad += 1; print(F[k], " ", x, " ", y)
		for u in U.list: if u.dead: dead += 1
		rows += n; most = maxi(most, n)
	print("UNITS DRAW %d rows compared (most at once %d, %d of dead warriors), %d differ" % [rows, most, dead, bad])
	print("UNITS DRAW interp compared %d times" % im)
	print("UNITS DRAW ", "PASS" if bad == 0 and rows > 500 and im > 50 else "FAIL")
	quit(0 if bad == 0 and rows > 500 and im > 50 else 1)

func _places(all: Array) -> Array:
	return all.map(func(o): return [o.x, o.y, o.z, o.yaw, o.dist] if o is Foe else [o.x, o.y, o.z, o.yaw] if o is Unit else [o.x, o.y, o.z])

func _same(a: float, b: float, k: String, i: int) -> bool:
	if a == b: return true
	print(k, " row ", i / 20, " col ", i % 20, ": ", a, " ", b); return false

func _rows(U: Node) -> Dictionary:
	var o := {}
	for k in U._kinds:
		if U._kinds[k] == null: continue
		for i in U._kinds[k].slots.size(): var s: Variant = U._kinds[k].slots[i]; o["%s/%d" % [k, i]] = [s.n, s.buf.duplicate()]
	return o
