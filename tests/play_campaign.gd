extends SceneTree
## The campaign from a fresh save as a player holds it: only keys, mouse moves and clicks (through Input, so routing and focus count), from the title
## through the opening and the lessons into the waves. He does what the cards tell him, builds, upgrades, fights, climbs into towers. A picture at
## every new screen and through every wave, and a log of all he is told. A measuring tool: read the log and the pictures.
##   HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --path . \
##     --script tests/play_campaign.gd -- --real-save --out=DIR [--waves=20] [--mins=60 of play] [--pics=260]; a HOME that holds a save goes on from there
var hurt := false
var H: Node; var B: Node; var C: Node; var G: Node; var E: Node; var P: Node; var L: Node; var U: Node; var W: Node; var S: Node
var out := "/tmp/play"; var waves := 20; var mins := 60.0; var pics := 260
var clk := 0.0; var held := {}; var seen := {}; var last := {}; var shots := 0; var q: Array = []; var act := 0.0
var sens := 0.002; var tw := -1; var chore_i := 0; var chore_t := 0.0; var in_t := 0.0; var visited := -1; var climbed := -1; var spent := -1; var tap := 0.0; var stuck := 0.0; var px := Vector2.ZERO; var down := false; var skip_story := false; var skip := {}

func say(k: String, s: String) -> void:
	if last.get(k) == s: return
	last[k] = s
	if s.strip_edges() != "": print("%6.1f w%d %-7s %s" % [clk, B.wave, k, s.replace("\n", " / ")])
func shot(n: String) -> void:
	if shots >= pics: return
	shots += 1
	var ms := Time.get_ticks_msec()
	root.scaling_3d_scale = 0.6; RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	var f := "%03d_w%02d_%s" % [shots, B.wave, n]
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, f], 0.82); RenderingServer.render_loop_enabled = false
	print("%6.1f w%d PICTURE %s (%d ms)" % [clk, B.wave, f, Time.get_ticks_msec() - ms])
func key(k: int, on: bool) -> void:
	if held.get(k, false) == on: return
	held[k] = on
	var e := InputEventKey.new(); e.keycode = k as Key; e.physical_keycode = k as Key; e.pressed = on; Input.parse_input_event(e)
func press(k: int, n := 5) -> void:
	key(k, true)
	for i in n: await process_frame
	key(k, false)
	for i in 3: await process_frame
	clk += (n + 3) / 60.0
func mouse(b: int, on: bool, at := Vector2(-1, -1)) -> void:
	if held.get("m%d" % b, false) == on: return
	held["m%d" % b] = on
	var e := InputEventMouseButton.new(); e.button_index = b as MouseButton; e.pressed = on; e.position = at if at.x >= 0 else Vector2(root.size) / 2; e.global_position = e.position; Input.parse_input_event(e)
func click(c: Control) -> void:
	var at: Vector2 = c.get_global_transform_with_canvas() * (c.size / 2) * (Vector2(root.size) / root.get_visible_rect().size)
	var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; Input.parse_input_event(m)
	for i in 3: await process_frame
	mouse(1, true, at)
	for i in 4: await process_frame
	mouse(1, false, at)
	for i in 6: await process_frame
	clk += 13 / 60.0
func look(x: float, y: float, z: float) -> float:   # the mouse turns the view towards a point
	var cam := root.get_camera_3d(); var f := -cam.global_basis.z; var d := Vector3(x, y, z) - cam.global_position
	var a := angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); var b := asin(clampf(d.normalized().y, -1, 1)) - asin(clampf(f.y, -1, 1))
	var m := InputEventMouseMotion.new(); m.relative = Vector2(clampf(-a * 170.0, -90, 90), clampf(-b * 120.0, -30, 30)); m.position = Vector2(root.size) / 2; Input.parse_input_event(m)
	return absf(a)
func buttons() -> Array:
	return root.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and b.get_global_rect().size.x > 4)
func txt(b: Node) -> String:
	var s: String = b.text if b is Button else ""
	for q2 in b.find_children("*", "", true, false):
		if q2 is Label: s += " " + q2.text
		elif q2 is RichTextLabel: s += " " + q2.get_parsed_text()
	return s.strip_edges()
func find_btn(words: Array) -> Control:
	var L2 := buttons()
	for w: String in words:
		for b in L2: if txt(b).to_lower().contains(w.to_lower()): return b
	return null
func let_go() -> void:
	for k in [KEY_W, KEY_SHIFT, KEY_S]: key(k, false)
	mouse(1, false); mouse(2, false)
func tells() -> void:
	var g: Node = H.guide
	if g == null: return
	say("LESSON", (g.l_title.text + " | " + g.l_keys.get_parsed_text() + " | " + g.l_sub.get_parsed_text() + " | " + g.l_why.text) if g.l_active else "")
	say("TIP", (g.c_title.text + " | " + g.c_text.get_parsed_text() + " | " + g.c_sub.get_parsed_text()) if g.cur != null and g.card.visible else "")
	say("KEYS", H.key_l.get_parsed_text() if H.key_l.is_visible_in_tree() else "")
	say("GOAL", H.goal_l.get_parsed_text() if H.goal_l.is_visible_in_tree() else "")
	say("PROMPT", H.foot.prompt.get_parsed_text() if H.foot and H.foot.prompt is RichTextLabel and H.foot.prompt.is_visible_in_tree() else (H.foot.prompt.text if H.foot and H.foot.prompt.is_visible_in_tree() else ""))
	for box in [H.toasts, H.cards, H.intro.cards, H.banner_l]:
		for c in box.get_children():
			if seen.has(c.get_instance_id()) or not c.is_visible_in_tree(): continue
			seen[c.get_instance_id()] = 1
			print("%6.1f w%d %-7s %s" % [clk, B.wave, {H.toasts: "toast", H.cards: "note", H.intro.cards: "foecard"}.get(box, "banner"), txt(c)])
			if box == H.banner_l or box == H.cards: q.append([clk + 0.5, "said"])

var hop := -1; var titan := -1; var titan_n := 0; var kills0 := -1; var kill_t := 0.0
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--waves="): waves = int(a.trim_prefix("--waves="))
		if a.begins_with("--pics="): pics = int(a.trim_prefix("--pics="))
		if a == "--skip": skip_story = true
		if a.begins_with("--mins="): mins = float(a.trim_prefix("--mins="))
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	H = root.get_node("Hud"); B = root.get_node("Battle"); C = root.get_node("Captain"); G = root.get_node("Game"); E = root.get_node("Enemies"); P = root.get_node("Possess"); L = root.get_node("Loot"); U = root.get_node("UI"); W = root.get_node("World"); S = root.get_node("Save")
	for ev in ["heartLost", "captainDown", "possessEnter", "waveClear", "enhance", "upgradedAll", "towerBuilt", "towerUp", "armsFound", "armsUpgrade", "gearFound", "relicPicked", "castleUps", "defeat", "leak"]:
		root.get_node("Bus").on(ev, func(a = null, _b = null, _c = null): print("%6.1f w%d      . %s %s gold %d gate %d hp %d" % [clk, B.wave, ev, str(a).left(60) if a is int or a is String or a is Dictionary else "", int(L.gold), int(B.gate), int(C.hp)]) if B.active and not B.attract else null)
	RenderingServer.render_loop_enabled = false
	S.settings().quality = "low"
	for i in 240: await process_frame
	print("mouse ", Input.mouse_mode, " window ", root.size, " realms ", S.data.unlocked); await shot("title")
	var t_wall := Time.get_ticks_msec()
	while clk < mins * 60.0 and Time.get_ticks_msec() - t_wall < 6900000:
		await process_frame
		clk += 1 / 60.0; act -= 1 / 60.0; tap -= 1 / 60.0
		if int(clk * 60) % 3 == 0: tells()
		if q.size() and clk > q[0][0]: var n: Array = q.pop_front(); q = q.filter(func(o): return o[0] - n[0] > 1.0); await shot(n[1])
		if B.wave > waves and not B.attract: break
		if G.story.on:
			let_go()
			if not seen.has("story%d" % int(clk / 12)): seen["story%d" % int(clk / 12)] = 1; await shot("story")
			if skip_story: key(KEY_ESCAPE, true)
			elif act <= 0: act = 1.4; await press(KEY_SPACE)
			continue
		if skip_story: key(KEY_ESCAPE, false); skip_story = false
		var kn: int = E.list.filter(func(e): return e.alive).size()
		if B.state != "wave" or kn != kills0: kills0 = kn; kill_t = clk
		if clk - kill_t > 25.0:   # nothing dies: who is left, and where?
			kill_t = clk; print("%6.1f w%d DRAGS captain %.0f %.0f %s spawners %d" % [clk, B.wave, C.x, C.z, C.mode, B.spawners.size()])
			for e in E.list.filter(func(q): return q.alive).slice(0, 6): print("      %s at %.1f %.1f y %.1f s %.1f of %.1f hp %.0f untargetable %s" % [e.id, e.x, e.z, e.y, e.s, e.path.L if e.path else -1.0, e.hp, e.untargetable])
			await shot("drags")
		if B.wave != tw and B.active and not B.attract:
			if B.wave < tw: hop = -1; visited = -1; climbed = -1; spent = -1   # (a lost battle, taken up again)
			if B.wave % 3 == 0: await press(KEY_Z)
			tw = B.wave; q.append([clk + 7.0, "wave"]); q.append([clk + 25.0, "wave"]); q.append([clk + 50.0, "wave"])
		if U.choice_open:
			let_go()
			if act <= 0: act = 0.6; await shot("choice"); say("CHOICE", " # ".join(buttons().map(txt))); print("  mouse ", Input.mouse_mode); await press(KEY_1)
			continue
		if U.mode != "none" and U.mode != "":
			let_go()
			if act > 0: continue
			var fg: Array = U.root.find_children("*", "", true, false).filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("ui/forge.gd"))
			if fg.size():
				if not seen.has("forge"): seen["forge"] = 1; await shot("ui_forge")
				act = 0.35; await press(KEY_SPACE); continue
			act = 0.8
			var key0: String = U.mode + str(buttons().size())
			if not seen.has(key0): seen[key0] = 1; await shot("ui_" + U.mode); say("SCREEN", U.mode + ": " + " # ".join(buttons().map(txt)).left(700))
			var b := find_btn(["Continue", "Resume", "Try again from", "Try again", "Start over", "March", "Begin", "New campaign", "Campaign", "Play", "Willow", "Kōfu", "Kofu", "Yes", "Continue"]) if not U.mode in ["armory", "weapons", "castle", "inventory", "pause"] else null
			if U.mode in ["armory", "weapons", "castle", "inventory"]:
				b = find_btn(["Forge", "Upgrade +", "Upgrade", "Hire", "Build"]) if in_t < 12 else null
				if b and "more" in txt(b): b = null
				in_t += 1.0
			if b: print("  click ", txt(b).left(60)); await click(b)
			else: await press(KEY_ESCAPE)
			continue
		if H.intro.cur != null:
			let_go()
			if act <= 0: act = 2.5; await shot("foe_" + str(H.intro.cur.id)); await press(KEY_SPACE)
			continue
		var tu: Object = U.tw
		if tu != null and tu.menu_t != null:   # a tower's own menu: the TITAN form, then out
			let_go()
			if act > 0: continue
			act = 1.0
			if not seen.has("titan%d" % titan_n): seen["titan%d" % titan_n] = 1; await shot("ui_tower"); say("TOWER", " # ".join(buttons().map(txt)).left(500))
			titan_n += 1
			var tb := find_btn(["Yes"]) if tu.god_ask != null else find_btn(["Ascend"])
			if tb != null and titan_n < 6: print("  click ", txt(tb).left(60)); await click(tb)
			else: titan_n = 0; await press(KEY_ESCAPE)
			continue
		if not B.active or B.attract or paused: continue
		if P.active:
			key(KEY_W, false); key(KEY_SHIFT, false); in_t += 1 / 60.0
			var e2 = near_foe(P.active.x, P.active.z) if in_t <= 10.0 or hop >= B.wave else null   # (one aim at a time: he is about to leap)
			if e2: look(e2.x, e2.y + 0.6, e2.z); mouse(1, true)
			else: mouse(1, false)
			if in_t > 3.0 and not seen.has("in%s" % P.active.form): seen["in%s" % P.active.form] = 1; await shot("in_" + P.active.form)
			if in_t > 10.0 and hop < B.wave:   # on to another tower, as the tip says
				var o = null
				for w in W.plots: if w.tower != null and w.tower.form and w.tower != P.active and (o == null or Vector2(w.x - P.active.x, w.z - P.active.z).length() < Vector2(o.x - P.active.x, o.z - P.active.z).length()): o = w.tower
				if o != null:
					mouse(1, false); look(o.x, o.y + 3.0, o.z)
					if in_t > 11.0: hop = B.wave; var was = P.active; await shot("leap"); in_t = 0.0; await press(KEY_E); await frames_(40); print("%6.1f w%d hop %s -> %s" % [clk, B.wave, was.form, P.active.form if P.active else "none"])
					continue
			if in_t > 14.0 or (e2 == null and in_t > 4.0 and in_t <= 10.0): in_t = 0.0; mouse(1, false); await press(KEY_Q)
			continue
		if C.in_castle():
			let_go(); in_t += 1 / 60.0
			if act <= 0:
				act = 0.7
				match chore_i:
					0: await shot("castle"); say("CASTLE", " # ".join(buttons().map(txt)).left(500)); chore_i = 1
					1: await press(KEY_G); chore_i = 2
					2: in_t = 0; await press(KEY_O); chore_i = 3
					_: await press(KEY_E); chore_i = 0
			continue
		if C.mode == "keep":   # up at the castle's cannon by R at the wall: a few shots, then out again
			let_go(); in_t += 1 / 60.0
			if in_t > 6.0 and act <= 0: in_t = 0.0; act = 1.0; await press(KEY_Q)
			continue
		if not C.ctl:
			if C.mode == "down" and not down: down = true; q.append([clk + 0.8, "down"])
			let_go(); continue
		down = false
		await foot()
	print("END wave %d gold %d hearts %d falls %d towers %d clock %.0f s, pictures %d, wall %d s" % [B.wave, int(L.gold), B.hearts, B.stats.get("falls", 0), G.get_node("/root/Towers").list.size(), clk, shots, (Time.get_ticks_msec() - t_wall) / 1000]); quit()

func frames_(n: int) -> void: for i in n: await process_frame
func near_foe(x: float, z: float):
	var tg = null; var bd := 1e9
	for e in E.list:
		if not e.alive or e.untargetable: continue
		var d := Vector2(e.x - x, e.z - z).length() + Vector2(e.x, e.z).length() * (0.4 if B.gate > B.gate_max * 0.8 else 3.0)   # the castle in trouble: home first
		if d < bd: bd = d; tg = e
	return tg
## walk to a point; true when there
func go(x: float, z: float, r: float) -> bool:
	var d := Vector2(x - C.x, z - C.z).length()
	var off := look(x, C.y + 1.5, z)
	if d < r and off < 0.3: key(KEY_W, false); key(KEY_SHIFT, false); return true
	key(KEY_W, off < 0.9 and d > r * 0.6); key(KEY_SHIFT, d > 12.0); mouse(1, false); mouse(2, false)
	chore_t += 1 / 60.0
	return false
func foot() -> void:
	var t = near_foe(C.x, C.z); var calm: bool = B.state != "wave" or t == null
	var close: bool = t != null and Vector2(t.x - C.x, t.z - C.z).length() < 14.0
	if chore_t > 25.0: chore_t = 0.0; skip[last.get("_c", "")] = clk + 60.0; print("%6.1f w%d gave up on: %s" % [clk, B.wave, last.get("_c", "")]); await shot("gave_up")
	if not close:
		# chores, as the cards tell him
		var pls: Array = H.guide.open_plots()
		if B.rights > 0 and pls.size() and chore("build"):
			pls.sort_custom(func(a, b): return Vector2(a.x, a.z).length() < Vector2(b.x, b.z).length())
			if go(pls[0].x, pls[0].z, 5.5) and act <= 0: 
				act = 0.8; chore_t = 0; await press(KEY_E)
				for i in 12: await process_frame
				if U.choice_open:
					await shot("build"); await press([KEY_3, KEY_1, KEY_2][W.plots.filter(func(p): return p.tower != null).size() % 3])
			return
		for r in L.relics:
			if chore("relic"):
				go(r.x, r.z, 0.5); return
		for r in L.gears:
			if chore("gear"):
				go(r.x, r.z, 0.5); return
		for w in W.plots:
			if w.tower != null and w.tower.form and w.tower.can_upgrade() and chore("form"):
				if go(w.x, w.z, 6.0) and act <= 0: act = 1.0; chore_t = 0; await press(KEY_U)
				return
		if titan < B.wave and calm:
			for w in W.plots:
				if w.tower != null and w.tower.form and w.tower.get("god") and not W.plots.any(func(o): return o.tower != null and o.tower.get("god_on")) and L.gold >= w.tower.god_cost() and chore("titan"):
					if go(w.x, w.z, 6.0) and act <= 0: act = 1.0; chore_t = 0; titan = B.wave; await press(KEY_U)
					return
		if (L.gold > 120 or L.carried() != null) and visited < B.wave and B.wave > 0 and calm and chore("castle"):
			if go(0, 0, root.get_node("Castle").wall_r() + 2.5) and act <= 0: act = 1.0; chore_t = 0; visited = B.wave; chore_i = 0; await press(KEY_E)
			return
		if spent < B.wave and calm and B.wave > 0 and act <= 0:
			spent = B.wave; act = 1.0; in_t = 0; let_go()
			await press(KEY_U if "gear upgrade" in H.foot.lv_name.get_parsed_text() else KEY_I); return
		if climbed < B.wave and B.state == "wave" and B.wave % 2 == 0 and chore("climb"):
			for w in W.plots:
				if w.tower != null and w.tower.form:
					if go(w.x, w.z, 6.0) and act <= 0: act = 1.0; chore_t = 0; climbed = B.wave; in_t = 0.0; await press(KEY_E)
					return
	chore_t = 0.0
	if t == null:
		let_go()
		if B.state != "wave" and act <= 0: act = 3.0; await shot("before_wave") if B.wave % 3 == 0 else null; await press(KEY_ENTER)
		return
	# badly hurt, he does what a player does: runs round the castle, away from the thick of it, until he has his breath back
	if C.hp < C.hp_max * 0.45: hurt = true
	elif C.hp > C.hp_max * 0.75: hurt = false
	if hurt and B.state == "wave":
		var fx := 0.0; var fz := 0.0
		for q in E.in_radius(C.x, C.z, 40.0): fx += q.x - C.x; fz += q.z - C.z
		var way := atan2(-fz, -fx) if absf(fx) + absf(fz) > 0.1 else atan2(C.z, C.x)
		if Vector2(C.x, C.z).length() > 26.0: way = lerp_angle(way, atan2(-C.z, -C.x), 0.45)
		mouse(1, false); look(C.x + cos(way) * 10.0, C.y + 1.0, C.z + sin(way) * 10.0)
		var near: bool = E.in_radius(C.x, C.z, 16.0).size() > 0
		key(KEY_W, near); key(KEY_SHIFT, near)
		if act <= 0 and C.hp < C.hp_max * 0.4: act = 1.2; await press(KEY_V)
		return
	var d: float = Vector2(t.x - C.x, t.z - C.z).length() - float(t.def.get("rad", 1.0)) * float(t.scale)
	look(t.x, t.y + 0.8, t.z); key(KEY_W, d > 1.6); key(KEY_SHIFT, d > 8.0)
	if d < 3.2 and tap <= 0: tap = 0.24; mouse(1, true)
	elif tap < 0.12: mouse(1, false)
	if C.hp < C.hp_max * 0.4 and act <= 0: act = 1.2; await press(KEY_V)
	elif E.in_radius(C.x, C.z, 7.0).size() > 5 and act <= 0: act = 2.5; await press(KEY_R)
func chore(n: String) -> bool:
	if clk < float(skip.get(n, -1.0)): return false
	last["_c"] = n; return true
