extends SceneTree
## The battle from afar (KsField): godot --headless --path . --script tests/far_sound_test.gd   -> FAR PASS / FAIL (never with --fixed-fps: it waits in real seconds). Levels as heard: tests/far_sound.gd.
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("  - ", what)
func secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await process_frame

func _init() -> void:
	await process_frame
	var S: Node = root.get_node("Sfx"); var E: Node = root.get_node("Enemies"); var D: Node = root.get_node("KsData")
	# every foe of the game has a pack of its own family, and a pack loops its whole length
	var fams := {}
	for id: String in D.table("enemy"):
		var d: Variant = D.table("enemy")[id]
		if d is Dictionary and d.has("fam"): fams[KsField.sfx_fam(d.fam, d.get("size", "M"))] = id
	check(fams.size() == 12, "families %s" % [fams.keys()])
	for f: String in fams:
		var l := KsField._pack_loop(f) as AudioStreamOggVorbis
		check(l != null and l.loop and absf(l.get_length() - 10.0) < 0.01, "no pack loop for " + f)
		check(S._man.has("crowd:" + f), "no level for " + f)
	# nearer is louder, without a jump anywhere, for all that carries
	for o: Dictionary in [{"tower": 1}, {}]:
		var last := 9.0
		for d in range(1, 300):
			var it := {"name": "boom" if o.is_empty() else "cannon", "cls": "fight", "o": o.merged({"x": float(d), "z": 0.0})}
			S.set_listener(Vector3.ZERO, Vector3.RIGHT)
			it.sp = S.space(it.o, it.name); S._carry(it)
			check(it.sp.g <= last + 1e-6 and (last > 2.0 or it.sp.g > last * 0.8 or last < 0.05), "%s: %.3f at %d m after %.3f" % [it.name, it.sp.g, d, last]); last = it.sp.g
		check(last < 0.001, "still heard at 300 m")
	# a real battle: every tower but his own sounds from afar while he sits in one, and the host is heard
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var TW: Node = root.get_node("Towers"); var C: Node = root.get_node("Captain"); var P: Node = root.get_node("Possess")
	var sv := root.get_node("Save"); sv.data.story = {"intro": 2}; sv.settings().intros = false; sv.settings().tips = false
	G.start_battle(2, null)
	for i in 10: await process_frame
	for p in root.get_node("World").plots:
		if p.get("tower") == null: TW.create(p).choose("yagura", true)
	C.player_input = false
	if not C.ctl: G._captain_to_gate(2, null)
	C.start_leap(TW.list[0], true)
	await secs(0.3)
	check(P.active == TW.list[0], "he is not in the tower")
	S._go.clear(); S._q.clear()
	var other: Tower = TW.list[-1]
	S._tok.far = 4.0; other._sfx("cannon")
	check(S._q.any(func(q): return q.name == "cannon" and q.o.get("far", false)), "another tower's shot is silent while he sits in one")
	check(not S._q.any(func(q): return q.name == "pwLayer"), "a far shot has its added layer")
	E.clear()
	for i in 100:
		var p: GamePath = B.paths[i % B.paths.size()]
		E.spawn(["inu", "uma", "ne", "tora"][i % 4], p, p.L * 0.5, randf_range(-2, 2), {"grown": true, "hp_mul": 1e5})
	await secs(1.5)
	var F: KsField = S.field
	var on := F._packs.filter(func(v): return v.p.playing).map(func(v): return v.fam)
	on.sort()
	check(on == ["horse", "hound", "roar", "squeak"], "packs heard: %s" % [on])
	check(F._tread.size() == 2 and F._tread[0].p.playing, "no tread")
	# one lone foe near him calls, but is no pack
	E.clear(); await secs(2.5)
	check(F._packs.all(func(v): return not v.p.playing), "a pack sounds on an empty field")
	var c0: int = S.n_played
	E.spawn("inu", B.paths[0], B.paths[0].L * 0.6, 0.0, {"grown": true, "hp_mul": 1e5})
	await secs(1.0)
	check(F._packs.all(func(v): return v.want == 0.0), "one foe is a pack")
	check(F._near.size() == 1, "one foe isn't heard")
	# paused: silence; the slots change hands without a script error whatever comes
	for k in 6:
		E.clear()
		for i in 60: E.spawn(fams.values()[(i % 3 + k * 2) % fams.size()], B.paths[i % B.paths.size()], B.paths[i % B.paths.size()].L * 0.7, 0.0, {"grown": true, "hp_mul": 1e5})
		await secs(0.7)
		check(F._packs.size() == KsField.PACKS + 1, "voices %d" % F._packs.size())
	paused = true; await secs(0.6)
	check(F._packs.all(func(v): return v.want == 0.0), "packs go on in the pause")
	paused = false
	print("FAR ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(mini(bad, 1))
