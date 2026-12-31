extends SceneTree
## Cannons that can hit: every cannon form and vow can lay its barrel on the ground all through its reach; a shell comes down on a walking foe; a cannon shoots at the thick
## of a crowd, not at the one foe in front of it (but obeys a target the player chose). CANNON PASS / FAIL.
## godot --headless --path . --script tests/cannon_test.gd
var bad := 0
func ok(c: bool, s: String) -> void:
	if not c: bad += 1; print("FAIL ", s)
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var W := root.get_node("World"); var TW := root.get_node("Towers"); var Cb := root.get_node("Combat"); var P := root.get_node("Possess"); var D := root.get_node("KsData")
	root.get_node("Save").data.story = {"intro": 1}; G.start_battle(0, null); G.set_physics_process(false)
	for i in 5: await process_frame
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var pl: Variant = W.plots[0]; pl.open = true
	var jobs := []
	for f in ["ozutsu", "kunikuzushi", "tetsuhau", "bohiya"]:
		jobs.append([f, null])
		for v in V: if V[v].form == f: jobs.append([f, v])
	for j in jobs:
		if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		E.clear(); Cb.clear(); B.spawners = []; B.state = "wave"; var id := str(j[1] if j[1] else j[0]); var fp: Array = P.form_path(j[0])
		var t: Tower = G.raise_tower(pl, fp[0], true); t.no_anim = true
		for x in fp.slice(1) + ([j[1]] if j[1] else []): t.choose(x, false)
		t.update_matrices(); var n := 0; var y := 0
		for a in 16:
			for r in [0.35, 0.6, 0.9]:
				var q := Vector3(t.x + sin(a * TAU / 16) * t.range_() * r, 0, t.z + cos(a * TAU / 16) * t.range_() * r); q.y = KsU.ground_y(q.x, q.z)
				n += 1; y += int(t.can_aim_pt(q))
		ok(y >= n * 0.9, "%s can aim at %d of %d places in reach" % [id, y, n])
		if t.st.kind != "shell": continue
		var p: GamePath = null; var fr: Foe = null; var pack: Array = []; var s0 := 0.0; var bd := 1e9; var po := GamePath.Out.new()
		for q: GamePath in B.paths:   # the road place nearest to half its reach, well before the wall
			for i in range(25, 60):
				q.at(q.L - i, 0.0, po); var d := absf(KsU.hyp(po.x - t.x, po.z - t.z) - t.range_() * 0.55)
				if d < bd: bd = d; p = q; s0 = q.L - i
		fr = E.spawn("kohitsuji", p, s0 + 9.0, 0.0, {"grown": true, "hp_mul": 30.0})
		for i in 9: pack.append(E.spawn("kohitsuji", p, s0 - 3.0 + (i % 3) * 1.2, (i / 3 - 1) * 1.3, {"grown": true, "hp_mul": 30.0}))
		G.step_sim(1.0 / 60.0); t.target = null; t._lob = null; var got := 0
		for i in 20: t._lob = null; if t.acquire() in pack: got += 1
		ok(got >= 14, "%s shot at the pack %d of 20 times" % [id, got])
		t.mode = "first"; t.mode_set = true; t._lob = null
		if t.in_range(fr): ok(t.acquire() == fr, id + " did not obey the player's choice")
		t.mode_set = false
		var a := t.shell_lead(pack[4]); var u := KsU.hyp(a.x - t.muzzle_x, a.z - t.muzzle_z); var T0 := Tower.shell_t(t.st, u, KsU.ground_y(a.x, a.z) - t.muzzle_y, t.model.out.get("pitchMax")); var o := p.at(pack[4].s + float(pack[4].def.speed) * pack[4].spd_mul * T0, pack[4].lane, GamePath.Out.new())
		ok(KsU.hyp(o.x - a.x, o.z - a.z) < 1.0, "%s leads a walking foe %.1f m wrong" % [id, KsU.hyp(o.x - a.x, o.z - a.z)])
	print("CANNON ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(bad)
