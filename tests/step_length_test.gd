extends SceneTree
## Does a battle turn out the same when its steps are longer? One field of towers against the same crowd, at 60 to 15 steps a game second:
##   godot --headless --path . --script tests/step_length_test.gd -- [--seeds=3]
## Prints foes killed, life taken and how far the living got; no step length may be further from 25 a second than chance allows (25%).
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora"]
func _init() -> void:
	await process_frame
	var seeds := 3
	for a in OS.get_cmdline_user_args(): if a.begins_with("--seeds="): seeds = int(a.get_slice("=", 1))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var TW := root.get_node("Towers"); var T: Dictionary = root.get_node("KsData").table("towers")
	var S := root.get_node("Save"); S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	var res := {}
	for hz in [60.0, 30.0, 25.0, 20.0, 15.0]:
		var k := 0.0; var life := 0.0; var way := 0.0; var gate := 0.0
		for sd in seeds:
			G.start_battle(3, null); for i in 5: await process_frame
			paused = true; seed(100 + sd); E.clear()
			var bi := 0
			for p in root.get_node("World").plots:
				if p.get("tower") != null: continue
				var t: Tower = TW.create(p); t.choose(["yagura", "onmyo"][bi % 2], false); bi += 1
				for lv in 3:
					var o: Array = t.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
					if o.is_empty(): break
					t.kp = 1e5; t.choose(o[(bi / 2 + lv) % o.size()], false)
				t.enh = 8; t.compute_stats()
			var all := []
			for i in 220:
				var p: GamePath = B.paths[i % B.paths.size()]
				var e: Foe = E.spawn(KINDS[i % 8], p, p.ext_s + (i % 55), (i % 5) - 2.0, {"grown": true})
				if e: e.hp *= 400.0; e.max_hp *= 400.0; all.append(e)
			var d0 := 0.0
			for e in all: d0 += e.dist
			for i in int(20.0 * hz): G.step_sim(1.0 / hz)
			for e in all:
				life += 1.0 - clampf(e.hp / e.max_hp, 0.0, 1.0) if e.alive else 1.0; k += 0.0 if e.alive else 1.0; way += e.dist
			way -= d0; gate += B.gate_max - B.gate
		res[hz] = [k / seeds, life / seeds, way / seeds, gate / seeds]
		print("STEPS %2.0f a second: %.0f of 220 killed, life taken %.1f, %.0f m walked, gate lost %.0f" % [hz, res[hz][0], res[hz][1], res[hz][2], res[hz][3]])
	var ok := true
	for hz in res: for j in 3: if absf(res[hz][j] / maxf(1.0, res[25.0][j]) - 1.0) > 0.25: ok = false
	print("STEP LENGTH ", "PASS" if ok else "FAIL"); quit(0 if ok else 1)
