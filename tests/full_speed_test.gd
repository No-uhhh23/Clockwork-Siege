extends SceneTree
## The battle's clock keeps real time: at x1, x2 and x3 while every frame is made heavy on purpose (a big fight on a slow machine), and
## through a shower of hit-stops and slow moments in a crowd. ~45 s:
##   godot --headless --render-thread safe --path . --script tests/full_speed_test.gd   (without "safe" a headless frame costs 3-5 ms more and x3 reads about 0.2 lower)
const KINDS := ["kohitsuji", "ne", "inu", "usagi"]
var bad := 0
func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	if not c: bad += 1

class _Burn extends Node:   # work that isn't there: ms a frame, every eighth frame three times that
	var ms := 0.0; var n := 0
	func _process(_d: float) -> void:
		if ms <= 0.0: return
		n += 1
		var t0 := Time.get_ticks_usec(); var us := ms * 1000.0 * (2.2 if n % 8 == 0 else 1.0)
		while Time.get_ticks_usec() - t0 < us: pass

class _Heavy extends KsInterp:   # the same inside the battle's steps: ms a step
	var ms := 0.0
	func capture(foes: Array, units: Array, projs: Array) -> void:
		var t0 := Time.get_ticks_usec()
		while Time.get_ticks_usec() - t0 < ms * 1000.0: pass
		super(foes, units, projs)

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain")
	var S := root.get_node("Save"); S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false; S.settings().quality = "high"; root.get_node("Perf").apply_settings()
	G.start_battle(2, null)
	for i in 10: await process_frame
	var burn := _Burn.new(); root.add_child(burn)
	Engine.max_fps = 60; G.pace_on = true
	var fill := func(n: int) -> void:
		var i := 0
		while E.list.size() < n and i < 400:
			var p: GamePath = B.paths[i % B.paths.size()]
			E.spawn(KINDS[i % 4], p, p.ext_s + randf_range(0.0, 50.0), randf_range(-2.0, 2.0), {"grown": true}); i += 1
	# game seconds a real second over `secs`
	var clock := func(secs: float, each: Callable) -> float:
		var t0 := 0; var s0 := 0.0; var warm := Time.get_ticks_usec()
		while true:
			fill.call(80); B.gate = B.gate_max; C.hp = C.hp_max; paused = false
			each.call()
			await process_frame
			var now := Time.get_ticks_usec()
			if t0 == 0:
				if now - warm > 2500000: t0 = now; s0 = G.sim_t   # (the pace has settled)
			elif now - t0 > secs * 1e6: return (G.sim_t - s0) / ((now - t0) / 1e6)
		return 0.0
	var none := func() -> void: pass
	for q in [[1, 0.0], [1, 11.0], [1, 15.0], [1, 25.0], [2, 13.0], [3, 0.0], [3, 13.0]]:
		G.speed = q[0]; burn.ms = q[1]; G._apply_speed()
		var r: float = await clock.call(3.0, none)
		ok(r > 0.96 * q[0] and r < 1.04 * q[0], "x%d, %2.0f ms of other work a frame: %.2f game seconds a second (%d steps)" % [q[0], q[1], r, Engine.physics_ticks_per_second])
	# the steps themselves too heavy for the speed: x1 still holds, x2 / x3 may ease off but the frames must not pile up
	var heavy := _Heavy.new(); G.interp = heavy; burn.ms = 5.0
	for q in [[1, 12.0, 0.96], [2, 12.0, 1.6], [3, 12.0, 1.85], [3, 17.0, 1.1]]:
		G.speed = q[0]; heavy.ms = q[1]; G._apply_speed()
		var f0 := Engine.get_process_frames(); var u0 := Time.get_ticks_usec()
		var r: float = await clock.call(3.0, none)
		var fm := (Time.get_ticks_usec() - u0) / 1000.0 / (Engine.get_process_frames() - f0)
		ok(r > q[2] and fm < 36.0, "x%d, %2.0f ms more a step: %.2f game seconds a second, %.0f ms a frame" % [q[0], q[1], r, fm])
	heavy.ms = 0.0
	G.speed = 1; burn.ms = 0.0; G._apply_speed()
	ok(E.count >= G.CROWD, "a crowd (%d)" % E.count)
	var c1: float = await clock.call(3.0, func() -> void: G.hit_stop(0.1); G.slow_mo(0.4, 0.3))
	ok(c1 > 0.96, "blow after blow in a crowd: %.2f game seconds a second" % c1)
	E.clear(); G.sim_t += 0.0; E.count = 3; G._slow_at = -99.0
	G.hit_stop(0.1); G.slow_mo(0.4, 0.3)
	ok(G.hit_stop_t > 0.0 and G.slow_mo_t > 0.0, "a duel still has its held moments")
	G.slow_mo_t = 0.0; G.slow_mo(0.4, 0.3); ok(G.slow_mo_t <= 0.0, "but not one after the other")
	G.slow_mo(0.4, 0.3, true); ok(G.slow_mo_t > 0.0, "a scene may always slow the clock")
	print("FULL SPEED ", "failed %d" % bad if bad else "passed"); quit(1 if bad else 0)
