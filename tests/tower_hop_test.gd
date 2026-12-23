extends SceneTree
## Hopping between towers in the thick of a battle, at real speed, with every form and vow firing: no script may fail. Played from the
## editor, one script error stops the whole game (Dec 23: String == Object in Sfx.rip_feed froze it as he climbed into a fast tower
## while others roared).
##   godot --headless --path . --script tests/tower_hop_test.gd [-- --stay=0.7 seconds in each tower]   (~3 min; HOP PASS / FAIL)

class Ears extends Logger:
	var errs := {}
	var m := Mutex.new()
	func _log_error(_fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, bt: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_SCRIPT: return
		var at := "%s:%d" % [file, line]
		for b in bt:
			if b.get_frame_count() > 0: at = "%s:%d" % [b.get_frame_file(0), b.get_frame_line(0)]; break
		m.lock(); var k := "%s  %s" % [at, why if why != "" else code]; errs[k] = int(errs.get(k, 0)) + 1; m.unlock()

func wait(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await process_frame

func _init() -> void:
	var ears := Ears.new(); OS.add_logger(ears)
	var stay := 0.7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stay="): stay = float(a.substr(7))
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var Sx := root.get_node("Sfx")
	var TW := root.get_node("Towers"); var E := root.get_node("Enemies"); var D := root.get_node("KsData"); var C := root.get_node("Captain")
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 10: await process_frame
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows")
	var ids := []
	for id in T.keys() + V.keys():
		var form: String = id if T.has(id) else str(V[id].get("form", V[id].get("of", V[id].get("parent", ""))))
		if T.has(form) and T[form].br != "A": ids.append([id, form])
	var hops := 0; var in_roars := 0; var near_roars := 0
	var per: int = mini(6, W.plots.size())
	for at in range(0, ids.size(), per):
		P.exit(true)
		for pl in W.plots:
			if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		var ts := []
		var some: Array = ids.slice(at, at + per)
		for i in some.size():
			var pl = W.plots[i]; pl.open = true
			var t = G.raise_tower(pl, P.form_path(some[i][1])[0], true)
			t.no_anim = true
			for f in P.form_path(some[i][1]).slice(1) + ([some[i][0]] if V.has(some[i][0]) else []): t.choose(f, false)
			t.no_anim = false
			t.enh = 14; t.compute_stats()   # upgraded late-game towers: fast enough for the roar
			ts.append(t)
		E.list.clear()
		for t in ts:
			for k in 3: G.dev.spawn("inu")
		var hold := func():
			for i in E.list.size():
				var e = E.list[i]; var t = ts[i % ts.size()]
				e.x = t.x + 7.0 + i % 3; e.z = t.z + i % 4; e.hp = maxf(e.hp, 1e6)
		process_frame.connect(hold)
		await wait(stay)
		for t in ts + [ts[0]]:   # in, on to the next, and once out on foot between
			P.fake_input = {"lmb": true, "rmb": false, "dx": 0.0, "dy": 0.0}
			P.yaw = PI / 2; P.pitch = -0.3
			if Sx._rip.any(func(v): return not v.possessed): near_roars += 1
			P.enter(t, {"preserve_view": false}); P.yaw = PI / 2; P.pitch = -0.3
			hops += 1
			P.links = ts.filter(func(o): return o != t)   # his overdrive turns every other tower's gun on his aim (overdrive() itself is rationed)
			P.od_t = stay * 0.7; P.od_data = {"t": 0.0, "n": 0, "s": 0.0}
			if P.od_kind == "charge": P.spirit_charge(t)
			for l in P.links: l.volley_t = P.od_t; l.over_t = P.od_t; l.cd = 0.0
			await wait(stay)
			if Sx._rip.any(func(v): return v.possessed): in_roars += 1
			if hops % 2 == 0: P.exit("foot"); await wait(stay * 0.5)
		process_frame.disconnect(hold)
	P.fake_input = null; P.exit(true)
	# a tower's cards opened while the camera still leaves a foe's (or a fallen warden's) close-up, and the other way round
	var K := root.get_node("Cam"); var spot := {"x": 5.0, "y": 0.0, "z": 5.0, "r": 6.0, "cy": 4.0, "ly": 2.0}
	K.show_spot(spot); K.end_show(); K.show_tower(TW.list[0])
	var mine: bool = K.hold_on(TW.list[0], 0.1)
	K.show_spot(spot)
	if not mine or K.hold_on(TW.list[0], 0.1): ears.errs["close-up: the camera holds on the wrong thing"] = 1
	K.end_show(); await wait(1.0)
	for k in ears.errs: print("  FAIL ", k, "  x", ears.errs[k])
	print("  %d hops, %d while other towers roared, %d into a tower that roars" % [hops, near_roars, in_roars])
	if in_roars == 0 or near_roars == 0: print("  FAIL no hop met the rapid-fire roar")
	var ok: bool = ears.errs.is_empty() and in_roars > 0 and near_roars > 0
	print("HOP PASS" if ok else "HOP FAIL")
	quit(0 if ok else 1)
