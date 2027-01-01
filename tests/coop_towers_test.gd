extends "res://tests/coop_menu_test.gd"
## Co-op, the rest: the friend in one tower of every kind (overdrive too) and at the head of a squad, then a battle won and one lost together.
##   T=coop_towers_test tools/net/coop_menu.sh DIR
func forms() -> Array:   # one of each kind of fire
	var T: Dictionary = root.get_node("KsData").table("towers"); var seen := {}; var out := []
	var way := T.keys().filter(func(k): return T[k] is Dictionary and int(T[k].get("tier", 0)) == 1); var n0 := 0
	while n0 < way.size():   # (only what a player can build: the table keeps old forms too)
		for q in (T[way[n0]].get("next") if T[way[n0]].get("next") is Array else []): if T.has(q) and not way.has(q): way.append(q)
		n0 += 1
	for k in way:
		var st: Variant = T[k].get("st") if T[k] is Dictionary else null
		if not (st is Dictionary) or int(T[k].get("tier", 0)) < 2: continue
		var s := "%s %s %s" % [st.get("kind"), st.has("spin"), st.has("streams")]
		if not seen.has(s): seen[s] = 1; out.append(k)
	return out
func kind_of(t: Object) -> String: return "%s %s" % [t.form, t.st.get("kind")]
func near_road(t: Variant) -> Array:
	var at := [0, 0.0, 1e9]
	for i in B.paths.size():
		for q in range(0, B.paths[i].n, 8):
			var d: float = Vector2(B.paths[i].x[q], B.paths[i].z[q]).distance_to(Vector2(t.x, t.z))
			if d < at[2]: at = [i, q * 0.25, d]
	return at

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line(); mark("hosting"); await sync("waits")
	S.data.castle = root.get_node("Castle").expected_castle(4, false); G.start_battle(1); await frames(10); B.gate_max = 1e7; B.gate = 1e7
	var F := forms(); var free: Array = plots().filter(func(p): return near_road(p)[2] < 14.0)
	print("   kinds ", F.size(), ", places ", free.size())
	await until(func(): return M.live, "the friend", 60); await frames(20)
	for i in F.size():
		B.gate = B.gate_max; B.hearts = 3   # (a battle lost halfway made every later tower "not count")
		var p: Variant = free[i % free.size()]
		if p.tower: p.tower.destroy(); p.tower.form = null; TW.list.erase(p.tower); p.tower = null
		p.open = true; var t: Object = TW.build(p, P.form_path(F[i])); ok(t.form == F[i], "not built: " + F[i]); var nm := kind_of(t); M._rec_t = 0.0; await wait(0.4)
		var at := near_road(t); var e: Object = E.spawn("ne", B.paths[at[0]], maxf(0.0, at[1] - 3.0), 0.0, {"hp_mul": 1000.0}); e.spd_mul = 0.05
		var h0: float = M.stat.his; write("uid%d" % i, e.uid & 0xffff); write("plot%d" % i, plots().find(p)); mark("go%d" % i); await sync("did%d" % i, 30); await wait(0.5)
		var d: float = M.stat.his - h0; write("dealt%d" % i, int(d)); mark("ok%d" % i); await sync("out%d" % i)
		if t.form: P.exit("map") if P.active == t else null; t.destroy(); t.form = null; TW.list.erase(t); p.tower = null
		if e.alive: E.damage(e, 1e9, "true", null)
		var there := read("sent%d" % i); print("   %-22s host counts %7.0f, friend saw %7d" % [nm, d, there]); ok(d > 0.2 * there and there > 0, nm + " does not count"); ok(not t.guest_in, "still marked")
	# won together, on to the next, lost together, again
	B.wave = 49; B.victory(); await wait(2.5); ok(G.triumph.on, "no celebration"); G.triumph.finish(); ok(UI.mode == "result", "no result here"); await sync("won"); G.start_battle(2); await until(func(): return M.live, "he follows", 60); mark("next"); await sync("next")
	B.gate = 0.0; B.defeat(); await until(func(): return UI.mode == "result", "defeat's result", 25); await sync("lost"); G.start_battle(2); await until(func(): return M.live, "he follows again", 60); mark("again"); await sync("again")

func join() -> void:
	S.data.maps = {"x": {"won": true}}; var r0: float = S.data.cxp + 1e6 * S.data.rank
	await sync("hosting", 90); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); M = Net.co; bad_line(); mark("waits"); await until(func(): return M.live, "the battle", 60)
	for i in forms().size():
		await sync("go%d" % i, 60); var u := read("uid%d" % i); await until(func(): return M.by_id.has(u), "the foe"); var e: Object = M.by_id[u]; var pl: Variant = plots()[read("plot%d" % i)]
		await until(func(): return pl.tower != null and pl.tower.form == forms()[i], "the tower", 5); var t: Object = pl.tower
		P.enter(t); var s0: float = M.stat.his; var A: bool = t.branch == "A"
		if A: root.get_node("Captain").x = e.x + 3.0; root.get_node("Captain").z = e.z
		var T0 := Time.get_ticks_msec(); P.res = 100.0; var od := false; var tap := 0.0
		while Time.get_ticks_msec() - T0 < 4500:
			var cam := root.get_camera_3d().global_position; var c := Vector3(e.x, e.y + 0.8, e.z) - cam; P.yaw = atan2(c.x, c.z); P.pitch = asin(c.normalized().y)
			P.fake_input = {"lmb": Time.get_ticks_msec() / 700 % 4 != 0}
			if A: tap -= 0.016; load("res://tests/net_fighter.gd").drive(root.get_node("Captain"), E, tap); if tap <= 0.0: tap = 0.17
			if not od and Time.get_ticks_msec() - T0 > 2500 and P.active: od = true; P.overdrive()
			await process_frame
		if M.stat.his == s0: print("   nothing dealt: ", [i, root.get_node("Captain").mode, P.is_on(), P.active == t, e.alive, e.x, e.z, t.form, t.hp, paused, UI.mode, B.state, root.get_node("Captain").hp, B.hearts])
		P.fake_input = null; await wait(0.3); write("sent%d" % i, int(M.stat.his - s0)); mark("did%d" % i); await sync("ok%d" % i)
		if P.active: P.exit("foot")
		await until(func(): return M._said_post == -1, "out", 5); await wait(0.4); mark("out%d" % i)
	var TR: Node = root.get_node("Game").triumph; await until(func(): return TR.on, "the celebration", 25); await wait(0.8); var Cp: Node = root.get_node("Captain")
	var gap := Vector2(M.mate.x - Cp.x, M.mate.z - Cp.z).length(); ok(gap > 0.9 and gap < 1.6, "they do not stand side by side: %.2f m" % gap)
	await until(func(): return UI.mode == "result", "result", 25); ok(find_button("Leave your ally") != null and find_button("Campaign") == null, "result's buttons"); ok(S.data.maps.has("x") and M._snap.cxp + 1e6 * M._snap.rank > r0, "no rank XP"); ok(M._snap.maps.size() == 1, "his realms changed"); mark("won")
	await until(func(): return M.live and B.map_idx == 2, "next realm", 60); await frames(10); ok(UI.mode == "none", "result still open: " + UI.mode); mark("next"); await sync("next")
	await until(func(): return UI.mode == "result", "defeat's result", 30); mark("lost"); await until(func(): return M.live and B.state != "defeat", "again", 60); await frames(10); ok(UI.mode == "none", "defeat still open"); mark("again"); await sync("again")
	G.to_title(); await frames(5); ok(S.data.maps.size() == 1 and Net.co == null, "own save")
