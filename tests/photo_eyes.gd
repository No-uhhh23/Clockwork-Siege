extends SceneTree
## The photo mode opened while he looks through his own eyes: down the sights, through the scope, as an automaton, in a tower, on the castle. His hands, the scope and
## the see-through tower stay behind, his body stands there with the weapon, and all of it comes back.  (-- --out=DIR takes pictures: before, in the photo, after)
##   godot --headless --fixed-fps 60 --path . --script tests/photo_eyes.gd
var bad := 0
func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "BAD   ") + what); if not c: bad += 1
func fr(n: int) -> void:
	for i in n: await process_frame
func _init() -> void:
	var out := ""; var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7)
	await fr(1); var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true; await fr(5)
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies"); var P: Node = root.get_node("Possess"); var K: Node = root.get_node("Keep"); var U: Node = root.get_node("UI"); var S: Node = root.get_node("Save"); var A: Node = root.get_node("Arms"); var X: Node = G.photo
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	S.data.story = {"intro": 99}; S.data.unlocked = 12; S.data.capXp = 200000; S.settings().intros = false
	for k in A.ORDER: A.S().got[k] = 1; A.S().lv[k] = 30
	U.start_battle(0, null); for i in 400: if i < 20 or G._loading_up(): await process_frame
	for i in 3: W.plots[i].open = true; G.raise_tower(W.plots[i], ["yagura", "ozutsu", "heisha"][i], true)
	B.hold_first = false; await fr(20)
	var shot := func(n: String) -> void:
		if out == "": return
		root.disable_3d = false; await fr(2); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92); root.disable_3d = true
	var seats := [["bow", 3], ["gun", 2], ["longgun", 2], ["scope", 5], ["tower", 0], ["sniper", 0], ["keep", 0], ["auto", 0]]
	var n := 0
	for q in seats:
		n += 1
		if only != "" and not q[0] in only.split(","): continue
		var seat: String = q[0]; C.x = W.plots[0].x * 1.25; C.z = W.plots[0].z * 1.25; C.y = C.ground_y(C.x, C.z); await fr(3)
		if E.list.size() == 0: for i in 12: E.spawn("hitsuji", B.paths[0], 40.0 + i, 0.0, {"hp_mul": 50.0})
		match seat:
			"bow": C.arms.set_main(C, "bow", 3)
			"gun": C.arms.set_main(C, "gatling" if "gatling" in A.ORDER else "spear", 2)
			"longgun": C.arms.set_main(C, "spear", 2)
			"scope": C.arms.set_main(C, "spear", 5)
			"tower": P.enter(W.plots[1].tower)
			"sniper":
				var t: Variant = W.plots[0].tower; t.branch = "A"; P.enter(t); t.st.kind = "snipe"
			"keep":
				var Cs: Node = root.get_node("Castle"); Cs.set_stage(50); Cs.P.keep.tree = "gun"; Cs.P.keep.picks = {"gun": {"1": "a", "2": "a", "3": "a", "4": "a", "5": "a"}}; await fr(5); ok(K.enter(), "up in the keep"); K.rifle = true
			"auto":
				C.set_pilot("minigun", 3); await fr(20); ok(C.pilot != null, "in the automaton")
		await fr(10)
		if seat in ["tower", "sniper"]: P.fake_input = {"rmb": true, "lmb": false}
		Input.action_press("cap_aim"); await fr(90)
		var sc: Variant = C.gunfx.scope_layer; var body: bool = C.rig.g.visible; var vm: bool = C.arms.vm != null and C.arms.vm.visible; var scp: bool = sc != null and sc.visible; var fade: float = P.fade
		await shot.call("%d_%s_1eyes" % [n, seat]); U.open_pause(); await fr(5); X.open(); await fr(20); await shot.call("%d_%s_2a_open" % [n, seat])
		if seat in ["bow", "gun", "longgun", "scope"]: ok(vm and not body, seat + ": he looks through his own eyes"); if seat == "scope": ok(scp, "and through the scope")
		if seat == "tower" or seat == "sniper": ok(fade > 0.5, seat + ": the tower was see-through")
		ok(X.on and not (C.arms.vm != null and C.arms.vm.visible) and not (sc != null and sc.visible), seat + ": no hands, no scope in the picture"); if C.mode != "tower" and not K.active: ok(C.rig.g.visible, "his body stands there")
		if P.active and P.active.model.get("mat"): ok(float(P.active.model.mat.get_shader_parameter("fade")) == 0.0, "the tower is whole")
		if K.active: ok((K._hud == null or not K._hud.visible) and float(CastleView.HOLES_MAT.get_shader_parameter("cut_y")) > 999.0, "no sights, and the roof is whole")
		var at := Vector3(C.x, C.y, C.z); var tall := 1.1; if P.active: at = Vector3(P.active.x, W.height(P.active.x, P.active.z), P.active.z); tall = 3.5
		if K.active: at = Vector3(0, W.height(0, 0), 0); tall = 9.0
		var d := Vector3(sin(C.cam_yaw), 0, cos(C.cam_yaw)); X._at = at + Vector3(d.z, 0, -d.x) * tall * 3.0 + d * tall * 2.4 + Vector3.UP * tall * 1.5; var e := Basis.looking_at(at + Vector3.UP * tall - X._at).get_euler(); X._yaw = e.y; X._pitch = e.x; await fr(3)
		await shot.call("%d_%s_2photo" % [n, seat]); X.close(); await fr(2)
		ok(C.rig.g.visible == body and (C.arms.vm != null and C.arms.vm.visible) == vm and (sc != null and sc.visible) == scp, seat + ": all of it is back"); await shot.call("%d_%s_3back" % [n, seat])
		if P.active and P.active.model.get("mat"): ok(float(P.active.model.mat.get_shader_parameter("fade")) >= minf(1.0, fade * 1.25) - 0.01, "the tower is see-through again")
		U.close_pause(); Input.action_release("cap_aim"); P.fake_input = null; await fr(60)
		if P.active: P.exit("foot")
		if K.active: K.exit("foot")
		await fr(20); ok(C.rig.g.visible and not (C.arms.vm != null and C.arms.vm.visible), seat + ": and he lowers it as ever")
	print("PHOTO EYES ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(1 if bad else 0)
