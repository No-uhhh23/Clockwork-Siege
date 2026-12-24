extends SceneTree
## The hammer at the end of the country (World.PLAY.roam, where the captain can go no farther): foes must stay within his reach there, and
## still fly back in the open field. Real mouse clicks. godot --headless --fixed-fps 60 --path . --script tests/edge_fight_test.gd
var bad := 0
func fr(n: int) -> void: for i in n: await process_frame
func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: bad += 1
func click(on: bool) -> void:
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = on; Input.parse_input_event(ev)

## the captain beats on one ushi for 14 s; what it lost (plates and life), and how far back it was thrown at most
func fight(C, E, path, s0: float, edge: bool) -> Dictionary:
	E.clear(); await fr(5)
	var e = E.spawn("ushi", path, s0, 0.0, {"hp_mul": 9.0, "spd_mul": 1.0}); await fr(2)
	var p := Vector2(e.x, e.z)
	p = p.normalized() * (160.0 if edge else p.length() - 4.0)
	C.x = p.x; C.z = p.y; C.y = C.ground_y(C.x, C.z); C.ctl = true
	var full: float = e.hp + e.plates
	var top: float = e.s; var back := 0.0; var near := 99.0
	for q in 14 * 60:
		if not e.alive: break
		C.cam_yaw = atan2(e.x - C.x, e.z - C.z); C.yaw = C.cam_yaw
		if q % 15 == 0: click(true)
		elif q % 15 == 8: click(false)
		await fr(1)
		top = maxf(top, e.s); back = maxf(back, top - e.s); near = minf(near, Vector2(e.x - C.x, e.z - C.z).length())
	click(false)
	return {"lost": full - (e.hp + e.plates if e.alive else 0.0), "back": back, "near": near}

func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var G = root.get_node("Game"); var C = root.get_node("Captain"); var E = root.get_node("Enemies"); var W = root.get_node("World"); var P = root.get_node("Possess")
	G.dev_enter(4); await fr(60); G.dev.close(); await fr(20)
	if P.active: P.exit("foot")
	C.arms.set_main(C, "hammer", 0); await fr(30)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for i in mini(3, W.paths.size()):
		var r: Dictionary = await fight(C, E, W.paths[i], 8.0, true)
		ok(r.lost > 3000.0 and r.near < 3.0, "road %d, at the edge: his blows took %d (2,007 at most before the foes stayed in reach), and it came to %.1f m" % [i, r.lost, r.near])
	var m: Dictionary = await fight(C, E, W.paths[0], 70.0, false)
	ok(m.lost > 3000.0 and m.back > 1.5, "in the open field: %d, thrown back %.1f m" % [m.lost, m.back])
	print("edge_fight_test: ", "passed" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad else 0)
