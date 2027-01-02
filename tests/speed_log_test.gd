extends SceneTree
## The speed log (scripts/ui/speed_log.gd): one true line a stretch, short stretches dropped, the file kept small, next to no cost, and a real battle writes one.
##   godot --headless --path . --script tests/speed_log_test.gd
var bad: Array[String] = []
func ok(v: bool, what: String) -> void: if not v: bad.append(what); print("BAD ", what)
func rows(p: String) -> Array: return Array(FileAccess.get_file_as_string(p).split("\n", false)).map(func(l): return JSON.parse_string(l)) if FileAccess.file_exists(p) else []
func _init() -> void:
	await process_frame
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var S := root.get_node("Save")
	S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; for k in ["intros", "tips", "hints"]: S.settings()[k] = false
	var L: Node = G.speed_log; const P := "user://speed_log_test.jsonl"
	ok(not L.is_processing(), "it records without a window")
	if FileAccess.file_exists(P): DirAccess.remove_absolute(P)
	L.path = P
	# made-up frames: 900 of 5 ms with 120 foes, 100 of 20 ms with 520
	var now := 1000000
	for i in 1000:
		var slow := i >= 900; var w := 20.1 if slow else 5.1; now += int(w * 1000)
		L.add(w, maxf(w, 16.6), 520 if slow else 120, now)
	L.close()
	var r: Array = rows(P); ok(r.size() == 1, "one line, got %d" % r.size())
	var d: Dictionary = r[0]; print("LINE ", JSON.stringify(d).length(), " bytes ", d)
	ok(d.frames == 1000 and d.foes[0] == 160 and d.foes[1] == 520, "counts")
	ok(absf(d.work.avg - 6.6) < 0.11 and absf(d.work.mid - 5.25) < 0.26 and absf(d.work.p95 - 20.25) < 0.26 and d.work.over12 == 10.0, "work")
	ok(d.gap.over17 == 10.0 and d.any_over12 == 10.0, "gap")
	ok(d.by_foes["100"][0] == 900 and d.by_foes["500"][2] == 100.0 and d.worst.foes == 520 and d.worst.work > 19.0, "by foes, worst")
	ok(d.jolts.is_empty(), "no long frame, no jolt")
	for i in 200: now += 16600; L.add(5.0, 16.6, 100, now)
	root.get_node("Bus").emit("towerUpgraded"); root.get_node("KsData").late.append("units/acap_test"); now += 160000; L.add(120.0, 160.0, 100, now)
	for i in 9: now += 1500000; L.add(5.0, 50.0 + i, 100, now)   # nine more, each worse than the one before, but none like the first
	for i in 100: now += 16600; L.add(5.0, 16.6, 100, now)
	for i in 5: now += 50000; L.add(40.0 + i, 50.0, 100, now)    # a bad quarter of a second: one jolt, its worst frame
	L.close(); r = rows(P); var J: Array = r[1].jolts; print("JOLT ", J[0])
	ok(r.size() == 2 and J.size() == L.JOLTS and J[0].work == 120.0 and absf(J[0].at - 3.5) < 0.11 and J[0].after.has("towerUpgraded") and J[0].read == ["units/acap_test"] and J[1].read.is_empty() and J[1].gap == 55.0 and J[5].work == 44.0 and J[4].gap == 58.0, "the worst long frames stay; each says what came before it")
	DirAccess.remove_absolute(P); L._write(JSON.stringify(d))
	for i in 50: L.add(5.0, 16.6, 100, now)
	L.close(); ok(rows(P).size() == 1, "a short stretch is dropped")
	G.speed = 2
	for i in 200: now += 16600; L.add(5.0, 16.6, 100, now)
	G.speed = 1; now += 16600; L.add(5.0, 16.6, 100, now)
	ok(rows(P).size() == 2 and rows(P)[1].speed == 2, "a new speed starts a new line"); L.close()
	var m0: int = B.map_idx; B.map_idx = m0 + 3
	for i in 200: now += 16600; L.add(5.0, 16.6, 100, now)
	B.map_idx = m0; now += 16600; L.add(5.0, 16.6, 100, now)
	ok(rows(P).size() == 3 and rows(P)[2].map == m0 + 3 and rows(P)[2].frames == 200, "another realm on the same wave: a new line, each with its own map"); L.close()
	var u := Time.get_ticks_usec(); for i in 20000: now += 16600; L.add(5.0, 16.6, 400, now)
	var each := (Time.get_ticks_usec() - u) / 20000.0; u = Time.get_ticks_usec(); L.close(); var shut := (Time.get_ticks_usec() - u) / 1000.0
	print("COST %.2f us a frame, %.2f ms at a wave's end" % [each, shut]); ok(each < 30.0 and shut < 5.0, "cost")
	for k in 600: L._write(JSON.stringify(d))
	var size := FileAccess.get_file_as_string(P).length(); var all := rows(P)
	ok(size <= L.MOST + 2000 and size > L.MOST / 3, "the file stays small: %d" % size); ok(all.all(func(q): return q is Dictionary and q.has("work")), "whole lines after a trim")
	# a real battle: recorded frame by frame, written when it is left
	DirAccess.remove_absolute(P)
	G.start_battle(0, null)
	for i in 30: await process_frame
	L.set_process(true)
	var kinds := ["ne", "inu", "usagi"]
	for i in 60: var p = B.paths[i % B.paths.size()]; E.spawn(kinds[i % 3], p, 20.0 + i * 0.5, 0.0, {})
	for i in 260: await process_frame
	paused = true; for i in 20: await process_frame
	var n: int = L._n; paused = false; ok(n >= L.LEAST, "a battle is recorded (%d frames, ui %s)" % [n, root.get_node("UI").mode])
	B.active = false; await process_frame; await process_frame
	r = rows(P); ok(r.size() == 1 and r[0].foes[1] >= 30, "leaving a battle writes its line"); if r.size(): print("BATTLE ", r[0])
	L.set_process(false); DirAccess.remove_absolute(P)
	print("SPEED LOG ", "PASS" if bad.is_empty() else "FAIL " + str(bad)); quit(int(not bad.is_empty()))
