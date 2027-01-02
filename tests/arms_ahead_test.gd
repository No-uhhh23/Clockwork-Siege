extends SceneTree
## Once a battle is ready, is every weapon he owns already read? (Taking up the Dragon Launchers in mid-battle read them from disk: 125 ms.)
##   godot --headless --path . --script tests/arms_ahead_test.gd
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var A := root.get_node("Arms"); var C := root.get_node("Captain"); var S := root.get_node("Save"); var G := root.get_node("Game"); var D := root.get_node("KsData")
	var KS: Script = load("res://scripts/combat/ks.gd"); var FPV: Script = load("res://scripts/captain/cap_fpv.gd")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	A.S()
	for k: String in A.ORDER: S.data.arms.got[k] = 1; S.data.arms.lv[k] = 40
	A.sync(); C.refresh_stats()
	G.start_battle(0, null)
	for i in 1200:
		await process_frame
		if i > 60 and G.warm._q.is_empty(): break
	for i in 60: await process_frame
	var bad := 0; var n := 0
	for k: String in A.ORDER:
		if not A.has(k): print("ARMS  not owned in this test: ", k); bad += 1; continue
		var id: String = C.arms.weapon_id(k); var files := ["weapons/" + id]
		if not C.arms.is_melee(k):
			var f: String = FPV.key_for(k, C.arms.stage_idx(k)); files += ["fpv/w_" + f, "tpa/" + f]
		for f in files:
			var p: String = KS.mpath("res://assets/models/%s.glb" % f)
			if not ResourceLoader.exists(p): print("ARMS  no such file: ", p); continue
			n += 1
			if not ResourceLoader.has_cached(p) and not D._models.has(p): bad += 1; print("ARMS  not read ahead: ", k, " ", p)
	print("ARMS %d files of every line he owns, %d not ready  %s" % [n, bad, "PASS" if bad == 0 and n > 8 else "FAIL"]); quit(0 if bad == 0 and n > 8 else 1)
