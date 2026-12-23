extends SceneTree
## Every frame of real play at x1, x2 and x3: the real loop (Game's own ticks and pace, every node's _process, each timed) through chosen
## realms and waves, with towers and barracks as a player would have them, then the menus and the hops (castle, towers) in mid-wave.
## Prints one line a scene (median, p95, p99, worst, frames over --limit) and names what filled the longest frames.
##   godot --headless --render-thread safe --path . --script tests/smooth_play.gd -- [--realms=1,5,9] [--waves=5,20,35,50] [--speeds=1,2,3] [--secs=6]
##     [--limit=16.7] [--show=4] [--scenes=waves,menus,hops] [--quality=high] [--seed=1]
## Headless times are scripts only (no drawing). A scene's first second (the wave being set up by the test) is left out.

var G: Node; var B: Node; var E: Node; var C: Node; var PF: Node; var U: Node
var limit := 16.7; var show := 4
var drv: _Drive
var rec := []          # a frame: [ms, {name: usec}, note]
var note := ""
var _t0 := -1

class _Drive extends Node:   # runs every scripted node's _process itself, in the engine's order, timing each
	var t: Object; var procs: Array = []; var us := {}
	func _process(dt: float) -> void:
		for nd in procs:
			if not is_instance_valid(nd) or not nd.can_process(): continue
			var t0 := Time.get_ticks_usec()
			nd._process(dt)
			var k: String = String(nd.name)
			us[k] = int(us.get(k, 0)) + Time.get_ticks_usec() - t0
	func adopt() -> void:
		var order := []; var stack: Array = [get_tree().root]
		while stack.size():
			var nd: Node = stack.pop_back()
			var ch := nd.get_children(); ch.reverse()
			for c in ch: stack.append(c)
			if nd != self and nd != get_tree().root and nd.is_processing() and nd.has_method("_process") and nd.get_script() != null and not (nd is _End): order.append(nd)
		var i := 0
		for nd in procs: if is_instance_valid(nd) and not order.has(nd): order.append(nd)
		var at := {}
		for nd in order: at[nd] = i; i += 1; nd.set_process(false)
		order.sort_custom(func(a, b): return a.process_priority < b.process_priority or (a.process_priority == b.process_priority and at[a] < at[b]))
		procs = order

class _End extends Node:
	var t: Object
	func _process(_d: float) -> void: t._end()

func _mark() -> void:
	if _t0 < 0: _t0 = Time.get_ticks_usec()

func _end() -> void:
	if _t0 < 0: return
	var ms := (Time.get_ticks_usec() - _t0) / 1000.0; _t0 = -1
	var d := {}
	for k in G.prof: d["step " + k] = G.prof[k]
	for k in drv.us: d[k] = drv.us[k]
	G.prof = {}; drv.us = {}
	rec.append([ms, d, note]); note = ""

func report(name: String) -> void:
	if rec.is_empty(): return
	var a := rec.map(func(r): return r[0]); a.sort(); var n := a.size()
	var over := a.filter(func(v): return v > limit).size()
	print("PLAY %-34s median %5.1f  p95 %5.1f  p99 %5.1f  worst %5.1f ms   over %.1f: %d of %d   clock x%.2f, %d foes" % [name, a[n / 2], a[int(n * 0.95)], a[int(n * 0.99)], a[-1], limit, over, n, Engine.time_scale, E.list.size()])
	var r2 := rec.duplicate(); r2.sort_custom(func(p, q): return p[0] > q[0])
	for r in r2.slice(0, show):
		if r[0] < limit: break
		var ks: Array = r[1].keys(); ks.sort_custom(func(p, q): return r[1][p] > r[1][q])
		var got := 0.0; for k in ks: if k != "SimHalfB": got += r[1][k] / 1000.0
		print("PLAY      %5.1f ms = %s, not in scripts %.1f %s" % [r[0], ", ".join(ks.slice(0, 6).map(func(k): return "%s %.1f" % [k, r[1][k] / 1000.0])), maxf(0.0, r[0] - got), r[2]])
	rec.clear()

func frames(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if B.gate_max > 0: B.gate = B.gate_max
		if paused and U.mode == "none" and not U.choice_open: paused = false
		PF.horde_step(root.get_process_delta_time() / maxf(Engine.time_scale, 0.01))
		await process_frame

func _init() -> void:
	await process_frame
	var realms := [1, 5, 9]; var waves := [5, 20, 35, 50]; var speeds := [1, 2, 3]; var secs := 6.0; var scenes := ["waves", "menus", "hops"]; var q := "high"; var sd := 1
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		var ints := func() -> Array: return Array(kv[1].split(",")).map(func(s): return int(s))
		match kv[0]:
			"realms": realms = ints.call()
			"waves": waves = ints.call()
			"speeds": speeds = ints.call()
			"secs": secs = float(kv[1])
			"limit": limit = float(kv[1])
			"show": show = int(kv[1])
			"scenes": scenes = Array(kv[1].split(","))
			"quality": q = kv[1]
			"seed": sd = int(kv[1])
	seed(sd)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain"); PF = root.get_node("Perf"); U = root.get_node("UI")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2, "seen": 1, "lessons": 1, "done": 1, "n": 9}
	S.settings().intros = false; S.settings().tips = false; S.settings().hints = false; S.settings().quality = q
	PF.apply_settings()
	Engine.max_fps = 60; G.pace_on = true; G.prof_on = true
	drv = _Drive.new(); drv.t = self; root.add_child(drv)
	var en := _End.new(); en.t = self; en.process_priority = 1 << 30; en.process_mode = Node.PROCESS_MODE_ALWAYS; root.add_child(en)
	drv.process_mode = Node.PROCESS_MODE_ALWAYS
	physics_frame.connect(_mark); process_frame.connect(_mark)
	for r: int in realms:
		G.start_battle(r - 1, null)
		for i in 900:
			await process_frame
			if i > 60 and G.warm.idle(): break
		var W := root.get_node("World")
		for w: int in waves:
			await _setup(W, w)
			for sp: int in speeds:
				var name := "realm %d wave %d x%d" % [r, w, sp]
				if "waves" in scenes:
					await _wave(w, sp); rec.clear()
					await frames(secs); report(name)
			if "menus" in scenes: await _menus(r, w)
			if "hops" in scenes: await _hops(W, r, w)
	print("PLAY DONE")
	quit(0)

## the towers a player has by wave w: one a few waves, their form and level growing
func _setup(W: Node, w: int) -> void:
	var brs := ["yagura", "heisha", "onmyo"]
	var want := mini(W.plots.size(), 2 + w / 4)
	for i in want:
		var pl: Variant = W.plots[i]; pl.open = true
		var t: Variant = pl.tower if pl.tower != null else G.raise_tower(pl, brs[i % 3], true)
		if t == null: continue
		for k in 1 + w / 12:
			var o: Array = G._real_opts(t)
			if o.is_empty(): break
			t.choose(o[randi() % o.size()], false)
		t.enh = mini(12, w / 4); t.compute_stats()
	await frames(0.5)

func _wave(w: int, sp: int) -> void:
	E.clear(); B.spawners = []
	B.wave = w - 1; B.gate = B.gate_max; B.state = "between"
	B.next_wave = root.get_node("Waves").make(B.map_idx, w)
	B.open_intermission(w); root.get_node("Bus").emit("prep", w, B.next_wave, B.between_t)
	drv.adopt(); G.speed = sp
	await frames(0.7)
	B.start_wave()
	await frames(0.3)

func _menus(r: int, w: int) -> void:
	await _wave(w, 2); await frames(3.0); rec.clear()
	for m in ["open_pause", "openInventory", "openWeapons", "openCastle"]:
		note = "opens " + m; U.call(m); await frames(0.6)
		U.clear() if m != "open_pause" else U.close_pause(); paused = false; note = "closed " + m; await frames(0.4)
		report("realm %d wave %d %s" % [r, w, m])

func _hops(W: Node, r: int, w: int) -> void:
	await _wave(w, 2); await frames(2.0)
	if not C.ctl: G.resume_control()
	await frames(0.5); rec.clear()
	var P := root.get_node("Possess"); var wr: float = root.get_node("Castle").wall_r()
	C.x = 0.0; C.z = wr + 3; C.y = C.ground_y(C.x, C.z); C.cam_yaw = PI; await frames(0.3); rec.clear()
	note = "E at the castle"; C.interact(); await frames(1.0); report("realm %d wave %d into the castle (%s)" % [r, w, C.in_castle()])
	note = "E out"; C.leave_castle() if C.has_method("leave_castle") else G.resume_control(); await frames(1.0); report("realm %d wave %d out of the castle" % [r, w])
	for i in 3:
		var t: Variant = W.plots[i].tower
		if t == null: continue
		var d := Vector2(t.x, t.z).normalized() * 6.0
		C.x = t.x - d.x; C.z = t.z - d.y; C.y = C.ground_y(C.x, C.z); C.cam_yaw = atan2(d.x, d.y); await frames(0.3); rec.clear()
		note = "E at " + t.form; C.interact(); await frames(1.0); report("realm %d wave %d into %s (%s)" % [r, w, t.form, P.active == t])
		note = "out"; if P.active: P.exit("hop")
		if C.cmd: root.get_node("Units").end_command()
		await frames(0.7); report("realm %d wave %d out again" % [r, w])
