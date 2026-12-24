extends SceneTree
## Things a card promises that did not happen until Dec 24: the Great Cannon's bomblets (tier III), stars and rings that spin as they fly, the Vow of One Shot's sure criticals.
##   godot --headless --fixed-fps 60 --path . --script tests/promises_test.gd
var bad := 0
func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: bad += 1

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain"); var K := root.get_node("Combat"); var Ca := root.get_node("Castle"); var Kp := root.get_node("Keep"); var TW := root.get_node("Towers")
	while G.state != "title" or G._loading_up(): await process_frame
	var S := root.get_node("Save"); S.dev_on = true; S.data.story = {"intro": 9, "lessons": 1, "castleLesson": 1}
	G.dev_enter(1); for i in 10: await process_frame
	C.player_input = false; C.set_process(false); E.quiet = true
	var P: GamePath = B.paths[0]
	var foe := func(hp: float) -> Foe:
		var e: Foe = E.spawn("hitsuji", P, P.L * 0.6, 0.0, {"hp_mul": 1.0, "spd_mul": 0.01, "grown": true}); e.max_hp = 1e6; e.hp = 1e6 * hp; return e
	# the Great Cannon
	var got := {}
	for st in [12, 50]:
		E.clear(); K.clear(); Ca.castle_stage(st, {}, "gun"); var e: Foe = foe.call(1.0); var burst := 0; var shells := 0
		Kp.fire(1.0, Vector3(e.x, e.y, e.z))
		for i in 240:
			K.update(1.0 / 60.0); Kp._tick_later(1.0 / 60.0); burst = maxi(burst, K.projs.filter(func(p): return p.alive and p.is_child).size())
		got[Ca.keep_tier()] = burst
	print("      bomblets in the air by the cannon's tier: ", got)
	check(got.values()[0] == 0 and got.values()[1] >= 5, "from tier III the rockets burst into bomblets")
	# the stars
	K.clear(); E.clear(); for i in 3: foe.call(1.0)
	C.x = E.list[0].x + 8.0; C.z = E.list[0].z; C.y = E.list[0].y; C.mode = "idle"
	for id in ["shuriken", "chakram"]:
		K.clear(); C.throws.thr = id; C.throws.pouch = 5; C.throws.throw_t = 0.0; C.throws.throw_it()
		var spins := false
		for i in 90:
			C.step(1.0 / 60.0, 1.0 / 60.0)
			for p in K.projs: if p.alive and absf(p.spin_v) > 1.0: spins = true
		check(spins, "a thrown %s spins as it flies" % id)
	# One Shot
	E.clear(); TW.clear(); var t: Tower = TW.create({"x": 20.0, "z": 20.0, "y": KsU.ground_y(20.0, 20.0)})
	for f in ["yagura", "tane", "odeppo", "ippatsu"]: t.choose(f)
	for part in [[0.4, true], [0.9, false]]:
		var e: Foe = foe.call(part[0]); var low := 1e9; var hi := 0.0
		for i in 60: e.hp = 1e6 * part[0]; var h0: float = e.hp; t.snipe_hit(e, 100.0, false); low = minf(low, h0 - e.hp); hi = maxf(hi, h0 - e.hp)
		print("      at %d%% of its health a hit of 100 does %.0f to %.0f" % [part[0] * 100, low, hi])
		check((low > 0.95 * hi) == part[1], "One Shot: %s" % ("always a critical on a wounded foe" if part[1] else "by chance on a fresh one"))
	print("PROMISES ", "PASS" if bad == 0 else "FAIL"); quit(bad)
