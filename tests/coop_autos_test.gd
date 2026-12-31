extends SceneTree
## A friend who drives an automaton in "Fight Together": the other copy shows that automaton, moving as he does, and the captain again when he climbs out.
##   T=coop_autos_test tools/net/coop.sh DIR [--squad: only the barracks]   (DRAW=1: with pictures in DIR)
var o := {}; var fails := 0; var me := "host"; var N: Node; var C: Node; var B: Node; var G: Node
func ok(c: bool, w: String) -> void: print("COOP ok   " if c else "COOP BAD ", me, " ", w); fails += int(not c)
func _mark(k: String) -> void: FileAccess.open(str(o.dir).path_join(me + "." + k), FileAccess.WRITE).store_string("1")
func _wait(k: String) -> void:
	while not FileAccess.file_exists(str(o.dir).path_join(("join" if me == "host" else "host") + "." + k)): await process_frame
func _till(f: Callable) -> void:   # (frames are no clock without a screen)
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < 3000: await process_frame
func _init() -> void:
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	me = str(o.coop); await process_frame
	create_timer(240.0, true, false, true).timeout.connect(func(): print("COOP BAD ", me, " hung"); quit(1))
	var S := root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); C = root.get_node("Captain"); C.player_input = false
	S.data.story = {"intro": 99}
	N = load("res://scripts/net/ks_net.gd").co
	if me == "host": G.start_battle(0)
	while not N.live: await process_frame
	_mark("live"); await _wait("live")
	if o.has("squad"): await _squad(); return
	var ids: Array = root.get_node("KsData").table("auto_arms").keys(); var g := 0
	var man: int = 0
	for who in ["host", "join"]:
		for id in ids + [""]:
			g = (g + 1) % 4
			C.x = 16.0 if who == me else 22.0; C.z = 26.0 if who == me else 30.0
			var k := "%s_%s" % [who, id]
			if who == me:
				C.set_pilot(id, g)
				ok((C.pilot.id if C.pilot else "") == ("%s@%d" % [id, g] if id != "" else ""), "drives %s" % id)
				for i in 60: await process_frame
				C.inp.aim = true; _mark("a" + k); await _wait("b" + k); C.inp.aim = false
			else:
				await _wait("a" + k)
				for i in 60: await process_frame
				var R: Object = N.mate.rig; var want: String = "%s@%d" % [id, g]
				var arms: Dictionary = R.meta.get("arms", {})
				ok(str(arms.get("id", "")) == id and R.g.visible, "sees %s (%s, %d bones, %.2f big)" % [want if id != "" else "the captain again", str(arms.get("id", "a man")), R.skel.get_bone_count(), R.scl])
				var hy: float = (R.g.global_transform * R.skel.get_bone_global_pose(R.arms.R.hand).origin).y - N.mate.y
				ok(hy > 0.2 and hy < 4.5, "his hand is %.2f m up" % hy)
				if "size" in root and DisplayServer.get_name() != "headless":
					var cam := root.get_camera_3d(); var P := Vector3(N.mate.x, N.mate.y + 1.5, N.mate.z); var c2 := Camera3D.new(); root.add_child(c2); c2.look_at_from_position(P + Vector3(2.0, 0.6, 4.5), P); c2.current = true
					for i in 4: await process_frame
					await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(str(o.dir).path_join("%s_sees_%s%d.jpg" % [me, id, g])); c2.queue_free(); if cam: cam.current = true
				_mark("b" + k)
			_mark("c" + k); await _wait("c" + k)
	await _squad()

func _squad() -> void:
	# a real barracks: the friend leads it; here only he is drawn, not the squad's own automaton beside him, and it stands there again after
	var U: Node = root.get_node("Units"); var W: Node = root.get_node("World"); var P: Node = root.get_node("Possess")
	if me == "host":
		W.plots[0].open = true; if W.plots[0].tower == null: root.get_node("Towers").build(W.plots[0], ["heisha"])
	var tw: Variant = null
	while tw == null or tw.form != "heisha" or tw.cap_unit == null: await process_frame; tw = W.plots[0].tower
	_mark("built"); await _wait("built")
	if me == "join":
		P.enter(tw)
		for i in 60: await process_frame
		ok(C.pilot != null and P.active == tw, "leads the barracks as %s" % (C.pilot.id if C.pilot else "nobody")); C.x += 6.0
		_mark("led"); await _wait("seen"); P.exit("foot"); _mark("left"); await _wait("back")
		P.enter(tw); await _wait("both"); await _till(func(): return P.active == null)
		ok(P.active == null and C.pilot == null and U.ally != null, "both at once in one barracks: the host has it, he stands on foot"); _mark("out"); await _wait("free"); await _till(func(): return not N.taken(tw))
		P.enter(tw); for i in 60: await process_frame
		C.wreck_auto(); _mark("wreck"); await _wait("host_wreck"); await _till(func(): return tw.auto_dead)
		P.enter(tw); ok(tw.auto_dead and P.active == null, "the one the host wrecked is out here too"); _mark("done")
	else:
		await _wait("led"); await _till(func(): return N.mate.rig.meta.has("arms") and U.ally != null and Vector2(tw.cap_unit.x - N.mate.x, tw.cap_unit.z - N.mate.z).length() < 1.0)
		var u: Object = tw.cap_unit; var M: Object = N.mate
		ok(U.ally == M and str(M.rig.meta.get("arms", {}).get("id", "")) != "" and Vector2(u.x - M.x, u.z - M.z).length() < 1.5, "sees him at the squad's head as %s, its own automaton %.1f m from him, not drawn" % [M.rig.meta.get("arms", {}).get("id", "a man"), Vector2(u.x - M.x, u.z - M.z).length()])
		_mark("seen"); await _wait("left"); await _till(func(): return U.ally == null and not N.mate.rig.meta.has("arms"))
		ok(U.ally == null and not M.rig.meta.has("arms") and not u.dead, "the automaton is back at its post, he on foot")
		var tk: Variant = M.post; M.post = null; P.enter(tw); _mark("back"); for i in 90: await process_frame   # (as if his word that he is in were still on its way)
		ok(P.active == tw and C.pilot != null, "in the same barracks as he"); _mark("both"); await _wait("out"); ok(P.active == tw, "and keeps it")
		P.exit("foot"); _mark("free"); await _wait("wreck"); await _till(func(): return tw.auto_dead)
		P.enter(tw); ok(tw.auto_dead and u.dead and P.active == null, "the automaton he wrecked is out here too"); C.set_pilot("")
		root.get_node("Bus").emit("waveStart", 1, {}); ok(not tw.auto_dead, "back with the next wave"); await _till(func(): return not N.taken(tw)); P.enter(tw); for i in 30: await process_frame
		C.wreck_auto(); _mark("host_wreck"); await _wait("done")
	print("COOP %s %s" % ["PASS" if fails == 0 else "FAIL", me]); _mark("over"); await _wait("over"); quit(fails)
