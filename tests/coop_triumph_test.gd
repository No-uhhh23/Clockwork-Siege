extends "res://tests/coop_menu_test.gd"
## Co-op: a realm won together. Each watches the celebration on his own screen: one who skips it must not end it for the other.
##   T=coop_triumph_test tools/net/coop_menu.sh DIR        ARGS=--first=join: the friend is the one who skips
func key() -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.keycode = KEY_E; e.physical_keycode = KEY_E; e.pressed = d; Input.parse_input_event(e); await process_frame

func see() -> void:
	var T: Node = G.triumph; await until(func(): return T.on, "the celebration", 30); mark("on")
	if o.me == o.get("first", "host"):
		await until(func(): return T.t > 3.5, "3.5 s", 20); await key(); await frames(3); ok(T.shown and UI.mode == "result", "his key brings his results (%.1f s)" % T.t); mark("skipped")
	else:
		await until(func(): return marked("skipped"), "the other skips", 30); var t0: float = T.t; await wait(1.5); ok(T.on and not T.shown and UI.mode != "result" and T.t > t0 + 0.8, "the other's skip ended it here (%.1f s)" % T.t)
		await until(func(): return T.shown, "its own end", 30); ok(absf(T.t - T.SHOW) < 0.3 and UI.mode == "result", "the results by themselves at %.1f s" % T.t); mark("seen")
	if o.me == o.get("first", "host"): await until(func(): return marked("seen"), "the other's end", 40)
	await wait(1.0); ok(M.live and UI.mode == "result", "still together, both at the results")

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line()
	await set_up_field(); await wait(1.0); mark("hosting"); await until(func(): return M.live, "the friend", 60); await wait(3.0)
	B.wave = 50; B.stats.wavesCleared = 50; B.victory(); await see(); mark("host_end"); await until(func(): return marked("join_end"), "him", 20)

func join() -> void:
	await until(func(): return marked("hosting"), "host", 90)
	press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join"); await until(func(): return Net.co != null and Net.co.live, "in his battle", 60)
	M = Net.co; await see(); mark("join_end"); await until(func(): return marked("host_end"), "him", 20)
