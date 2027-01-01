extends SceneTree
## Every tower form and vow fired by hand in odd ways: at foes at its own foot, near, at the edge of its range and behind the castle's line, at bare
## ground, its foot, the castle, the sky, another tower, both triggers, the overcharge, foes that die or leave under the crosshair, an upgrade and
## the way out in mid-shot, the tower sold in mid-shot. No script may fail (look for SCRIPT ERROR), and a foe held in the crosshair must be hurt
## wherever the crosshair says the gun reaches.
##   godot --headless --fixed-fps 60 --path . --script tests/odd_aim_test.gd [-- --part=0/3 --only=kusarigama]
var KU = load("res://scripts/combat/ks.gd"); var P: Node; var E: Node; var W: Node; var C: Node; var t: Object; var foes: Array = []
func fr(n := 1) -> void:
	for i in n:
		if t: t.xp = 0.0; t.kp = 0.0   # (no upgrade card, which stops the clock)
		await process_frame
		if paused: root.get_node("UI").close_choice(); paused = false   # (a vow's cards)
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d
func hold(e, x: float, z: float) -> void:
	e.x = x; e.z = z; e.em_x = x; e.em_z = z; e.em_y = W.ground_y(x, z); e.em_h = 0.0; e.em_t = 0.0; e.em_d = 1e6
func look_at(p: Vector3) -> void:
	for k in 3:
		var d: Vector3 = p - P.cam_pose(t); P.yaw = atan2(d.x, d.z); P.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.25, 1.2)
func foe(id: String, x: float, z: float):
	var e = E.spawn(id, W.paths[0], W.paths[0].L * 0.5, 0.0, {"hp_mul": 1e5}); hold(e, x, z); foes.append([e, x, z]); return e
func clear() -> void:
	for q in foes: if q[0].alive: q[0].hp = 0.0; E.remove(q[0]) if E.has_method("remove") else null
	foes.clear(); E.list.clear()
func _init() -> void:
	await fr(); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var G := root.get_node("Game"); E = root.get_node("Enemies"); W = root.get_node("World"); P = root.get_node("Possess"); C = root.get_node("Combat")
	var L := root.get_node("Loot"); var TW := root.get_node("Towers"); var D := root.get_node("KsData")
	root.get_node("Save").data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}
	G.dev_enter(0); await fr(50); G.dev.close()
	if G.story.on: G.story.finish()
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var ids: Array = []
	for id in T.keys() + V.keys():
		var form: String = id if T.has(id) else str(V[id].get("form", V[id].get("of", V[id].get("parent", ""))))
		if T.has(form) and T[form].br != "A": ids.append([id, form])
	var part := arg("part", "0/1").split("/"); var only := arg("only", ""); var pl = W.plots[0]; var pl2 = W.plots[1]; var bad: Array = []; var n := 0
	pl2.open = true; var other = G.raise_tower(pl2, P.form_path(ids[0][0])[0], true)
	for q in ids.size():
		if q % int(part[1]) != int(part[0]) or (only and not (ids[q][0] in only.split(","))): continue
		var id: String = ids[q][0]; seed(q); n += 1
		print("> ", id)
		if pl.tower: P.exit(true); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true; t = G.raise_tower(pl, P.form_path(ids[q][1])[0], true); t.no_anim = true
		for f in P.form_path(ids[q][1]).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
		t.no_anim = false
		await fr(3); P.enter(t); await fr(3)
		var R: float = t.range_(); var said := ""
		# a foe held in the crosshair, one at a time
		var out := atan2(t.x, t.z)   # away from the castle
		for w in [["foot", 2.6, 0.0], ["near", 6.0, 0.7], ["side", minf(12.0, R * 0.7), 1.6], ["edge", R * 0.92, 0.35]]:
			clear(); await fr(2)
			var x: float = t.x + sin(out + w[2]) * w[1]; var z: float = t.z + cos(out + w[2]) * w[1]
			var e = foe("kohitsuji", x, z); await fr(2); var h0: float = e.hp + e.plates; var hurt := 0; var sure := 0
			for i in 260:
				hold(e, x, z); look_at(Vector3(e.x, e.y + KU.center(e), e.z)); P.fake_input = {"lmb": i % 50 < 44, "rmb": false}; await fr()
				if P.aim_target == e and not P.far: sure += 1   # (the crosshair says it can be hit; right under a high gun it says it can't)
				if not e.alive: break
				if e.hp + e.plates < h0: hurt += 1; if hurt > 5: break
			if hurt == 0 and sure > 200: said += " %s(%.0fm, %d)" % [w[0], w[1], sure]
		# the odd ones, with a crowd round the tower
		clear(); await fr(2)
		for i in 16: foe(["kohitsuji", "inu"][i % 2], t.x + sin(i * TAU / 16) * (3.0 + i % 4 * 3.0), t.z + cos(i * TAU / 16) * (3.0 + i % 4 * 3.0))
		var aims := {"foot": Vector3(t.x + 1, t.y, t.z), "ground": Vector3(t.x + sin(out) * 9, t.y, t.z + cos(out) * 9), "castle": Vector3(0, 6, 0), "sky": Vector3(t.x + 5, t.y + 200, t.z), "tower": Vector3(other.x, other.y + 4, other.z), "far": Vector3(t.x + sin(out) * 400, 0, t.z + cos(out) * 400)}
		for r in 2:
			for k in aims:
				if k == "ground" and r == 1: P.res = 100.0; if P.od_t <= 0: P.overdrive()
				for i in 45:
					for f in foes: if f[0].alive: hold(f[0], f[1], f[2])
					look_at(aims[k]); P.fake_input = {"lmb": i % 20 < 15 or r == 1, "rmb": (i / 15 + r) % 2 == 1}
					if i % 11 == 5 and foes.size():   # one of them falls, or is simply gone
						var f = foes.pick_random(); if f[0].alive: C.damage(f[0], 1e12, "true", t)
						foes.erase(f)
					await fr()
				if foes.size() < 8: for i in 8: foe("kohitsuji", t.x + sin(i) * (2.5 + i), t.z + cos(i) * (2.5 + i))
		P.fake_input = {"lmb": true, "rmb": false}; look_at(aims.ground); await fr(20)
		if t.has_method("enhance"): L.gold = 1e6; t.enhance()
		await fr(5); P.exit("foot"); await fr(20)
		if P.active == null: P.enter(t); await fr(8)
		P.fake_input = {"lmb": true, "rmb": q % 2 == 0}; look_at(aims.ground); await fr(12)
		if t.has_method("sell") and q % 3 == 0: P.exit(true); t.sell()
		P.fake_input = null
		if said: bad.append(id + ":" + said); print("  NOT HURT ", id, said)
		clear(); await fr(10)
	print("ODD AIM %s: %d towers; a foe in the crosshair not hurt: %s" % ["PASS" if bad.is_empty() and n > 0 else "FAIL", n, bad]); quit(0 if bad.is_empty() else 1)
