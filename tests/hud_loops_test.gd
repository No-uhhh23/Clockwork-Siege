extends SceneTree
## The radar's scan, the life bars' choice and the score's weighing of the horde run in C++ (KsHud): the same answers as the GDScript, on made-up hordes.
##   godot --headless --path . --script tests/hud_loops_test.gd
func _init() -> void:
	await process_frame
	var E := root.get_node("Enemies"); var bad := 0; var asked := 0; var us := {}
	var m: Control = load("res://scripts/hud/minimap.gd").new(); m.size = Vector2(300, 300); m._raw.resize(int(m.EG.n))
	var Mu: GDScript = load("res://scripts/audio/music.gd"); var W: Dictionary = Mu.get_script_constant_map().MUS_W
	var foe: GDScript = load("res://scripts/enemies/foe.gd")
	var was: Array = E.list
	seed(5)
	const SZ := ["XS", "S", "S", "S", "M", "M", "L", "XL", "XXL"]
	for round in 60:
		var L: Array[Foe] = []
		for i in [3, 40, 200, 500][round % 4]:
			var f: Variant = foe.new()
			f.size = SZ[randi() % SZ.size()]; f.def = {"size": f.size}
			var a := randf() * TAU; var r := randf_range(2, 90) if i % 3 else randf_range(20, 26)
			f.x = cos(a) * r; f.z = sin(a) * r
			f.alive = randf() > 0.05; f.boss = randf() < 0.01; f.warlord = randf() < 0.02; f.brute = randf() < 0.03; f.untargetable = randf() < 0.05
			f.smoke = randf() < 0.1; f.reveal_t = float(randi() % 2); f.scale = randf_range(0.8, 1.8); f.id = "golden" if randf() < 0.02 else "ne"
			f.age = 10.0; f.hurt_t = randf_range(0, 10); f.max_hp = randf_range(10, 4000); f.hp = f.max_hp * randf(); f.at_wall = randf() < 0.1
			L.append(f)
		E.set("list", L)
		assert(E.list.size() == L.size())
		m._hw = 150.0; m.centre = Vector2(randf_range(-20, 20), randf_range(-20, 20)); m._sc = randf_range(0.8, 3.4); var yaw := randf() * TAU; m._cs = cos(yaw); m._sn = sin(yaw); m._detect = round % 3 == 0
		var c := Vector2(150, 150); var got := []
		for plain in [true, false]:
			m.plain = plain
			var u := Time.get_ticks_usec(); m._scan(c, m._sc); us["scan" + str(plain)] = us.get("scan" + str(plain), 0) + Time.get_ticks_usec() - u
			var patches := []; var lone: Array = m._lone.duplicate()
			for i in m._cn.size():
				if m._cn[i] < int(m.MH.min): lone.append_array(m._cl[i])
				else: patches.append([m._cn[i], m._cx[i], m._cz[i]])
			got.append([patches, lone, m._big.duplicate(), Array(m._raw)])
		if m._many != L.size(): bad += 1; print("the scan saw another list")
		for i in 4:
			asked += 1
			if got[0][i] != got[1][i]: bad += 1; print("DIFF scan part ", i, " round ", round)
		# the score
		var th := 0.0; var wall := 0; var lord := false; var bf: Variant = null
		var u := Time.get_ticks_usec()
		for e in L:
			if not e.alive: continue
			if e.at_wall: wall += 1
			if e.warlord: lord = true
			if e.x * e.x + e.z * e.z < 1600.0: th += float(W.get(e.size, 0.5))
			if e.boss and bf == null: bf = (e.hp + e.plates) / maxf(1.0, e.max_hp + e.plate_max)
		us["weightrue"] = us.get("weightrue", 0) + Time.get_ticks_usec() - u; u = Time.get_ticks_usec()
		var w: Array = KsHud.weigh(L, 1600.0, W); us["weighfalse"] = us.get("weighfalse", 0) + Time.get_ticks_usec() - u
		asked += 1
		if w != [th, wall, lord, bf]: bad += 1; print("DIFF weigh ", w, " ", [th, wall, lord, bf])
		# the life bars
		u = Time.get_ticks_usec()
		var B := []; var D := PackedFloat32Array(); var o := Vector2(randf_range(-20, 20), 5); var fw := Vector2.from_angle(yaw)
		for f in L:
			if f.age - f.hurt_t >= 4.0 and f.max_hp <= 2000.0 and not (f.brute or f.warlord or f.boss): continue
			if not f.alive or f.boss: continue
			var dx: float = f.x - o.x; var dz: float = f.z - o.y; var d2 := dx * dx + dz * dz
			if d2 > 3600.0 or dx * fw.x + dz * fw.y < 0.0 or (f.smoke and f.reveal_t <= 0.0 and f.id != "golden"): continue
			B.append(f); D.append(d2)
		var cut := INF
		if B.size() > 40: var S := D.duplicate(); S.sort(); cut = S[39]
		var keep := []
		for i in B.size(): if D[i] <= cut: keep.append(B[i])
		us["barstrue"] = us.get("barstrue", 0) + Time.get_ticks_usec() - u; u = Time.get_ticks_usec()
		var bars: Array = KsHud.bars(L, PackedFloat64Array([o.x, o.y, fw.x, fw.y]), 3600.0, 4.0, 2000.0, 40); us["barsfalse"] = us.get("barsfalse", 0) + Time.get_ticks_usec() - u
		asked += 1
		if bars[0] != keep: bad += 1; print("DIFF bars ", bars[0].size(), " ", keep.size())
	E.set("list", was); m.free()
	print("us in all, GDScript (true) and C++ (false): ", us)
	print("HUD LOOPS ", "PASS" if bad == 0 else "FAIL", ": %d compared, %d differ" % [asked, bad])
	quit(int(bad > 0))
