extends SceneTree
## The captain leads a barracks squad on foot (V6.2 Possess.enter for branch A + Captain.cmd): he takes the automaton's place, the
## squad follows him (Units.follow_spot), RMB rallies it on him (Possess.rally_override), Q (Possess.exit "foot") hands the
## automaton back where he stands. Run: godot --headless --path . --script tests/units_cmd_test.gd

func _init() -> void:
	await process_frame
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var CB: Node = root.get_node("Combat")
	var TW: Node = root.get_node("Towers"); var U: Node = root.get_node("Units"); var P: Node = root.get_node("Possess"); var C: Node = root.get_node("Captain")
	CB.E = E; CB.auto_tick = false; TW.auto_tick = false; U.auto_tick = false; P.auto_tick = false
	B.manual = true
	seed(3)
	B.start(0)
	if C.get("rig") == null: C.spawn(null)
	C.player_input = false
	var p: Variant = B.map.plots[0]
	var t: Tower = TW.create({"x": float(p[0]), "z": float(p[1]), "y": KsU.ground_y(p[0], p[1]), "i": 0})
	t.choose("nagae", false)
	var dt := 1.0 / 30.0
	for i in 30: TW.update(dt); U.step(dt)
	var cu: Unit = t.cap_unit
	var ok := cu != null and t.units.size() == 4
	P.fake_input = {}
	P.enter(t)
	ok = ok and KsU.g(C, &"cmd") == t and KsU.g(P, &"captain_unit") == cu and C.ctl and (not C.rig.g.visible or KsU.g(C, &"pilot", null) != null)
	print("command: cmd=%s captain_unit=%s ctl=%s hidden=%s pilot=%s" % [KsU.g(C, &"cmd") == t, KsU.g(P, &"captain_unit") == cu, C.ctl, not C.rig.g.visible, KsU.g(C, &"pilot", null) != null])
	# walk him 14 m away: the squad follows
	var tx: float = C.x + 14.0 * sin(C.yaw + 0.3); var tz: float = C.z + 14.0 * cos(C.yaw + 0.3)
	for i in 150:
		C.x = move_toward(C.x, tx, 4.0 * dt); C.z = move_toward(C.z, tz, 4.0 * dt)
		P.update(dt, dt); TW.update(dt); U.step(dt)
	var far := 0.0
	for u in t.units: far = maxf(far, Vector2(u.x - C.x, u.z - C.z).length())
	print("led: farthest soldier %.1f m from him (led=%s, lead_mul %.2f)" % [far, U.led(t), t.lead_mul])
	ok = ok and U.led(t) and far < 8.0
	# RMB: rally on him
	C.inp.aim = true; U.step(dt)
	var ro: Variant = KsU.g(P, &"rally_override")
	ok = ok and ro is Dictionary and absf(ro.x - C.x) < 0.01
	C.inp.aim = false; U.step(dt)
	ok = ok and KsU.g(P, &"rally_override") == null
	print("rally: %s" % [ro])
	# Q: step out; the automaton is back where he stood
	P.exit("foot")
	ok = ok and KsU.g(C, &"cmd") == null and KsU.g(P, &"captain_unit") == null and C.rig.g.visible and Vector2(cu.x - C.x, cu.z - C.z).length() < 0.01
	print("step out: cmd=%s shown=%s automaton at him=%s" % [KsU.g(C, &"cmd"), C.rig.g.visible, Vector2(cu.x - C.x, cu.z - C.z).length() < 0.01])
	# the automaton keeps its wounds and its own gun; wrecked, it is out until the next wave
	P.enter(t); C.pilot.hp = C.pilot.hp_max * 0.4; var gun: Node = C.rig.weapon.get_child(0) if C.rig.weapon.get_child_count() else null
	C.arms.set_main(C, "axe", 0); ok = ok and (gun == null or (is_instance_valid(gun) and gun.is_inside_tree()))
	P.exit("foot"); var own: bool = C.rig.weapon_id == C.arms.weapon_id()
	P.enter(t); var kept: bool = absf(C.pilot.hp / C.pilot.hp_max - 0.4) < 0.01
	C.wreck_auto(); var out: bool = C.pilot == null and t.auto_dead and cu.dead
	P.enter(t); var barred: bool = C.pilot == null
	root.get_node("Bus").emit("waveStart", 2, null, null); var back: bool = not t.auto_dead and t.auto_hp == null
	print("automaton: his axe back in hand %s, wounds kept %s, wrecked %s, barred %s, back next wave %s" % [own, kept, out, barred, back])
	ok = ok and own and kept and out and barred and back
	print("UNITS CMD ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
