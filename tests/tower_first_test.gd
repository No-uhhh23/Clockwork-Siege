extends SceneTree
## The view goes to a tower before anything is chosen for it: from on foot, from inside it and from the castle menu, for the U menu, the form
## cards, the vows and the reset. Time stands still behind them, so the camera must run by itself; nothing can be picked before the
## tower is in view; the menu never lies over it; afterwards the view is back exactly where it was.
##   godot --headless --fixed-fps 60 --path . --script tests/tower_first_test.gd -- --part=towers|castle|late [--out=DIR (pictures: xvfb-run, opengl3) --ui=1.6]
## castle: the same for Castle Upgrades (O), the ascension cards, the works and the keep's weapon; late: a grown castle
var fails := 0
var out := ""
var ui := 1.0
var part := "towers"
var G: Node; var C: Node; var U: Node; var K: Node; var P: Node; var W: Node; var H: Node; var LT: Node

func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; root.push_input(e); await fr(1)
func real(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await process_frame
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	await fr(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)
	await process_frame; RenderingServer.render_loop_enabled = false

## the whole tower stands on the screen, clear of the open menu
func in_view(t: Tower, what: String) -> void:
	var see := root.get_visible_rect().size; var h: float = t.tall()
	var left: float = U.beside_free() * see.x
	var top: Vector2 = K.camera.unproject_position(Vector3(t.x, t.y + h, t.z)); var foot: Vector2 = K.camera.unproject_position(Vector3(t.x, t.y, t.z))
	var good: bool = not K.camera.is_position_behind(Vector3(t.x, t.y, t.z)) and top.y > 0 and foot.y < see.y and foot.x > see.x * 0.06 and foot.x < left - see.x * 0.06
	ok(good, "%s: the tower is in view beside it (x %.2f of %.2f free, y %.2f to %.2f)" % [what, foot.x / see.x, left / see.x, top.y / see.y, foot.y / see.y])

func open_u(t: Tower, what: String, cards: bool) -> void:
	await fr(4)
	var was: Transform3D = K.camera.global_transform; var fov: float = K.camera.fov
	await key(KEY_U); ok(paused and U.mode == ("choice" if cards else "towermenu"), what + ": opened by U"); await shot(what + "_0")
	if cards and out == "": await key(KEY_1); ok(U.choice_open, what + ": 1 picks nothing before the tower is in view")
	await fr(20); await shot(what + "_1"); await real(0.5); await fr(40)
	in_view(t, what); await shot(what + "_2")
	await key(KEY_ESCAPE); ok(not paused, what + ": closed")
	await fr(75)
	ok(K.show == null, what + ": the close-up is over")
	ok(K.camera.global_position.distance_to(was.origin) < 1.0 and absf(K.camera.fov - fov) < 1.0, what + ": the view is back (%.2f m off)" % K.camera.global_position.distance_to(was.origin))

func _init() -> void:
	await process_frame
	var short := false   # --short: pictures of the few that say most
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
		if a == "--short": short = true
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--ui="): ui = float(a.substr(5))
	root.size = Vector2i(1920, 1080)
	if out: RenderingServer.render_loop_enabled = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); C = root.get_node("Captain"); U = root.get_node("UI"); K = root.get_node("Cam"); P = root.get_node("Possess"); W = root.get_node("World"); H = root.get_node("Hud"); LT = root.get_node("Loot")
	var B: Node = root.get_node("Battle")
	for i in 600:
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(0)
	for i in 600:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	G.dev.close(); H.guide.l_end(true); H.guide.visible = false
	root.get_node("Save").settings().ui = ui; U.apply_scale()
	if part != "towers": await t_castle(); done(); return
	B.rights = 9
	var ids := ["yagura", "heisha", "onmyo"]; var ts: Array = []
	for i in 3: W.plots[i].open = true; ts.append(G.raise_tower(W.plots[i], ids[i], true))
	for t in ts: U.tw.snooze[t] = 1e9
	LT.gold = 1e5
	await real(0.5); await fr(240)
	var yours: Tower = ts[0]
	for t: Tower in ([] if short else ts):   # on foot beside each
		C.x = t.x + 5.0; C.z = t.z + 2.0; C.y = W.ground_y(C.x, C.z); C.cam_yaw = 2.0; await fr(60)
		await open_u(t, "foot_" + t.form, false)
	C.x = yours.x + 5.0; C.z = yours.z + 2.0; await fr(30)
	yours.kp = 1e6; await open_u(yours, "foot_cards", true)
	# inside it
	P.enter(yours); await fr(90); ok(P.active == yours, "in the tower")
	U.tw.snooze[yours] = 1e9; await open_u(yours, "in_cards", true)
	# a pick: the camera stays, now with the tower in the middle, while it rebuilds itself; then back in
	await key(KEY_U); await real(0.6); await fr(40); await key(KEY_2); ok(yours.level == 2 and not paused, "2 picks")
	ok(yours.model.mat.shader != yours.INSIDE, "it stands whole"); await fr(25); ok(K.show != null and K.show.dir > 0, "the view stays while it is rebuilt"); await fr(30); await shot("rebuilt")
	await real(0.2); await fr(200); ok(K.show == null and P.active == yours, "and goes back into it")
	ok(yours.model.mat.shader == yours.INSIDE, "from inside he sees through it again")
	yours.kp = 0.0; await open_u(yours, "in_menu", false)
	yours.kp = 1e6; yours.choose(yours.options()[0]); yours.kp = 1e6; U.tw.snooze[yours] = 1e9; await fr(120); await open_u(yours, "in_vows", true)
	# the U menu's own button leads on to the cards: the camera is there already, so they come at once
	yours.kp = 0.0; await key(KEY_U); await real(0.5); await fr(50); yours.kp = 1e6
	U.tw.close_menu(true); U.tw.upgrade_choice(yours); ok(U._choice_from <= Time.get_ticks_msec() + 20, "from its menu to its cards without a wait"); await fr(10); in_view(yours, "menu to cards"); await key(KEY_ESCAPE)
	P.exit(); await fr(90)
	# the castle menu, a tower picked there
	C.leap_castle(null, false); await fr(60); H.select(ts[2]); await fr(60); await open_u(ts[2], "castle_menu", false)
	U.tw.reset_choice(ts[2]); await real(0.6); await fr(50); in_view(ts[2], "reset"); await shot("reset"); await key(KEY_ESCAPE); await fr(75); ok(K.show == null, "reset: over")
	done()

func done() -> void: print("TOWER FIRST ", part, " PASS" if fails == 0 else " FAIL %d" % fails); quit(mini(1, fails))

## the castle, wall to wall and foot to roof, clear of the open menu
func castle_in_view(what: String) -> void:
	var see := root.get_visible_rect().size; var Ca: Node = root.get_node("Castle"); var left: float = U.beside_free() * see.x
	var lo := Vector2(INF, INF); var hi := -lo
	for i in 16:
		var a := i * TAU / 16.0
		for h in [0.0, float(Ca.wall_h)]:
			var q: Vector2 = K.camera.unproject_position(Vector3(cos(a) * Ca.wall_r(), Ca.y + h, sin(a) * Ca.wall_r())); lo = lo.min(q); hi = hi.max(q)
	var tip: Vector2 = K.camera.unproject_position(Vector3(0, Ca.y + Ca.top, 0)); lo = lo.min(tip)
	var good: bool = lo.x > -see.x * 0.02 and hi.x < left + see.x * 0.02 and lo.y > 0 and hi.y < see.y
	ok(good, "%s: the castle is in view beside it (x %.2f-%.2f of %.2f free, y %.2f-%.2f)" % [what, lo.x / see.x, hi.x / see.x, left / see.x, lo.y / see.y, hi.y / see.y])

func t_castle() -> void:
	var Ca: Node = root.get_node("Castle"); var B: Node = root.get_node("Battle")
	if part == "late": G.dev.act("stg", ["=45"]); await real(0.5); await fr(120)
	while U.choice_open: await key(KEY_ESCAPE); await fr(5)
	LT.gold = 1e6
	for back in [false, true]:   # before the gate, and behind the castle's back
		var w := "castle_%s" % ("behind" if back else "front")
		C.z = (Ca.outer_r() + 6.0) * (-1.0 if back else 1.0); C.x = 0.0; C.y = W.ground_y(C.x, C.z); await fr(60)
		var was: Transform3D = K.camera.global_transform
		await key(KEY_O); ok(U.mode == "castle" and paused, w + ": O opens Castle Upgrades"); await real(0.5); await fr(50)
		castle_in_view(w); await shot(w)
		var n: int = Ca.shop("walls"); LT.gold = 1e9; ok(U.shop_buy(Ca, "walls") and Ca.shop("walls") == n + 1, w + ": one bought"); U._credraw("walls"); await fr(20)
		castle_in_view(w + " bought"); ok(K.show.k >= 1.0, w + ": the view stays as it is bought")
		await key(KEY_O); ok(not paused, w + ": closed"); await fr(75)
		ok(K.show == null and K.camera.global_position.distance_to(was.origin) < 1.0, w + ": the view is back")
	# from its upgrades on to the gear: the view goes home behind it
	await key(KEY_O); await real(0.4); await fr(40); await key(KEY_U); ok(U.mode == "inventory" and paused, "on to the gear"); await fr(60); ok(K.show == null, "the view went home"); await key(KEY_U); await fr(10); ok(not paused and U.mode == "none", "closed")
	# the questions the castle asks itself
	for q in ["cards", "works", "tree"]:
		match q:
			"cards": root.get_node("CastleCards").offer()
			"works": Ca.offer_works()
			"tree": Ca.offer_tree()
		if not U.choice_open: print("  (", q, ": nothing to ask)"); continue
		ok(U.asking == q, q + ": asked"); await real(0.6); await fr(50); castle_in_view(q); await shot(q)
		await key(KEY_1); ok(not U.choice_open or U.asking != q, q + ": picked"); await fr(40)
		while U.choice_open: await real(0.6); castle_in_view(q + " next"); await key(KEY_1); await fr(20)
		ok(K.show != null and K.show.dir > 0, q + ": the view stays while it rises"); await fr(30); await shot(q + "_taken")
		await fr(170); ok(K.show == null and C.ctl, q + ": and then goes back to him")
	await fr(60); root.get_node("CastleCards").offer(); await real(0.6); await fr(20); B.state = "wave"; U._choice_pick.call(0); ok(K.show == null or K.show.dir < 0, "with foes on the field he has it back at once")
