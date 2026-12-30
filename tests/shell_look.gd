extends SceneTree
## Cannon shells in the air: what is fired by the gun towers (Great Cannon, Province-Breaker, Bomb Mortar and their vows), pictures of one shot and its checks.
##   godot --headless --path . --script tests/shell_look.gd                       (SHELL PASS / FAIL: every shell burns behind, its smoke starts at the mouth and is gone soon)
##   xvfb-run -a godot --rendering-driver vulkan --path . --script tests/shell_look.gd -- --shots=/tmp/shells [--only=kunikuzushi] [--views=seat,chase,wide] [--at=1,6,12,20,30]
##   seat = from inside the tower, chase = flying beside the shell, close = right behind it, wide = the whole arc from the side
var E: Node; var C: Node; var W: Node; var P: Node; var F: Node; var G: Node; var TW: Node
var foe: Variant = null

func road(x: float, z: float) -> void:
	E.list.clear()
	var q := Vector2(x, z); var u := Vector2(0, 10)
	var r = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - u, q, q + u])); r.ground = true
	foe = E.spawn("inu", r, 10.0, 0.0); foe.max_hp = 1e9; foe.hp = 1e9
func pin() -> void: foe.s = 10.0; foe.stun_t = 9.0; foe.kb_v = 0.0; foe.plates = 0.0; foe.max_hp = 1e9; foe.hp = 1e9; foe.smoke = false

func shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame; await process_frame
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false

func _init() -> void:
	var only: Array = ["ozutsu", "kunikuzushi", "tetsuhau", "otomo", "boukoku", "namazu", "tentsui"]; var shots := ""; var views := ["seat", "chase", "wide"]; var at := [1, 6, 12, 20, 30]; var size := Vector2i(960, 540); var full := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--views="): views = Array(a.substr(8).split(","))
		if a.begins_with("--at="): at = Array(a.substr(5).split(",")).map(func(s): return int(s))
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.substr(7).get_slice("x", 1)))
		if a == "--lite": full = false
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	G = root.get_node("Game"); P = root.get_node("Possess"); W = root.get_node("World"); C = root.get_node("Combat")
	TW = root.get_node("Towers"); E = root.get_node("Enemies"); F = root.get_node("FX")
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	if full: F.k = 1.0
	F.manual = true; G.set_physics_process(false); G.set_process(false); root.get_node("Sfx").set_process(false)
	root.get_node("Castle").process_mode = Node.PROCESS_MODE_DISABLED
	var close := Camera3D.new(); root.add_child(close); close.fov = 50
	for nm in ["Captain", "Cam"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	if shots != "":
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not l.is_ancestor_of(F) and str(l.get_path()).find("FX") < 0: l.visible = false
		root.size = size; RenderingServer.render_loop_enabled = false; DirAccess.make_dir_recursive_absolute(shots)
	var T: Dictionary = root.get_node("KsData").table("towers"); var V: Dictionary = root.get_node("KsData").table("vows"); var pl = W.plots[0]; var bad := []
	for id in only:
		var form: String = id if T.has(id) else str(V[id].form)
		if pl.tower: P.exit(true); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, P.form_path(form)[0], true); t.no_anim = true
		for f in P.form_path(form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
		t.no_anim = false
		var R: float = maxf(t.range_() * 0.9, 13.0); var gx: float = t.x + R * 0.8; var gz: float = t.z + R * 0.6
		C.clear(); F.clear(); P.enter(t); P.auto_tick = false; P.res = 0.0
		road(gx, gz); E.update(0.0166); pin()
		var lit := -1; var left := -1; var why := ""; var ball: Object = null; var air := 0; var alpha0 := 0
		for i in 400:
			E.update(0.0166); pin()
			var cam := root.get_camera_3d(); var q := Vector3(gx, W.ground_y(gx, gz) + KsU.center(foe), gz)
			if cam and cam != close:
				var d := (q - cam.global_position).normalized(); var f := -cam.global_basis.z
				P.yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); P.pitch += asin(d.y) - asin(f.y)
			P.fake_input = {"lmb": i > 20 and lit < 0, "rmb": false, "dx": 0.0, "dy": 0.0}; P.update(0.0166, 0.0166)
			t.update(0.0166); C.update(0.0166)
			if ball == null and i > 20 and C.projs.size(): ball = C.projs[0]; lit = i; alpha0 = F.alpha.live()
			if C.has_method("render"): C.render()
			F.update(0.0166)
			if ball and left < 0 and (not ball.alive or not ball in C.projs): left = i
			if lit < 0: continue
			if left < 0: air = maxi(air, F.alpha.live() - alpha0)
			var n := i - lit
			if shots != "" and n in at:
				var was := root.get_camera_3d()
				if "seat" in views:   # Possess.cam_pose: where his eye really is
					P.zoom = 1.0; var ey: Vector3 = P.cam_pose(t); P._set_fade(t, 1.0); close.fov = 75 / 1.6; close.look_at_from_position(ey, q + Vector3(0, 1.5, 0)); close.current = true
					await shot(shots.path_join("%s_seat_%02d.png" % [id, n])); close.fov = 50
				var b := Vector3(ball.x, ball.y, ball.z); var v := Vector3(ball.vx, ball.vy, ball.vz).normalized(); var u := v.cross(Vector3.UP).normalized()
				if left < 0:
					if "chase" in views: close.look_at_from_position(b - v * 1.6 + u * 1.7 + Vector3(0, 0.5, 0), b - v * 0.4); close.current = true; await shot(shots.path_join("%s_chase_%02d.png" % [id, n]))
					if "close" in views: close.look_at_from_position(b - v * 2.4 + u * 0.25 + Vector3(0, 0.3, 0), b); close.current = true; await shot(shots.path_join("%s_close_%02d.png" % [id, n]))
				if "wide" in views:
					var m := Vector3((t.x + gx) / 2, t.muzzle_y - 0.5, (t.z + gz) / 2); var s := Vector3(gz - t.z, 0, t.x - gx).normalized()
					close.look_at_from_position(m + s * R * 0.85 + Vector3(0, 2.5, 0), m); close.current = true; await shot(shots.path_join("%s_wide_%02d.png" % [id, n]))
				if is_instance_valid(was): was.current = true
			if n > 150 or (shots != "" and n > at.max()): break
		if ball == null: why = "never fired"
		elif shots == "":
			if left < 0: why = "never landed"
			if not str(ball.trail).begins_with("hot_"): why = "no trail"
			if C._mesh_for(ball.kind).mmi.multimesh.mesh.get_surface_count() != 2: why = "no fire on it"
			if air < 8: why = "hardly any smoke (%d)" % air
			for i in 150: F.update(0.0166)
			if F.alpha.live() > alpha0 + 60: why = "its smoke stays"
		print("  %-12s flew %d steps, %d puffs of smoke  %s" % [id, left - lit, air, why if why else "ok"])
		if why: bad.append(id)
		P.fake_input = null
	P.exit(true)
	print("SHELL %s %s" % ["PASS" if bad.is_empty() else "FAIL", bad]); quit(1 if bad.size() else 0)
