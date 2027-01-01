extends SceneTree
## Real game loop in a surge: per-frame CPU (process + physics) with the step split in two (--split=1) or not.
##   godot --headless --path . --script tests/surge_frames.gd -- [--n=400] [--frames=600] [--split=1] [--hl=3] [--fps=60] [--speed=1|2|3] [--pace=0: every step run, however late the frame]
##     [--barracks=10: the first N plots hold barracks, each sworn to another vow] [--win=300: a report every so many frames, each on its own]
##     [--towers=hachinosu,ozutsu: these forms / vows by turns on every plot instead of the usual mix]
##     [--hp=8: foes that much tougher, so they die at a real late wave's pace (20-40 a second) and not 200 a second]
##     [--hide=units|fx|loot|foes: that is simulated but not drawn, so two runs show what drawing it costs]
## Setup as tests/surge_fx_profile.gd (a tower on every plot firing into an N-foe horde topped up as it dies), then the
## real loop runs (Game's own physics tick, every node's _process) and each frame's process + physics CPU is recorded.

var G: Node; var B: Node; var E: Node
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
var _i := 0; var _hp := 1.0

func horde(n: int) -> void:
	var guard := 0
	while E.list.size() < n and guard < n * 2:
		var p: GamePath = B.paths[_i % B.paths.size()]
		var e: Foe = E.spawn(KINDS[_i % KINDS.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
		if e and _hp != 1.0: e.hp *= _hp; e.max_hp *= _hp
		_i += 1; guard += 1

func _init() -> void:
	await process_frame
	var n := 400; var frames := 600; var realm := 3; var sd := 7; var tier := "high"; var enh := 12; var split := 1; var hl := 3; var fps := 60; var barracks := 0; var win := 300; var hide := ""; var speed := 1; var pace := 1; var only: Array = []
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"n": n = int(kv[1])
			"barracks": barracks = int(kv[1])
			"win": win = int(kv[1])
			"hide": hide = kv[1]
			"hp": _hp = float(kv[1])
			"towers": only = Array(kv[1].split(","))
			"frames": frames = int(kv[1])
			"realm": realm = int(kv[1])
			"seed": sd = int(kv[1])
			"tier": tier = kv[1]
			"enh": enh = int(kv[1])
			"split": split = int(kv[1])
			"hl": hl = int(kv[1])
			"speed": speed = int(kv[1])
			"pace": pace = int(kv[1])
			"fps": fps = int(kv[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies")
	var TW: Node = root.get_node("Towers"); var T: Dictionary = root.get_node("KsData").table("towers")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}
	S.settings().intros = false; S.settings().tips = false
	S.settings().quality = tier
	var PF: Node = root.get_node("Perf"); PF.apply_settings()
	G.start_battle(realm - 1, null)
	for i in 10: await process_frame
	seed(sd)
	E.clear()
	var plots: Array = root.get_node("World").get("plots")
	var bi := 0
	var roots := ["yagura", "onmyo"]
	for p in plots:
		if p is Dictionary and p.get("tower") != null: continue
		var t: Tower = TW.create(p)
		if bi < barracks:
			t.choose("heisha", false)
			for lv in 3:
				var opts: Array = t.options()
				if opts.is_empty(): break
				t.kp = 1e5; t.choose(opts[[bi, bi / 3, bi][lv] % opts.size()], false)
			bi += 1; t.enh = enh; t.compute_stats(); continue
		if only.size():
			var id: String = only[bi % only.size()]; var V: Dictionary = root.get_node("KsData").table("vows"); bi += 1; t.kp = 1e5
			for f in root.get_node("Possess").form_path(V[id].form if V.has(id) else id) + ([id] if V.has(id) else []): t.choose(f, false)
			t.enh = enh; t.compute_stats(); continue
		t.choose(roots[bi % roots.size()], false); bi += 1
		for lv in 3:
			var opts: Array = t.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
			if opts.is_empty(): break
			t.kp = 1e5; t.choose(opts[(bi / 2 + lv) % opts.size()], false)
		t.enh = enh; t.compute_stats()
	var FR: Node = root.get_node("Frac"); FR.want(null, KINDS)
	while FR.q.size() or FR._job >= 0:
		FR._jobs(); await process_frame
	horde(n); var CP: Node = root.get_node("Captain")
	PF.hl = hl   # the horde governor's level (it is off under --headless): hl 3 = 30 Hz
	G.split_on = split != 0
	Engine.max_fps = fps
	for i in 30:
		paused = false; await process_frame   # a new foe's intro card pauses the tree: not wanted here
	_hide(hide)
	G.speed = speed; G.pace_on = pace != 0
	for i in 10: paused = false; await process_frame
	var hz := float(PF.sim_hz(float(speed))) * speed   # steps a real second
	_dt = speed / hz
	var steps0: float = G.sim_t; var real0 := 0; var simw: float = 0.0
	# a frame's CPU: from its first physics tick (or its process start) to the end of the last _process (a node at the highest
	# priority), so the --fps cap's sleep is left out
	physics_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	process_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	var endn := _End.new(); endn.process_priority = 1 << 30; endn.process_mode = Node.PROCESS_MODE_ALWAYS; endn.t = self
	root.add_child(endn)
	await process_frame
	fr.clear(); wall.clear(); rcpu.clear(); parts.clear()
	E.prof_us = PackedInt64Array([0, 0, 0]); G.prof_on = true; G.prof.clear(); _G = G; _k0 = int(B.stats.kills); _s0 = float(G.sim_t); kills.clear(); steps.clear(); real0 = Time.get_ticks_usec(); simw = G.sim_t; steps0 = G.sim_t
	if FileAccess.file_exists("res://scripts/ks_trace.gd"): load("res://scripts/ks_trace.gd").us.clear(); load("res://scripts/ks_trace.gd").n.clear(); load("res://scripts/ks_trace.gd").me.clear()
	for f in frames:
		horde(n); B.gate = B.gate_max; paused = false; CP.hp = CP.hp_max   # (his fall would be filmed at x1)
		await process_frame
		if f % win == win - 1:
			report("%d" % (f + 1), split, hz, fps); fr.clear(); wall.clear(); rcpu.clear(); parts.clear(); kills.clear(); steps.clear()
			var lv := 0; var mh := 0.0
			for t in TW.list: lv += t.level
			for e in E.list: mh += e.max_hp
			print("FRAMES speed %.2f of x%d (%d ticks a second)" % [Engine.time_scale, speed, Engine.physics_ticks_per_second])
			print("FRAMES clock: %.2f game seconds a real second, x%d asked" % [(G.sim_t - simw) / maxf(0.001, (Time.get_ticks_usec() - real0) / 1e6), speed])
			real0 = Time.get_ticks_usec(); simw = G.sim_t
			print("FRAMES state wave %d simt %.0f coins %d troops %d lvsum %d enhp %.0f nodes %d objs %d res %d mem %.0f procs %d" % [B.wave, G.sim_t, root.get_node("Loot").coins.size(), root.get_node("Units").list.size(), lv, mh / E.list.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, get_processed_tweens().size()])
	if FileAccess.file_exists("res://scripts/ks_trace.gd"):   # (a copy made by tools/perf/trace_copy.py)
		var tr: GDScript = load("res://scripts/ks_trace.gd"); var ks: Array = tr.us.keys(); ks.sort_custom(func(a, b): return tr.me[a] > tr.me[b])
		var st := maxf(1.0, tr.n.get("game._step_a", 1))
		for k in ks.slice(0, 70): print("TRACE %6.3f ms a step itself  %6.3f with what it calls  %7.1f calls  %s" % [tr.me[k] / 1000.0 / st, tr.us[k] / 1000.0 / st, tr.n[k] / st, k])
	print("FRAMES PASSES foes, us a step: %s" % [Array(E.prof_us).map(func(v): return roundi(v / maxf(1.0, (G.sim_t - steps0) / _dt)))])
	print("FRAMES sim time %.1f s over %d frames" % [G.sim_t - steps0, frames])
	quit()

func _hide(what: String) -> void:
	var nd: Node = {"units": root.get_node("Units").find_child("UnitLayer", true, false), "fx": root.get_node("FX").find_child("FX", true, false),
		"foes": current_scene.find_child("Foes", true, false)}.get(what)
	if what == "loot": for m in root.find_children("loot_*", "MultiMeshInstance3D", true, false): m.layers = 0
	elif nd is Node3D: nd.visible = false
	elif what != "": print("FRAMES nothing to hide for ", what)

func report(what: String, split: int, hz: float, fps: int) -> void:
	var frames := fr.size()
	if frames == 0: return
	var s := Array(fr); s.sort()
	var mean := 0.0
	for v in s: mean += v
	mean /= s.size()
	var over := s.filter(func(v): return v > 16.7).size()
	if parts.size() == frames:
		var idx := range(frames); idx.sort_custom(func(a, b): return fr[a] < fr[b])
		for band in [["median band", int(frames * 0.45), int(frames * 0.55)], ["slowest 5%", int(frames * 0.95), frames]]:
			var sum := {}; var cnt: int = band[2] - band[1]; var tot := 0.0; var kn := 0; var sn := 0
			for j in range(band[1], band[2]):
				var i: int = idx[j]; tot += fr[i]; kn += kills[i]; sn += steps[i]
				for k in parts[i]: sum[k] = float(sum.get(k, 0.0)) + parts[i][k]
			var ks := sum.keys(); ks.sort_custom(func(a, b): return sum[a] > sum[b])
			var simt := 0.0; var bits := []
			for k in ks: simt += sum[k] / cnt; bits.append("%s %.1f" % [k, sum[k] / cnt])
			print("FRAMES [%s] %s: frame %.1f ms = sim %.1f (%s) + rest %.1f; %.1f kills, %.2f sim steps a frame" % [what, band[0], tot / cnt, simt, ", ".join(bits.slice(0, 7)), tot / cnt - simt, float(kn) / cnt, float(sn) / cnt])
	print("FRAMES [%s] over 12.5 ms (80 fps): %.1f%% of frames; %.0f kills a second" % [what, 100.0 * s.filter(func(v): return v > 12.5).size() / frames, Array(kills).reduce(func(a, b): return a + b, 0) / maxf(0.01, Array(steps).reduce(func(a, b): return a + b, 0) * _dt)])
	print("FRAMES [%s] split=%d sim %.0f Hz, %d frames at max %d fps, %d foes: CPU a frame mean %.2f  median %.2f  p95 %.2f  p99 %.2f  max %.2f ms; over 16.7 ms: %d" % [what, split, hz, frames, fps, E.count, mean, s[s.size() / 2], s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[-1], over])
	if DisplayServer.get_name() != "headless":
		var w := Array(wall); w.sort(); var rc := Array(rcpu); rc.sort()
		var rcs := "renderer CPU median %.2f p95 %.2f ms" % [rc[rc.size() / 2], rc[int(rc.size() * 0.95)]] if rc.size() else "renderer CPU not read (separate render thread)"
		if w.size(): print("FRAMES [%s] window %dx%d (3D %.0f%%): whole frame (wall) median %.2f p95 %.2f ms; %s" % [what, root.size.x, root.size.y, root.scaling_3d_scale * 100, w[w.size() / 2], w[int(w.size() * 0.95)], rcs])

var _t0 := -1; var _dt := 1.0 / 60   # a sim step's game time
var fr := PackedFloat64Array()
var wall := PackedFloat64Array(); var rcpu := PackedFloat64Array(); var _w0 := -1
var kills := PackedInt32Array(); var steps := PackedInt32Array(); var _k0 := 0; var _s0 := 0.0
var _G: Node = null; var _p0 := {}; var parts: Array = []   # per frame: {system: ms} of the sim systems that ran in it
func _snap_parts() -> void:
	if _G == null: return
	var d := {}
	for k in _G.prof:
		var v: float = (float(_G.prof[k]) - float(_p0.get(k, 0))) / 1000.0
		if v > 0.0: d[k] = v
	_p0 = _G.prof.duplicate(); parts.append(d)
	var k := int(B.stats.kills); kills.append(k - _k0); _k0 = k
	steps.append(roundi((float(_G.sim_t) - _s0) / _dt)); _s0 = float(_G.sim_t)
class _End extends Node:
	var t: Object
	func _process(_d: float) -> void:
		var now := Time.get_ticks_usec()
		if t._t0 >= 0: t.fr.append((now - t._t0) / 1000.0); t._t0 = -1; t._snap_parts()
		if t._w0 >= 0: t.wall.append((now - t._w0) / 1000.0)
		t._w0 = now
		if RenderingServer.is_on_render_thread():   # (with a separate render thread this read would make it sync: skipped)
			var vp := get_viewport().get_viewport_rid()
			t.rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())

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
