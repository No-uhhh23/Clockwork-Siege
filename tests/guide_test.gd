extends SceneTree
## The castle chapter of the tutorial from start to finish, through the real game: it waits for two towers, a break and the gold; he
## runs to the wall and enters with the key, presses the real Upgrade all button, leaps back out. Then First Steps from the climb on.
## godot --headless --path . --fixed-fps 60 --script tests/guide_test.gd
var bad := 0

func ok(c: bool, what: String) -> void:
	print("ok   " if c else "FAIL ", what)
	if not c: bad += 1

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var H: Node = root.get_node("Hud")
	var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save"); var L: Node = root.get_node("Loot"); var T: Node = root.get_node("Towers")
	await until(func(): return B.active and B.attract, 900)
	root.get_node("UI").start_battle(0, null)
	await until(func(): return B.active and not B.attract, 900)
	if G.story.on: G.story.stop() if G.story.has_method("stop") else G.story.finish()
	await until(func(): return C.ctl, 900)
	var g: Node = H.guide
	ok(not S.data.get("story", {}).get("castleLesson"), "a fresh save has not seen it")
	S.data.get_or_add("story", {}).lessons = 1
	g.l_active = false; g._l_pend = false
	root.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var pls: Array = root.get_node("World").plots.slice(0, 2)
	for pl in pls: pl.open = true
	var t0: Variant = G.raise_tower(pls[0], "yagura", true)
	B.wave = 2; B.state = "between"; B.between_t = 9999.0; B.between_max = 9999.0
	L.gold = 5000.0
	await frames(200)
	ok(not g.l_active, "one tower: it waits")
	var t1: Variant = G.raise_tower(pls[1], "yagura", true)
	for t in [t0, t1]: root.get_node("UI").tw.snooze[t] = 1e9
	L.gold = g.bulk_cost() - 1.0
	await frames(200)
	ok(not g.l_active, "not enough gold: it waits")
	L.gold = g.bulk_cost() + 50.0
	await until(func(): return g.l_active, 400)
	ok(g.l_active and g.l_title.text == "Enter your castle", "two towers, a break and the gold: it starts")
	ok(g.on() == false, "no tip on top of it")
	# run to the wall
	C.x = 0.0; C.z = float(root.get_node("Castle").wall_r()) + 1.2; C.y = C.ground_y(C.x, C.z); C.cam_yaw = PI; C.yaw = PI
	await frames(30)
	ok(C.it_castle, "the wall is in reach")
	await key(KEY_E)
	await until(func(): return g.castle_open(), 200)
	ok(g.castle_open(), "E at the wall: the castle's panel is open")
	await until(func(): return g.l_title.text == "Upgrade every tower", 200)
	await frames(5)
	ok(g.l_title.text == "Upgrade every tower", "next step: upgrade all")
	H.select(t0); await frames(3)
	H.select(null); await frames(5)
	ok(g.castle_open(), "a tower picked and let go inside: the castle's menu is back")
	var b: Control = H.ui_el("upall")
	ok(b != null and g.spot.visible, "its button is there and ringed")
	if b is Button: b.pressed.emit()
	ok(t0.enh == 1 and t1.enh == 1, "both towers went up by one")
	await until(func(): return g.l_title.text == "Back to the fight", 200)
	ok(g.l_title.text == "Back to the fight", "last step: back out")
	await key(KEY_E)
	await until(func(): return not g.l_active, 400)
	ok(not g.l_active and C.ctl, "E: out on the field, and it is done")
	ok(int(S.data.story.get("castleLesson", 0)) == 1, "remembered in the save")
	L.gold = 1e6
	await frames(200)
	ok(not g.l_active, "it does not come back")
	# First Steps hears him climb in (it once waited for an event nobody sent, and stayed on that card for good)
	g._l_start(g.first_steps); g.l_i = 3; g.l_show()
	C.request_tower(t0, {"player": true})
	await until(func(): return g.l_title.text == "Aim and fire it yourself", 600)
	ok(g.l_title.text == "Aim and fire it yourself", "First Steps: climbing in counts")
	g.fire_t = 3.0
	await until(func(): return not g.l_active, 200)
	ok(not g.l_active, "First Steps ends after the first shots")
	root.get_node("Possess").exit("foot")
	await until(func(): return C.ctl, 200)
	C.throws.pouch = 5; C.throws.throw_it()
	ok(g.flags.has("thrown"), "a throw is heard")
	print("guide_test: ", "all passed" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad else 0)

func frames(n: int) -> void: for i in n: await process_frame
func until(f: Callable, n: int) -> void:
	for i in n:
		if f.call(): return
		await process_frame
func key(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
		Input.parse_input_event(e)
		await frames(4)
