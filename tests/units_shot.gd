extends SceneTree
## Screenshot of a melee scrum: barracks of every line on map 0's plots meet a staged horde near the plots; the camera looks at the thickest knot of
## pinned foes. Also a close shot of the troops' looks.
## Run (cloud): xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/units_shot.gd -- [--out=shots]

func _init() -> void:
	await process_frame
	var out := "shots"; var wave := 22
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
		if kv.size() == 2 and kv[0] == "wave": wave = int(kv[1])
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var C: Node = root.get_node("Combat")
	var TW: Node = root.get_node("Towers"); var U: Node = root.get_node("Units")
	C.E = E; C.auto_tick = false; TW.auto_tick = false; U.auto_tick = false; root.get_node("Possess").auto_tick = false
	B.manual = true
	seed(7)
	B.start(0)
	var forms := ["bushi", "nagae", "odachi", "okarakuri", "inugami", "iai", "kyuba", "shinobi", "yari", "kobo", "teppo", "mahou"]
	var plots: Array = B.map.plots
	for i in plots.size():
		var p: Variant = plots[i]
		var t: Tower = TW.create({"x": float(p[0]), "z": float(p[1]), "y": KsU.ground_y(p[0], p[1]), "i": i})
		t.choose(forms[i % forms.size()], false)
	# a staged assault: a horde already on the field, close to the plots, so the troops meet it at once
	B.call_wave()
	var kinds := ["kohitsuji", "ne", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ushi", "inoshishi"]
	for i in 160:
		var p: GamePath = B.paths[i % B.paths.size()]
		E.spawn(kinds[i % kinds.size()], p, p.L - randf_range(14.0, 40.0), randf_range(-2.6, 2.6), {"grown": true, "hp_mul": 6.0})
	var dt := 1.0 / 30.0
	var best := 0; var focus := Vector3.ZERO; var steps := 0
	while steps < 30 * 90:
		B.step(dt); C.update(dt); TW.update(dt); U.step(dt); steps += 1
		if steps % 15 == 0:
			var f := scrum(U, E)
			if f.n >= 14: break
	var fb := scrum(U, E); best = fb.n; focus = fb.p
	# settle on the scrum around the focus
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.current = true
	var dir := Vector3(focus.x, 0, focus.z).normalized()
	cam.look_at_from_position(focus + dir * 10.0 + Vector3(0, 6.5, 0) + dir.cross(Vector3.UP) * 3.0, focus + Vector3(0, 0.6, 0))
	root.size = Vector2i(1600, 900)
	for k in 3:
		E.render(); U.render()
		await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	root.get_texture().get_image().save_png(out.path_join("units_scrum.png"))
	# close look at one troop of each kind near the focus
	var u0: Unit = null
	for u in U.list: if not u.dead and (u0 == null or Vector2(u.x - focus.x, u.z - focus.z).length() < Vector2(u0.x - focus.x, u0.z - focus.z).length()): u0 = u
	if u0:
		cam.look_at_from_position(Vector3(u0.x, u0.y, u0.z) + Vector3(3.5, 2.6, 3.5), Vector3(u0.x, u0.y + 1.0, u0.z))
		for k in 4: E.render(); U.render(); await process_frame
		root.get_texture().get_image().save_png(out.path_join("units_close.png"))
	var held := 0
	for e in E.list: if e.blocker: held += 1
	print("SHOT saved %s (%d troops, %d foes, %d held, knot of %d)" % [out.path_join("units_scrum.png"), U.list.size(), E.list.size(), held, best])
	quit()

## a fighting troop with the most troops and foes around it, right now
func scrum(U: Node, E: Node) -> Dictionary:
	var best := 0; var p := Vector3.ZERO
	for u in U.list:
		if u.dead or not KsU.alive(u.target) or Vector2(u.target.x - u.x, u.target.z - u.z).length() > 5.0: continue
		var n := 0
		for o in U.list: if not o.dead and absf(o.x - u.x) + absf(o.z - u.z) < 9: n += 1
		for o in E.list: if absf(o.x - u.x) + absf(o.z - u.z) < 9: n += 1
		if n > best: best = n; p = Vector3(u.x, u.y, u.z)
	return {"n": best, "p": p}
