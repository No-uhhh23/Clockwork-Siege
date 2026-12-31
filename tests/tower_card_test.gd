extends SceneTree
## The card of the tower he is in (scripts/hud/tower_card.gd): there in every form and vow, with the right name, level, kills and numbers, gone outside.
## godot --headless --path . --script tests/tower_card_test.gd
## Pictures: xvfb-run -a -s "-screen 0 3840x2160x24" godot --rendering-driver vulkan --path . --script tests/tower_card_test.gd -- --out=/tmp/card [--size=1280x720] [--ui=1.6]
var fails := []
var out := ""

func ok(c: bool, what: String) -> void:
	if not c: fails.append(what); print("  FAIL ", what)
func _frames(n: int) -> void: for i in n: await process_frame
## (waits by the clock: with nothing drawn a frame is very short)
func _in(P: Node, t: Object) -> void:
	var w := Time.get_ticks_msec() + 40000
	while P.active != t and Time.get_ticks_msec() < w: await process_frame
func _shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw; await process_frame
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.93); print("shot ", n)
func V0(D: Node, form: String) -> Variant:   # any vow of this form
	var V: Dictionary = D.table("vows")
	for k in V: if V[k].form == form: return k
	return null
func texts(n: Node) -> Array:
	var o := [n.text] if n is Label and n.is_visible_in_tree() else []
	for c in n.get_children(): o.append_array(texts(c))
	return o

func _init() -> void:
	await process_frame
	var Kt: GDScript = load("res://scripts/ui/kit.gd"); var ui := 0.0; var size := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
		if a.begins_with("--ui="): ui = float(a.substr(5))
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
	if out != "": root.size = size; RenderingServer.render_loop_enabled = false
	var S: Node = root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().quality = "lite"
	if ui > 0.0: S.settings().ui = ui
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var H: Node = root.get_node("Hud"); var U: Node = root.get_node("UI")
	var P: Node = root.get_node("Possess"); var B: Node = root.get_node("Battle"); var T: Node = root.get_node("Towers"); var D: Node = root.get_node("KsData")
	for i in 1500:
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(0)
	for i in 1500:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	G.dev.close()
	if H.guide.l_active: H.guide.l_end(true)
	G.dev.act("fill"); G.dev.close(); G.dev.opts.god = true
	await _frames(30)
	if ui > 0.0: root.content_scale_factor = U.ui_scale()
	var K: PanelContainer = H.tcard
	ok(not K.visible, "no card on foot")
	var t: Object = T.list.filter(func(q): return q.form and q.branch != "A")[0]
	t.kills = 1234; t.enh = 7; t.compute_stats()
	C.x = t.x; C.z = t.z + 5.0; C.y = C.ground_y(C.x, C.z)
	C.request_tower(t, {"player": true})
	await _in(P, t)
	ok(P.active == t, "he is in the tower")
	if P.active != t: print("TOWER CARD FAIL ", fails); quit(1); return
	await create_timer(1.5).timeout
	var x := texts(K)
	print("  ", x)
	ok(K.visible and Kt.vow_name(U.tw.tname(t)) in x and "Level +7" in x, "name and level")
	t.kills += 1; t.wave_kills = 12; H.tcard.update(0.016)
	ok(K._kills.text == Kt.fmt(t.kills), "the count moves at once")
	ok("12 this wave" in texts(K), "this wave's kills")
	ok(U.tw.up_lines(t).all(func(l): return l[2] in texts(K)), "the numbers are the U menu's")
	ok(not H.poss.od_box.get_global_rect().intersects(K.get_global_rect()), "clear of the overdrive bar")
	await _shot("tower")
	var u0 := Time.get_ticks_usec()
	for i in 500: K.update(0.3)
	print("  a look at the numbers (4 a second): %.3f ms" % ((Time.get_ticks_usec() - u0) / 500000.0))
	var vw = t.vow; t.vow = V0(D, t.form); t.spent = 5000.0
	U.tw.restart_ask(t); await create_timer(0.4, true).timeout; ok(U.choice_open and paused, "the question"); await _shot("sure")
	U.close_choice(); t.vow = vw; await _frames(5)
	root.get_node("Bus").emit("waveStart", 2, {})
	ok(t.wave_kills == 0, "a new wave counts from nothing")
	t.enh = 8; t.compute_stats(); H.tcard.update(0.3)
	ok("Level +8" in texts(K), "an upgrade shows")
	# every form and vow a captain can sit in: fits its box, stands clear of the screen's edge and of the bars in the middle
	var TW: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var n := 0; var wide := 0.0; var high := 0.0
	var keep := [t.form, t.vow, t.level]
	for id in TW.keys() + V.keys() if out == "" else ["gouen"]:   # (pictures: one full card is enough)
		var vow := V.has(id); var form: String = V[id].form if vow else id
		if D.entry("towers", form) == null: continue
		t.form = form; t.vow = id if vow else null; t.level = 4 if vow else int(TW[form].tier); t.enh = 88; t.stars = 23 if vow else 0; t.kills = 1234567; t.wave_kills = 23456
		t.st = load("res://scripts/towers/tower.gd").apply_mods(TW[form].st, V[id].get("mods", {}) if vow else {})
		K.update(0.3); await process_frame; await process_frame
		var r := K.get_global_rect(); var more := r.size.x > wide + 0.5 or r.size.y > high + 0.5; wide = maxf(wide, r.size.x); high = maxf(high, r.size.y); n += 1
		ok(r.size.x <= 360.0, "%s: %d wide" % [id, r.size.x])
		ok(U.tw.tname(t) != "" and texts(K).any(func(s): return s.to_lower() == Kt.vow_name(U.tw.tname(t)).to_lower()), "%s: its name" % id)
		if more: await _shot("big_" + id)
	print("  %d forms and vows, at most %d x %d" % [n, wide, high])
	t.form = keep[0]; t.vow = keep[1]; t.level = keep[2]; t.enh = 7; t.stars = 0; t.kills = 40; t.compute_stats()
	P.exit("foot"); await create_timer(1.0).timeout
	ok(not K.visible, "gone when he climbs out")
	var a: Variant = null
	for q in T.list: if q.form and q.branch == "A": a = q; break
	if a != null:
		C.x = a.x; C.z = a.z + 5.0; C.y = C.ground_y(C.x, C.z)   # (on foot he leads only a squad he stands beside)
		C.request_tower(a, {"player": true})
		await _in(P, a)
		await create_timer(1.0).timeout
		ok(K.visible and Kt.vow_name(U.tw.tname(a)) in texts(K), "the barracks he leads")
		var arms: Rect2 = H.foot.arms.get_global_rect()
		ok(not arms.intersects(K.get_global_rect()), "clear of his weapon: %s %s" % [arms, K.get_global_rect()])
		await _shot("squad")
	print("TOWER CARD ", "PASS" if fails.is_empty() else "FAIL " + str(fails)); quit(0 if fails.is_empty() else 1)
