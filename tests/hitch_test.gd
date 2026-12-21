extends SceneTree
## One-off hitches: plays the real battle through chosen waves (start, spawn burst, every foe killed, the clear) and lists every
## single call that took too long, by system, with what was happening. surge_profile.gd is the steady cost; this is the spikes.
##   godot --headless --path . --script tests/hitch_test.gd -- [--realm=9] [--waves=1,5,10,20] [--ms=4] [--secs=20] [--draw=1] [--quality=high] [--towers=4] [--hz=30] [--seed=1]
## With a renderer (xvfb-run -a godot --rendering-driver vulkan ...) it also counts pipelines compiled while drawing
## (RenderingServer PIPELINE_COMPILATIONS_DRAW: the kind that stalls a frame) per wave.
## Prints HITCH lines; HITCH PASS when no call inside a wave went over --max ms (default 0 = only report).

var G: Node; var B: Node; var E: Node
var ms := 4.0
var worst := {}      # name -> [ms, when]
var count := {}      # name -> calls over the line
var when := ""
var logged := 0
var _last_p := PackedInt64Array([0, 0, 0, 0])

func _note(k: String, us: int) -> void:
	var m := us / 1000.0
	if m > float(worst.get(k, [0.0])[0]): worst[k] = [m, when]
	if m < ms: return
	count[k] = int(count.get(k, 0)) + 1
	logged += 1
	if logged <= 150: print("HITCH   %7.1f ms  %-34s %s" % [m, k, when])

func _pipes() -> PackedInt64Array:
	var out := PackedInt64Array()
	for i in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		out.append(RenderingServer.get_rendering_info(i))
	return out

func _init() -> void:
	await process_frame
	var realm := 9; var waves: Array = [1, 5, 10, 20]; var secs := 20.0; var towers := 4; var hz := 30.0; var mx := 0.0; var sd := 1; var draw := 1; var quality := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"realm": realm = int(kv[1])
			"waves": waves = Array(kv[1].split(",")).map(func(s): return int(s))
			"ms": ms = float(kv[1])
			"secs": secs = float(kv[1])
			"towers": towers = int(kv[1])
			"hz": hz = float(kv[1])
			"max": mx = float(kv[1])
			"quality": quality = kv[1]   # lite .. ultra: each has its own shader variants (MSAA, shadows)
			"seed": sd = int(kv[1])
			"draw": draw = int(kv[1])   # draw every n-th step only (software Vulkan is slow)
	seed(sd)
	Engine.max_fps = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies")
	var S := root.get_node("Save")
	S.data.story = {"intro": 1}
	S.settings().intros = false; S.settings().tips = false
	if quality != "": S.settings().quality = quality; root.get_node("Perf").apply_settings()
	var t0 := Time.get_ticks_msec()
	G.start_battle(realm - 1, null)
	print("HITCH start_battle realm %d: %d ms" % [realm, Time.get_ticks_msec() - t0])
	for i in 2000:   # what loads in the background gets the time it has in a real battle's first break
		await process_frame
		if i > 12 if draw > 1 else (i > 60 and G.warm.idle()): break
	# a few vowed towers, like a real mid-realm battle
	var W := root.get_node("World")
	var brs := ["yagura", "onmyo", "heisha"]
	for i in mini(towers, W.plots.size()):
		W.plots[i].open = true
		var t: Variant = G.raise_tower(W.plots[i], brs[i % 3], true)
		if t == null: continue
		for k in 3:
			var o: Array = G._real_opts(t)
			if o.is_empty(): break
			t.choose(o[randi() % o.size()], false)
	for i in (60 if draw == 1 else 4): await process_frame
	G.prof_on = true
	G.paused = true
	var procs: Array = []
	var stack: Array = [root]
	while stack.size():
		var nd: Node = stack.pop_back()
		for c in nd.get_children(): stack.append(c)
		if nd != root and nd.is_processing() and nd.has_method("_process") and nd.get_script() != null:
			procs.append(nd); nd.set_process(false)
	var dt := 1.0 / hz
	var p0 := _pipes(); _last_p = p0
	print("HITCH pipelines before the first wave: mesh %d surface %d draw %d specialization %d" % [p0[0], p0[1], p0[2], p0[3]])
	for w: int in waves:
		E.clear(); B.spawners = []
		B.wave = w - 1; B.gate = B.gate_max; B.state = "between"
		when = "wave %d  next_wave" % w
		var t := Time.get_ticks_usec()
		B.next_wave = root.get_node("Waves").make(B.map_idx, w)
		_note("Waves.make", Time.get_ticks_usec() - t)
		B.open_intermission(w)
		Bus_emit("prep", w)
		var steps := int(secs * hz); var pre := int(6.0 * hz)   # 6 s of the break first: whatever warms up between waves gets its chance
		var pp := _pipes()
		for s in pre + steps:
			if s == pre:
				when = "wave %d  start_wave" % w
				t = Time.get_ticks_usec(); B.start_wave(); _note("Battle.start_wave", Time.get_ticks_usec() - t)
			B.between_t = 99.0
			if B.gate_max > 0: B.gate = B.gate_max
			# the last quarter: everything dies, a handful a step (deaths, break-apart, loot, kill sounds)
			var foes: int = E.list.size()
			when = "wave %d  %+.1f s, %d foes" % [w, (s - pre) * dt, foes]
			if s > pre + steps * 3 / 4:
				t = Time.get_ticks_usec()
				for i in mini(6, foes):
					var e: Object = E.list[i]
					if e.alive: E.damage(e, e.hp * 2.0 + e.plates * 4.0 + 1e6, "pierce")
				_note("kill 6 foes", Time.get_ticks_usec() - t)
			G.prof = {}
			G.step_sim(dt)
			for k in G.prof: _note("step " + k, G.prof[k])
			for nd in procs:
				if not is_instance_valid(nd): continue
				t = Time.get_ticks_usec(); nd._process(dt)
				_note("%s(%s)" % [nd.name, nd.get_script().resource_path.get_file()], Time.get_ticks_usec() - t)
			if s % draw == 0:
				t = Time.get_ticks_usec()
				await process_frame
				_note("engine frame", Time.get_ticks_usec() - t)
				var pn := _pipes()
				if pn != _last_p:
					print("HITCH   compiled in a %.0f ms frame: mesh %d surface %d draw %d specialization %d   %s" % [(Time.get_ticks_usec() - t) / 1000.0, pn[0] - _last_p[0], pn[1] - _last_p[1], pn[2] - _last_p[2], pn[3] - _last_p[3], when])
					_last_p = pn
			if B.state != "wave" and s > pre: break
		var pq := _pipes()
		print("HITCH wave %d: pipelines compiled mesh %d surface %d draw %d specialization %d" % [w, pq[0] - pp[0], pq[1] - pp[1], pq[2] - pp[2], pq[3] - pp[3]])
	print("HITCH worst single call per system:")
	var ks := worst.keys()
	ks.sort_custom(func(a, b): return worst[a][0] > worst[b][0])
	for k in ks.slice(0, 18): print("HITCH   %7.1f ms  x%-3d %-34s %s" % [worst[k][0], int(count.get(k, 0)), k, worst[k][1]])
	var top := 0.0
	for k in worst: if k != "engine frame": top = maxf(top, worst[k][0])
	print("HITCH ", "PASS" if mx <= 0.0 or top <= mx else "FAIL")
	quit(0)

func Bus_emit(ev: String, w: int) -> void:
	root.get_node("Bus").emit(ev, w, B.next_wave, B.between_t)
