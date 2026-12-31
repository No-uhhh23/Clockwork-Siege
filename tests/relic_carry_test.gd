extends SceneTree
## The relic he carries home (Dec 30: "flashing violently in and out of view"): on every drawn frame it and its light are there, it stands still in
## the view and turns evenly, on foot, turning fast, aiming and in between, also when the battle steps at 30 Hz under a 60 Hz picture.
##   godot --headless --fixed-fps 60 --path . --script tests/relic_carry_test.gd        (pictures: xvfb-run ... --rendering-driver vulkan ... -- --out=DIR [--id=bell] [--map=1])
var fails := 0; var out := ""; var id := ""; var realm := 0; var C: Node; var L: Node; var F: Node
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true; root.disable_3d = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9); RenderingServer.render_loop_enabled = false; root.disable_3d = true
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--id="): id = a.substr(5)
		if a.begins_with("--map="): realm = int(a.substr(6)) - 1
	root.size = Vector2i(1280, 720)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	if out != "": RenderingServer.render_loop_enabled = false; root.disable_3d = true; DirAccess.make_dir_recursive_absolute(out)
	var G := root.get_node("Game"); C = root.get_node("Captain"); L = root.get_node("Loot"); F = root.get_node("FX"); var Cs := root.get_node("Castle")
	for i in 10: await process_frame
	G.dev_enter(realm)
	for i in 30: await process_frame
	C.x = 0.0; C.z = Cs.wall_r() + 16.0; C.y = C.ground_y(C.x, C.z); C.cam_yaw = 0.6; C.yaw = 0.6
	L.drop_relic(C.x + 5.0, C.z, id if id != "" else str(L.RELIC_BY.keys()[0]))
	for i in 20: await process_frame
	await shot("lying")
	L.pick_relic(L.relics[0])
	for i in 60: await process_frame
	await _look("standing", func(_i): pass)
	await _look("turning", func(_i): C.cam_yaw += 0.05)
	await _look("running", func(_i): Input.action_press("cap_forward"))
	Input.action_release("cap_forward")
	C.cam_yaw = 0.6
	await _look("looking up", func(i): C.cam_pitch = minf(0.9, i * 0.05))
	C.cam_pitch = 0.05
	C.arms.set_main(C, "bow", 3); Input.action_press("cap_aim"); C.player_input = true   # (twin miniguns, first person)
	for i in 40: await process_frame
	await _look("aiming", func(_i): pass)
	await _look("aiming, turning", func(_i): C.cam_yaw += 0.05)
	await _look("aiming, looking up", func(_i): C.cam_pitch = 0.7)
	await _look("aiming, running", func(_i): C.cam_pitch = 0.05; Input.action_press("cap_back"))
	Input.action_release("cap_back")
	ok(C.arms.aimK > 0.9, "he really aims")
	Input.action_release("cap_aim")
	for i in 60: await process_frame
	await _over_head()
	C.set_pilot("minigun")   # as an automaton, and aiming its gun
	for i in 40: await process_frame
	await _look("automaton", func(_i): pass)
	Input.action_press("cap_aim")
	for i in 60: await process_frame
	await _look("automaton aiming", func(_i): pass, true)
	Input.action_release("cap_aim"); C.set_pilot("")
	for i in 60: await process_frame
	if "carry" in L:   # inside a tower it is put away, and it comes out with him
		var T := root.get_node("Towers"); var W := root.get_node("World"); var pl: Variant = null
		for q in W.plots: if q.get("tower") == null: pl = q; break
		var t: Variant = T.build(pl, root.get_node("Possess").form_path("yagura"))
		if t != null:
			C.enter_tower(t, true)
			for i in 60: await process_frame
			ok(C.mode != "tower" or not L.carry.visible, "inside a tower it is put away (%s)" % C.mode); C.leave_tower(true)
			for i in 90: await process_frame
			ok(L.carry.lit(), "out again it is back")
		else: ok(false, "no tower to try")
	L.drop_carried()
	ok(L.relics.size() == 1 and L.carried() == null, "going down he drops it")
	# leaving for the title with a relic in hand (a script error here stopped the game: his body is gone a frame before the relic)
	if L.relics.size(): L.pick_relic(L.relics[0])
	for i in 10: await process_frame
	ok(L.carried() != null, "he carries it again")
	G.to_title()
	for i in 20: await process_frame
	ok(C.rig == null or L.carried() == null or not L.carry.visible, "at the title no relic hangs in the air")
	G.dev_enter(1)
	for i in 40: await process_frame
	L.drop_relic(C.x + 1.0, C.z, str(L.RELIC_BY.keys()[1]))
	for i in 30: await process_frame
	ok(L.carried() != null and L.carry.lit(), "and in the next battle he carries one as before")
	print("RELIC CARRY ", "PASS" if fails == 0 else "FAIL"); quit(fails)

## right above his head in every look, clear of his hat and banner, and never on the crosshair, wherever he looks
func _over_head() -> void:
	if not "carry" in L: return
	C.set_process(true)
	for t in [2, 3, 4, 6, 7, 9, 10, 11, 12, 0, 1, 5, 8]:
		C._look_key = "t%d" % t; C.rig.load_look(C.stage, C.arms.weapon_id(), "looks", C._look_key); if C._root: C._root.add_child(C.rig.root)
		C.cam_pitch = -0.1; C.cam_yaw = 0.6 + PI * 0.25 * t
		for i in 50: await process_frame
		var nk: Vector3 = C.rig.skel.global_transform * C.rig.skel.get_bone_global_pose(C.rig.bi.neck).origin
		var p: Vector3 = L.carry.global_position; var r: float = 0.42
		var top := 0.0
		for m in C.rig.root.find_children("*", "MeshInstance3D", true, false): if m.name in ["head", "banner"]: top = maxf(top, m.get_aabb().end.y * C.rig.scl)
		ok(Vector2(p.x - nk.x, p.z - nk.z).length() < 0.12, "look %d: %.0f cm beside the middle of his head" % [t, Vector2(p.x - nk.x, p.z - nk.z).length() * 100.0])
		ok(p.y - r > C.y + top and p.y - r < C.y + top + 0.4, "look %d: %.0f cm above his hat and banner" % [t, (p.y - r - C.y - top) * 100.0])
		if t in [0, 1, 5, 8, 11]: await shot("look%d" % t)
	for t in [0, 8]: await _pitches(t)
	C.cam_pitch = 0.05

func _pitches(t: int) -> void:
	C._look_key = "t%d" % t; C.rig.load_look(C.stage, C.arms.weapon_id(), "looks", C._look_key); C._root.add_child(C.rig.root)
	var H := root.get_visible_rect().size.y; var worst := INF; var wp := 0.0
	for k in 70:
		C.cam_pitch = -0.6 + k * 0.025
		for i in 12: await process_frame
		var cam: Camera3D = C.camera; var q := cam.unproject_position(L.carry.global_position)
		var px: float = H * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) / cam.global_position.distance_to(L.carry.global_position) * L.carry.scale.x * L.carry._r
		var gap := q.distance_to(root.get_visible_rect().size * 0.5) - px   # (the relic itself; its ring is thin light)
		if gap < worst: worst = gap; wp = C.cam_pitch
		if k in [4, 20, 34, 40, 46, 52]: await shot("look%d_pitch%d" % [t, k])
	ok(worst > 25.0, "look %d: its edge stays %.0f px of 1080 from the crosshair at the least (looking %.2f)" % [t, worst * 1080.0 / H, wp])

func _yaw(n: Node3D) -> float: return ((n.pivot if "pivot" in n else n) as Node3D).global_rotation.y - C.cam_yaw   # as he sees it

func _look(what: String, each: Callable, own := false) -> void:
	var n := 90; var dark := 0; var gone := 0; var jump := 0.0; var turn := 0.0; var last := Vector2.INF; var ly := 0.0; var hop := 0.0; var lh := INF; var fall := 0.0; var cy := INF
	for i in n + 20:
		each.call(i)
		await process_frame
		var nd: Node3D = L._carry_node if "_carry_node" in L else L.carry
		if i < 20 or nd == null: continue
		var cam: Camera3D = C.camera
		if not "carry" in L: dark += int(F.imm.shown == 0)
		else: dark += int(not L.carry.lit())
		gone += int(not nd.is_visible_in_tree() or cam.is_position_behind(nd.global_position) or not root.get_visible_rect().has_point(cam.unproject_position(nd.global_position)))
		var p := cam.unproject_position(nd.global_position)
		if not own and C.arms.aimK < 0.5 and C.cam_pitch < 0.4:   # beside him: where it is from him, as the view is turned (1 = 1 cm); its height by itself, softer than his own steps
			var d := (nd.global_position - Vector3(C.x, 0.0, C.z)).rotated(Vector3.UP, -C.cam_yaw) * 100.0
			hop = maxf(hop, absf(d.y - lh)) if lh != INF else 0.0; lh = d.y; fall = maxf(fall, absf(C.y - cy) * 100.0) if cy != INF else 0.0; cy = C.y; p = Vector2(d.x, d.z)
		if last != Vector2.INF: jump = maxf(jump, p.distance_to(last)); turn = maxf(turn, absf(wrapf(_yaw(nd) - ly, -PI, PI)))
		last = p; ly = _yaw(nd)
	if gone or jump >= 2.0: print("    ", what, ": mode ", C.mode, " alive ", C.alive(), " ctl ", C.ctl, " aimK ", C.arms.aimK, " show ", root.get_node("Cam").show != null, " cam ", root.get_node("Cam").mode, " fly ", root.get_node("Cam").fly != null, " cine ", root.get_node("Game").cine.on, " put away ", L.carry._k if "carry" in L else 0, " at ", Vector3(C.x, C.y, C.z), " eye ", C.camera.global_position, " paused ", paused, " ui ", root.get_node("UI").mode)
	ok(dark == 0, "%s: its light is there on every frame (missing on %d of %d)" % [what, dark, n])
	ok(gone == 0, "%s: in view on every frame (missing on %d of %d)" % [what, gone, n])
	ok(jump < 2.0, "%s: moves at most %.1f px or cm between two frames" % [what, jump])
	ok(hop < maxf(8.0, fall), "%s: rises or drops at most %.1f cm between two frames (he himself %.1f)" % [what, hop, fall])
	ok(turn < 0.06, "%s: turns at most %.3f rad a frame" % [what, turn])
	await shot(what.replace(", ", "_").replace(" ", "_"))
