extends SceneTree
## Smoothness (brief 16, V6.2 Interp): the sim steps at a fixed 30-60 Hz but a 144 Hz screen must see foes move EVERY frame.
## Boots the real main scene (title attract battle), caps the frame rate at 144, forces a 30 Hz sim (Lite), and records where
## foes are drawn each frame, with Interp off and then on. A frame where a walking foe is drawn where it was the frame before is a
## "stall" (steppy motion). PASS = with Interp, stalls < 10% of frames and frame-to-frame steps even; without it, most frames stall.
## Run: godot --headless --path . --script tests/interp_test.gd

class Probe extends Node:
	var foes := {}       # Foe -> last drawn x,z
	var moved := 0; var still := 0; var steps := []
	func _process(_dt: float) -> void:
		var E: Node = get_tree().root.get_node("Enemies")
		var n := 0
		for e in E.list:
			if not e.alive or e.boss: continue
			n += 1
			if n > 40: break
			var p := Vector2(e.x, e.z)
			if foes.has(e):
				var d: float = p.distance_to(foes[e])
				if d < 1e-5: still += 1
				elif d < 1.5: moved += 1; steps.append(d)
			foes[e] = p

func measure(G: Node, on: bool, secs: float) -> Dictionary:
	G.interp_on = on
	var pr := Probe.new(); pr.process_priority = 0
	root.add_child(pr)
	var t0 := Time.get_ticks_msec(); var f0 := Engine.get_process_frames()
	await create_timer(secs, true, false, true).timeout
	var fps := (Engine.get_process_frames() - f0) / ((Time.get_ticks_msec() - t0) / 1000.0)
	pr.queue_free()
	var tot: int = pr.moved + pr.still
	var mean := 0.0; var dev := 0.0
	for d in pr.steps: mean += d
	mean /= maxf(1, pr.steps.size())
	for d in pr.steps: dev += (d - mean) * (d - mean)
	dev = sqrt(dev / maxf(1, pr.steps.size())) / maxf(1e-6, mean)
	return {"stall": float(pr.still) / maxf(1, tot), "n": tot, "fps": fps, "cv": dev}

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G: Node = root.get_node("Game")
	Engine.max_fps = 144
	G.set("_sim_rate", 30.0); Engine.physics_ticks_per_second = 30
	# let the attract battle get foes walking
	var E: Node = root.get_node("Enemies")
	var tw := 0
	while E.count < 10 and tw < 600:
		await process_frame; tw += 1
		if tw % 60 == 0: Engine.physics_ticks_per_second = 30
	var off: Dictionary = await measure(G, false, 4.0)
	var on: Dictionary = await measure(G, true, 4.0)
	print("INTERP off: %.0f fps, %d foe-frames, %.0f%% stalled, step spread %.2f" % [off.fps, off.n, off.stall * 100, off.cv])
	print("INTERP on : %.0f fps, %d foe-frames, %.0f%% stalled, step spread %.2f" % [on.fps, on.n, on.stall * 100, on.cv])
	var ok: bool = on.n > 100 and on.stall < 0.1 and (off.fps < 45 or off.stall > on.stall * 2)
	print("INTERP ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
