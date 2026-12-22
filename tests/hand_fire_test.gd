extends SceneTree
## Every tower form and vow fired by hand from inside (Possess, trigger held at a foe, then at bare ground): each must do something
## you can see (a shot, a zone, a beam, a hook, damage) and no script may fail. V6.2's captain never sits in a barracks: those are skipped.
##   godot --headless --path . --script tests/hand_fire_test.gd   (~1 min; look for SCRIPT ERROR too)
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var C := root.get_node("Combat")
	var TW := root.get_node("Towers"); var E := root.get_node("Enemies"); var D := root.get_node("KsData")
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 10: await process_frame
	G.set_physics_process(false)
	var bad: Array = []; var n := 0
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows")
	var pl = W.plots[0]
	for id in T.keys() + V.keys():
		var form: String = id if T.has(id) else str(V[id].get("form", V[id].get("of", V[id].get("parent", ""))))
		if not T.has(form) or T[form].br == "A": continue
		if pl.tower: P.exit(true); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, P.form_path(form)[0], true)
		t.no_anim = true
		for f in P.form_path(form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
		t.no_anim = false
		P.enter(t); P.auto_tick = false
		E.list.clear()
		G.dev.spawn("inu")
		var saw := 0.0; var pulled := false   # pulled: lightning and chains draw no shot of their own, but the gun kicks
		for i in 200:
			for e in E.list: e.x = t.x + 9; e.z = t.z; e.y = 0; e.hp = maxf(e.hp, 1e6)
			var hp0: float = E.list.reduce(func(a, e): return a + e.hp, 0.0)
			P.yaw = PI / 2; P.pitch = -0.3 if i < 100 else -0.5
			P.fake_input = {"lmb": true, "rmb": false, "dx": 0.0, "dy": 0.0}
			P.update(0.033, 0.033); pulled = pulled or t.recoil > 0.9 or P.recoil_kick > 0.9 or P.beam_lmb or t.orbit.any(func(w): return w.state == "go"); t.update(0.033)
			C.update(0.033)
			saw += C.projs.size() + C.zones.size() + (1.0 if E.list.reduce(func(a, e): return a + e.hp, 0.0) < hp0 else 0.0) + P.beam_hits.size()
		n += 1
		if saw <= 0 and not pulled: bad.append(id)
	P.fake_input = null; P.exit(true)
	print("HAND FIRE %s: %d towers, silent: %s" % ["PASS" if bad.is_empty() and n > 60 else "FAIL", n, bad])
	quit()
