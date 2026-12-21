extends SceneTree
## Units + Crowd + Villagers against the real Battle / Enemies / Towers / Combat on a map: two seeded runs of the first N waves.
##   A: stand-in arrow turrets on every other plot, the rest empty.   B: the same turrets + barracks on the other plots.
## The barracks' troops go out, pin foes (Foe.blocker) and cut them down, so fewer foes reach the castle in B. Also checks that
## the Crowd keeps foes apart (overlap), that troops never warp, that villagers man towers, and the cost of a step.
## Run: godot --headless --path . --script tests/units_test.gd -- [--map=0] [--waves=8]

var B: Node; var E: Node; var C: Node; var TW: Node; var U: Node; var D: Node

func _init() -> void:
	await process_frame
	var map := 0; var waves := 8
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "map": map = int(kv[1])
		if kv.size() == 2 and kv[0] == "waves": waves = int(kv[1])
	B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Combat"); TW = root.get_node("Towers")
	U = root.get_node("Units"); D = root.get_node("KsData")
	C.E = E; C.auto_tick = false; TW.auto_tick = false; U.auto_tick = false; root.get_node("Possess").auto_tick = false
	B.manual = true
	var a := run(map, waves, false, true)
	var b := run(map, waves, true, true)
	var c := run(map, waves, true, false)
	for r in [a, b]:
		print("%s  waves %2d  reached the wall %4d of %5d (%.1f%%)  castle %6.1f / %6.1f  kills %5d  state %-8s troop kills %5d  peak held %3d  warp clamps %d" % [
			"B (turrets+barracks):" if r == b else "A (turrets only):    ", r.wave, r.leaks, r.sent, 100.0 * r.leaks / maxf(1, r.sent), r.gate, r.gmax, r.kills, r.state, r.troop_kills, r.held, r.warps])
	print("crowd: mean overlap %.3f m (B) vs %.3f m with the crowd off; %.2f ms a step (Units + Crowd), %.2f ms all systems" % [b.ov, c.ov, b.ums, b.ms])
	print("villagers: %d, engineers at towers %d" % [b.vil, b.eng])
	# over the waves both runs played: the share of foes that reached the wall
	var w := mini(a.wave, b.wave)
	var pa: Array = a.per.get(w, [a.leaks, a.sent]); var pb: Array = b.per.get(w, [b.leaks, b.sent])
	if a.wave == w: pa = [a.leaks, a.sent]
	if b.wave == w: pb = [b.leaks, b.sent]
	var fa := float(pa[0]) / maxf(1, pa[1]); var fb := float(pb[0]) / maxf(1, pb[1])
	print("through wave %d: %.1f%% of foes reached the wall without barracks, %.1f%% with them; waves played %d vs %d" % [w, fa * 100, fb * 100, a.wave, b.wave])
	var ok: bool = fb < fa and b.wave >= a.wave and b.troop_kills > 0 and b.held > 0 and b.ov < c.ov and b.eng > 0
	print("UNITS ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func run(map: int, waves: int, barracks: bool, crowd_on: bool) -> Dictionary:
	seed(20261220)
	U.crowd.on = crowd_on   # run C measures the overlap with the crowd off
	B.start(map)
	var plots: Array = B.map.plots
	var T: Dictionary = D.table("towers")
	var dt := 1.0 / 30.0; var t_sim := 0.0; var steps := 0; var us := 0.0; var uus := 0.0
	var reached := {}; var spawned := {}; var per := {}
	var held := 0; var ov_sum := 0.0; var ov_n := 0; var eng := 0
	for i in plots.size():
		var p: Variant = plots[i]
		if i % 2 == 1 and not barracks: continue
		var t: Tower = TW.create({"x": float(p[0]), "z": float(p[1]), "y": KsU.ground_y(p[0], p[1]), "i": i})
		t.choose("yagura" if i % 2 == 0 else "heisha")
	while B.wave <= waves and t_sim < 3600.0:
		if B.state == "between":
			if B.wave >= waves: break
			B.call_wave()
		if B.state == "victory" or B.state == "defeat": break
		for t in TW.list:   # evolve along each tower's own line (barracks stay barracks)
			if t.can_upgrade():
				var want: String = "units" if t.st.get("kind") == "units" else "bolt"
				var opts: Array = t.options().filter(func(id): return T.has(id) and T[id].st.kind == want)
				if opts.size(): t.choose(opts[0])
		per[B.wave] = [reached.size(), spawned.size()]
		var t0 := Time.get_ticks_usec()
		B.step(dt); C.update(dt); TW.update(dt)
		var t1 := Time.get_ticks_usec()
		U.step(dt)
		var t2 := Time.get_ticks_usec()
		us += t2 - t0; uus += t2 - t1; steps += 1; t_sim += dt
		var h := 0
		for e in E.list:
			spawned[e.uid] = true
			if e.blocker: h += 1
			if e.at_wall:
				if not reached.has(e.uid) and OS.has_environment("UDBG"): print("wall: ", e.id, " hp ", e.hp, " wave ", B.wave, " t ", t_sim)
				reached[e.uid] = true
		held = maxi(held, h)
		if steps % 30 == 0: var o := overlap(); ov_sum += o; ov_n += 1
		if steps % 300 == 0:
			var n := 0
			for t in TW.list: if t.engineer != null: n += 1
			eng = maxi(eng, n)
	var tk := 0
	for t in TW.list: if t.st.get("kind") == "units": tk += t.kills
	var r := {"leaks": reached.size(), "sent": spawned.size(), "wave": B.wave, "gate": B.gate, "gmax": B.gate_max, "kills": int(B.stats.kills), "state": B.state, "troop_kills": tk, "held": held,
		"warps": U.warp_n, "ov": ov_sum / maxf(1, ov_n), "ms": us / maxf(1, steps) / 1000.0, "ums": uus / maxf(1, steps) / 1000.0,
		"vil": root.get_node("Villagers").total, "eng": eng, "per": per}
	U.warp_n = 0
	B.cleanup()
	return r

## mean overlap depth between touching foe bodies (simple circles of the crowd's radius)
func overlap() -> float:
	var L: Array = E.list.filter(func(e): return e.alive and not e.kite and e.spawn_t >= 1.0)
	var s := 0.0; var n := 0
	for i in L.size():
		var a: Foe = L[i]; var ra := maxf(0.32, float(a.def.get("rad", 0.8)) * 0.62 * a.scale)
		for j in range(i + 1, L.size()):
			var b: Foe = L[j]; var rb := maxf(0.32, float(b.def.get("rad", 0.8)) * 0.62 * b.scale)
			var d := Vector2(a.x - b.x, a.z - b.z).length()
			if d < ra + rb: s += ra + rb - d; n += 1
	return s / maxf(1, n)
