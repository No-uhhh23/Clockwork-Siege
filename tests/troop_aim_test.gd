extends SceneTree
## Troops that shoot (archers, gunners, mages...): a foe away from its road (thrown, hunting, clawing) or held by the wall is aimed at where it stands,
## as the towers do (off_road_test), and a foe walking its road is still led. How far each shot's line passes the foe, in metres, from where it is then.
##   godot --headless --fixed-fps 60 --path . --script tests/troop_aim_test.gd   (TROOP AIM PASS / FAIL)
func _init() -> void:
	await process_frame; root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var TW := root.get_node("Towers"); var E := root.get_node("Enemies"); var K := root.get_node("Combat"); var UN := root.get_node("Units")
	for i in 10: await process_frame
	G.dev_enter(0); G.dev.close()
	for i in 30: await process_frame
	var T: Dictionary = root.get_node("KsData").table("towers"); var pl = W.plots[0]; var bad := []; var n := 0
	for id: String in T:
		var U: Variant = T[id].get("stats", T[id].get("st", {})).get("units")
		if T[id].br != "A" or not (U is Dictionary) or not U.has("ranged") or U.ranged.has("kind"): continue   # (chain and rail strike at once)
		if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true; var t = G.raise_tower(pl, P.form_path(id)[0], true); t.no_anim = true; n += 1
		for f in P.form_path(id).slice(1): t.choose(f, false)
		t.no_anim = false; var row := "%-9s" % id
		for i in 90: await process_frame
		for how in ["off", "wall", "road"]:
			E.clear(); K.projs.clear(); G.dev.spawn("inu"); await process_frame
			var e = E.list[0]; e.hp = 1e6; e.max_hp = 1e6; var u = t.units[0]; var miss := []
			if how == "wall":
				e.s = e.path.L - 1.0
				for i in 120:
					await process_frame
					if e.at_wall: break
			for i in 12:
				var a := i * 0.52
				if how == "off":
					e.em_x = t.x + sin(a) * 9.0; e.em_z = t.z + cos(a) * 9.0; e.em_y = W.height(e.em_x, e.em_z); e.em_h = 0.0; e.em_t = 0.0; e.em_d = 1e6
				elif how == "road": e.s = e.path.L * 0.4 + i
				if how == "wall" and not e.at_wall: break
				await process_frame; await process_frame
				var x: float = e.x; var z: float = e.z
				u.x = x + sin(a * 2.0) * 6.0; u.z = z + cos(a * 2.0) * 6.0; u.y = W.height(u.x, u.z)
				K.projs.clear(); u.yaw = atan2(x - u.x, z - u.z); UN.unit_shoot(u, t, U.ranged)
				for p in K.projs:
					if p.target != null: continue   # (a homing shot finds it by itself)
					var v := Vector2(p.vx, p.vz).normalized(); miss.append(absf(v.cross(Vector2(x - p.x, z - p.z))))
			miss.sort(); var m: float = miss[miss.size() / 2] if miss.size() else -1.0; row += "  %s %.2f (%d)" % [how, m, miss.size()]
			if (how != "road" and m > 0.8) or (U.ranged.get("homing") == null and miss.size() < 6): bad.append(id + " " + how)
		print("  ", row)
	print("TROOP AIM %s: %d forms, aimed beside it: %s" % ["PASS" if bad.is_empty() and n > 5 else "FAIL", n, bad]); quit(bad.size())
