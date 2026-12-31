extends "res://tests/coop_menu_test.gd"
## Co-op: the friend's last heart in a battle of his own must not end the one he joins a moment later, nor a fall there the one he goes back to.
##   T=coop_end_test tools/net/coop_menu.sh DIR        and once more with ARGS=--how=won
func quiet_for(s: float, what: String) -> void:
	var t0 := Time.get_ticks_msec(); var seen := ""
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame
		if B.state in ["defeat", "breach", "victory"]: seen = B.state
		if UI.mode == "result": seen = "a result screen"
	ok(seen == "", "%s: %s" % [what, seen])

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line()
	await set_up_field(); await wait(2.0); mark("hosting")
	await until(func(): return M.live, "the friend", 60); await quiet_for(5.0, "his old end came to the host"); ok(B.hearts == 3, "the host's hearts: %d" % B.hearts); mark("calm")
	await until(func(): return B.hearts == 2, "his fall costs one", 20); await until(func(): return not M.live, "he left", 15); await quiet_for(3.0, "his leaving ended it"); ok(B.active and B.hearts == 2, "hearts after: %d" % B.hearts); mark("done")

func join() -> void:
	S.data.unlocked = 4; S.data.maps = {"x": {"won": true}}; var C := root.get_node("Captain")
	await until(func(): return marked("hosting"), "host", 90)
	G.start_battle(2, null); await frames(5); B.wave = 6; B.state = "between"; B.next_wave = root.get_node("Waves").make(2, 7); B.start_wave(); B.hearts = 2; B.snapshot(); G.to_title(); await frames(5)
	var held := JSON.stringify(B.run_of(2)); G.start_battle(0, null); await frames(5); B.start_wave(); await frames(5)
	if o.get("how") == "won": B.wave = 50; B.stats.wavesCleared = 50; B.victory()   # (a guest never decides a defeat himself, but the victory screen's pause came along)
	else: B.hearts = 1; B.lose_heart()
	var t0 := Time.get_ticks_msec()
	G.to_title(); await frames(2); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join"); await until(func(): return Net.co != null and Net.co.live, "in his battle", 60)
	M = Net.co; print("   in his battle %d ms after the end of his own" % (Time.get_ticks_msec() - t0)); await quiet_for(5.0, "the old end came along"); ok(M.live and M.in_it, "thrown out")
	await until(func(): return marked("calm"), "host calm", 20); C.iframe_t = 0.0; C.knock_out(); await wait(0.5); G.to_title(); await frames(3); ok(not S.dev_on, "saving is off")
	ok(JSON.stringify(B.run_of(2)) == held, "his kept battle changed"); G.start_battle(2, B.run_of(2)); await quiet_for(4.0, "the fall there ended his own"); ok(B.hearts == 2 and B.run_of(2) != null, "his own hearts: %d" % B.hearts)
	await until(func(): return marked("done"), "host done", 20)
