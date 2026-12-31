extends SceneTree
## What a huge surge sets off, timed: the real battle with a tower on every plot (evolved lines, mixed kinds) firing into an
## N-foe horde that is topped up as it dies. Runs Game's step itself like tests/surge_profile.gd, and times tower fire,
## projectiles, FX, break-aparts, sounds and HUD (mean, 95th percentile, worst ms). Seeded, so two runs compare.
##   godot --headless --path . --script tests/surge_fx_profile.gd -- [--n=300] [--steps=600] [--realm=3] [--seed=7] [--hz=60]
##     [--tier=high] [--enh=12] [--chain=24] [--every=20] [--barracks=10] [--vow=1]
## --barracks=N: the first N plots hold barracks (each evolved along another line; --vow=1: up to a vow) instead of guns.
## --line=kikanju (or a vow, renka): every barracks holds that kind. Every 100 steps it prints how much is lying about.
## --troops=gd: the troops' own GDScript instead of KsTroops (the same battle either way, compare in a parity copy).
## --lead=led|rally|royal: he leads the first barracks on foot, rallies it on himself (as an overcharge does), or calls every squad.
## --chain=N: every so many steps the N foes nearest one of them bleed at 1 hp and it is killed: a blood-bloom chain, timed as "~chain".
## Also prints the tower damage, kills, shots and sounds, so a speed change that alters play shows up.

var G: Node; var B: Node; var E: Node
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
var _i := 0

func horde(n: int) -> void:
	var guard := 0
	while E.list.size() < n and guard < n * 2:
		var p: GamePath = B.paths[_i % B.paths.size()]
		E.spawn(KINDS[_i % KINDS.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
		_i += 1; guard += 1

func _init() -> void:
	await process_frame
	var n := 300; var steps := 600; var realm := 3; var hz := 60.0; var sd := 7; var tier := "high"; var enh := 12; var chain := 0; var every := 20; var barracks := 0; var vow := false; var line := ""; var lead := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"n": n = int(kv[1])
			"steps": steps = int(kv[1])
			"realm": realm = int(kv[1])
			"hz": hz = float(kv[1])
			"seed": sd = int(kv[1])
			"tier": tier = kv[1]
			"enh": enh = int(kv[1])
			"barracks": barracks = int(kv[1])
			"line": line = kv[1]
			"lead": lead = kv[1]
			"vow": vow = kv[1] == "1"
			"troops": root.get_node("Units").native_on = kv[1] != "gd"
			"chain": chain = int(kv[1])
			"every": every = int(kv[1])
	Engine.max_fps = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies")
	var TW: Node = root.get_node("Towers"); var FXn: Node = root.get_node("FX"); var C: Node = root.get_node("Combat"); var T: Dictionary = root.get_node("KsData").table("towers")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}
	S.settings().intros = false; S.settings().tips = false
	S.settings().quality = tier   # headless has no GPU: Auto would settle on Lite and skip most effects
	root.get_node("Perf").apply_settings()
	seed(sd)   # (the first wave is drawn here, and it joins the horde a few seconds in)
	G.start_battle(realm - 1, null)
	for i in 10: await process_frame
	G.paused = true
	seed(sd)
	E.clear()
	var plots: Array = root.get_node("World").get("plots")
	var bi := 0
	var roots := ["yagura", "onmyo"]
	for p in plots:
		if p is Dictionary and p.get("tower") != null: continue
		var t: Tower = TW.create(p)
		if bi < barracks:   # lines spread over the troop kinds: 12 of them before one repeats
			t.choose("heisha", false)
			if line:
				for id in _way(T, line): t.kp = 1e5; t.choose(id, false)
			else: for lv in (3 if vow else 2) if bi != 0 or vow else 0:
				var opts: Array = t.options()
				if opts.is_empty(): break
				t.kp = 1e5; t.choose(opts[[bi, bi / 3, bi][lv] % opts.size()], false)
			bi += 1; t.enh = enh; t.compute_stats(); continue
		t.choose(roots[bi % roots.size()], false); bi += 1
		for lv in 3:
			var opts: Array = t.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
			if opts.is_empty(): break
			t.kp = 1e5; t.choose(opts[(bi / 2 + lv) % opts.size()], false)
		t.enh = enh; t.compute_stats()
	var forms := []
	for t in TW.list: forms.append(t.vow if t.vow else t.form)
	print("SFX towers %d (tier %s): %s" % [TW.list.size(), root.get_node("Perf").key(), ", ".join(forms)])
	var FR: Node = root.get_node("Frac"); FR.want(null, KINDS)
	while FR.q.size() or FR._job >= 0 or FR._load != "":
		FR._jobs(); await process_frame
	horde(n)
	var tw := Time.get_ticks_msec()   # --warm: sounds are read from disk first, as in the real game (headless skips that)
	while OS.get_cmdline_user_args().has("--warm") and Time.get_ticks_msec() - tw < 25000 and (not G.warm.idle() or KsAu._warm_todo.size()): await process_frame
	for i in 5: await process_frame
	var procs: Array = []; var stack: Array = [root]
	while stack.size():
		var nd: Node = stack.pop_back()
		for c in nd.get_children(): stack.append(c)
		if nd != root and nd.is_processing() and nd.has_method("_process") and nd.get_script() != null:
			procs.append(nd); nd.set_process(false)
	if barracks: print("SFX troops %d" % root.get_node("Units").list.size())
	print("SFX START")
	var tab := {}; var dt := 1.0 / hz
	FXn.manual = true
	var k0: int = B.stats.kills
	var interp: KsInterp = G.interp
	var links := 0; var chains := 0
	for step in steps:
		horde(n)
		if lead: _lead(lead, TW.list[0], step)
		if step % 100 == 99: _pile(step, tab)
		if chain and step % every == every / 2:
			var kc: int = B.stats.kills
			_chain(chain, TW.list[0], T, tab)
			links += B.stats.kills - kc; chains += 1
		var t0 := Time.get_ticks_usec()
		B.gate = B.gate_max
		interp.capture(E.list, root.get_node("Units").list, C.projs)
		B.update(dt); root.get_node("Waves").siege.update(dt)
		_add(tab, "~other sim", t0); t0 = Time.get_ticks_usec(); E.update(dt); _add(tab, "~Enemies.update", t0)
		for nm in G.SIM_SYS:
			var s := root.get_node_or_null(nm)
			if s and s.has_method("update"):
				t0 = Time.get_ticks_usec(); s.update(dt); _add(tab, nm + ".update", t0)
		t0 = Time.get_ticks_usec(); interp.apply(0.5); _add(tab, "~interp", t0)
		t0 = Time.get_ticks_usec(); FXn.update(dt); _add(tab, "FX.update", t0)
		for nd in procs:
			if not is_instance_valid(nd) or nd == FXn: continue
			t0 = Time.get_ticks_usec(); nd._process(dt)
			_add(tab, "%s(%s)" % [nd.name, nd.get_script().resource_path.get_file()], t0)
		interp.restore()
		t0 = Time.get_ticks_usec(); await process_frame; _add(tab, "(draw + engine)", t0)
	var dmg := 0.0
	for t in TW.list: dmg += t.dmg_total
	var keys := tab.keys(); var mean := {}
	for k in keys:
		var s := 0.0
		for v in tab[k]: s += v
		mean[k] = s / tab[k].size() / 1000.0
	keys.sort_custom(func(a, b): return mean[a] > mean[b])
	print("SFX %d foes, %d steps, realm %d: kills %d, tower damage %.0f, shots alive %d, sounds %s" % [n, steps, realm, B.stats.kills - k0, dmg, C.projs.size(), root.get_node("Sfx").stats])
	if barracks:
		var UL: Array = root.get_node("Units").list; var seen := {}
		for u in UL: seen[u] = 1
		print("SFX troops at the end %d (%d different), squads %s" % [UL.size(), seen.size(), TW.list.map(func(t): return t.units.size() + int(t.cap_unit != null))])
	if chains: print("SFX chains %d, %.1f kills each" % [chains, float(links) / chains])
	var tot := 0.0
	for k in keys: if not k.begins_with("("): tot += mean[k]
	print("SFX %-34s %7.2f ms (mean)" % ["all", tot])
	for k in keys:
		if mean[k] < 0.03: continue
		var a: Array = tab[k]; a.sort()
		print("SFX   %-32s mean %6.2f  p95 %6.2f  worst %6.2f" % [k, mean[k], a[int(a.size() * 0.95)] / 1000.0, a[-1] / 1000.0])
	quit(0)

func _add(tab: Dictionary, k: String, t0: int) -> void:
	if not tab.has(k): tab[k] = []
	tab[k].append(float(Time.get_ticks_usec() - t0))

func _chain(n: int, t: Tower, T: Dictionary, tab: Dictionary) -> void:
	t.st = t.st.duplicate(); t.st.bloom = T.ofuda.st.bloom
	var a: Array = E.list.filter(func(e): return e.alive and not (e.boss or e.warlord or e.brute))
	if a.is_empty(): return
	var c: Foe = a[a.size() / 2]
	a.sort_custom(func(p, q): return (p.x - c.x) ** 2 + (p.z - c.z) ** 2 < (q.x - c.x) ** 2 + (q.z - c.z) ** 2)
	for e: Foe in a.slice(0, n): e.hp = 1.0; e.plates = 0.0; e.bleed_n = 1.0; e.bleed_t = 5.0; e.bleed_src = t
	var t0 := Time.get_ticks_usec()
	E.damage(c, 10.0, "magic", t)
	_add(tab, "~chain", t0)

## the choices from heisha to a form or vow
func _way(T: Dictionary, id: String) -> Array:
	var way: Array = []
	if not T.has(id):
		for f in T: if id in T[f].get("vows", []): way = [id]; id = f; break
	while id != "heisha": way.push_front(id); id = T[id].parent
	return way

## what is lying about, and what the last 100 steps cost by system
func _pile(step: int, tab: Dictionary) -> void:
	var L: Node = root.get_node("Loot"); var C: Node = root.get_node("Combat"); var o := []
	for p in L.get_property_list() + C.get_property_list() + root.get_node("FX").get_property_list() + root.get_node("Ground").get_property_list():
		for nd in [L, C, root.get_node("FX"), root.get_node("Ground")]:
			var v: Variant = nd.get(p.name)
			if (v is Array or v is Dictionary) and v.size() > 30 and not ("%s.%s %d" % [nd.name, p.name, v.size()]) in o: o.append("%s.%s %d" % [nd.name, p.name, v.size()])
	var c := []
	for k in ["Towers.update", "Combat.update", "Loot.update", "FX.update", "~Enemies.update"]:
		var a: Array = tab[k].slice(-100); var m := 0.0
		for q in a: m += q
		c.append("%s %.1f" % [k, m / a.size() / 1000.0])
	print("PILE %d: %s | shots %d | %s | nodes %d objs %d" % [step + 1, ", ".join(c), C.projs.size(), ", ".join(o), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])

## he walks round the first barracks and leads its squad (Captain.cmd, Possess.active), rallies it on himself, or every squad runs to him
func _lead(how: String, t: Tower, step: int) -> void:
	var Cp := root.get_node("Captain"); var P := root.get_node("Possess"); var U := root.get_node("Units")
	Cp.x = t.x + sin(step * 0.01) * 9.0; Cp.z = t.z + cos(step * 0.01) * 9.0; Cp.yaw = step * 0.013
	if how == "royal": U.royal = {"x": Cp.x, "z": Cp.z, "t": 15.0, "mul": 1.5, "r": 12.0, "follow": true}; return
	KsU.s(Cp, &"cmd", t); P.active = t; t.possessed = true
	KsU.s(P, &"rally_override", {"x": Cp.x, "z": Cp.z} if how == "rally" else null)
