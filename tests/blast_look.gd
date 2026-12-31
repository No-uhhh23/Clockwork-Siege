extends SceneTree
## Racks of rockets and cannons over a horde: pictures of the same battle in two versions of the game, and how many particles are alive.
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/blast_look.gd -- --shots=/tmp/a [--tower=hachinosu] [--racks=4] [--foes=300] [--at=60,75] [--size=1280x720]
##   without --shots, headless: only the counts
func _init() -> void:
	var shots := ""; var tower := "hachinosu"; var racks := 4; var foes := 300; var at := [60, 75, 90]; var size := Vector2i(1280, 720)
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--shots": shots = v
			"--tower": tower = v
			"--racks": racks = int(v)
			"--foes": foes = int(v)
			"--at": at = Array(v.split(",")).map(func(s): return int(s))
			"--size": size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
	await process_frame
	if shots != "": RenderingServer.render_loop_enabled = false   # (only the frames that are saved are drawn: fifty times faster without a card)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var n := func(s: String) -> Node: return root.get_node(s)
	for i in 10: await process_frame
	var G: Node = n.call("Game"); var W: Node = n.call("World"); var C: Node = n.call("Combat"); var TW: Node = n.call("Towers"); var E: Node = n.call("Enemies"); var F: Node = n.call("FX"); var B: Node = n.call("Battle"); var D: Node = n.call("KsData"); var P: Node = n.call("Possess")
	var Sv: Node = n.call("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	G.start_battle(2, null)
	for i in 90: await process_frame
	F.manual = true; F.k = 1.0; G.set_physics_process(false); G.set_process(false); n.call("Sfx").set_process(false)
	for nm in ["Captain", "Cam"]: n.call(nm).process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 60; cam.far = 900
	if shots != "":
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not l.is_ancestor_of(F) and str(l.get_path()).find("FX") < 0: l.visible = false
		root.size = size; DirAccess.make_dir_recursive_absolute(shots)
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var form: String = tower if T.has(tower) else str(V[tower].form)
	seed(5)
	E.clear(); C.clear(); F.clear(); B.spawners = []; B.wave = 30; B.wave_data = n.call("Waves").make(2, 30); B.state = "wave"
	for pl in W.plots: if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
	for i in racks:
		var pl = W.plots[i]; pl.open = true
		var t = G.raise_tower(pl, P.form_path(form)[0], true); t.no_anim = true
		for f in P.form_path(form).slice(1) + ([tower] if V.has(tower) else []): t.choose(f, false)
		t.no_anim = false; t.enh = 8; t.compute_stats(); t.cd = 0.4 * i
	const KINDS := ["kohitsuji", "ne", "inu", "hitsuji", "uma", "ohitsuji", "ushi"]
	var h := 0; var sum := 0; var most := 0; var cnt := 0
	var t0 = TW.list[0]
	for s in at.max() + 1:
		while E.list.size() < foes:
			var p = B.paths[h % B.paths.size()]
			var e = E.spawn(KINDS[h % KINDS.size()], p, randf_range(p.L * 0.55, p.L * 0.88), randf_range(-2.6, 2.6), {"grown": true}); e.max_hp *= 8.0; e.hp = e.max_hp; h += 1
		B.gate = B.gate_max
		var c := Vector3.ZERO; var q := 0
		for e in E.list: if Vector2(e.x - t0.x, e.z - t0.z).length() < 34.0: c += Vector3(e.x, e.y, e.z); q += 1
		if s == 0 or cam.position == Vector3.ZERO:
			c = c / maxi(1, q); var out := Vector3(t0.x - c.x, 0, t0.z - c.z).normalized()
			cam.look_at_from_position(Vector3(t0.x, t0.y + 11.0, t0.z) + out * 9.0, c); cam.current = true
		G.step_sim(1.0 / 30.0); C.render(); E.render(); F.update(1.0 / 60.0); F.update(1.0 / 60.0)
		if s >= 45:
			var o := 0
			for p in [F.alpha, F.flame, F.add, F.spk]: o += p.live()
			cnt += 1; sum += o; most = maxi(most, o)
		if shots != "" and s in at:
			RenderingServer.render_loop_enabled = true
			await process_frame; await process_frame
			root.get_texture().get_image().save_png(shots.path_join("%s_%03d.png" % [tower, s]))
			RenderingServer.render_loop_enabled = false
	print("BLAST %s x%d, %d foes: %d particles alive on average (most %d), %d rockets" % [tower, racks, foes, sum / cnt, most, C.projs.size()])
	quit()
