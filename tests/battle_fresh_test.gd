extends SceneTree
## A new battle starts clean: nothing of the last one's broken foes lies in it, and its waves do not wait for the last one's giants.
##   HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . --script tests/battle_fresh_test.gd      -> BATTLE FRESH PASS / FAIL
func fr(n := 1) -> void: for i in n: await process_frame
func _init() -> void:
	await fr(); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(20)
	var G := root.get_node("Game"); var S := root.get_node("Save"); var E := root.get_node("Enemies"); var B := root.get_node("Battle"); var F := root.get_node("Frac"); var C := root.get_node("Captain")
	S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; S.settings().intros = false; S.data.unlocked = 9; var bad := 0
	var lying := func() -> int:
		var v: int = F.big.size()
		for k in F.K: for w in F.K[k]: v += F.K[k][w].recs.size()
		return v
	G.start_battle(0); await fr(60)
	for id in ["kohitsuji", "hitsuji", "ushi"]: F.ready_now(id)
	for i in 12:
		var e = E.spawn(["kohitsuji", "hitsuji", "ushi"][i % 3], B.paths[0], 20.0, 0.0, {})
		var cam := root.get_viewport().get_camera_3d(); var at: Vector3 = cam.global_position - cam.global_basis.z * 14.0   # before the lens: one nobody sees leaves no pieces
		e.x = at.x + (i - 6) * 0.5; e.z = at.z; e.y = at.y; F.add(e); e.alive = false
	var was: int = lying.call(); F.owed = 2; E.list.clear()
	C.throws.pouch = 0; C.war_t = C.sim_t + 75.0; C.will_t = C.sim_t + 60.0
	print("lying after the fight: ", was)
	G.start_battle(1); await fr(2)
	if lying.call() > 0: bad += 1; print("BAD ", lying.call(), " broken foes lie in the new battle")
	if F.owed > 0: bad += 1; print("BAD it waits for ", F.owed, " giants of the last one")
	if C.throws.pouch < C.throws.pouch_max() or C.war_t > C.sim_t or C.will_t > C.sim_t: bad += 1; print("BAD he comes with %d throws, his war call in %.0f s, his last stand in %.0f s" % [C.throws.pouch, C.war_t - C.sim_t, C.will_t - C.sim_t])
	if was == 0: bad += 1; print("BAD nothing was broken: this tests nothing")
	print("BATTLE FRESH ", "PASS" if bad == 0 else "FAIL"); quit(bad)
