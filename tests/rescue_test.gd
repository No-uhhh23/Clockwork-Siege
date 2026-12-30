extends SceneTree
## The captain's fall and rescue (scripts/captain/cap_rescue.gd): how long, at every speed; what is put back; the last heart; a battle that ends
## under it; falls all over the twelve realms, in the air and in rivers.
##   godot --headless --fixed-fps 60 --path . --script tests/rescue_test.gd [-- --part=rules|realms --from=0|4|8]   (each about a minute; run them side by side)
var fails := 0
func ok(c: bool, what: String) -> void:
	if not c or not what.begins_with("~"): print("  ok   " if c else "  FAIL ", what)
	fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
var G: Node; var C: Node; var B: Node; var F: Node
func clean(w: String) -> void:
	ok(not C.rescue.on and F.look.desat == 0.0 and not C.rescue.ui.visible and not G.cine._bars_on, w + ": the picture is the game's again")
func up(most := 1500) -> int:
	var n := 0
	while C.mode == "down" and n < most: await process_frame; n += 1
	return n
func _init() -> void:
	create_timer(1500.0, true, false, true).timeout.connect(func(): print("RESCUE FAIL (hung)"); quit(1))
	var part := "all"; var from := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = a.substr(7)
		elif a.begins_with("--from="): from = int(a.substr(7))
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	G = root.get_node("Game"); C = root.get_node("Captain"); B = root.get_node("Battle"); F = root.get_node("FX")
	C.player_input = false
	if part != "realms": await rules()
	if part != "rules": await realms(from)
	print("RESCUE PASS" if fails == 0 else "RESCUE FAIL"); quit(fails)
func rules() -> void:
	G.dev_enter(0); await fr(40); G.dev.close()
	for sp in [1, 2, 3]:
		B.hearts = 3; G.speed = sp; C.x = 20.0; C.z = 22.0; C._take(); await fr(5); C.knock_out(); await fr(2)
		ok(C.rescue.on and Engine.time_scale == 1.0, "x%d: the scene runs at x1" % sp)
		ok(B.hearts == 2, "~one heart")
		var n: int = await up(); await fr(2)
		ok(n > 400 and n < 480, "x%d: up again after %.2f s" % [sp, n / 60.0]); ok(is_equal_approx(Engine.time_scale, sp), "x%d again" % sp)
		ok(C.alive() and C.ctl and C.hp == C.hp_max and C.z > 12.0 and absf(C.x) < 6.0, "~on his feet before the gate, healed, and driven")
		clean("x%d" % sp); await fr(120); ok(not C.rescue.S.visible, "~they are gone")
	G.speed = 1
	B.hearts = 3; C.y += 6.0; C.air = true; C.knock_out(); await fr(60); ok(absf(C.y - C.floor_at(C.x, C.z)) < 0.1, "struck down in mid-air: he comes to the ground"); await up()
	B.hearts = 3; C.cmd = { form = true, level = 3, x = C.x, z = C.z, cap_unit = null }; C.set_pilot("odachi", 2); C.pilot.hp = 1.0; C.hurt(1e6); await fr(3)
	ok(C.pilot == null and C.alive(), "his automaton is wrecked: he is on foot"); C.iframe_t = 0.0; C.hp = 1.0; C.hurt(1e6); ok(C.mode == "down" and C.rescue.on, "then he falls"); await up(); clean("automaton")
	B.hearts = 3; C.ctl = false; C.knock_out(); ok(not C.rescue.on, "nobody drives him: no scene"); await up(); ok(C.alive(), "~up"); C._take()
	B.hearts = 3; C.knock_out(); await fr(100); B.state = "victory"; await fr(3); clean("won under it"); B.state = "active"; await up()
	# a second fall right after the first
	B.hearts = 3; C._take(); C.knock_out(); await up(); C.iframe_t = 0.0; C.knock_out(); await fr(30); ok(C.rescue.on and C.rescue.S.visible and C.rescue.fall_n > 1, "down again at once"); await up(); clean("twice")
	# the castle falls under it
	G.dev_enter(0); await fr(40); G.dev.close(); C._take(); C.knock_out(); await fr(120); B.gate = 0.0; B.defeat(null); await fr(5)
	ok(not C.rescue.on and G.cine.on and G.cine._bars_on, "the castle falls: its own picture takes over"); await fr(500); ok(F.look.desat == 0.0, "~colour back")
	# the last heart
	G.dev_enter(0); await fr(40); G.dev.close(); C._take(); B.hearts = 1; C.x = 20.0; C.z = 22.0; await fr(3); C.knock_out(); ok(C.rescue.last, "the last heart")
	var n := 0
	while B.state != "defeat" and n < 900: await process_frame; n += 1
	ok(B.state == "defeat", "defeat after %.1f s" % (n / 60.0)); await fr(600); ok(C.mode == "down", "~he stays where he fell")
	G.dev_enter(1); await fr(40); ok(C.alive() and F.look.desat == 0.0 and not C.rescue.on and not C.rescue.last, "a new battle starts clean")
	G.to_title(); await fr(30); ok(not C.rescue.on, "~title")
func realms(from: int) -> void:
	var R := RandomNumberGenerator.new(); R.seed = 3 + from
	for m in range(from, mini(from + 4, 12)):
		G.dev_enter(m); await fr(20); G.dev.close(); G.speed = 1
		var worst := 0.0; var bad := ""
		for i in 3:
			var a := R.randf() * TAU; var r := R.randf_range(11.0, 95.0)
			C.x = sin(a) * r; C.z = cos(a) * r; C.y = C.floor_at(C.x, C.z); B.hearts = 3; C._take(); await fr(3); C.iframe_t = 0.0; C.knock_out()
			var p := Vector3(C.x, C.y, C.z); var cam: Vector3 = C.camera.global_position
			while C.mode == "down":
				await process_frame
				var q := Vector3(C.x, C.y, C.z); var c: Vector3 = C.camera.global_position
				if not q.is_finite() or not c.is_finite() or not C.rescue.on: if C.mode == "down": bad = "not finite or cut short"; break
				if not C.rescue._home: worst = maxf(worst, q.distance_to(p))
				if c.y < C.ground_y(c.x, c.z) + 0.3: bad = "eye under the ground at %.2f, r %.0f" % [C.rescue.u, r]
				if C.rescue._home and C.rescue.u > 5.2 and c.distance_to(q) < 1.6: bad = "eye in his face at %.2f" % C.rescue.u
				p = q
		ok(bad == "" and worst < 0.6, "realm %d: %s largest step %.2f m" % [m + 1, bad, worst])
