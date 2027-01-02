extends SceneTree
## Raijin's Twin Axes (CapStorm), rules only: godot --headless --path . --script tests/storm_test.gd
const DT := 1.0 / 60.0
var bad := 0
var C: Node; var E: Node; var B: Node; var St
func ok(what: String, yes: bool, more := "") -> void:
	print("  %s %s %s" % ["ok  " if yes else "FAIL", what, more]); bad += int(not yes)
func run(s: float, each := Callable()) -> void:
	for i in roundi(s / DT):
		if each.is_valid(): each.call(i)
		C.step(DT, DT); B.step(DT)
func _init() -> void:
	await process_frame
	seed(5)
	var w := Node3D.new(); root.add_child(w)
	B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain"); var G: Node = root.get_node("Game")
	B.manual = true; B.start(0); E.attach(w)
	for n in [G, B, E, C]: n.set_process(false); n.set_physics_process(false)
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	C.player_input = false; C.look_from_gear = false; C.spawn(w, Vector3(0, 0, 14), 3); C.take_control(cam); C.set_look(6); C.arms.set_main(C, "axe", 4)
	St = C.art.storm
	run(0.3)
	ok("the last axes carry the storm", St.fits())
	C.inp.storm_hit = true; run(DT); ok("an empty storm does not come", C.act == null or C.act.kind != "storm")
	# filled by blows, never faster than its rate
	for i in 600: St.fill(true); St.watch(DT)
	ok("ten seconds of the wildest fighting fill a third", St.charge > 25.0 and St.charge < 45.0, "%.0f" % St.charge)
	C.arms.set_main(C, "axe", 3); run(0.2); var ch: float = St.charge
	for i in 60: St.fill(true); St.watch(DT)
	ok("the hatchets have no storm", not St.fits() and St.charge == ch)
	C.inp.storm_hit = true; St.charge = 100.0; run(DT); ok("nor can they call it", C.act == null or C.act.kind != "storm")
	C.arms.set_main(C, "axe", 4); run(0.2)
	# the whole of it
	var P: GamePath = B.paths[0]; var F := []
	for i in 40: var f = E.spawn("hitsuji", P, P.L * 0.5 + randf_range(-8, 8), randf_range(-2, 2), {"grown": true}); if f: F.append(f)
	run(0.1); C.x = F[0].x; C.z = F[0].z; C.y = C.ground_y(C.x, C.z); C.cam_yaw = 1.0
	C.iframe_t = 0.0; St.charge = 100.0; C.inp.storm_hit = true
	var hp0: float = C.hp; var top := [0.0]; var seen := {}; var jump := [0.0]; var last := [C.y]
	run(7.0, func(_i):
		if C.act and C.act.kind == "storm":
			seen[C.act.ph] = true; C.hurt(50.0); C.inp.move = Vector2(0, 1)
			if C.act.ph != "dive" and C.act.ph != "land": jump[0] = maxf(jump[0], absf(C.y - last[0]))
		else: C.inp.move = Vector2.ZERO
		last[0] = C.y; top[0] = maxf(top[0], C.y - C.ground_y(C.x, C.z)))
	ok("call, fly, gather, dive, land", seen.size() == 5, str(seen.keys()))
	ok("he hangs 5 to 9 m up", top[0] > 5.0 and top[0] < 9.0, "%.1f" % top[0]); ok("and rises smoothly", jump[0] < 0.25, "%.2f m a frame" % jump[0])
	ok("nothing hurts him in it", C.hp >= hp0 - 0.01); ok("foes fell", F.filter(func(f): return not f.alive).size() > 10, str(F.filter(func(f): return not f.alive).size()))
	ok("Blood Rage follows", C.art.rage_t > 0.0 or C.art.fury > 0.0); ok("it is spent", St.charge < 40.0, "%.0f" % St.charge)
	ok("on his feet, axes in hand", not C.air and C.act == null or C.act.kind != "storm"); ok("both axes there", C.art.fly_ax.is_empty() and C.rig.weapon.visible and C.rig.weaponL.visible)
	run(1.5); ok("the sky clears", St._dark == 0.0 and not St._cloud.visible and St.cam == 0.0)
	# cut short at any moment: a click, a fall, a tower, other weapons, the end of the battle
	for cut in ["click", "down", "weapon", "ctl", "act"]:
		for at in [0.2, 0.6, 1.5, 4.8, 5.1]:
			if C.mode == "down": C.respawn(); C._take()
			C.ctl = true; C.camera = cam; C.arms.set_main(C, "axe", 4); C.act = null; C.hp = C.hp_max; run(0.6); St.charge = 100.0; C.inp.storm_hit = true; run(at)
			match cut:
				"click": C.inp.atk_down = true
				"down": C.knock_out()
				"weapon": C.arms.set_main(C, "blade", 2)
				"ctl": C.ctl = false
				"act": C.act = null
			run(6.4 if cut == "click" else 3.2)
			var fine: bool = C.art.fly_ax.is_empty() and St._dark < 0.01 and (C.act == null or C.act.kind != "storm") and not (C.air and cut != "down") and C.rig.weapon.visible
			if not fine: ok("cut short by %s at %.1f s" % [cut, at], false, "fly %d dark %.2f act %s air %s mode %s" % [C.art.fly_ax.size(), St._dark, C.act.kind if C.act else "-", C.air, C.mode])
	ok("25 storms cut short, all clean", bad == 0)
	C.despawn(); ok("gone with him", St.bolts == null)
	print("STORM TEST %s" % ("OK" if bad == 0 else "%d FAILED" % bad)); quit(bad)
