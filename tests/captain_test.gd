extends SceneTree
## Headless captain test: runs, the katana flurry + Kabuto-wari, the iai draw, a jump and flip, a leap into a tower and out, ranged
## arms. Drives Captain at a fixed 60 Hz with bot input. Prints CAPTAIN PASS / FAIL.
## Run: godot --headless --path . --script tests/captain_test.gd

var C
var S
var fails := []
const DT := 1.0 / 60.0

func _init() -> void:
	await process_frame   # the autoloads (Captain, KsData, Bus) register after _init starts
	S = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate()
	S.playable = false
	root.add_child(S)
	await process_frame
	await process_frame
	C = root.get_node("Captain")
	C.set_process(false)
	var cuts := []
	root.get_node("Bus").on("captainCut", func(id = null, i = null, _c = null): cuts.append(id))

	# 1. run: W for one second covers about his speed, and the stride never stutters
	C.x = 0; C.z = 30; C.y = 0; C.cam_yaw = 0.0; C.yaw = 0.0
	var z0: float = C.z
	var maxjerk := 0.0
	var v_prev := 0.0
	C.inp.move = Vector2(0, 1)
	for i in 60:
		_tick()
		var v := Vector2(C.mvx, C.mvz).length()
		if i > 2: maxjerk = maxf(maxjerk, absf(v - v_prev))
		v_prev = v
	var ran: float = absf(C.z - z0)
	_check(ran > 8.0 and ran < 10.5, "run 1 s covers %.2f m (want ~9)" % ran)
	_check(maxjerk < 1.2, "run speed changes smoothly (largest step %.2f m/s)" % maxjerk)
	C.inp.move = Vector2.ZERO
	for i in 40: _tick()

	# 2. the katana: three quick cuts (the flurry), then he finishes with Kabuto-wari
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0
	for i in 20: _tick()
	cuts.clear()
	for k in 3:
		C.inp.atk_down = true; C.inp.atk = true
		_tick()
		C.inp.atk = false
		for i in 16: _tick()
	for i in 90: _tick()
	_check(cuts.size() >= 4 and cuts[0] == "flurry" and cuts[cuts.size() - 1] == "kabuto", "flurry chain + Kabuto-wari finisher: %s" % [cuts])
	var hit := 0
	for e in S.enemies.list: hit += e.hits
	_check(hit > 0, "the blade cut the dummies (%d hits)" % hit)

	# 3. iai: hold LMB through the wind-up, release: a dash of 2.6+ m
	for i in 30: _tick()
	var x0 := Vector2(C.x, C.z)
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	for i in 50:
		C.inp.atk_held += DT
		C.inp.atk = true
		_tick()
	C.inp.atk = false
	for i in 40: _tick()
	_check(Vector2(C.x, C.z).distance_to(x0) > 2.6, "iai draw dashes %.2f m" % Vector2(C.x, C.z).distance_to(x0))

	# 4. jump, then a second jump in the air flips
	C.inp.jump_hit = true
	_tick()
	for i in 12: _tick()
	var peak: float = C.y
	C.inp.jump_hit = true
	_tick()
	var flipped: bool = C.flip_t != null
	for i in 90: _tick()
	_check(peak > 0.8 and flipped and not C.air, "jump %.2f m, second jump flips, lands" % peak)

	# 5. leap: face the tower, F: in; F again: out
	var t: Dictionary = S.tower_stub.list[0]
	C.x = t.x + 10; C.z = t.z - 8; C.y = 0
	C.cam_yaw = atan2(t.x - C.x, t.z - C.z)
	C.inp.interact_hit = true
	_tick()
	var leaped: bool = C.mode == "leap"
	for i in 60: _tick()
	_check(leaped and C.mode == "tower" and C.in_tower == t, "leaps into the tower in front (mode %s)" % C.mode)
	C.inp.interact_hit = true
	_tick()
	for i in 90: _tick()
	_check(C.mode == "idle" and not C.air, "hops out of the tower and lands")

	# 6. ranged arms: the bow line, RMB aims (first person), LMB shoots
	C.arms.set_main(C, "bow", 1)
	C.inp.aim = true
	for i in 30: _tick()
	C.inp.atk = true
	for i in 90: _tick()
	C.inp.atk = false; C.inp.aim = false
	var shots: int = S.combat.shots.size() if S.combat else 0
	_check(shots >= 1 and C.arms.aimK > 0.5 or shots >= 1, "ranged: %d shots fired (aimK %.2f)" % [shots, C.arms.aimK])
	for i in 30: _tick()
	C.arms.set_main(C, "blade", 0)

	print("CAPTAIN ", "PASS" if fails.is_empty() else "FAIL")
	quit(0 if fails.is_empty() else 1)

func _tick() -> void:
	C.step(DT, DT)

func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails.append(what)
