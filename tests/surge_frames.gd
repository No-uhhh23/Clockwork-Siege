extends SceneTree
## Real game loop in a surge: per-frame CPU (process + physics) with the step split in two (--split=1) or not.
##   godot --headless --path . --script tests/surge_frames.gd -- [--n=400] [--frames=600] [--split=1] [--hl=3] [--fps=60]
## Setup as tests/surge_fx_profile.gd (a tower on every plot firing into an N-foe horde topped up as it dies), then the
## real loop runs (Game's own physics tick, every node's _process) and each frame's process + physics CPU is recorded.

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
	var n := 400; var frames := 600; var realm := 3; var sd := 7; var tier := "high"; var enh := 12; var split := 1; var hl := 3; var fps := 60
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"n": n = int(kv[1])
			"frames": frames = int(kv[1])
			"realm": realm = int(kv[1])
			"seed": sd = int(kv[1])
			"tier": tier = kv[1]
			"enh": enh = int(kv[1])
			"split": split = int(kv[1])
			"hl": hl = int(kv[1])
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
		t.choose(roots[bi % roots.size()], false); bi += 1
		for lv in 3:
			var opts: Array = t.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
			if opts.is_empty(): break
			t.kp = 1e5; t.choose(opts[(bi / 2 + lv) % opts.size()], false)
		t.enh = enh; t.compute_stats()
	var FR: Node = root.get_node("Frac"); FR.want(null, KINDS)
	while FR.q.size() or FR._job >= 0:
		FR._jobs(); await process_frame
	horde(n)
	PF.hl = hl   # the horde governor's level (it is off under --headless): hl 3 = 30 Hz
	G.split_on = split != 0
	Engine.max_fps = fps
	for i in 30:
		paused = false; await process_frame   # a new foe's intro card pauses the tree: not wanted here
	var hz := float(PF.sim_hz(1.0))
	var steps0: float = G.sim_t
	# a frame's CPU: from its first physics tick (or its process start) to the end of the last _process (a node at the highest
	# priority), so the --fps cap's sleep is left out
	physics_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	process_frame.connect(func(): if _t0 < 0: _t0 = Time.get_ticks_usec())
	var endn := _End.new(); endn.process_priority = 1 << 30; endn.process_mode = Node.PROCESS_MODE_ALWAYS; endn.t = self
	root.add_child(endn)
	await process_frame
	fr.clear(); wall.clear(); rcpu.clear()
	for f in frames:
		horde(n); B.gate = B.gate_max; paused = false
		await process_frame
		if f % 100 == 99: report("so far", split, hz, fps)   # partial results, in case a time limit stops the run
	report("all", split, hz, fps)
	print("FRAMES sim time %.1f s over %d frames" % [G.sim_t - steps0, frames])
	quit()

func report(what: String, split: int, hz: float, fps: int) -> void:
	var frames := fr.size()
	if frames == 0: return
	var s := Array(fr); s.sort()
	var mean := 0.0
	for v in s: mean += v
	mean /= s.size()
	var over := s.filter(func(v): return v > 16.7).size()
	print("FRAMES [%s] split=%d sim %.0f Hz, %d frames at max %d fps, %d foes: CPU a frame mean %.2f  median %.2f  p95 %.2f  p99 %.2f  max %.2f ms; over 16.7 ms: %d" % [what, split, hz, frames, fps, E.count, mean, s[s.size() / 2], s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[-1], over])
	if DisplayServer.get_name() != "headless":
		var w := Array(wall); w.sort(); var rc := Array(rcpu); rc.sort()
		var rcs := "renderer CPU median %.2f p95 %.2f ms" % [rc[rc.size() / 2], rc[int(rc.size() * 0.95)]] if rc.size() else "renderer CPU not read (separate render thread)"
		if w.size(): print("FRAMES [%s] window %dx%d (3D %.0f%%): whole frame (wall) median %.2f p95 %.2f ms; %s" % [what, root.size.x, root.size.y, root.scaling_3d_scale * 100, w[w.size() / 2], w[int(w.size() * 0.95)], rcs])

var _t0 := -1
var fr := PackedFloat64Array()
var wall := PackedFloat64Array(); var rcpu := PackedFloat64Array(); var _w0 := -1
class _End extends Node:
	var t: Object
	func _process(_d: float) -> void:
		var now := Time.get_ticks_usec()
		if t._t0 >= 0: t.fr.append((now - t._t0) / 1000.0); t._t0 = -1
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
