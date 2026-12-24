extends SceneTree
## Down under a bridge its posts and planks hid the captain in most views: the bridge now opens round the middle of the screen (World.open_bridge).
## Also what is told too often: a tip he saw twice, but left before its time was up, does not come a third time; Blood Rage is told three times.
##   godot --headless --fixed-fps 60 --path . --script tests/under_bridge_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var W := root.get_node("World"); var P := root.get_node("Possess"); var H := root.get_node("Hud")
	await fr(10); G.dev_enter(1); await fr(60); G.dev.close(); await fr(20)
	if P.active: P.exit("foot")
	var b: Dictionary = W.bridges[0]; var mi: MeshInstance3D = W._bridge_mi[0]
	var under := func(u: float, a: float, i := 0) -> void: b = W.bridges[i]; C.x = b.x + b.ax * u; C.z = b.z + b.az * u; C.y = W.height(C.x, C.z); C.vy = 0.0; C.cam_yaw = a; await fr(40)
	var open := func(m: MeshInstance3D) -> float: return float(m.material_override.get_shader_parameter("clear_r")) if m.material_override != W.TOWER_MAT else 0.0
	for a in 4: await under.call(2.0, TAU * a / 4.0); ok(open.call(mi) > 0.4, "under it, looking %d of 4 ways: open (%.2f)" % [a + 1, open.call(mi)])
	ok(W._bridge_mi.slice(1).all(func(m): return m.material_override == W.TOWER_MAT), "the other bridges are left alone")
	C.y = W.deck_y(b, C.x, C.z); await fr(40); ok(C.y > b.y - 0.2 and open.call(mi) == 0.0, "on the deck: whole")
	await under.call(2.0, 0.0); C.x = b.x; C.z = b.z; C.y = W.height(b.x, b.z)
	C.x = 0.0; C.z = 40.0; C.y = C.ground_y(0.0, 40.0); await fr(40); ok(mi.material_override == W.TOWER_MAT and W._open_b == -1, "gone from there: whole")
	if W.bridges.size() > 1:
		await under.call(2.0, 0.0); await under.call(2.0, 0.0, 1)
		ok(mi.material_override == W.TOWER_MAT and open.call(W._bridge_mi[1]) > 0.4, "from one bridge to the next")
	G.dev_enter(1); await fr(60); ok(W._open_b == -1 and W._bridge_mi.size() == W.bridges.size() and W._bridge_mi.all(func(m): return is_instance_valid(m)), "a new battle while one is open")

	var g: Object = H.guide; root.get_node("Save").settings().tips = true; g.reset(); print("  tips on: ", g.on()); g.S().done.erase("hop"); var t: Dictionary = g.tips.filter(func(q): return q.id == "hop")[0]
	for i in 3:
		if i == 2: ok(g.S().done.has("hop"), "seen twice, left early both times: it counts as read"); break
		g.show_tip(t); g.shown_t = 8.0; g.update(0.016)   # (he is on foot: the tip doesn't fit any more)
	g.S().done.erase("hop"); g.reset()
	for i in 2: g.show_tip(t); g.shown_t = 1.0; g.update(0.016)
	ok(not g.S().done.has("hop"), "a glimpse does not count")

	# what Blood Rage does is told three times, then the gauge, the glow and the roar say it
	var S := root.get_node("Save"); S.data.tutorial.erase("rage"); var said := 0; var raged := 0
	for i in 6:
		H._notes.clear(); for c in H.cards.get_children(): H.cards.remove_child(c); c.queue_free()
		C.art.rage_t = 0.0; C.art.fury = 0.0; C.art.add_fury(100.0); raged += int(C.art.rage_t > 0.0); await fr(3)
		if H.cards.get_child_count(): said += 1
	ok(said == 3 and raged == 6, "Blood Rage six times, told %d times" % said)
	print("UNDER BRIDGE PASS" if fails == 0 else "UNDER BRIDGE FAIL"); quit(fails)
