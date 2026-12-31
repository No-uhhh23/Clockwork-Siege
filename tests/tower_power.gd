extends SceneTree
## How strong every shooting tower really is: four of a kind among the real foes of a real wave, topped up as they fall. Prints, for each form and vow, the damage a second
## one tower does (what the foes really lost: nothing for overkill) among few foes, in a crowd, and against three huge ones, and the kills a second in the crowd.
## godot --headless --path . --fixed-fps 60 --script tests/tower_power.gd -- [--part=0/4] [--only=a,b] [--secs=10] [--seed=1]
##   stage by tier: 1 and 2 = realm 1 wave 9; 3 = realm 3 wave 22, 3 reinforcements; vows = realm 6 wave 38, 8 reinforcements
const DT := 1.0 / 30.0
const STAGE := {1: [0, 9, 1], 2: [0, 9, 1], 3: [2, 22, 3], 4: [5, 38, 8]}
const FIELD := {"few": 25, "crowd": 160, "big": 3}
func _init() -> void:
	await process_frame
	var o := {"part": "0/1", "only": "", "secs": "10", "seed": "1"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var W := root.get_node("World"); var TW := root.get_node("Towers"); var Cb := root.get_node("Combat"); var P := root.get_node("Possess"); var D := root.get_node("KsData"); var S := root.get_node("Save"); var Wv := root.get_node("Waves"); var C := root.get_node("Captain")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false; S.data.unlocked = 6
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var only: Array = Array(str(o.only).split(",", false)); var jobs := []
	for id in T.keys() + V.keys():
		var form: String = id if T.has(id) else str(V[id].form)
		if T[form].st.kind == "units" or T[form].br == "A" or (only.size() and not id in only): continue
		jobs.append([4 if V.has(id) else int(T[form].tier), form, id])
	jobs.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and str(a[2]) < str(b[2])))
	var pt := str(o.part).split("/"); var mine := []
	for i in jobs.size(): if i % int(pt[1]) == int(pt[0]): mine.append(jobs[i])
	var realm := -1
	G.set_physics_process(false)
	for j in mine:
		var sg: Array = STAGE[j[0]]
		if realm != sg[0]:
			realm = sg[0]; G.start_battle(realm, null)
			for i in 10: await process_frame
			G.dares.on = false; G.omens.on = false; G.gold_ram.on = false; G.swarm.on = false; C.player_input = false; C.set_process(false)
		var res := {}; var kps := 0.0
		for f in FIELD:
			seed(int(o.seed) * 100 + 7)
			for pl in W.plots:
				if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
			E.clear(); Cb.clear(); B.spawners = []; B.wave = sg[1]; var wd: Dictionary = Wv.make(realm, sg[1]); B.wave_data = wd; B.state = "wave"
			var bag := []   # the wave's own mix of foes
			for g in wd.groups:
				for i in clampi(int(g.count), 1, 40): bag.append([g.id, float(wd.hp_mul) * float(g.get("hp_k", 1.0))])
			var mine_t := []
			for i in 4:
				var pl = W.plots[i]; pl.open = true
				var t: Tower = G.raise_tower(pl, P.form_path(j[1])[0], true); t.no_anim = true
				for x in P.form_path(j[1]).slice(1) + ([j[2]] if j[0] == 4 else []): t.choose(x, false)
				t.enh = sg[2]; t.compute_stats(); mine_t.append(t)
			var n := int(float(o.secs) / DT); var warm := int(3.0 / DT); var h := 0; var d0 := 0.0; var k0 := 0
			for s in n + warm:
				while E.list.size() < FIELD[f]:
					var p: GamePath = B.paths[h % B.paths.size()]; var b: Array = bag[randi() % bag.size()]
					if E.spawn(b[0], p, p.L - randf_range(14, 60), randf_range(-2.6, 2.6), {"hp_mul": b[1] * (400.0 if f == "big" else 1.0), "wave": sg[1], "grown": true}) == null: break
					h += 1
				B.gate = B.gate_max; C.hp = C.hp_max
				if s == warm:
					for t in mine_t: d0 += t.dmg_total; k0 += t.kills
				for t in mine_t: t.stars = 0; t.xp = 0.0; t.dur = t.dur_max
				G.step_sim(DT)
				if s % 10 == 0: await process_frame
			var d1 := 0.0; var k1 := 0
			for t in mine_t: d1 += t.dmg_total; k1 += t.kills
			res[f] = (d1 - d0) / 4.0 / float(o.secs)
			if f == "crowd": kps = (k1 - k0) / 4.0 / float(o.secs)
		print("TP %d %-13s %-13s few %8.0f crowd %8.0f big %8.0f kills %5.2f paper %7.0f" % [j[0], j[1], j[2], res.few, res.crowd, res.big, kps, TW.list[0].god_dps()])
	quit()
