extends SceneTree
## Every house and ruin of every realm stands in its hill: the foot of its terrace is under the land all the way round, no land comes up through its floor, no road
## is walled off, and the captain is stopped where its stones are: godot --headless --path . --script tests/footing_test.gd
func _init() -> void:
	await process_frame
	var W: Node = root.get_node("World"); var bad := 0; var maps: Array = root.get_node("KsData").table("maps")
	for m in maps.size():
		var h := Node3D.new(); root.add_child(h); W.build(m, 0, h)
		var n := 0; var gap := -9.0; var over := -9.0; var road := 99.0; var tall := 0.0; var inside := 0; var roads := []
		for rt in root.get_node("Nav").routes: for k in range(0, rt.pts.size(), 2): roads.append(rt.pts[k])
		for p in W.map.props + W.country:
			if not KsFooting.has(p.kind): continue
			for t in p.pts:
				if maxf(absf(t[0]), absf(t[2])) > 215.0: continue   # (farther out the land is drawn coarser than height(): site_buildings.gd measures what is drawn)
				n += 1; var H: Vector2 = KsFooting.HALF[p.kind]; var s: float = t[4]; var c := cos(float(t[3])); var q := sin(float(t[3]))
				for i in 48:
					var e := i / 12; var u := (i % 12) / 12.0 * 2.0 - 1.0; var a: Vector2 = [Vector2(u, 1), Vector2(1, -u), Vector2(-u, -1), Vector2(-1, u)][e]
					var d := lerpf(lerpf(t[8], t[7], a.x * 0.5 + 0.5), lerpf(t[6], t[5], a.x * 0.5 + 0.5), a.y * 0.5 + 0.5); var o := KsFooting.batter(d)
					var b := Vector2(a.x * (H.x + o), a.y * (H.y + o)) * s; var g: float = W.height(t[0] + b.x * c + b.y * q, t[2] - b.x * q + b.y * c); gap = maxf(gap, t[1] + (KsFooting.TOP - d) * s - g); tall = maxf(tall, t[1] + KsFooting.TOP * s - g)
					b = a * H * s * (i % 5) / 5.0; over = maxf(over, W.height(t[0] + b.x * c + b.y * q, t[2] - b.x * q + b.y * c) - t[1] - 0.35 * s)
				var k := KsFooting.block(p.kind, t)
				for r: Vector2 in roads:
					var x: float = r.x - t[0]; var z: float = r.y - t[2]; if x * x + z * z < 100.0: road = minf(road, Vector2(maxf(0, absf(x * c - z * q - k[0] * s) - k[2] * s), maxf(0, absf(x * q + z * c - k[1] * s) - k[3] * s)).length())
				if Vector2(t[0], t[2]).length() < 160.0 and not W.solids.near(t[0], t[2]).any(func(o): return o[3] > 0.0 and o[6] == t[1] and o[2] >= k[2] * s - 0.001): inside += 1
		var fine := gap < -0.05 and over < 0.0 and road > 1.0 and inside == 0; if not fine and n > 0: bad += 1
		if n: print("FOOTING %s %s: %d buildings, foot %.2f m under the land at least, floor %.2f m over it, tallest side %.1f m, nearest road %.1f m, %d not solid" % ["ok " if fine else "BAD", maps[m].id, n, -gap, -over, tall, road, inside])
		W.dispose(); await process_frame
	print("FOOTING ", "PASS" if bad == 0 else "FAIL"); quit(bad)
