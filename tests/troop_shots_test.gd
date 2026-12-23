extends SceneTree
## Barracks men who shoot (every form and vow with a ranged weapon): a foe stands in their reach: a shot must be heard, hurt him, be seen where it lands and, for
## lead, arrows, orbs, void and fire, mark the ground.
##   godot --headless --path . --script tests/troop_shots_test.gd [-- --part=0/2 --only=teppo]    (TROOP SHOTS PASS / FAIL)
## the forms on the way to this one, by what the menu offers (a form's "parent" is not always one that offers it: teppo)
func way(T: Dictionary, form: String) -> Array:
	for p in T: if form in T[p].get("next", []): return way(T, p) + [form]
	return [form]

func _init() -> void:
	var only: Array = []; var part := [0, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--part="): part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var W := root.get_node("World"); var C := root.get_node("Combat"); var Gr := root.get_node("Ground")
	var TW := root.get_node("Towers"); var E := root.get_node("Enemies"); var S := root.get_node("Sfx"); var F := root.get_node("FX"); var U := root.get_node("Units"); var D := root.get_node("KsData"); var Sv: Node = root.get_node("Save")
	for i in 10: await process_frame
	Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	Sv.settings().quality = "high"; root.get_node("Perf").apply_settings()   # (the lightest tier burns no ground)
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	F.manual = true; G.set_physics_process(false); G.set_process(false); S.set_process(false)
	for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var pl = W.plots[0]; var bad: Array = []; var n := 0; var ix := -1
	for id in T.keys() + V.keys():
		var form: String = id if T.has(id) else str(V[id].form)
		if not T.has(form) or T[form].br != "A" or (only.size() and not id in only): continue
		if pl.tower: pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, way(T, form)[0], true); t.no_anim = true
		for f in way(T, form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
		t.no_anim = false
		if only.size(): print("  ", id, " stands as ", t.form, " vow ", t.vow, " ranged ", t.st.get("units", {}).get("ranged") if t.st.get("units") is Dictionary else null)
		if not (t.st.get("units") is Dictionary) or not (t.st.units.get("ranged") is Dictionary): continue
		ix += 1
		if ix % part[1] != part[0]: continue
		n += 1; C.clear(); F.clear(); Gr.clear(); E.list.clear(); KsHitFx._at.clear(); KsHitFx.count = 0; S._q.clear()
		var R: Dictionary = t.st.units.ranged; var d := float(R.range) * 0.8
		U.sync_tower(t, true)
		for i in 90: U.update(0.0166); C.update(0.0166); t.update(0.0166)   # they come out
		var men: Array = U.list.filter(func(u): return u.tower == t) if "tower" in (U.list[0] if U.list.size() else t) else U.list
		var m: Vector3 = Vector3(men[0].x, 0, men[0].z) if men.size() else Vector3(t.x + 4, 0, t.z)
		var q := Vector2(m.x + d, m.z); var r = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - Vector2(0, 10), q, q + Vector2(0, 10)])); r.ground = true
		var foe = E.spawn("inu", r, 10.0, 0.0); foe.max_hp = 1e9; foe.hp = 1e9; var heard := {}; var hurt := 0; var gone := 0.0
		for i in 420:
			foe.s = 10.0; foe.stun_t = 9.0; foe.kb_v = 0.0; foe.plates = 0.0; E.update(0.0166); foe.s = 10.0
			S._now += 0.0166; U.update(0.0166); t.update(0.0166); C.update(0.0166)
			if foe.hp < 1e9: hurt += 1; gone += 1e9 - foe.hp; foe.hp = 1e9
			for it in S._q: heard[it.name] = heard.get(it.name, 0) + 1
			for v in S._rip: heard["(roar)"] = 1
			S._q.clear(); F.update(0.0166)
			if i % 12 == 0: OS.delay_msec(1)
		var why := ""
		if men.is_empty(): why += " NO-MEN"
		if heard.is_empty(): why += " SILENT"
		if hurt == 0: why += " NO-DAMAGE"
		if KsHitFx.count == 0 and str(R.get("proj")) not in ["fireball", "rocket"]: why += " NO-HIT-FX"
		if Gr.n == 0 and Gr.live == 0: why += " NO-MARK"
		print("  %-10s %-8s %-8s men %d hurt %3d hits seen %3d marks %3d heard %s%s" % [id, R.get("kind", "shot"), R.get("proj", "bullet"), men.size(), hurt, KsHitFx.count, Gr.n, heard, why])
		if why != "": bad.append(id + why)
	print("TROOP SHOTS %s: %d barracks, lacking: %s" % ["PASS" if bad.is_empty() and n > 0 else "FAIL", n, bad]); quit(1 if bad.size() else 0)
