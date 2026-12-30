extends SceneTree
## What he buys is what he wears: every gear slot changes his body by itself, at once, in a real battle (Noah, Dec 30).
## Run: godot --headless --path . --script tests/gear_look_test.gd
var bad := 0
func _check(ok: bool, t: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + t)
	if not ok: bad += 1

func _parts(C) -> Dictionary:
	var o := {}
	for n in ["body", "head", "legs", "banner"]:
		var m := C.rig.skel.get_node_or_null(n) as MeshInstance3D
		o[n] = m.mesh.get_rid() if m and m.mesh and not m.is_queued_for_deletion() else RID()
	return o

func _init() -> void:
	await process_frame
	root.get_node("Save").data.story = {"intro": 99}
	var scene: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(scene); current_scene = scene; await process_frame
	var C = root.get_node("Captain"); var Ar = root.get_node("Armory"); var Sv = root.get_node("Save"); var G = root.get_node("Game")
	Sv.data.unlocked = 12
	for s in Sv.data.gear.slots: Sv.data.gear.slots[s] = {"r": -1, "u": 0, "tok": 0}
	G.dev_enter(0)
	for i in 400:
		await process_frame
		if C.rig != null and C._look_key != "" and C.rig.root.is_inside_tree(): break
	_check(C._look_key == "t0" and Ar.armor_set_name() == "Peasant", "no gear: the farmer (%s, %s)" % [C._look_key, Ar.armor_set_name()])
	var was := _parts(C)
	for pr in [["armor", "body"], ["helmet", "head"], ["boots", "legs"], ["banner", "banner"]]:   # his first piece, slot by slot
		Ar.grant(pr[0] + "_common"); await process_frame
		var now := _parts(C); var same := true
		for n in now: if n != pr[1] and pr[1] != "body" and now[n] != was[n]: same = false
		_check(now[pr[1]] != was[pr[1]] and same, "the first %s changes his %s and nothing else (%s)" % [pr[0], pr[1], C._look_key])
		was = now
	_check(C._look_key == "t1" and Ar.armor_set_name() == "Village Guard", "all four on: %s, %s" % [C._look_key, Ar.armor_set_name()])
	var seen := {C._look_key: 1}; var steps := []
	for k in 15:   # three realms of armour upgrades
		Sv.data.gear.slots.armor.tok = 1
		var left: int = Ar.to_next_look("armor"); var before: String = C._look_key
		Ar.upgrade("armor"); await process_frame
		if C._look_key != before: steps.append(int(Sv.data.gear.slots.armor.u))
		if (left == 1) != (C._look_key != before): _check(false, "upgrades to the next look: said %d at %d" % [left, k])
		seen[C._look_key] = 1
	_check(steps == [6, 11] and Ar.armor_set_name() == "Sword Hand", "15 armour upgrades: new looks at upgrades %s, now %s, %s" % [steps, C._look_key, Ar.armor_set_name()])
	# every mixture holds together: joints found, posed, no holes in the skin's bind list
	var ok := true; var n_mix := 0
	for T in [[0, 12, 12, 12], [12, 0, 0, 0], [3, 1, 0, 2], [6, 9, 2, 1], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 3, 0], [0, 0, 0, 5], [9, 4, 4, 12], [11, 12, 1, 3]]:
		var g: Dictionary = Sv.data.gear.slots; var i := 0
		for s in ["armor", "helmet", "boots", "banner"]: g[s].r = 0 if T[i] else -1; g[s].u = maxi(0, T[i] * 5 - 4) if T[i] else 0; i += 1
		Ar.changed(); await process_frame
		if load("res://scripts/captain/cap_rig.gd").look_tiers(C._look_key) != Array(T, TYPE_INT, "", null): ok = false; print("  key ", C._look_key, " for ", T)
		var sk: Skeleton3D = C.rig.skel
		for n in ["body", "head", "legs", "banner"]:
			var m := sk.get_node_or_null(n) as MeshInstance3D
			if m == null:
				if n != "banner" or T[3] > 0: ok = false; print("  no ", n, " in ", T)
				continue
			if m.material_override == null: ok = false; print("  no material on ", n)
			for b in m.skin.get_bind_count(): if sk.find_bone(m.skin.get_bind_name(b)) < 0: ok = false; print("  ", T, " ", n, " has no joint ", m.skin.get_bind_name(b))
		n_mix += 1
	_check(ok, "%d mixtures of tiers all hang on his joints" % n_mix)
	print("GEAR LOOK ", "PASS" if bad == 0 else "FAIL (%d)" % bad); quit(bad)
