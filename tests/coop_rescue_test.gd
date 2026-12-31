extends SceneTree
## A captain's fall in "Fight Together": each of the two falls once while the other stands by and watches him being dragged home.
##   T=coop_rescue_test tools/net/coop.sh DIR          (DRAW=1 ... --shots: pictures in DIR)
var o := {}; var fails := 0; var me := "host"; var N: Node; var C: Node; var B: Node; var G: Node
func ok(c: bool, w: String) -> void: print("COOP ok   " if c else "COOP BAD ", me, " ", w); fails += int(not c)
func _mark(k: String) -> void: FileAccess.open(str(o.dir).path_join(me + "." + k), FileAccess.WRITE).store_string("1")
func _wait(k: String) -> void:
	while not FileAccess.file_exists(str(o.dir).path_join(("join" if me == "host" else "host") + "." + k)): await process_frame
func _init() -> void:
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	me = str(o.coop); await process_frame
	create_timer(140.0, true, false, true).timeout.connect(func(): print("COOP BAD ", me, " hung"); quit(1))
	var S := root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); C = root.get_node("Captain"); C.player_input = false
	S.data.story = {"intro": 99}
	N = load("res://scripts/net/ks_net.gd").co
	if me == "host":
		G.start_battle(0)
	while not N.live: await process_frame
	_mark("live"); await _wait("live"); B.hearts = 3
	for who in ["host", "join"]:
		for i in 90: await process_frame
		C._take(); C.x = 16.0 if who == me else 22.0; C.z = 26.0 if who == me else 30.0; C.cam_yaw = 0.9
		for i in 60: await process_frame
		var h: int = B.hearts   # (before the other may fall)
		_mark("r1" + who); await _wait("r1" + who)
		if who == me:
			C.iframe_t = 0.0; C.knock_out(); ok(C.rescue.on, "falls")
			while C.mode == "down": await process_frame
			ok(C.alive() and not C.rescue.on, "is up again"); _mark("up" + who)
		else:
			var seen := 0; var far := 0.0; var bad := ""; var shot := 0; var done := false
			while not done:
				await process_frame; done = FileAccess.file_exists(str(o.dir).path_join(who + ".up" + who))
				C.cam_yaw = atan2(C.x - N.mate.x, C.z - N.mate.z); C.cam_pitch = -0.2
				var H: Node3D = N.mate.help
				if H.visible:
					seen += 1; var p: Vector3 = H.people.farmer.n.global_position; var m: Node3D = N.mate.rig.g
					far = maxf(far, Vector2(p.x - m.global_position.x, p.z - m.global_position.z).length()); if not p.is_finite(): bad = "not finite"
					if o.has("shots") and seen % 25 == 10 and shot < 6: shot += 1; root.get_texture().get_image().save_jpg(str(o.dir).path_join("%s_%s_%d.jpg" % [me, who, shot]))
			ok(seen > 20 and far < 3.4 and far > 0.8 and bad == "", "sees the other dragged home: %d frames, helper at most %.1f m from him %s" % [seen, far, bad])
			ok(not N.mate.help.visible, "helper gone"); ok((C.rescue == null or not C.rescue.on) and C.mode != "down", "own picture untouched")
			ok(B.hearts == h - 1, "one heart for both (%d)" % B.hearts)
		_mark("r2" + who); await _wait("r2" + who)
	# the guest falls for the last time and the host wins in that second: both have won, and the guest rises again
	if me == "host": B.hearts = 1
	while B.hearts != 1: await process_frame
	_mark("one"); await _wait("one")
	if me == "join":
		C.iframe_t = 0.0; C.knock_out(); ok(C.mode == "down" and C.rescue.last, "falls for the last time"); _mark("last")
		while B.state != "victory": await process_frame
		var t0 := Time.get_ticks_msec()
		while C.mode == "down" and Time.get_ticks_msec() - t0 < 15000: await process_frame
		ok(C.mode != "down" and C.alive(), "the host won: he is up again (%s)" % C.mode)
	else:
		await _wait("last")
		while not B.hearts_out: await process_frame
		B.victory(); ok(B.hearts == 1 and not B.hearts_out, "won on one heart")
	_mark("won"); await _wait("won")
	print("COOP %s %s" % ["PASS" if fails == 0 else "FAIL", me]); _mark("over"); await _wait("over"); quit(fails)
