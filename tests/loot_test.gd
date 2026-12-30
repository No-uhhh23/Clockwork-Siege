extends SceneTree
## Field loot (V6.2 Loot): kill drops (coins, gems, relics, gear), physics + landing, sweep home at half value, the captain's
## magnet, upgrade pickups with outlines, relic carry + enshrine, bank_all.
## usage: godot --headless --path . --script tests/loot_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("  ok   " if c else "  FAIL ") + what)
	if not c: fails += 1

func _initialize() -> void:
	await process_frame
	var U: Node = root.get_node("UI"); var L: Node = root.get_node("Loot"); var B: Node = root.get_node("Battle")
	U.start_battle(0, null)
	for i in 3: await process_frame
	seed(7)
	L.auto_tick = false
	for n in ["Battle", "Enemies", "Towers", "Combat"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	L.clear()
	B.wave = 10
	var boss := {"def": {"size": "XXL", "weight": 1, "center": 1.5}, "size": "XXL", "x": 30.0, "y": 0.0, "z": 10.0, "boss": true, "lk": 1.0}
	L.on_kill(boss, null)
	var nc := 0; var ng := 0
	for c in L.coins: if c.gem == "": nc += 1
	for c in L.coins: if c.gem != "": ng += 1
	ok(nc == 16, "boss drops 16 coins (%d)" % nc)
	ok(ng >= 12, "boss drops a gem hoard (%d)" % ng)
	ok(L.relics.size() >= 1, "boss drops a relic (%d)" % L.relics.size())
	ok(L.gears.size() >= 1, "boss drops gear / upgrades (%d)" % L.gears.size())
	var has_line := false
	for g in L.gears: if g.line != null: has_line = true
	ok(has_line, "an upgrade pickup wears its outline")
	ok(L.relics.is_empty() or L.relics[0].node != null, "relic model on the field")
	var small := {"def": {"size": "S", "weight": 1, "center": 0.5}, "size": "S", "x": -20.0, "y": 0.0, "z": 5.0, "lk": 1.0}
	var c0: int = L.coins.size()
	L.on_kill(small, null)
	ok(L.coins.size() == c0 + 1, "a small foe drops one coin")
	for i in 120: L.update(1.0 / 60.0)
	var rest := 0
	for c in L.coins: if c.st == 1: rest += 1
	ok(rest > 0 and rest >= L.coins.size() - 4, "coins land and rest (%d/%d)" % [rest, L.coins.size()])
	await process_frame   # (drawn once a frame, not in the step)
	ok(L._coin_mm != null and L._coin_mm.visible_instance_count > 0, "coins drawn as a MultiMesh")
	# the captain's magnet
	var C: Node = root.get_node("Captain") if root.has_node("Captain") else null
	if C and C.has_method("alive") and not C.alive():
		var host := Node3D.new(); root.add_child(host); C.spawn(host, Vector3(0, 0, 5.2))
		await process_frame
	if C and C.has_method("alive") and C.alive():
		var g0: float = L.gold
		C.process_mode = Node.PROCESS_MODE_DISABLED
		C.x = -20.0; C.z = 5.0; C.mode = "idle"
		for i in 90: L.update(1.0 / 60.0)
		ok(L.gold > g0, "the captain's magnet pulls coins in (+%d)" % int(L.gold - g0))
		# walk over the gear and the relic
		var tok0 := 0
		pass
		var ng0: int = L.gears.size()
		C.ctl = true
		if ng0:
			C.x = L.gears[0].x; C.z = L.gears[0].z; L.update(0.016)
			ok(L.gears.size() < ng0, "walking over gear picks it up")
		if not L.relics.is_empty() or L.carried() != null:
			if L.carried() == null: C.x = L.relics[0].x; C.z = L.relics[0].z; L.update(0.016)
			ok(L.carried() != null, "walking over a relic carries it")
			var id: String = L.carried().rel.id
			C.x = 0.0; C.z = 0.0; L.update(0.016)
			ok(L.carried() == null and root.get_node("Save").data.castle.relics.has(id), "carried home, the relic is enshrined")
	else:
		print("  (no live captain: magnet / pickup checks skipped)")
	# sweep at half value
	var g1: float = L.gold
	var left := 0
	for c in L.coins: if c.st != 2: left += 1
	ok(L.sweep() == left, "sweep sends every coin home")
	for i in 240: L.update(1.0 / 60.0)
	ok(L.coins.is_empty() and L.gold > g1, "swept coins bank (+%d)" % int(L.gold - g1))
	L.bank_all()
	ok(L.gears.is_empty(), "bank_all takes the rest")
	# owed upgrades are laid on the field at the next mark
	L.owe("arms"); L.lay_owed(); L.lay_owed()
	ok(L.gears.size() == 1 and L.gears[0].id == "tok_arms", "an owed weapon upgrade is laid on the field")
	L.clear()
	ok(L.gears.is_empty() and L.coins.is_empty(), "clear")
	print("LOOT %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
