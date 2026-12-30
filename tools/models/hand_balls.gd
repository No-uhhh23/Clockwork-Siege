extends SceneTree
## data/hand_balls.json: where the squads' magi hold their fire, lightning and so on (KsBall.squad draws it alive there). Read off the models: each knot of glowing
## corners at hand height is one ball; its swing (CUSTOM0/1) is copied, so it moves with the arm. Run again after re-exporting any of these models:
##   godot --headless --path . --script tools/models/hand_balls.gd
const SCHOOL := {"mage": 1, "pyro": 0, "storm": 2, "voidm": 3, "spirit": 1, "fire": 0, "void": 3}

func _init() -> void:
	var out := {}
	for f in DirAccess.get_files_at("res://assets/models/units"):
		if not f.ends_with(".scn"): continue
		var k := f.get_basename(); var s: String = k.trim_prefix("acap_").get_slice("@", 0)
		if not SCHOOL.has(s): continue
		var n: Node = (load("res://assets/models/units/" + f) as PackedScene).instantiate()
		var mi: MeshInstance3D = n if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]
		var a := mi.mesh.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var G: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var c1: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]; var knots: Array = []
		for i in V.size():
			if G[i].x < 0.25: continue
			var at: Variant = null
			for c in knots: if (c.p / c.n as Vector3).distance_to(V[i]) < 0.17: at = c; break
			if at == null: at = {"p": Vector3.ZERO, "n": 0, "i": i, "lo": V[i], "hi": V[i]}; knots.append(at)
			at.p += V[i]; at.n += 1; at.lo = at.lo.min(V[i]); at.hi = at.hi.max(V[i])
		var L: Array = []; var top := mi.mesh.get_aabb().end.y
		for c in knots:
			if c.n < 400 or c.p.z <= 0.0: continue   # (eyes, keys and beads are small)
			var m: Vector3 = (c.lo + c.hi) * 0.5; var sz: Vector3 = c.hi - c.lo; var row: Array = [m.x, m.y, m.z, maxf(sz.x, maxf(sz.y, sz.z)) * (0.42 if SCHOOL[s] == 2 else 0.56)]   # (its bolts leap out further by themselves)
			for j in 4: row.append(c0[c.i * 4 + j])
			for j in 4: row.append(c1[c.i * 4 + j])
			L.append(row.map(func(v): return snappedf(v, 0.0001)))
		print(k, " ", L.size(), " balls, top ", snappedf(top, 0.01)); out[k] = [SCHOOL[s], L]; n.free()
	var o := FileAccess.open("res://data/hand_balls.json", FileAccess.WRITE); o.store_string(JSON.stringify(out)); o.close(); quit()
