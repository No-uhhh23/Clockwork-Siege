extends SceneTree
## Is every right hand a right hand, and every left one a left? Reads the hands off the models (automatons he drives, the captain's thirteen looks): where the
## fingers curl to is the palm, what stands out furthest beside the palm is the thumb. (Noah, Dec 31: "the thumbs are on the wrong side of the hands".)
##   godot --headless --path . --script tests/hands_side_test.gd [-- --v]          (HANDS SIDE PASS / FAIL)

func _init() -> void:
	var bad := []; var n := 0; var v := "--v" in OS.get_cmdline_user_args()
	for dir in ["pilot", "looks"]:
		for f in DirAccess.get_files_at("res://assets/models/" + dir):
			if not f.ends_with(".scn"): continue
			var root_n: Node = (load("res://assets/models/%s/%s" % [dir, f]) as PackedScene).instantiate()
			for s in ["R", "L"]:
				var pts := _pilot(root_n, s) if dir == "pilot" else _look(root_n, s)
				var k := _side(pts); n += 1
				if v: print("%s/%s %s: %d points, %.3f" % [dir, f, s, pts.size(), k])
				if pts.size() < 50 or (k <= 0.0 if s == "R" else k >= 0.0): bad.append("%s/%s %s" % [dir, f.get_basename(), s])
			root_n.free()
	await _muzzles(bad)
	print("HANDS SIDE %s: %d hands, wrong: %s" % ["PASS" if bad.is_empty() and n > 0 else "FAIL", n, bad]); quit(0 if bad.is_empty() else 1)

## a caster's shot leaves from the middle of the ball in the hand that throws it (which breathes by a centimetre or two)
func _muzzles(bad: Array) -> void:
	await process_frame
	var S: Node = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate(); S.playable = false; root.add_child(S)
	await process_frame
	var C = root.get_node("Captain"); C.set_process(false); C.ctl = true
	for id in ["storm", "fire", "spirit", "void"]: for g in 4:
		C.set_pilot(id, g)
		for i in 40: C.step(1 / 60.0, 1 / 60.0)
		var gl: Array = C.pa.PX().glow
		for i in 2:
			var d: float = C.pa.muzzle("R" if i == 0 else "L").distance_to((gl[i].get_node("ball") as Node3D).global_position)
			if d > 0.05: bad.append("%s@%d %s: the shot leaves %.2f m from the ball" % [id, g, "R" if i == 0 else "L", d])

## > 0 a right hand, < 0 a left one, in the hand bone's space (fingers down -Y)
func _side(pts: PackedVector3Array) -> float:
	var z := 0.0; var m := 0; var lo := 0.0; var hi := 0.0; var low := 0.0
	for p in pts: low = minf(low, p.y)
	for p in pts:
		if p.y < low * 0.6: z += p.z; m += 1        # the fingers: they curl to the palm's side
	var palm := signf(z / maxf(1.0, m) - _mid(pts, low))
	for p in pts:
		if p.y < low * 0.18 and p.y > low * 0.62 and p.z * palm > 0.012: lo = minf(lo, p.x); hi = maxf(hi, p.x)   # beside the palm, on its inner side: the thumb
	return -(hi + lo) * palm

func _mid(pts: PackedVector3Array, low: float) -> float:
	var z := 0.0; var m := 0
	for p in pts: if p.y > low * 0.45 and p.y < low * 0.15 and absf(p.x) < 0.012: z += p.z; m += 1   # the flat of the hand, without the thumb
	return z / maxf(1.0, m)

func _pilot(r: Node, s: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for a in r.find_children("arm%s_hand" % s, "BoneAttachment3D", true, false):
		for c in a.get_children():
			if c is MeshInstance3D: for i in c.mesh.get_surface_count(): out.append_array(c.transform * (c.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return out

func _look(r: Node, s: String) -> PackedVector3Array:
	var out := PackedVector3Array(); var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]; var b := sk.find_bone("arm%s.hand" % s)
	if b < 0: b = sk.find_bone("arm%s_hand" % s)
	var inv := sk.get_bone_global_rest(b).affine_inverse()
	for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null: continue
		var bind := -1
		for i in mi.skin.get_bind_count(): if mi.skin.get_bind_bone(i) == b or String(mi.skin.get_bind_name(i)) == sk.get_bone_name(b): bind = i
		for i in mi.mesh.get_surface_count():
			var A := mi.mesh.surface_get_arrays(i); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			if A[Mesh.ARRAY_BONES] == null: continue
			var B: PackedInt32Array = A[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]; var q := B.size() / V.size()
			for j in V.size():
				for c in q: if B[j * q + c] == bind and W[j * q + c] > 0.9: out.append(mi.skin.get_bind_pose(bind) * V[j]); break
	return out
