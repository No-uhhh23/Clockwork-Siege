extends SceneTree
## What a new player is told, and when: realm 1 from a fresh save with a scripted captain who follows the cards. Logs every lesson, tip, note,
## toast, banner and foe card with its second and wave, to see gaps, pile-ups and flicker. A measuring tool: read the log, it has no pass or fail.
## godot --headless --path . --fixed-fps 60 --script tests/new_player.gd -- [--t=150 seconds of play] [--wave=4: start there, three towers and gold] [--passive: he never strikes]
var t0 := 0.0; var last := {}
var H: Node; var B: Node; var C: Node; var G: Node; var E: Node; var P: Node; var L: Node
func say(k: String, s: String) -> void:
	if last.get(k) == s: return
	last[k] = s
	if s != "": print("%6.1f w%d %-7s %s" % [Engine.get_physics_frames() / 60.0 - t0, B.wave, k, s.replace("\n", " / ")])
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	H = root.get_node("Hud"); B = root.get_node("Battle"); C = root.get_node("Captain"); G = root.get_node("Game"); E = root.get_node("Enemies"); P = root.get_node("Possess"); L = root.get_node("Loot")
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	root.get_node("UI").start_battle(0, null)
	for i in 900:
		await process_frame
		if B.active and not B.attract: break
	if G.story.on: G.story.stop() if G.story.has_method("stop") else G.story.finish()
	var g: Node = H.guide
	for ev in ["heartLost", "captainDown", "possessEnter", "captainThrow", "waveClear", "enhance", "upgradedAll", "towerBuilt", "armsFound", "gearFound", "relicPicked"]:
		root.get_node("Bus").on(ev, func(_a = null, _b = null, _c = null): print("       . ", ev, " w", B.wave, " gold ", int(L.gold)))
	var LIM := 420.0; var hold_t := 0.0; var in_t := 0.0; var seen := {}; var tap := 0.0; var passive := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--t="): LIM = float(a.substr(4))
		if a == "--passive": passive = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="):
			B.wave = int(a.substr(7)); root.get_node("Save").data.story.lessons = 1; B.rights = 3; L.gold = 260.0; B.hold_first = false; g._l_pend = false
			for i in 3: G.raise_tower(root.get_node("World").plots[i], ["yagura", "onmyo", "heisha"][i], true)
	var clk := 0.0; var act_t := 0.0
	while clk < LIM:
		await process_frame
		clk += 1 / 60.0
		t0 = Engine.get_physics_frames() / 60.0 - clk
		say("LESSON", (g.l_title.text + " | " + g.l_keys.get_parsed_text() + " | " + g.l_sub.get_parsed_text() + " | " + g.l_why.text) if g.l_active else "")
		say("TIP", (g.c_title.text + " | " + g.c_text.get_parsed_text() + " | " + g.c_sub.get_parsed_text()) if g.cur != null and g.card.visible else "")
		say("KEYS", H.key_l.get_parsed_text() if H.key_l.visible else "")
		say("GOAL", H.goal_l.get_parsed_text() if H.goal_l.visible else "")
		say("FOE", str(H.intro.cur.id) if H.intro.cur != null else "")
		for box in [H.toasts, H.cards, H.intro.cards, H.banner_l]:
			for c in box.get_children():
				if seen.has(c.get_instance_id()) or not c.visible: continue
				seen[c.get_instance_id()] = 1
				var s := ""
				for q in c.find_children("*", "", true, false):
					if q is Label: s += q.text + " / "
					elif q is RichTextLabel: s += q.get_parsed_text() + " / "
				print("%6.1f w%d %-7s %s" % [clk, B.wave, {H.toasts: "toast", H.cards: "note", H.intro.cards: "foecard"}.get(box, "banner"), s])
		if B.state in ["victory", "defeat"]: print("END ", B.state); break
		act_t -= 1 / 60.0
		# play
		if H.intro.cur != null or paused: continue
		var U: Node = root.get_node("UI")
		if U.mode != "none" and act_t <= 0: print("  menu open ", U.mode); U.clear(); act_t = 1.0
		if B.state == "prep" and g.l_active and act_t <= 0 and clk > 8: B.call_wave(); act_t = 1.0
		if B.state == "between" and g.l_active and is_same(g.lessons, g.castle_steps) and act_t <= 0:
			act_t = 2.5
			match str(g.lessons[g.l_i].id):
				"castle": if C.ctl or P.active: C.leap_castle(P.active if P.active else null, false)
				"upall":
					var b: Variant = H.ui_el("upall")
					if b: b.pressed.emit()
				"out": C.pop_out()
			continue
		if P.active:
			in_t += 1 / 60.0; g.fire_t += 1 / 60.0
			if in_t > 5.0: in_t = 0.0; P.exit("foot")
			continue
		if not C.ctl: continue
		if B.rights > 0 and act_t <= 0 and clk - float(last.get("_b", 0)) > 6:
			var pls: Array = g.open_plots()
			if pls.size(): G.raise_tower(pls[0], ["yagura", "onmyo", "heisha"][g.towers().size() % 3]); last["_b"] = clk
		if g.l_active and str(g.lessons[g.l_i].id) == "climb" and g.towers().size() and act_t <= 0 and g.ok_t <= 0: act_t = 4.0; C.request_tower(g.towers()[0], {"player": true}); continue
		if g.cur != null and g.shown_t > 6.0 and act_t <= 0:
			act_t = 2.0
			match g.cur.id:
				"gold": for t in g.towers(): if t.enhance(): break
				"throw": C.throws.throw_it()
		var I: Dictionary = C.inp; C.player_input = false
		I.atk = false; I.atk_down = false; I.move = Vector2.ZERO; I.sprint = false
		var tg = null; var bd := 1e9
		for e in E.list:
			if not e.alive or e.untargetable: continue
			var d := Vector2(e.x - C.x, e.z - C.z).length() + Vector2(e.x, e.z).length() * 0.5
			if d < bd: bd = d; tg = e
		if tg and not passive:
			var d := Vector2(tg.x - C.x, tg.z - C.z); C.cam_yaw = atan2(d.x, d.y)
			var nr: float = d.length() - float(tg.def.get("rad", 1.0)) * tg.scale
			if nr > 1.8: I.move = Vector2(0, 1); I.sprint = nr > 8.0
			tap -= 1 / 60.0
			if nr < 3.0 and tap <= 0: tap = 0.22; I.atk_down = true; I.atk = true; I.atk_held = 0.0
		elif tg and passive:
			var d := Vector2(tg.x - C.x, tg.z - C.z); C.cam_yaw = atan2(d.x, d.y); I.move = Vector2(0, 1) if d.length() > 2 else Vector2.ZERO
	print("done tips ", g.S().done.keys(), " lessons ", root.get_node("Save").data.story)
	quit()
