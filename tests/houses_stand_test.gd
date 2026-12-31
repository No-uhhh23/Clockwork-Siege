extends SceneTree
## Every house and hut stands in every realm on every graphics level: the levels below the best used to draw one in two, and left bare terraces and
## walls nobody could see. And whatever is solid within his reach (trunks, lanterns, basalt, ruins) is drawn, however few of the far woods are.  godot --headless --path . --script tests/houses_stand_test.gd
func _init() -> void:
	await process_frame
	var W := root.get_node("World"); var bad := []; var n := 0
	for m in 12:
		W.build(m); await process_frame
		for k: float in [1.0, 0.45, 0.2]:
			W.thin(k, k)
			for p in W.props: if p.type in ["house", "hut"]:
				n += 1; var v: int = p.mm.multimesh.visible_instance_count
				if v >= 0 and v < p.pts.size(): bad.append([m, k, p.type, v, p.pts.size()])
			for p in W.props: if KsSolids.ROUND.has(p.type) or KsSolids.BOX.has(p.type):
				var v: int = p.mm.multimesh.visible_instance_count
				for i in range(v if v >= 0 else p.pts.size(), p.pts.size()):
					if Vector2(p.pts[i][0], p.pts[i][2]).length() <= KsSolids.REACH: bad.append([m, k, p.type, i])
	print("HOUSES STAND ", "PASS" if bad.is_empty() and n > 0 else "FAIL", ": looked at ", n, ", missing ", bad); quit(0 if bad.is_empty() else 1)
