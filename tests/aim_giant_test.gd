extends SceneTree
## A giant he aims at stands whole (Dec 30: in Boss Run it was gone whenever he aimed): each is drawn as in the game, without the see-through
## (shaders/ks_see_past.gdshaderinc) and not at all, and the share of its pixels that went is counted.
##   xvfb-run -a -s "-screen 0 640x360x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --resolution 640x360 --path . --script tests/aim_giant_test.gd -- --part=run|field [--out=DIR] [--only=karasu]
## run: the ten engines in Boss Run itself. field: giants in a realm's battle, then the castle's wall, and an automaton's sights.
var G: Node; var C: Node; var E: Node; var B: Node; var U: Node
var bad := []; var out := ""; var only := []
func fr(n: int) -> void: for i in n: await process_frame
func ok(c: bool, t: String) -> void:
	print("  ok   " if c else "  FAIL ", t)
	if not c: bad.append(t)
func until(f: Callable, w: String, n := 3000) -> void:
	for i in n:
		if f.call(): return
		await process_frame
	ok(false, "waited for " + w)
func snap() -> Image:
	RenderingServer.render_loop_enabled = true; await fr(2); await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image(); RenderingServer.render_loop_enabled = false; im.convert(Image.FORMAT_RGB8); return im
func far(a: PackedByteArray, b: PackedByteArray, i: int) -> int: return absi(a[i] - b[i]) + absi(a[i + 1] - b[i + 1]) + absi(a[i + 2] - b[i + 2])
## [its pixels, the share of them that is not drawn]
func gone(mats: Array, body: Node3D, tag: String) -> Array:
	paused = true; Engine.time_scale = 0.0
	var a := await snap(); var was := mats.map(func(m): return m.get_shader_parameter("clear_at"))
	for m in mats: m.set_shader_parameter("clear_at", Vector4.ZERO)
	var b := await snap(); var c: Image = null
	if body: body.visible = false; c = await snap(); body.visible = true
	for i in mats.size(): mats[i].set_shader_parameter("clear_at", was[i])
	paused = false; Engine.time_scale = 1.0
	if out != "": a.save_png("%s/%s_game.png" % [out, tag]); b.save_png("%s/%s_whole.png" % [out, tag])
	var da := a.get_data(); var db := b.get_data(); var dc := c.get_data() if c else PackedByteArray(); var n := 0; var miss := 0
	for i in range(0, da.size(), 3):
		if c and far(db, dc, i) < 60: continue
		n += 1
		if far(da, db, i) >= 40: miss += 1
	return [n, float(miss) / maxf(1.0, n)]
## he stands d m before it and looks at it; aim: down his bow
func face(e: Object, d: float, aim: bool) -> void:
	if aim: Input.action_press("cap_aim")
	for i in 36:
		if B.inst.is_empty(): break
		C.hp = C.hp_max; C.x = e.x + sin(e.yaw) * d; C.z = e.z + cos(e.yaw) * d; C.y = C.ground_y(C.x, C.z); C.cam_yaw = e.yaw + PI; C.cam_pitch = 0.12
		e.stun_t = 9.0; await fr(1)
func look(e: Object) -> void:
	var body: Node3D = null
	for q in B.inst.values() if B.inst is Dictionary else B.inst: body = q.root if q is Dictionary else q
	for d in [6.0, 14.0]:
		await face(e, d, true); var r := await gone(B._pmat.values(), body, "%s%s_%d" % [e.id, "_pilot" if C.pilot else "", d])
		ok((C.pa.aimK if C.pilot else C.arms.aimK) > 0.9 and r[0] > 1500 and r[1] < 0.02, "%s aimed at from %d m: %d pixels, %.1f%% gone" % [e.id, d, r[0], r[1] * 100.0])
	Input.action_release("cap_aim")
func bow() -> void: C.look_from_gear = false; C.arms.si["bow"] = 1; C.arms.set_main(C, "bow", 1)
func _init() -> void:
	await process_frame
	var part := "run"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out="); DirAccess.make_dir_recursive_absolute(out)
		if a.begins_with("--part="): part = a.trim_prefix("--part=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=").split(",")
	var S := root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.data.unlocked = 5; S.settings().tips = false; S.settings().intros = false
	S.data.maps[root.get_node("Waves").MAPS[0].id] = {"won": true, "best": 50, "stars": 1}
	RenderingServer.render_loop_enabled = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); C = root.get_node("Captain"); E = root.get_node("Enemies"); B = root.get_node("Bosses"); U = root.get_node("UI")
	await until(func(): return G.state == "title" and not G._loading_up(), "the title")
	await call("t_" + part)
	print("AIM GIANT PASS" if bad.is_empty() else "AIM GIANT FAIL (%d)" % bad.size()); quit(bad.size())
func t_run() -> void:
	U.title(); await fr(3)
	for b in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text == "Boss Run" or b.find_children("*", "Label", true, false).any(func(l): return l.text == "Boss Run")): b.pressed.emit(); break
	var Net: GDScript = load("res://scripts/net/ks_net.gd")
	await until(func(): return Net.rival != null and Net.rival.on, "the run")
	var M: Node = Net.rival
	for k in M.ORDER.size():
		M.breath = 0.05; await until(func(): return M.foe != null, "an engine"); var e: Object = M.foe; bow(); await fr(10)
		if only.is_empty() or e.id in only: await look(e)
		E.damage(e, 1e15, "true", C.src); await fr(5)
		if e.alive: E.kill(e, C.src, {})
		if k == M.ORDER.size() - 1: break
		await until(func(): return U.choice_open, "the cards"); U._choice_pick.call(0); await fr(10)
func t_field() -> void:
	G.dev_enter(1); await fr(60); G.dev.close(); await fr(20)
	var P := root.get_node("Possess")
	if P.active: P.exit("foot")
	bow()
	for id in ["nio", "daidara", "kikkosha", "raijin"]:
		if not only.is_empty() and not id in only: continue
		var p: Object = root.get_node("Battle").paths[0]
		var e: Object = E.spawn(id, p, p.L * 0.5, 0.0, {"hp_mul": 40.0, "spd_mul": 0.001}); await fr(6)
		await look(e); E.kill(e); await fr(90)
	if only.is_empty() or "pilot" in only: await pilot(P)
	# the castle's wall and roofs, aimed at from close by
	var Ca := root.get_node("Castle"); Input.action_press("cap_aim")
	for i in 40: C.x = Ca.outer_r() + 3.0; C.z = 0.0; C.y = C.ground_y(C.x, 0.0); C.cam_yaw = -PI / 2; C.cam_pitch = 0.25; await fr(1)
	var r := await gone([load("res://shaders/ks_castle_holes.tres"), load("res://shaders/ks_castle_piece.tres")], null, "castle")
	ok(C.arms.aimK > 0.9 and r[1] < 0.005, "the castle aimed at from its foot: %.2f%% of the picture gone" % (r[1] * 100.0)); Input.action_release("cap_aim")

## the same down the sights of the automaton he drives
func pilot(P: Node) -> void:
	var pl: Variant = root.get_node("World").plots[0]; pl.open = true
	P.enter(G.raise_tower(pl, "heisha", true)); await fr(30); C.set_pilot("bow", 2); await fr(10)
	var p: Object = root.get_node("Battle").paths[0]
	var e: Object = E.spawn("raijin", p, p.L * 0.5, 0.0, {"hp_mul": 40.0, "spd_mul": 0.001}); await fr(6)
	await look(e); E.kill(e); await fr(60)
	if P.active: P.exit("foot")
	await fr(20); bow()
