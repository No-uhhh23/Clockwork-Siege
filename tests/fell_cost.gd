extends SceneTree
## How much falling trees weigh in a real battle: a wave's own foes against a field of exploding towers, nobody driving. Prints trees felled, foes hit, and their share of all damage.
##   godot --headless --fixed-fps 60 --path . --script tests/fell_cost.gd -- --map=2 --wave=12 --waves=4
func _init() -> void:
	var o := {"map": "2", "wave": "12", "waves": "4"}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies"); var TW: Node = root.get_node("Towers"); var S: Node = root.get_node("Save")
	S.data.story = {"intro": 99}; S.settings().intros = false; S.data.unlocked = 12; S.data.capXp = 9000.0
	root.get_node("UI").start_battle(int(o.map), null); for i in 400: if i < 20 or G._loading_up(): await process_frame
	var T: Dictionary = root.get_node("KsData").table("towers"); var forms := T.keys().filter(func(k): return T[k].br == "C" and int(T[k].tier) == 3 and T[k].st.kind != "units"); print("FORMS ", forms)
	for q in mini(9, W.plots.size()): TW.build(W.plots[q], root.get_node("Possess").form_path(forms[q % forms.size()]))
	G.speed = 3; var life := 0.0; var t := 0; var was := {}
	for w in int(o.waves):
		B.wave = int(o.wave) + w; B.next_wave = root.get_node("Waves").make(int(o.map), B.wave); B.start_wave()
		for i in 1300:
			await process_frame; t += 1; B.hearts = 3
			for e in E.list: var h: float = e.hp + e.plates; life += maxf(0.0, was.get(e, h) - h); was[e] = h
			if B.state != "wave": break
		was.clear()
	var F: KsFell = W.fell; print("COST realm %d: %d frames, %d of %d trees felled, %d blows on foes, %.0f of about %.0f damage seen (%.1f%%), kills %s" % [int(o.map) + 1, t, F.n_down, F.trees.size(), F.n_crush, F.d_crush, life, 100.0 * F.d_crush / maxf(1.0, life), B.stats.get("kills")]); quit()
