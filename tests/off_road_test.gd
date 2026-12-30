extends SceneTree
## Every tower that shoots, by itself and fired by hand: a foe that stands away from its road (thrown, hunting, clawing at a tower) is hit where it stands.
## (Combat.lead aimed at the road: arrows, bullets and shells never hurt such a foe.)
##   godot --headless --fixed-fps 60 --path . --script tests/off_road_test.gd   (OFF ROAD PASS / FAIL)
func _init() -> void:
	await process_frame; root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var TW := root.get_node("Towers"); var E := root.get_node("Enemies"); var K := root.get_node("Combat")
	for i in 10: await process_frame
	G.dev_enter(0); G.dev.close()
	for i in 30: await process_frame
	var T: Dictionary = root.get_node("KsData").table("towers"); var pl = W.plots[0]; var bad := []; var n := 0; var rows := []
	for id: String in T:
		if T[id].br == "A": continue
		if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true; var t = G.raise_tower(pl, P.form_path(id)[0], true); t.no_anim = true; n += 1
		for f in P.form_path(id).slice(1): t.choose(f, false)
		t.no_anim = false; E.clear(); K.projs.clear(); G.dev.spawn("inu"); await process_frame
		var e = E.list[0]; e.hp = 1e6; var a := n * 1.3; var ex: float = t.x + sin(a) * 11.0; var ez: float = t.z + cos(a) * 11.0
		for i in 420:
			e.em_x = ex; e.em_z = ez; e.em_y = W.height(ex, ez); e.em_h = 0.0; e.em_t = 0.0; e.em_d = 1e6
			await process_frame
			if 1e6 - e.hp > 1.0 and i > 60: break
		rows.append("%s %d" % [id, roundi(1e6 - e.hp)])
		if 1e6 - e.hp < 1.0: bad.append(id)
	print("  ", rows)
	print("OFF ROAD %s: %d towers, never hurt it: %s" % ["PASS" if bad.is_empty() and n > 20 else "FAIL", n, bad]); quit(bad.size())
