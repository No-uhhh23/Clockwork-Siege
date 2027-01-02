extends SceneTree
## "Fight Together": what one captain's last weapons do is drawn on the other's screen, both ways: the storm and its lightning, the hammer's engines, who the
## Siegebreaker tears apart.   T=coop_show_test tools/net/coop.sh DIR [--old: the other copy is an older game and only has to stay in step]
var o := {}; var fails := 0; var me := "host"; var N: Node; var C: Node; var B: Node; var G: Node; var E: Node
var rec := []
func ok(c: bool, w: String) -> void: print("COOP ok   " if c else "COOP BAD ", me, " ", w); fails += int(not c)
func _mark(k: String) -> void: FileAccess.open(str(o.dir).path_join(me + "." + k), FileAccess.WRITE).store_string("1")
func _has(k: String) -> bool: return FileAccess.file_exists(str(o.dir).path_join(("join" if me == "host" else "host") + "." + k))
func _wait(k: String) -> void: while not _has(k): await process_frame
func _both(k: String) -> void: _mark(k); await _wait(k)
func wait(s: float) -> void: await create_timer(s, true, false, true).timeout
func foes(n: int, x: float, z: float) -> Array:   # the host's word: n near there, on the first road
	var P = B.paths[0]; var L := []; var best: float = P.nearest(x, z).s
	for i in n: var e = E.spawn("hitsuji", P, best + randf_range(-6, 6), randf_range(-2, 2), {"grown": true}); if e: L.append(e)
	return L
func _init() -> void:
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	me = str(o.coop); await process_frame
	create_timer(200.0, true, false, true).timeout.connect(func(): print("COOP BAD ", me, " hung"); quit(1))
	var S := root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); C = root.get_node("Captain"); E = root.get_node("Enemies"); C.player_input = false
	S.data.story = {"intro": 99}
	N = load("res://scripts/net/ks_net.gd").co
	if me == "host": G.start_battle(0)
	while not N.live: await process_frame
	process_frame.connect(func(): C.iframe_t = 1.0; C.hp = C.hp_max; B.between_t = 999.0)
	await _both("live")
	S.data.arms.got["axe"] = 4; S.data.arms.got["hammer"] = 4; S.data.arms.got["spear"] = 4
	var old: bool = o.has("old")
	if o.has("rec") and me == "join":   # what comes over the wire, for tests/coop_show_film.gd
		rec.append([Time.get_ticks_msec() / 1000.0, "look", N.mate._look])
		N.link.blob.connect(func(k, b): if k == 1: rec.append([Time.get_ticks_msec() / 1000.0, "pose", b]))
		N.link.said.connect(func(w, d): if w in ["look", "fx"]: rec.append([Time.get_ticks_msec() / 1000.0, w, d]))
	if o.has("cuts"): await cuts(); print("COOP %s %s" % ["PASS" if fails == 0 else "FAIL", me]); _mark("over"); await _wait("over"); quit(fails); return
	for who: String in ["host", "join"]:
		var act: bool = who == me; var Sh = N.mate.get("show"); var R = N.mate
		C._take(); C.x = 16.0 if act else 30.0; C.z = 26.0 if act else 30.0; C.look_from_gear = false; C.cam_yaw = 0.6
		# --- the storm
		if act: C.arms.set_main(C, "axe", 4)
		await wait(0.8); await _both(who + "a")
		if me == "host": foes(int(o.get("crowd", "14")), 16.0, 26.0)
		await wait(0.3)
		if act:
			for i in 4:   # blows that bite
				var near: Array = E.list.filter(func(e): return e.alive)
				if near.is_empty(): break
				var e = near[0]; C.x = e.x - 1.2; C.z = e.z; C.y = C.ground_y(C.x, C.z); C.mode = "idle"; C.act = null; C.start_cut(true, PI / 2); await wait(0.5)
			C.mode = "idle"; C.act = null; C.art.throw_axes(); await wait(1.6)
			if C.art.get("storm") != null:
				C.act = null; C.art.storm.charge = 100.0; C.inp.storm_hit = true; C.call_deferred("set_process", true); await process_frame
				if C.act == null or C.act.kind != "storm": C.art.storm.call_it()
				ok(C.act != null and C.act.kind == "storm", "calls the storm"); var s0: int = N.link.sent; var t0 := Time.get_ticks_msec()
				while C.act != null and C.act.kind == "storm": await process_frame
				print("COOP ok   %s sent %.0f kB a second in the storm" % [me, (N.link.sent - s0) / 1.024 / (Time.get_ticks_msec() - t0)])
			await wait(1.0); _mark(who + "b")
		elif old or Sh == null: await _wait(who + "b")
		else:
			var ph := {}; var dark := 0.0; var jets := 0.0; var wheel := 0
			while not _has(who + "b"):
				await process_frame
				if Sh.art.storm.on(): ph[Sh.C.act.ph] = true; dark = maxf(dark, Sh.art.storm._dark)
				if Sh.art.storm.on() and Sh.C.act.ph == "fly" and Sh.art.storm._out(): wheel += 1
			var K: Dictionary = {}; for k in Sh.seen: K[KsShow_names()[k]] = Sh.seen[k]
			ok(ph.size() == 5, "sees call, fly, gather, dive, land: " + str(ph.keys())); ok(dark > 0.9 and Sh.art.storm.veil_k > 0.9, "the sky goes dark here too")
			ok(K.get("STROKE", 0) > 20 and K.get("BOLT", 0) == 1 and K.get("LAND", 0) == 1, "every stroke: " + str(K)); ok(K.get("ZAP", 0) >= 1 and K.get("HOP", 0) >= 1, "lightning in the blows"); ok(wheel > 30, "the axes wheel (%d frames)" % wheel)
			ok(not Sh.art.storm.on() and C.act == null and not C.art.storm.on(), "it is over, and never his own")
			ok(C.hp == C.hp_max and C.art.storm.charge < 1.0, "nothing of it is his")
			Sh.seen.clear()
		await _both(who + "c")
		# --- the hammer
		if act: C.arms.set_main(C, "hammer", 4)
		await wait(0.8); await _both(who + "d")
		if act:
			for i in 3: C.act = null; C.start_cut(true, 0.6); await wait(0.7)
			C.art.ham_slam(3, 1.5); await wait(0.6); _mark(who + "e")
		elif old or Sh == null: await _wait(who + "e")
		else:
			var top := 0.0; var gas := 0
			while not _has(who + "e"):
				await process_frame
				if Sh.art.jets != null and is_instance_valid(Sh.art.jets): top = maxf(top, Sh.art.jets.power); gas = maxi(gas, Sh.art.jets._gas.size())
			ok(top > 0.9 and gas > 8, "the engines burn (%.2f), their trails hang (%d)" % [top, gas]); ok(Sh.seen.get(12, 0) >= 1, "and the slam, %d" % Sh.seen.get(12, 0))
			await wait(0.6); ok(Sh.art.jets.power < 0.05, "and go out")
		await _both(who + "f")
		# --- the Siegebreaker
		if act: C.arms.set_main(C, "spear", 4)
		var ids := str(o.dir).path_join("ids" + who)
		if me == "host":
			var L := foes(16, 40.0, 30.0); for e in L: e.hp = 5.0; e.max_hp = 5.0; e.plates = 0.0
			FileAccess.open(ids, FileAccess.WRITE).store_var(L.map(func(e): return e.uid & 0xffff))
		await wait(1.0); var U: Array = FileAccess.open(ids, FileAccess.READ).get_var(); var mine: Array = E.list.filter(func(e): return (e.uid & 0xffff) in U); await _both(who + "g")
		if act:
			for i in 4:
				var A: Array = mine.filter(func(e): return e.alive)
				if A.is_empty(): break
				var e = A[A.size() / 2]; C.arms._go_from(C, C.arms.stage(), C.arms.muzzle(C, false), 1.0, {"p": Vector3(e.x, e.y + 0.4, e.z), "hit": null}); await wait(0.5)
		await wait(1.0); await _both(who + "h")
		var dead: int = mine.filter(func(e): return not e.alive).size(); var torn: int = mine.filter(func(e): return e.has_meta("fr_rip")).size()
		if not old: ok(dead > 3 and torn >= dead - 1, "%s %d of the %d that fell torn apart" % ["tears" if act else "sees", torn, dead])
		if not act and not old: ok(Sh.seen.get(13, 0) >= 1, "and the round itself")
		await _both(who + "i")
	ok(N.live, "still in one battle")
	if rec.size(): FileAccess.open(str(o.rec), FileAccess.WRITE).store_var(rec)
	print("COOP %s %s" % ["PASS" if fails == 0 else "FAIL", me]); _mark("over"); await _wait("over"); quit(fails)
func KsShow_names() -> Array: return ["CALL", "BOLT", "FLY", "STROKE", "GATHER", "DIVE", "LAND", "END", "FULL", "ZAP", "HOP", "LEAP", "SLAM", "SHOT"]

## --cuts: a storm broken off in the air: nothing of it may stay on the other screen. Then both at once
func cuts() -> void:
	var Sh = N.mate.show
	for who: String in ["host", "join"]:
		for how: String in ["weapon", "down", "act", "throttle"]:
			var k := who + how; var act: bool = who == me
			if C.mode == "down" or C.rescue and C.rescue.get("on"): C.respawn()
			C._take(); C.mode = "idle"; C.act = null; C.hp = C.hp_max; C.look_from_gear = false; C.x = 16.0 if act else 30.0; C.z = 26.0
			C.arms.set_main(C, "hammer" if how == "throttle" else "axe", 4); await wait(1.0); await _both(k + "a")
			if act:
				if how == "throttle": C.start_cut(true, 0.6); await wait(0.3); C.arms.set_main(C, "blade", 2)
				else:
					C.art.storm.charge = 100.0; C.art.storm.call_it(); await wait(1.8); ok(C.act != null, k + ": up in the air")
					match how:
						"weapon": C.arms.set_main(C, "blade", 2)
						"down": C.knock_out()
						"act": C.act = null
				_mark(k + "b")
			else:
				var up := false
				while not _has(k + "b"): await process_frame; up = up or Sh.art.storm.on() or how == "throttle"
				ok(up, k + ": seen"); await wait(2.4)
				var St = Sh.art.storm
				ok(not St.on() and St._dark == 0.0 and (St._cloud == null or not St._cloud.visible) and (Sh.art.jets == null or Sh.art.jets.power < 0.01 and not Sh.art.jets.visible), k + ": all of it is gone")
			await _both(k + "c")
			if how == "down": await wait(0.5); C.respawn(); await wait(0.3)
	# both at once
	C._take(); C.mode = "idle"; C.act = null; C.arms.set_main(C, "axe", 4); C.x = 16.0 if me == "host" else 26.0; C.z = 26.0; await wait(1.0); await _both("twoa")
	C.art.storm.charge = 100.0; ok(C.art.storm.call_it(), "calls it with him"); await wait(2.0)
	ok(C.art.storm.on() and Sh.art.storm.on() and Sh.art.storm.veil_k < 0.05, "two storms, one darkness (%.2f)" % Sh.art.storm.veil_k); await wait(6.0)
	ok(not C.art.storm.on() and not Sh.art.storm.on() and C.art.storm._dark == 0.0 and Sh.art.storm._dark == 0.0 and C.art.fly_ax.is_empty(), "both over"); await _both("twob")
	N._on_said("fx", [[3, PackedFloat32Array([NAN, 0, 0, 0, 0])], ["x"], 7]); N._on_said("fx", "x"); N._on_said("rips", PackedFloat32Array([1, 2])); N._on_said("fx", [[99, PackedFloat32Array()]]); await wait(0.3); ok(N.live, "nonsense from the wire is let pass")
