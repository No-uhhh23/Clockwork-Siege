extends SceneTree
## Noah: "when i am shooting something and then an upgrade occurs, this happens": the tower was shown with his hands and guns still before it. The fire
## and the aim button are held down (as real mouse buttons) while a tower's cards open, with every ranged weapon, as an automaton, in towers and on
## the keep. While the view is away: no hands, no gun, no sights, no shot, no gun noise; his body stands there. Back: all of it as it was; he
## fires on if the button is still down, and is still if it was let go behind the menu.
##   godot --headless --fixed-fps 60 --path . --script tests/fire_menu_test.gd -- --part=foot|auto|tower|keep|nest [--only=bow3,...] [--out=DIR (pictures: xvfb-run, opengl3)]
var fails := 0
var out := ""
var part := "foot"
var only: PackedStringArray = []
var G: Node; var C: Node; var U: Node; var K: Node; var P: Node; var W: Node; var H: Node; var Ke: Node; var S: Node
var yours: Tower

func ok(c: bool, what: String) -> void:
	if not c: fails += 1; print("  FAIL ", what)
func fr(n: int) -> void: for i in n: await process_frame
func real(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await process_frame
func btn(b: int, on: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = on; e.position = Vector2(4, 540); e.global_position = e.position
	Input.parse_input_event(e); await fr(1)
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	await fr(2); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)
	await process_frame; RenderingServer.render_loop_enabled = false

func shots() -> int:
	match part:
		"foot": return C.arms.shots
		"auto": return C.pa.shotN
		"tower": return P.shots
	return 0
func firing(n0: int) -> bool: return Ke.charging if part == "keep" else shots() > n0 or (part == "tower" and P.active.manual_fire)
func body() -> bool: return C.rig.g.visible
func head() -> bool: return C.rig.skel.get_bone_pose_scale(C.rig.bi.neck).x > 0.5
func hands() -> bool: return C.arms.vm != null and C.arms.vm.visible

## buttons down, the cards come, [let go,] away, back
func run(what: String, let_go: bool, aim: bool) -> void:
	var before := fails
	if aim: await btn(MOUSE_BUTTON_RIGHT, true)
	await btn(MOUSE_BUTTON_LEFT, true)
	var n0 := shots()
	await fr(150)
	ok(firing(n0) or what.contains("spear0"), what + ": fires while held")
	if part == "foot" and aim: ok(hands() and not body(), what + ": looks through his eyes")
	if part == "auto" and aim: ok(not head(), what + ": down the automaton's sights")
	await shot(what + "_0")
	var cam: Transform3D = K.camera.global_transform; var pk: float = C.arms.aimK
	U.tw.upgrade_choice(yours); ok(U.choice_open and paused, what + ": the cards are up")
	await fr(4); await shot(what + "_1"); await real(0.45); await fr(40)
	n0 = shots()
	ok(K.show != null and K.show.k >= 1.0, what + ": the view is at the tower")
	ok(not hands(), what + ": no hands or gun before the tower")
	if part in ["foot", "auto"]: ok(body() and head(), what + ": he stands there, whole")
	if Ke._hud: ok(not Ke._hud.visible, what + ": no sights")
	ok(S._mini == null, what + ": the gun is quiet")
	ok(not G.threat.cv.visible, what + ": no arrows left at the edges")
	await shot(what + "_2")
	if let_go: await btn(MOUSE_BUTTON_LEFT, false)
	U.close_choice() if U.has_method("close_choice") else await esc()
	ok(not paused, what + ": closed")
	var away := 0
	while K.show != null and away < 200:
		await process_frame; away += 1
		if K.show != null: ok(shots() == n0 and not (part == "tower" and P.active.manual_fire) and not Ke.charging, what + ": no shot before the view is home")
		if fails > before + 3: break
	await shot(what + "_3")
	await fr(150)
	if let_go: ok(shots() == n0, what + ": let go behind the menu, so he is still (%d shots)" % (shots() - n0))
	else: ok(firing(n0) or what.contains("spear0"), what + ": still held, so he fires on")
	if part == "foot" and aim: ok(hands() and not body() and C.arms.vm.position.distance_to(C.arms.vm.home) < 0.001, what + ": hands and gun are back")
	if part == "auto" and aim: ok(not head(), what + ": down the sights again")
	if Ke._hud: ok(Ke._hud.visible, what + ": the sights are back")
	ok(G.threat.cv.visible, what + ": the arrows too")
	ok(K.camera.global_position.distance_to(cam.origin) < 1.5, what + ": the view is back (%.2f m)" % K.camera.global_position.distance_to(cam.origin))
	await btn(MOUSE_BUTTON_LEFT, false); await btn(MOUSE_BUTTON_RIGHT, false); await fr(40)
	var n1 := shots(); await fr(60)
	ok(shots() == n1, what + ": all let go, all still"); ok(not hands() and body() or part in ["tower", "keep"], what + ": from behind him again")
	print("  %s %s%s" % ["ok  " if fails == before else "BAD ", what, " (let go)" if let_go else ""])
func esc() -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.physical_keycode = KEY_ESCAPE; e.pressed = d; root.push_input(e); await fr(1)

## the twin guns' shoulder rockets leave one after another. A pause falls between them (the gear menu) and in it he gets another body, so the nest on the
## old one's back is freed: the next rocket starts before the new nest is built
func nest() -> void:
	C.look_from_gear = false; C.arms.set_main(C, "bow", 3); await fr(30)
	var X = C.gunfx; var gone := 0
	for r in 5:
		G.dev.spawn("grunt" if root.get_node("Enemies").defs.has("grunt") else root.get_node("Enemies").defs.keys()[0])
		var e = root.get_node("Enemies").list[-1]; C.x = e.x + 12.0; C.z = e.z; C.hp = C.hp_max; C.mode = "foot"; await fr(2)
		X.hornet_t = 0.0; X.hornets.clear(); X.hornet_c = 0; X.trigger()
		var due: int = X._later.size(); ok(due > 1, "volley %d: rockets are waiting (%d)" % [r, due])
		var guard := 0; var left := 0
		while X._later.size() and guard < 200:
			guard += 1; var n: int = X._later.size()
			if X._later[0][0] - C.sim_t < 0.016:   # due in the next step
				paused = true; C.set_look(1 + guard % 9); await fr(3)
				if not is_instance_valid(C.tpa.M.get("back")): gone += 1
				paused = false
			await process_frame
			left += n - X._later.size()
		ok(left == due, "volley %d: all of them went" % r); await fr(60)
	ok(gone > 0, "the nest was gone when rockets left (%d times)" % gone); print("  rockets due with the nest gone: ", gone)

func want(n: String) -> bool: return only.is_empty() or n in only

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--only="): only = a.substr(7).split(",")
	root.size = Vector2i(1920, 1080)
	if out: RenderingServer.render_loop_enabled = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); C = root.get_node("Captain"); U = root.get_node("UI"); K = root.get_node("Cam"); P = root.get_node("Possess"); W = root.get_node("World"); H = root.get_node("Hud"); Ke = root.get_node("Keep"); S = root.get_node("Sfx")
	var B: Node = root.get_node("Battle")
	for i in 600:
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(0)
	for i in 600:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	G.dev.close(); H.guide.l_end(true); H.guide.visible = false
	B.rights = 9
	W.plots[0].open = true; yours = G.raise_tower(W.plots[0], "yagura", true); yours.kp = 1e6; U.tw.snooze[yours] = 1e9
	await real(0.5); await fr(120)
	C.x = yours.x + 9.0; C.z = yours.z + 4.0; C.y = W.ground_y(C.x, C.z)
	match part:
		"foot":
			C.look_from_gear = false
			for it in [["bow", 0], ["bow", 1], ["bow", 2], ["bow", 3], ["bow", 4], ["sling", 0], ["sling", 1], ["sling", 2], ["sling", 3], ["sling", 4], ["spear", 0], ["spear", 1], ["spear", 2], ["spear", 3], ["spear", 4]]:
				var n := "%s%d" % it
				if it[1] >= C.arms.paths()[it[0]].stages.size() or not want(n): continue
				C.arms.set_main(C, it[0], it[1]); await fr(30)
				await run(n, false, true); await run(n, true, true)
				if it[1] in [0, 3]: await run(n + "_hip", false, false); await run(n + "_hip", true, false)
		"auto":
			var A: Dictionary = root.get_node("KsData").table("auto_arms")
			for k in A:
				if A[k].get("melee") or not want(k): continue
				C.set_pilot(k, 3); await fr(40)
				if C.pilot == null or not C.pa.on(): print("  (no pilot ", k, ")"); continue
				await run(k, false, true); await run(k, true, true)
			C.set_pilot("")
		"tower":
			var i := 1; var seen := {}; var T: Dictionary = root.get_node("KsData").table("towers")   # (a barracks and a trap thrower have no trigger; eight plots a run: the others by --only)
			for id in T:   # one tower of every way to shoot
				var kind := "%s%s%s" % [T[id].st.kind, "_spin" if T[id].st.get("spin") else "", "_stream" if T[id].st.get("streams") else ""]
				if (seen.has(kind) if only.is_empty() else not id in only) or i >= W.plots.size(): continue
				if kind in ["units", "traps"]: continue
				seen[kind] = id
				W.plots[i].open = true; var t: Tower = G.raise_tower(W.plots[i], id, true); i += 1
				if t == null: print("  (not built ", id, ")"); continue
				U.tw.snooze[t] = 1e9; await fr(60); P.enter(t); await fr(60)
				if P.active != t: print("  (not entered ", id, ")"); continue
				await run(id + "_" + kind, false, true); await run(id + "_" + kind, true, true); P.exit(); await fr(60)
			print("  plots ", W.plots.size(), " kinds ", seen)
		"keep":
			var Ca: Node = root.get_node("Castle"); Ca.P.keep.tree = Ca.KEEP_TREES.keys()[0]
			G.dev.act("stg", ["=45"]); await real(0.5); await fr(120)
			while U.choice_open: await esc(); await fr(5)
			Ca.P.relics = root.get_node("KsData").table("relic_defs").slice(0, 24).map(func(r): return r.id)
			for k in range(2, 6): Ke.set_pick(Ca.P.keep.tree, k, "a")
			print("  keep tier ", Ca.keep_tier(), " left to pick ", Ke.pending().size())
			for r in [false, true]:
				Ke.enter(); await fr(30); ok(Ke.active, "on the keep")
				if r: Ke.toggle_rifle(); await fr(30)
				await run("keep_rifle" if r else "keep", false, true); await run("keep_rifle" if r else "keep", true, true)
				Ke.exit("foot"); await fr(60)
		"nest": await nest()
	print("FIRE MENU ", part, " PASS" if fails == 0 else " FAIL %d" % fails); quit(mini(1, fails))
