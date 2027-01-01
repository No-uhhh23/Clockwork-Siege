extends SceneTree
## Nothing of the castle, its works or the land may stand inside the spike ring, and the spirit ward (spires, strands, channel) keeps clear of it:
## every triangle near the ring is sampled against the space the bays' own triangles fill, at every size of the castle, wall, grade and ward level.
## xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/ring_clash_test.gd [-- --maps=0,1,2] [--stages=1,17,33,50] [--walls] [--list]   (not --headless: it forgets MultiMesh places)
const CELL := 0.1
var occ := {}; var hits := {}; var faces := {}; var list := false; var S: Array = []; var sp: Array = []; var outer := 0.0; var C: Node; var W: Node

func cell(p: Vector3) -> Vector3i: return Vector3i((p / CELL).floor())

## the points of a triangle, no further apart than a cell
func sample(a: Vector3, b: Vector3, c: Vector3, f: Callable) -> void:
	var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / CELL), 1, 60)
	for i in n + 1: for j in n + 1 - i: f.call(a + (b - a) * (i / float(n)) + (c - a) * (j / float(n)))

func fc(m: Mesh) -> PackedVector3Array:
	if not faces.has(m): faces[m] = m.get_faces()
	return faces[m]

## every mesh under n that comes near the ring
func scan(n: Node, tag: String) -> void:
	if n.name in ["SpikeRing", "terrain"] or (n is Node3D and not (n as Node3D).visible): return
	var m: Mesh = null; var xs: Array = []
	if n is MeshInstance3D and n.mesh: m = n.mesh; xs = [n.global_transform]
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
		m = n.multimesh.mesh
		var mm: MultiMesh = n.multimesh; var c: int = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		if mm.transform_format == MultiMesh.TRANSFORM_3D: for i in c: xs.append(n.global_transform * mm.get_instance_transform(i))
	if m != null:
		var bb := m.get_aabb(); var rad := bb.size.length() * 0.5; var mid := bb.get_center()
		for x: Transform3D in xs:
			var sc := maxf(x.basis.x.length(), maxf(x.basis.y.length(), x.basis.z.length())); var at := x * mid; var r := Vector2(at.x, at.z).length()
			if r - rad * sc > outer + 4.3 or r + rad * sc < outer + 1.0: continue
			near(n, m, x, tag)
	for ch in n.get_children(): scan(ch, tag)

func near(n: Node, m: Mesh, x: Transform3D, tag: String) -> void:
	var v := fc(m); var key := str(n.get_path()).replace("/root/", ""); var got := [0, Vector3.ZERO]
	for t in range(0, v.size(), 3):
		var a := x * v[t]; var b := x * v[t + 1]; var c := x * v[t + 2]
		var ra := Vector2(a.x, a.z).length() - outer; var rb := Vector2(b.x, b.z).length() - outer; var rc := Vector2(c.x, c.z).length() - outer
		var long := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		if minf(ra, minf(rb, rc)) > 4.3 or maxf(ra, maxf(rb, rc)) < 1.0 - long * 0.5: continue
		sample(a, b, c, func(p: Vector3) -> void:
			if not key.contains("/Ward"):   # nothing else may stand in a spire either
				for o: Vector3 in sp:
					if Vector2(p.x - o.x, p.z - o.z).length_squared() < 0.27 and p.y > o.y + 0.3 and p.y < o.y + 2.6: got[0] += 1; got[1] = p; return
			var j: int = C.sec_idx(atan2(p.z, p.x)); var q: Array = S[j]
			if q.is_empty(): return
			for inv: Transform3D in q:
				var l := inv * p
				if absf(l.x) < 1.08 and occ.has(cell(l)): got[0] += 1; got[1] = p; return)
	if got[0] > 0:
		var p: Vector3 = got[1]; var k := key.rstrip("0123456789@")
		if not hits.has(k): hits[k] = []
		hits[k].append("%s: %d points, %.2f m outside the wall, %.2f m up" % [tag, got[0], Vector2(p.x, p.z).length() - outer, p.y - W.ground_y(p.x, p.z)])

func _init() -> void:
	await process_frame
	root.disable_3d = true
	var full := [0, 4]; var maps := [0]; var stages := [1, 17, 33, 50]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="): maps = Array(a.substr(7).split(",")).map(func(s): return int(s))
		if a.begins_with("--stages="): stages = Array(a.substr(9).split(",")).map(func(s): return int(s))
		if a == "--walls": full = [0, 1, 2, 3, 4]   # every ward level on every wall
		if a == "--list": list = true
	W = root.get_node("World"); C = root.get_node("Castle"); var bad := 0; var runs := 0
	for map: int in maps:
		W.build(map); await process_frame; await process_frame
		for stage: int in stages:
			for w in (range(5) if map == maps[0] else [4]):
				for wl: int in ([1, 2, 4, 7, 10] if w in full else [1 + 2 * w]):
					var g: int = 4 if w == 4 else w
					C.castle_stage(stage, {"walls": 8 + w, "stakes": 8 + g, "cannon": 3, "stable": 3, "treasury": 3, "shrine": 3, "hall": 2, "forge": 3, "gate": 3}, "gun")
					if not (C.P.get("asc") is Dictionary): C.P.asc = {}
					for t in C.ASC: C.P.asc[t] = int(C.ASC[t].max)
					C.P.asc.ward = wl
					C.sync_asc(); await process_frame; await process_frame
					C.view.rise_t = 1.0
					outer = C.outer_r(); runs += 1
					occ = {}
					var ring: Node = C.view.perim.get_node("SpikeRing")
					var v := fc(ring.get_child(0).multimesh.mesh)
					for t in range(0, v.size(), 3): sample(v[t], v[t + 1], v[t + 2], func(p: Vector3) -> void: if p.y > 0.12: occ[cell(p)] = true)
					S = []
					for s: MultiMeshInstance3D in ring.get_children():
						var q := []
						for i in s.multimesh.instance_count: q.append((s.global_transform * s.multimesh.get_instance_transform(i)).affine_inverse())
						S.append(q)
					sp = C.view.asc.get_children().filter(func(n): return n.name.begins_with("WardSpire")).map(func(n): return n.global_position)
					if sp.size() != 6 + 2 * wl: bad += 1; print("FAIL  %d spires at ward %d" % [sp.size(), wl])
					scan(C, "map %d stage %d wall %d ward %d" % [map, stage, w, wl]); scan(W, "map %d stage %d wall %d ward %d" % [map, stage, w, wl])
	for k in hits:
		bad += 1; print("FAIL  ", k, "  ", hits[k].size(), " times; ", hits[k][0]); if list: for h in hits[k]: print("      ", h)
	print("ring_clash_test: %d castles, %s" % [runs, "PASS" if bad == 0 else "FAIL %d" % bad]); quit(bad)
