extends SceneTree
## The chain sickle tower with him in the seat, its chain thrown at bare ground: the foes it sweeps over must be hurt. (The first bite used to be a
## script error, a foe compared with the ground point it was thrown at, and that stops the game.)
## godot --headless --fixed-fps 60 --path . --script tests/chain_ground_test.gd
func fr(n := 1) -> void: for i in n: await process_frame
func _init() -> void:
	await fr(); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var G := root.get_node("Game"); var E := root.get_node("Enemies"); var W := root.get_node("World"); var P := root.get_node("Possess")
	root.get_node("Save").data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}
	G.dev_enter(0); await fr(50); G.dev.close()
	if G.story.on: G.story.finish()
	var pl = W.plots[0]; pl.open = true; var path: Array = P.form_path("kusarigama"); var t: Object = G.raise_tower(pl, path[0], true)
	for f in path.slice(1): t.choose(f, false)
	await fr(30); P.enter(t); await fr(40)
	var foes := []
	for i in 14:
		var a := i * TAU / 14
		for r in [4.0, 7.0]:
			var e = E.spawn("kohitsuji", W.paths[0], W.paths[0].L * 0.5, 0.0, {"hp_mul": 1e5})
			e.x = t.x + sin(a) * r; e.z = t.z + cos(a) * r; e.em_x = e.x; e.em_z = e.z; e.em_y = t.y; e.em_t = 0.0; e.em_d = 1e6; foes.append([e, e.hp + e.plates])
	var lash := 0; var hurt := 0.0
	for i in 900:
		P.fake_input = {"lmb": i % 60 < 50}; P.pitch = -0.35 + 0.3 * sin(i * 0.02); P.yaw += 0.01
		await fr()
		var on_ground := false
		for c in t.chains: if c.e is Dictionary: on_ground = true
		var now := 0.0
		for q in foes: now += q[1] - (q[0].hp + q[0].plates); q[1] = q[0].hp + q[0].plates
		if on_ground: lash += 1; hurt += now
	var ok: bool = P.active == t and lash > 60 and hurt > 0.0
	print("CHAIN GROUND %s: %d frames with the chain on bare ground, %.0f damage in them" % ["PASS" if ok else "FAIL", lash, hurt]); quit(0 if ok else 1)
