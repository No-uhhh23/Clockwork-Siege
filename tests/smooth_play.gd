extends SceneTree
## Every frame of real play at x1, x2 and x3: the real loop (Game's own ticks and pace, every node's _process, each timed) through chosen
## realms and waves, with towers and barracks as a player would have them, then the menus and the hops (castle, towers) in mid-wave.
## Prints one line a scene (median, p95, p99, worst, frames over --limit) and names what filled the longest frames.
##   godot --headless --render-thread safe --path . --script tests/smooth_play.gd -- [--realms=1,5,9] [--waves=5,20,35,50] [--speeds=1,2,3] [--secs=6]
##     [--limit=16.7] [--show=4] [--scenes=waves,menus,hops,panels] [--horde=400: the field kept that full] [--barracks=10: that many of the towers] [--towers=odeppo,odeppo,hiyatai: exactly these] [--enh=23] [--line=sling: he fires that weapon] [--save=FILE: the battle kept in that save goes on] [--drive=2: he drives the tower on that plot, overcharging] [--tower=tensei: a form or vow on the first plot] [--quality=high] [--seed=1]
## Which functions filled a long frame: run it in a copy made by tools/perf/trace_copy.py.
## Headless times are scripts only (no drawing). A scene's first second (the wave being set up by the test) is left out.

var G: Node; var B: Node; var E: Node; var C: Node; var PF: Node; var U: Node; var Cb: Node
var limit := 16.7; var show := 4; var horde := 0; var barracks := 0; var tower := ""; var towers: Array = []; var enh := -1; var line := ""; var kept := ""; var drive := -1; var _tg: Variant = null; var _hi := 0
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
var drv: _Drive
var rec := []          # a frame: [ms, {name: usec}, note]
var note := ""
var _t0 := -1
var trace: GDScript = load("res://scripts/ks_trace.gd") if FileAccess.file_exists("res://scripts/ks_trace.gd") else null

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
	var tr := []
	if trace:   # (a copy made by tools/perf/trace_copy.py)
		if ms > limit:
			var us: Dictionary = trace.us; var ks: Array = us.keys(); ks.sort_custom(func(p, q): return us[p] > us[q])
			tr = ks.slice(0, 24).map(func(k): return "%s %.1f (%d)" % [k, us[k] / 1000.0, trace.n[k]])
		trace.us = {}; trace.n = {}
	rec.append([ms, d, note + " (%d foes, %d shots)" % [E.list.size(), Cb.projs.size()], tr]); note = ""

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
		if r[3].size(): print("PLAY          in: " + ", ".join(r[3]))
	rec.clear()

## he sits in the tower on plot --drive, fires at the foe nearest it and lets its overcharge go again and again
func _pilot(dt: float) -> void:
	var P: Node = root.get_node("Possess"); var W := root.get_node("World"); var t: Variant = W.plots[drive].tower
	if t == null: return
	C.hp = C.hp_max
	if P.active != t: C.mode = "tower"; P.enter(t); return
	C.x = t.x; C.z = t.z
	if _tg == null or not _tg.alive or _tg.untargetable:
		_tg = null; var bd: float = (t.range_() * 1.3) ** 2
		for e in E.list:
			var d2: float = (e.x - t.x) ** 2 + (e.z - t.z) ** 2
			if e.alive and not e.untargetable and d2 < bd: bd = d2; _tg = e
	if _tg:
		var c: Vector3 = Vector3(_tg.x, _tg.y + 0.6, _tg.z) - P.cam_pose(t); P.yaw = atan2(c.x, c.z); P.pitch = asin(c.normalized().y)
		P.res = 100.0
		if P.od_t <= 0.0: B.od_left = 3; P.overdrive(); note += " overcharge"
	P.fake_input = {"lmb": _tg != null and Engine.get_process_frames() % 40 < 34}


## he stands his ground and fires as fast as his weapon lets him
func _fire() -> void:
	if C.mode == "down" or not C.ctl: C.inp.atk = false; return
	C.hp = C.hp_max
	if _tg == null or not _tg.alive or _tg.untargetable:
		_tg = null; var bd := 45.0 * 45.0
		for e in E.list:
			var d2: float = (e.x - C.x) ** 2 + (e.z - C.z) ** 2
			if e.alive and not e.untargetable and d2 < bd: bd = d2; _tg = e
	C.inp.atk = _tg != null; C.inp.atk_down = C.inp.atk and Engine.get_process_frames() % 40 == 0
	if _tg == null: return
	var dx: float = _tg.x - C.x; var dz: float = _tg.z - C.z
	if C.arms.is_melee():   # (into the thick of them)
		var d := maxf(0.1, sqrt(dx * dx + dz * dz)); var go := minf(maxf(0.0, d - 2.0), 10.0 * root.get_process_delta_time())
		C.x += dx / d * go; C.z += dz / d * go
	C.cam_yaw = atan2(dx, dz); C.cam_pitch = atan2(_tg.y + 0.5 - C.y - 1.8, sqrt(dx * dx + dz * dz))

func frames(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if B.gate_max > 0: B.gate = B.gate_max
		if U.choice_open and horde: U.close_choice()   # (a card to choose holds the battle: the field stood still for the rest of the scene)
		if paused and U.mode == "none" and not U.choice_open: paused = false
		if horde and B.state == "wave":
			for i in mini(40, horde - E.list.size()):
				var p: GamePath = B.paths[_hi % B.paths.size()]
				E.spawn(KINDS[_hi % KINDS.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true}); _hi += 1
		if drive >= 0: _pilot(root.get_process_delta_time())
		elif line: _fire()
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
			"horde": horde = int(kv[1])
			"barracks": barracks = int(kv[1])
			"enh": enh = int(kv[1])
			"line": line = kv[1]   # (he fires that weapon, at level 40, at the foe nearest him)
			"save": kept = kv[1]   # (a save file: the battle kept in it for that realm goes on, with its castle, towers, vows and gear)
			"drive": drive = int(kv[1])   # (he sits in the tower on that plot, its overcharge going off again and again)
			"towers": towers = Array(kv[1].split(","))   # (just these, one a plot, as a speed log names them)
			"tower": tower = kv[1]   # (a form or vow that stands on the first plot)
	seed(sd)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain"); PF = root.get_node("Perf"); U = root.get_node("UI"); Cb = root.get_node("Combat")
	var S := root.get_node("Save")
	if kept:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(kept))
		for k in d: S.data[k] = d[k]
	S.data.story = {"intro": 2, "seen": 1, "lessons": 1, "done": 1, "n": 9}
	S.settings().intros = false; S.settings().tips = false; S.settings().hints = false; S.settings().quality = q
	if line:
		var A: Node = root.get_node("Arms"); A.S(); S.data.arms.got[line] = 1; S.data.arms.main = line
		if kept == "":
			S.data.arms.lv[line] = 40; S.data.capXp = 0.0
			for l in range(1, 40): S.data.capXp += C.cap_lv_need(l)
	PF.apply_settings()
	Engine.max_fps = 60; G.pace_on = true; G.prof_on = true
	drv = _Drive.new(); drv.t = self; root.add_child(drv)
	var en := _End.new(); en.t = self; en.process_priority = 1 << 30; en.process_mode = Node.PROCESS_MODE_ALWAYS; root.add_child(en)
	drv.process_mode = Node.PROCESS_MODE_ALWAYS
	physics_frame.connect(_mark); process_frame.connect(_mark)
	for r: int in realms:
		G.start_battle(r - 1, _kept_run(r - 1))
		for i in 900:
			await process_frame
			if i > 60 and G.warm.idle(): break
		if line: C.player_input = false; root.get_node("Arms").sync(); C.refresh_stats(); C.x = 0.0; C.z = root.get_node("Castle").wall_r() + 6.0; C.y = C.ground_y(C.x, C.z)
		var W := root.get_node("World")
		for w: int in waves:
			await _setup(W, w)
			for sp: int in speeds:
				var name := "realm %d wave %d x%d" % [r, w, sp]
				if "waves" in scenes:
					await _wave(w, sp); rec.clear()
					await frames(secs); report(name)
			if "menus" in scenes: await _menus(r, w)
			if "panels" in scenes: await _panels(W, r, w)
			if "hops" in scenes: await _hops(W, r, w)
	print("PLAY DONE")
	quit(0)

func _kept_run(mi: int) -> Variant:
	if kept == "": return null
	for run in root.get_node("Save").data.runs.values() + [root.get_node("Save").data.get("run")]:
		if run is Dictionary and int(run.map) == mi: return run
	return null

## the towers a player has by wave w: one a few waves, their form and level growing
func _setup(W: Node, w: int) -> void:
	var brs := ["yagura", "heisha", "onmyo"]
	if kept: await frames(0.5); return
	if towers.size():
		for i in mini(W.plots.size(), towers.size()):
			var pl: Variant = W.plots[i]; pl.open = true
			if pl.tower == null: G.raise_tower(pl, "yagura", true)
			var t: Variant = _named(pl, towers[i]); t.enh = enh if enh >= 0 else mini(12, w / 4); t.stars = 20 if enh > 12 else 0; t.compute_stats()
		await frames(0.5); return
	var want := mini(W.plots.size(), maxi(2 + w / 4, barracks))
	for i in want:
		var pl: Variant = W.plots[i]; pl.open = true
		var t: Variant = pl.tower if pl.tower != null else G.raise_tower(pl, "heisha" if i < barracks else brs[i % 3], true)
		if t == null: continue
		for k in 1 + w / 12:
			var o: Array = G._real_opts(t)
			if o.is_empty(): break
			t.choose(o[randi() % o.size()], false)
		if i == 0 and tower: t = _named(pl, tower)
		t.enh = mini(12, w / 4); t.compute_stats()
	await frames(0.5)

func _named(pl: Variant, id: String) -> Variant:
	var P := root.get_node("Possess"); var V: Dictionary = root.get_node("KsData").table("vows"); var form: String = str(V[id].form) if V.has(id) else id
	pl.tower.destroy(); root.get_node("Towers").list.erase(pl.tower); pl.tower = null
	var t: Variant = G.raise_tower(pl, P.form_path(form)[0], true)
	for f in P.form_path(form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
	return t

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

## what is upgraded in mid-fight: the castle's panel held open, a tower's, the U menu, the cards of its next forms and of the castle
func _panels(W: Node, r: int, w: int) -> void:
	await _wave(w, 2); await frames(2.0)
	var H := root.get_node("Hud"); var LT := root.get_node("Loot"); var t: Variant = W.plots[1].tower
	LT.gold = 1e5
	C.leap_castle(null, false); await frames(1.0); rec.clear()
	note = "castle panel"; H.select("castle"); await frames(2.0); report("realm %d wave %d castle panel held" % [r, w])
	note = "upgrade all"; root.get_node("Towers").bulk_up("all"); H._c.erase("panel"); await frames(1.0); report("realm %d wave %d upgrade all" % [r, w])
	note = "tower panel"; H.select(t); await frames(2.0); report("realm %d wave %d tower panel held (%s)" % [r, w, t.form])
	note = "enhance"; t.enhance(); await frames(0.6); report("realm %d wave %d tower upgraded" % [r, w])
	C.pop_out(); await frames(1.0); rec.clear()
	note = "U menu"; U.tw.open_menu(t); await frames(1.0); report("realm %d wave %d tower menu" % [r, w])
	note = "closed"; U.tw.close_menu(); paused = false; await frames(0.4)
	note = "form cards"; U.tw.reset_choice(t); await frames(0.6); report("realm %d wave %d form cards" % [r, w])
	note = "closed"; U.close_choice(); paused = false; await frames(0.4)
	var cards: Array = root.get_node("CastleCards").pool().slice(0, 4)
	note = "castle cards"; U.choice("The castle rises", "Choose what to add", cards, func(_i): pass, {}); await frames(0.6); report("realm %d wave %d castle cards" % [r, w])
	U.close_choice(); paused = false; await frames(0.4)

func _hops(W: Node, r: int, w: int) -> void:
	await _wave(w, 2); await frames(2.0)
	if not C.ctl: G.resume_control()
	await frames(0.5); rec.clear()
	var P := root.get_node("Possess"); var wr: float = root.get_node("Castle").wall_r()
	C.x = 0.0; C.z = wr + 3; C.y = C.ground_y(C.x, C.z); C.cam_yaw = PI; await frames(0.3); rec.clear()
	note = "E at the castle"; C.interact(); await frames(1.0); report("realm %d wave %d into the castle (%s)" % [r, w, C.in_castle()])
	note = "E out"; C.pop_out(); await frames(1.0); report("realm %d wave %d out of the castle" % [r, w])
	for i in 3:
		var t: Variant = W.plots[i].tower
		if t == null: continue
		var d := Vector2(t.x, t.z).normalized() * 6.0
		C.x = t.x - d.x; C.z = t.z - d.y; C.y = C.ground_y(C.x, C.z); C.cam_yaw = atan2(d.x, d.y); await frames(0.3); rec.clear()
		note = "E at " + t.form; C.interact(); await frames(1.0); report("realm %d wave %d into %s (%s)" % [r, w, t.form, P.active == t])
		note = "out"; if P.active: P.exit("hop")
		if C.cmd: root.get_node("Units").end_command()
		await frames(0.7); report("realm %d wave %d out again" % [r, w])
