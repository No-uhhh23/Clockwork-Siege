extends SceneTree
## Thrown axes in "Fight Together": the friend sees them leave his hands, fly out and come back (one axe, then the twins).
##   T=coop_axes_test tools/net/coop.sh DIR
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
	_mark("live"); await _wait("live")
	S.data.arms.got["axe"] = 4
	for who in ["host", "join"]:
		for n in [1, 4]:
			C._take(); C.x = 16.0 if who == me else 22.0; C.z = 26.0 if who == me else 30.0
			C.look_from_gear = false; C.arms.set_main(C, "axe", n)
			for i in 90: await process_frame
			var k := "%s%d" % [who, n]
			_mark("a" + k); await _wait("a" + k)
			if who == me:
				C.mode = "idle"; C.act = null; C.art.throw_axes(); ok(C.art.fly_ax.size() > 0, "throws %d" % C.art.fly_ax.size())
				for i in 400:
					await process_frame
					if C.art.fly_ax.is_empty(): break
				for i in 40: await process_frame
				_mark("b" + k)
			else:
				var far := 0.0; var farl := 0.0; var R: Object = N.mate.rig; var near := 9.0; var done := false
				while not done:
					await process_frame; done = FileAccess.file_exists(str(o.dir).path_join(who + ".b" + k))
					near = R.weapon.position.length(); far = maxf(far, near)
					if R.weaponL: farl = maxf(farl, R.weaponL.position.length())
				ok(far > 3.0 and near < 2.0, "sees the axe fly %.1f m and come home (%.1f m)" % [far, near])
				if R.weaponL: ok(farl > 3.0 and R.weaponL.position.length() < 2.0, "and the left one %.1f m" % farl)
				else: ok(n == 1, "one axe" if n == 1 else "twins missing")
			_mark("c" + k); await _wait("c" + k)
	print("COOP %s %s" % ["PASS" if fails == 0 else "FAIL", me]); _mark("over"); await _wait("over"); quit(fails)
