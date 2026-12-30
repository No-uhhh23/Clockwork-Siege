extends SceneTree
## Leading a squad as its automaton, he walks up to every tower (each form, its own base) with the real keys and must get near enough to climb in; E takes
## him in, out again the weapon is in his hands and nothing holds him.
##   godot --headless --fixed-fps 60 --path . --script tests/auto_walkup_test.gd   (WALKUP PASS / FAIL)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await fr(1); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var S := root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.settings().hints = false; S.settings().tips = false
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var W := root.get_node("World"); var P := root.get_node("Possess"); var TW := root.get_node("Towers"); var U := root.get_node("UI")
	G.dev_enter(3); await fr(50); G.dev.close()
	if G.story.on: G.story.finish()
	var T: Dictionary = root.get_node("KsData").table("towers"); var bad := []; var n := 0; var worst := 0.0
	var ps: Array = W.plots.duplicate(); ps.sort_custom(func(a, b): return Vector2(a.x, a.z).length() > Vector2(b.x, b.z).length())
	var pl = ps[0]; var home = null
	for q in ps.slice(1):
		if home == null or Vector2(q.x - pl.x, q.z - pl.z).length() < Vector2(home.x - pl.x, home.z - pl.z).length(): home = q
	home.open = true; var hq = G.raise_tower(home, "heisha", true); C.look_from_gear = false
	var barr: Array = T.keys().filter(func(k): return T[k].br == "A")
	for id: String in T:
		if P.active: P.exit("foot"); await fr(2)
		if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, P.form_path(id)[0], true); t.no_anim = true
		for f in P.form_path(id).slice(1): t.choose(f, false)
		# (his automaton changes with the barracks: another line each time)
		if n % 6 == 0:
			hq.destroy(); TW.list.erase(hq); home.tower = null; hq = G.raise_tower(home, "heisha", true); hq.no_anim = true
			for f in P.form_path(barr[(n / 6) % barr.size()]).slice(1): hq.choose(f, false)
		for side in 2:
			if P.active: P.exit("foot"); await fr(2)
			P.enter(hq); await fr(3)
			if C.pilot == null: bad.append("%s: no automaton" % id); break
			var a := n * 1.7 + side * PI; C.x = pl.x + sin(a) * 13.0; C.z = pl.z + cos(a) * 13.0; C.y = C.ground_y(C.x, C.z); C.move._p_t = -1.0
			Input.action_press("cap_forward"); var near := 99.0; var got := false
			for i in 260:
				C.cam_yaw = atan2(pl.x - C.x, pl.z - C.z); C.cam_pitch = -0.1; await fr(1)
				near = minf(near, Vector2(pl.x - C.x, pl.z - C.z).length())
				if i % 10 == 9 and C.interact_target() == t: got = true; break
			await fr(40); near = minf(near, Vector2(pl.x - C.x, pl.z - C.z).length()); Input.action_release("cap_forward"); worst = maxf(worst, near)
			if not got: bad.append("%s side %d: stopped %.1f m away as %s (reach %.1f)" % [id, side, near, C.pilot.id if C.pilot else "-", C.foot_reach()]); continue
			var ev := InputEventAction.new(); ev.action = "cap_interact" if InputMap.has_action("cap_interact") else "cap_enter"; ev.pressed = true; Input.parse_input_event(ev); await fr(2); ev = ev.duplicate(); ev.pressed = false; Input.parse_input_event(ev); await fr(60)
			if P.active != t: bad.append("%s side %d: E did not take him in (in %s, mode %s)" % [id, side, P.active.form.id if P.active and P.active.form is Dictionary and P.active.form.has("id") else P.active, C.mode]); continue
			P.exit("foot"); await fr(3)
			if C.pilot != null or not C.rig.weapon.visible or not C.rig.g.visible: bad.append("%s: out again: pilot %s weapon %s body %s" % [id, C.pilot != null, C.rig.weapon.visible, C.rig.g.visible])
		n += 1
	for b in bad.slice(0, 20): print("  ", b)
	print("WALKUP %s: %d forms, %d faults, the farthest he stood %.1f m" % ["PASS" if bad.is_empty() and n > 30 else "FAIL", n, bad.size(), worst]); quit()
