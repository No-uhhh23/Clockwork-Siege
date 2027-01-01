extends SceneTree
## Foes who walk beside the middle of a road go round its bends evenly: nowhere, in no realm, do they cover more than 2.5 m for a metre of road
## (GamePath._ease), nor stray further from its middle than their lane.   godot --headless --path . --script tests/road_bend_test.gd
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	for i in 10: await process_frame
	var W := root.get_node("World"); var n := 0; var worst := 0.0; var at := ""; var sharp := {}; var off := 0.0
	for m in 12:
		W.build(m); await process_frame
		for p in W.paths:
			n += 1; var o = GamePath.Out.new(); var q = GamePath.Out.new()
			for lat: float in [-4.0, -2.3, 2.3, 4.0]:
				var s := 0.0
				while s < p.L - 0.4:
					p.at_flat(s, lat, o); p.at_flat(s + 0.4, lat, q); var d := Vector2(o.x - q.x, o.z - q.z).length() / 0.4
					if d > 2.5: sharp["%d/%d" % [m + 1, p.idx]] = 1
					if d > worst: worst = d; at = "realm %d road %d at %.1f, %.1f" % [m + 1, p.idx, o.x, o.z]
					var i := int(s / p.STEP); off = maxf(off, Vector2(o.x - lerpf(p.x[i], p.x[i + 1], s / p.STEP - i), o.z - lerpf(p.z[i], p.z[i + 1], s / p.STEP - i)).length() - absf(lat)); s += 0.25
	print("ROAD BEND %d roads, %.1f m for a metre of road at worst (%s), %d roads over 2.5, %.2f m out of their lane" % [n, worst, at, sharp.size(), off])
	var good := n > 100 and sharp.is_empty() and off < 0.01
	print("ROAD BEND ", "PASS" if good else "FAIL"); quit(0 if good else 1)
