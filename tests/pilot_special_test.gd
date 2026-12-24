extends SceneTree
## Every ranged automaton's special (R): it strikes the crowd he aims at, says its name, and what each did in 4 s to nine foes.
##   godot --headless --fixed-fps 60 --path . --script tests/pilot_special_test.gd [-- --only=bow,storm]
func _init() -> void:
	await process_frame
	var o := {"only": "rail,minigun,rocket,bow,shuriken,spirit,fire,storm,void", "out": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); if kv.size() == 2: o[kv[0]] = kv[1]
	root.size = Vector2i(960, 540)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var C := root.get_node("Captain"); var E := root.get_node("Enemies")
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 20: await process_frame
	var pl = W.plots[0]; pl.open = true
	P.enter(G.raise_tower(pl, "heisha", true))
	for i in 10: paused = false; await process_frame
	var bad := []
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out)
	var H := root.get_node("Hud"); C.player_input = false
	var L := []   # the same nine foes for every weapon
	E.list.clear()
	for k in 9:
		G.dev.spawn("inu"); var e: Foe = E.list[-1]; e.max_hp = 1e7; L.append(e)
	for a: String in o.only.split(","):
		C.set_pilot(a, 2)
		for e: Foe in L: e.hp = 1e7
		await process_frame
		var x0 := 26.0; C.x = x0 + 11.0; C.z = 26.0; C.y = C.ground_y(C.x, C.z); var said := false
		for i in 260:
			paused = false; C.hp = C.hp_max; C.pilot.hp = C.pilot.hp_max; C.x = x0 + 11.0; C.z = 26.0
			for k in 9: var e: Foe = L[k]; e.x = x0 + (k % 3 - 1) * 2.2; e.z = 26.0 + (k / 3 - 1) * 2.2; e.stun_t = 9.0; e.kb_v = 0.0
			if a == "spirit": C.x = x0 + 4.0
			var d: Vector3 = Vector3(x0, L[4].y + 0.7, 26.0) - C.camera.global_position; C.cam_yaw = atan2(d.x, d.z); C.cam_pitch = asin(d.normalized().y)
			if i == 15: C.pa.spCD = 0.0; C.pa.special()
			await process_frame
			if i == 24:
				for q in H.cards.find_children("*", "RichTextLabel", true, false): if String(q.get_parsed_text()).contains(C.pa.A.sp.name): said = true
		var hit := 0; var sum := 0.0
		for e: Foe in L: sum += 1e7 - e.hp; hit += int(e.hp < 1e7)
		print("SPECIAL %-9s %-13s %s, struck %d of 9, %.0f damage" % [a, C.pa.A.sp.name, "named" if said else "NOT named", hit, sum])
		if hit < 1 or not said: bad.append(a)
	print("PILOT SPECIAL ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); quit(bad.size())
