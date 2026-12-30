extends SceneTree
## Real keys and a real mouse (xdotool, in a window of its own under Xvfb): the hops a player makes. Castle and out, build with E,
## climb in, fire, look round, hop on, step out, the menus. Nothing is called directly, so routing, focus and mouse capture are tested too.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --path . --script tests/play_input.gd [-- --shots=/tmp/x] [--only=castle,towers,...]
## Needs xdotool. Prints ok / FAIL a line and INPUT PASS / FAIL.

var C: Node; var G: Node; var P: Node; var B: Node; var K: Node; var H: Node; var U: Node; var Cb: Node; var W: Node
var fails := 0
var shots := ""
var only: Array = []
var realm := 1

func xd(args: Array) -> void: OS.execute("xdotool", PackedStringArray(args))
func fr(n := 3) -> void: for i in n: await process_frame
func secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await process_frame
func key(k: String, hold := 0.07) -> void:
	xd(["keydown", k]); await secs(hold); await fr(2); xd(["keyup", k]); await fr(3)
func btn(n: int, hold := 0.07) -> void:
	xd(["mousedown", str(n)]); await secs(hold); await fr(2); xd(["mouseup", str(n)]); await fr(3)
func move(dx: int, dy := 0) -> void:
	for i in 5: xd(["mousemove_relative", "--", str(dx / 5), str(dy / 5)]); await fr(1)
	await fr(3)
func ok(c: bool, what: String) -> bool:
	print("  ok   " if c else "  FAIL ", what, "" if c else "   [" + st() + "]")
	if not c: fails += 1
	return c
func st() -> String:
	return "cap %s ctl %s cmd %s (%.1f,%.1f) | poss %s | cam %s | mouse %d | ui %s choice %s sel %s | paused %s | keep %s" % [C.mode, C.ctl, C.cmd != null, C.x, C.z,
		P.active.form if P.active else "-", K.mode, Input.mouse_mode, U.mode, U.choice_open, str(H.sel).left(24), paused, root.get_node("Keep").active]
func shot(n: String) -> void:
	if shots == "": return
	RenderingServer.render_loop_enabled = true
	await fr(4)
	root.get_texture().get_image().save_jpg(shots.path_join(n + ".jpg"), 0.85)
	RenderingServer.render_loop_enabled = false
func want(n: String) -> bool: return only.is_empty() or n in only
func look_yaw() -> float:
	var f := -root.get_camera_3d().global_basis.z
	return atan2(f.x, f.z)
## does the mouse turn the view now?
func turns() -> bool:
	var a := look_yaw(); await move(150); await fr(2)
	var d := absf(angle_difference(a, look_yaw())); await move(-150)
	return d > 0.05
## stand him somewhere on foot, looking at a point (the only thing set by hand: where he stands)
func stand(x: float, z: float, lx: float, lz: float) -> void:
	C.x = x; C.z = z; C.y = C.ground_y(x, z); C.mvx = 0; C.mvz = 0; C.kbx = 0; C.kbz = 0
	C.cam_yaw = atan2(lx - x, lz - z); C.yaw = C.cam_yaw; C.cam_pitch = -0.2
	await fr(6)
func beside(o, d := 6.0) -> void:
	var r := Vector2(o.x, o.z); var p := r - r.normalized() * d
	await stand(p.x, p.y, o.x, o.z)
## turn the tower's view until the crosshair is on o (as a player does)
func aim_from_tower(o) -> void:
	for i in 6:
		var c: Vector3 = root.get_camera_3d().global_position
		P.yaw = atan2(o.x - c.x, o.z - c.z); P.pitch = 0.0; await fr(3)
func pick(n: int) -> void:   # a card: its number key
	await secs(0.6); await key(str(n)); await secs(0.3)   # (a tower's cards wait for the view)

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8); DirAccess.make_dir_recursive_absolute(shots)
		if a.begins_with("--realm="): realm = int(a.substr(8))
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	C = root.get_node("Captain"); G = root.get_node("Game"); P = root.get_node("Possess"); B = root.get_node("Battle"); K = root.get_node("Cam")
	H = root.get_node("Hud"); U = root.get_node("UI"); Cb = root.get_node("Combat"); W = root.get_node("World")
	await fr(20)
	var Sv: Node = root.get_node("Save")
	Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}
	Sv.settings().hints = false; Sv.settings().tips = false
	G.start_battle(0)
	await fr(20)
	if G.story.on: G.story.finish()
	await fr(10)
	xd(["search", "--name", "Clockwork", "windowfocus"]); xd(["mousemove", "640", "360"]); await fr(5)
	Engine.max_fps = 60; RenderingServer.render_loop_enabled = false   # only the pictures are drawn: the rest runs at full speed
	B.rights = 9; root.get_node("Loot").gold = 1e6; B.between_t = 9999.0
	for pl in W.plots: pl.open = true
	B.rights = 9
	print("start: ", st(), " fps ", Engine.get_frames_per_second())
	for n in ["castle", "towers", "barracks", "menus", "restart", "late", "fight"]:
		if want(n):
			print(n); await call("t_" + n)
	print("INPUT PASS" if fails == 0 else "INPUT FAIL (%d)" % fails)
	quit(1 if fails else 0)

func rad() -> float: return Vector2(C.x, C.z).length()

func t_castle() -> void:
	var Cs: Node = root.get_node("Castle"); var wr: float = Cs.wall_r()
	ok(C.ctl, "starts on foot"); ok(await turns(), "the mouse turns the view")
	await stand(1.0, wr + 9, 0, 0)
	xd(["keydown", "w"]); await secs(1.6)
	ok(rad() < wr + 1.5, "W runs him up to the wall")
	C.cam_yaw += PI / 2; await secs(0.5)   # turned along the wall, still running
	var v := Vector2(C.mvx, C.mvz).length()
	ok(v > 0.7 * C.speed, "along the wall he runs at %.1f of %.1f m/s" % [v, C.speed])
	await stand(0.0, wr + 3, 0, 0)
	ok(H.foot.prompt.text.contains("Enter the castle"), "a prompt says E enters")
	await shot("castle_prompt")
	await key("e"); await secs(0.8)
	ok(C.in_castle() and not C.ctl, "E with W held: in, and he stays in")
	xd(["keyup", "w"]); await secs(0.4)
	ok(H.panel.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the castle menu is open, the mouse free"); await shot("castle_menu")
	var up: Control = H.ui_el("castup")
	if ok(up != null, "the Castle upgrades button is there"):
		var c: Vector2 = up.get_global_transform_with_canvas() * (up.size / 2); var k: Vector2 = Vector2(root.size) / root.get_visible_rect().size
		xd(["mousemove", str(int(c.x * k.x)), str(int(c.y * k.y))]); await fr(4); await btn(1); await secs(0.3)
		ok(U.mode == "castle", "a click opens Castle Upgrades"); await key("Escape"); await secs(0.2)
		ok(C.in_castle() and U.mode == "none", "Esc closes it, still in the castle")
	await key("e"); await secs(0.4)
	ok(C.ctl and rad() > wr + 1 and P.active == null, "E: straight back out"); ok(await turns(), "and the mouse turns the view")
	for kk in ["q", "Escape", "f"]:
		await stand(0.0, wr + 2, 0, 0); await key("f" if kk == "f" else "e"); await secs(0.2)
		ok(C.in_castle(), "in again"); await key(kk); await secs(0.2); ok(C.ctl and not paused, kk + " leaves"); ok(await turns(), "view turns")
	await key("Tab"); await secs(0.2); ok(C.ctl and K.mode == "external", "Tab does nothing: there is no overview")

func t_towers() -> void:
	var names := {1: "heisha", 2: "onmyo", 3: "yagura"}
	var pls: Array = W.plots
	# the nearest pair of plots within a leap for the hop
	var a0 = pls[0]; var b0 = null
	for i in pls.size():
		for j in pls.size():
			if i == j or b0 != null: continue
			if Vector2(pls[i].x - pls[j].x, pls[i].z - pls[j].z).length() < C.hop_range: a0 = pls[i]; b0 = pls[j]
	ok(b0 != null, "two plots within a leap (%.0f m)" % C.hop_range)
	await beside(a0); ok(H.foot.prompt.text.contains("Build a tower"), "a prompt says E builds")
	await key("e"); ok(U.choice_open, "E at a plot opens the tower cards"); await shot("build_cards"); await pick(3)
	ok(a0.tower != null and a0.tower.form == names[3], "a gun tower stands"); ok(C.ctl and await turns(), "back on foot, view turns")
	if b0 != null: await beside(b0); await key("e"); await pick(2); ok(b0.tower != null, "a second one beside it")
	# on foot he must stand next to a tower: from further off nothing offers it, and neither E nor its number takes him in
	var num: int = W.plots.find(a0) + 1
	for d in [30.0, 20.0, 12.0, 8.0]:
		await beside(a0, d)
		if G.near_plot() != null: continue   # (another plot there: E builds)
		ok(not H.foot.prompt.text.contains("Climb in"), "%.0f m off: no prompt to climb in" % d)
		if C.interact_what().kind == "":   # (not the castle's wall)
			await key("e"); await secs(0.3); ok(P.active == null and C.mode != "tower" and C.ctl, "%.0f m off: E does not take him in" % d)
		if num <= 9: await key(str(num)); await secs(0.3); ok(P.active == null and C.mode != "tower" and C.ctl, "%.0f m off: nor does its number" % d)
	await beside(a0, 8.0)
	if G.near_plot() == null: ok(G.u_tower() == a0.tower and H.foot.prompt.text.contains("U"), "8 m off: U still opens its menu, and the prompt says so")
	await beside(a0, 12.0); ok(C.interact_target(C.hop_range) == a0.tower, "12 m off: G and T still reach it")
	for pl in [a0, b0]:
		if pl == null or pl.tower == null: continue
		await beside(pl); await key("e"); await secs(0.35)
		ok(P.active == pl.tower, "E climbs into %s" % pl.tower.form); ok(await turns(), "view turns inside")
		P.pitch = -0.12
		var n := 0; var seen := {}
		xd(["mousedown", "1"]); await fr(3); var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 2500:
			await fr(1)
			for p in Cb.projs: if p.src == pl.tower and not seen.has(p): seen[p] = 1; n += 1
			if n == 2: await shot("fire_" + pl.tower.form); n += 1
		xd(["mouseup", "1"]); await fr(3)
		ok(n > 1, "%s: holding LMB fires shots (%d seen)" % [pl.tower.form, n])
		if pl == a0 and b0 != null:   # hop on
			await aim_from_tower(b0); await fr(4)
			await key("e"); await secs(0.35); ok(P.active == b0.tower and C.mode == "tower" and C.in_tower == b0.tower, "E hops to the tower in view"); ok(await turns(), "view turns there")
		var y0: float = P.yaw
		await key("q"); await secs(0.4)
		ok(P.active == null and C.ctl and C.mode != "tower", "Q hops out"); ok(absf(angle_difference(y0, C.cam_yaw)) < 0.1, "still looking the same way"); ok(await turns(), "view turns at once")
		var x0 := Vector2(C.x, C.z); xd(["keydown", "w"]); await secs(0.7); xd(["keyup", "w"]); ok(Vector2(C.x, C.z).distance_to(x0) > 2.5, "and W runs"); await fr(3)
	# E out: looking at nothing
	await beside(a0); await key("e"); await secs(0.3); P.pitch = 1.2; await fr(4); await key("e"); await secs(0.3)
	ok(P.active == null and C.ctl, "E with nothing in view hops out"); ok(await turns(), "view turns")

func t_barracks() -> void:
	var a = null; var b = null
	for i in W.plots.size():
		for j in W.plots.size():
			if i != j and b == null and Vector2(W.plots[i].x - W.plots[j].x, W.plots[i].z - W.plots[j].z).length() < C.hop_range: a = W.plots[i]; b = W.plots[j]
	for q in [[a, 3], [b, 1]]:
		if q[0].tower and q[0].tower.branch != ("A" if q[1] == 1 else "C"): q[0].tower.destroy(); q[0].tower.form = null; root.get_node("Towers").list.erase(q[0].tower); q[0].tower = null
		if q[0].tower == null: await beside(q[0]); await key("e"); await pick(q[1])
	await secs(1.0)
	var T = a.tower; var Bk = b.tower
	await beside(a); await key("e"); await secs(0.3); ok(P.active == T, "in the gun tower")
	await aim_from_tower(b); await fr(4); await key("e"); await secs(0.4)
	ok(P.active == Bk and C.cmd == Bk and C.ctl, "tower to barracks: leading its squad"); ok(await turns(), "view turns"); await shot("squad")
	var x0 := Vector2(C.x, C.z); xd(["keydown", "w"]); await secs(0.8); xd(["keyup", "w"]); ok(Vector2(C.x, C.z).distance_to(x0) > 2, "he runs with them")
	await btn(1); ok(C.act != null, "LMB strikes"); await secs(0.6)
	await stand(b.x + (a.x - b.x) * 0.35, b.z + (a.z - b.z) * 0.35, a.x, a.z)
	if Vector2(C.x - a.x, C.z - a.z).length() > 9.0: ok(C.interact_what().get("t") != a.tower and not P.in_leap(T), "with a squad too: not from afar")
	await beside(a); await key("e"); await secs(0.4)
	ok(P.active == T and C.cmd == null and C.pilot == null and not C.rig.g.visible, "barracks to tower (pilot %s, body shown %s)" % [C.pilot != null, C.rig.g.visible]); ok(await turns(), "view turns")
	await aim_from_tower(b); await fr(4); await key("e"); await secs(0.4); ok(C.cmd == Bk, "and back")
	await key("q"); await secs(0.4); ok(P.active == null and C.cmd == null and C.ctl and C.pilot == null, "Q: out into the fight"); ok(await turns(), "view turns")
	await stand(0, root.get_node("Castle").wall_r() + 2.5, 0, 0); await key("e"); await secs(0.3); ok(C.in_castle(), "into the castle")
	var n: int = W.plots.find(a) + 1
	await key(str(n)); await secs(0.6); ok(H.sel == T and H.panel.visible, "a number picks that tower there"); await shot("castle_tower")
	await key("e"); await secs(0.5); ok(P.active == T or C.chase or C.ctl, "E goes to it"); await secs(3.0); ok(P.active == T, "and he is in it"); ok(await turns(), "view turns")
	P.yaw = atan2(-a.x, -a.z); P.pitch = 0.05; await fr(4)
	if P.castle_in_leap(): await key("e"); await secs(0.4); ok(C.in_castle(), "tower to castle"); await key("e"); await secs(0.3)
	else: await key("q"); await secs(0.3)
	ok(C.ctl and P.active == null, "out again"); ok(await turns(), "view turns")

## Backspace in a tower: asks, No keeps everything, Yes leads to the paths, and he sits in the new tower
func t_restart() -> void:
	var L: Node = root.get_node("Loot"); var pl = W.plots[0]
	if pl.tower == null: await beside(pl); await key("e"); await pick(3)
	await beside(pl); await key("e"); await secs(0.4); var t = pl.tower
	ok(P.active == t, "in the tower"); await shot("restart_card")
	for i in 6: await key("g"); await fr(3)
	ok(t.enh >= 6, "six upgrades (G)")
	var e0: int = t.enh; var g0: float = L.gold; var back: float = t.reset_value().gold; t.kills = 77
	await key("BackSpace"); await secs(0.3); ok(U.choice_open and paused, "Backspace asks, the game waits"); await shot("restart_ask")
	await key("BackSpace"); await key("1"); await key("Return"); await key("space"); await secs(0.3)
	ok(U.choice_open and pl.tower == t and t.enh == e0, "Backspace again, 1, Enter or Space say nothing")
	await key("Escape"); await secs(0.4)
	ok(not U.choice_open and not paused and P.active == t and t.enh == e0 and L.gold == g0, "Esc: all as before, still in it"); ok(await turns(), "view turns")
	await key("y"); await secs(0.2); ok(pl.tower == t and not U.choice_open, "Y alone does nothing")
	await key("BackSpace"); await secs(0.3); await key("y"); await secs(0.5); ok(U.choice_open and pl.tower == t, "Y: the paths to choose from"); await shot("restart_paths")
	await key("Escape"); await secs(0.4); ok(pl.tower == t and P.active == t and not paused, "Esc there: nothing lost either"); ok(await turns(), "view turns")
	await key("BackSpace"); await secs(0.3); await key("y"); await secs(0.5); await pick(1); await secs(1.5)
	ok(pl.tower != t and pl.tower.enh == 0 and pl.tower.kills == 0, "a path picked: a new tower")
	ok(L.gold >= g0 + back - 1.0, "half its gold is back (%d)" % back)
	ok(P.active == pl.tower and C.ctl != null and not paused, "and he is in it"); await shot("restart_new"); ok(await turns(), "view turns")
	if P.active and P.active.branch == "A":   # leading a squad it works too
		var a = pl.tower
		await key("BackSpace"); await secs(0.3); await key("y"); await secs(0.5); await pick(2); await secs(1.5)
		ok(pl.tower != a and P.active == pl.tower, "from the head of a squad too (%s)" % pl.tower.form); ok(await turns(), "view turns")
	await key("q"); await secs(0.4); ok(P.active == null and C.ctl, "Q: out")
	var n = pl.tower; await key("BackSpace"); await secs(0.2); ok(pl.tower == n and not U.choice_open, "on foot Backspace does nothing")
	await beside(pl); await key("u"); await secs(0.3); await key("u"); await secs(0.2)

func t_menus() -> void:
	await stand(0, 40, 0, 80); await key("u"); await secs(0.3); ok(U.mode == "inventory", "U in the open: Upgrades & Gear")
	await key("u"); await secs(0.2); ok(U.mode == "none" and not paused and C.ctl, "U closes it"); ok(await turns(), "view turns")
	if W.plots[0].tower == null: await beside(W.plots[0]); await key("e"); await pick(3)
	await beside(W.plots[0]); await key("u"); await secs(0.3); ok(U.mode in ["towermenu", "choice"], "U beside a tower: that tower's menu"); await shot("u_tower")
	var ut: Variant = W.plots[0].tower
	if U.mode == "towermenu":
		var e0: int = ut.enh; var m0: String = ut.mode
		await key("g"); await secs(0.2); ok(ut.enh == e0 + 1 and U.mode == "towermenu", "G in it: one level up")
		await key("t"); await secs(0.2); ok(ut.mode != m0, "T: aims at others")
	await key("u"); await secs(0.2); ok(U.mode == "none" and not paused, "U closes it"); ok(await turns(), "view turns")
	await stand(0.0, root.get_node("Castle").wall_r() + 2, 0, 0); await key("e"); await secs(0.3)
	var g0: int = ut.enh; await key("g"); await secs(0.2); ok(C.in_castle() and ut.enh == g0 + 1, "G in the castle: every tower one level up")
	await key("e"); await secs(0.3); ok(C.ctl, "and out")
	for q in [["o", "castle"], ["i", "weapons"]]:
		await key(q[0]); await secs(0.2); ok(U.mode == q[1], q[0] + " opens " + q[1]); await key(q[0]); await secs(0.2); ok(U.mode == "none", "and closes it"); ok(await turns(), "view turns")
	await key("Escape"); ok(U.mode == "pause", "Esc pauses"); await key("Escape"); ok(U.mode == "none" and await turns(), "and resumes, view turns")
	await key("p"); ok(G.speed == 2, "P: game speed"); await key("p"); await key("p"); ok(G.speed == 1, "and round again")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await fr(3); ok(await turns(), "a lost mouse comes back by itself")

## a grown castle (developer mode): the menu's view must hold it whole, and he must get in and out through its outer works too
func t_late() -> void:
	for stg in [20, 45]:
		G.dev_enter(4); await fr(10); G.dev.act("stg", ["=%d" % stg]); await secs(1.0)
		if U.choice_open: await key("Escape")
		var wr: float = root.get_node("Castle").wall_r()
		await stand(0, wr + 14, 0, 0); xd(["keydown", "w"]); await secs(2.0); xd(["keyup", "w"]); await fr(3)
		ok(rad() < wr + 5.0, "stage %d: he reaches the wall (%.1f, wall %.1f)" % [stg, rad(), wr])
		await key("e"); await secs(0.8); ok(C.in_castle(), "and enters"); await shot("castle_%d" % stg)
		await key("e"); await secs(0.4); ok(C.ctl and P.active == null, "and leaves"); ok(await turns(), "view turns"); await shot("out_%d" % stg)

## a real fight by hand: Enter calls the wave, he runs to the foes, cuts, dodges, jumps, throws, blocks, changes weapon (Z)
func t_fight() -> void:
	if realm > 1: G.dev_enter(realm - 1); await fr(20)
	if U.choice_open: await key("Escape")
	var Ar: Node = root.get_node("Arms"); Ar.S()
	for l in ["blade", "hammer", "axe", "bow", "spear"]: root.get_node("Save").data.arms.got[l] = 1
	B.between_t = 9999.0
	await secs(1.5)   # the opening's last fade
	await key("Return"); await secs(0.5); ok(B.state == "wave", "Enter calls the wave")
	var E: Node = root.get_node("Enemies"); var k0: int = B.stats.kills; var t0 := Time.get_ticks_msec(); var n := 0; var cuts := 0; var arms := {}
	var tries := 0; var hops := 0; var jumps := 0; var held := 0; var px := Vector2.ZERO
	xd(["keydown", "w"])
	while Time.get_ticks_msec() - t0 < 70000 and B.active:
		n += 1
		if U.choice_open: xd(["keyup", "w"]); await shot("choice_%d" % n); await key("1"); await secs(0.3); xd(["keydown", "w"])   # (a card came up: pick the first)
		var tg = null; var bd := 1e9
		for e in E.list:
			var d: float = Vector2(e.x - C.x, e.z - C.z).length() + Vector2(e.x, e.z).length() * 0.5
			if e.alive and d < bd: bd = d; tg = e
		if tg and C.ctl and C.mode == "idle":   # the mouse brings the view round to it (0.0022 rad a pixel)
			var off := angle_difference(C.cam_yaw, atan2(tg.x - C.x, tg.z - C.z)); xd(["mousemove_relative", "--", str(int(clampf(-off / 0.0022, -500, 500))), "0"]); await fr(1)
			if Vector2(tg.x - C.x, tg.z - C.z).length() < (4.0 if C.arms.is_melee() else 45.0):
				tries += 1 if C.arms.is_melee() else 0; await btn(1, 0.04); cuts += 1 if C.act != null and C.act.kind == "cut" else 0
		arms[C.arms.main] = true
		if n % 11 == 5: xd(["key", "v"]); await fr(2); hops += 1 if C.act != null and C.act.kind == "dodge" else 0
		if n % 13 == 7: xd(["key", "space"]); await fr(3); jumps += 1 if C.air else 0
		if n % 17 == 9: xd(["key", "r"])
		if n % 40 == 30: await btn(3, 0.3)
		if n % 60 == 59: xd(["key", "z"])
		if n % 45 == 20: await shot("fight_%d_%d" % [realm, n])
		held = held + 1 if G._running() and C.mode == "idle" and C.ctl and C.act == null and px.distance_to(Vector2(C.x, C.z)) < 0.02 and tg != null and bd > 12.0 else 0
		if held == 60: ok(false, "he is held fast"); break
		px = Vector2(C.x, C.z); await fr(2)
	xd(["keyup", "w"])
	ok(B.stats.kills > k0 + 5, "he fells foes by hand (%d), %d rounds, wave %d" % [B.stats.kills - k0, n, B.wave])
	ok((cuts > 0 or tries < 6) and hops > 0 and jumps > 0, "cuts %d of %d clicks, dodges %d, jumps %d answer their keys" % [cuts, tries, hops, jumps])
	ok(arms.size() > 1, "Z changes weapon: %s" % [arms.keys()])
	await shot("fight_%d_end" % realm)
