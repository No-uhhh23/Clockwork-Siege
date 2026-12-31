extends SceneTree
## The bow line's last form: four miniguns, two in his hands and two on steel arms over his shoulders.
## Writes assets/models/weapons/r_bow_4.scn: r_bow_3's pair (weapon, gunL) and "yoke", what sits on his back: per side a swan-neck arm from the
## ammo pack to a fork, and "ring", the trunnion band round each shoulder gun. Smooth lathes and tubes in the captain's metal shader.
##   godot --headless --path . --script tools/models/quad_miniguns.gd

const K_LAC := 4.0
const K_IRON := 5.0
const K_GOLD := 6.0
const K_STEEL := 13.0
const STEEL := [Color8(92, 98, 112), 0.34, 0.95, K_STEEL]
const IRON := [Color8(58, 56, 64), 0.42, 0.9, K_IRON]
const BRASS := [Color8(214, 158, 74), 0.27, 1.0, K_GOLD]
const RED := [Color8(150, 26, 30), 0.26, 0.05, K_LAC]

## spine space (his spine bone; +z ahead, x > 0 his left): where the shoulder guns turn
const PIVOT := Vector3(0.405, 0.6, -0.03)

class Mk:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	var U := PackedVector2Array(); var U2 := PackedVector2Array(); var Q := PackedFloat32Array(); var I := PackedInt32Array()

	func put(p: Vector3, n: Vector3, m: Array, shade: float) -> void:
		V.append(p); N.append(n); var c: Color = m[0]; c.a = shade; C.append(c)
		U.append(Vector2(m[1], m[2])); U2.append(Vector2(0, m[3])); Q.append_array([p.x, p.y, p.z, 0.0])

	func grid(base: int, rows: int, n: int) -> void:
		for i in rows - 1:
			for k in n:
				var q := base + i * (n + 1) + k
				I.append_array([q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1])

	## a tube through pts, its radius r[i] at each; closed: a hoop
	func tube(pts: Array, r: Array, m: Array, n := 16, closed := false, shade := 1.0) -> void:
		var up := Vector3.ZERO
		var base := V.size()
		for i in pts.size():
			var a: Vector3 = pts[(i - 1 + pts.size() - (1 if i == 0 else 0)) % pts.size()] if closed else pts[maxi(0, i - 1)]
			var b: Vector3 = pts[(i + 1 + (1 if i == pts.size() - 1 else 0)) % pts.size()] if closed else pts[mini(pts.size() - 1, i + 1)]
			var t := (b - a).normalized()
			if up == Vector3.ZERO: up = t.cross(Vector3(0.3, 0.9, 0.2)).normalized()
			up = (up - t * up.dot(t)).normalized()
			var s := t.cross(up)
			for k in n + 1:
				var w := TAU * k / n
				var d := up * cos(w) - s * sin(w)
				put(pts[i] + d * float(r[i]), d, m, shade)
		grid(base, pts.size(), n)

	## a lathe about the axis `ax` from `o`; outline = [height, radius] pairs, a crisp edge where a point is given twice
	func lathe(o: Vector3, ax: Vector3, outline: Array, m: Array, n := 32) -> void:
		var Y := ax.normalized()
		var X := Y.cross(Vector3(0.21, 0.35, 0.91)).normalized()
		var Z := X.cross(Y)
		var st := 0
		for e in outline.size():
			var last := e == outline.size() - 1
			if not last and outline[e] != outline[e + 1]: continue
			var part := outline.slice(st, e + 1); st = e + 1
			if part.size() < 2: continue
			var base := V.size()
			for i in part.size():
				var a: Array = part[maxi(0, i - 1)]; var b: Array = part[mini(part.size() - 1, i + 1)]
				var t := Vector2(b[1] - a[1], b[0] - a[0]).normalized()
				for k in n + 1:
					var w := TAU * k / n
					var d := X * cos(w) + Z * sin(w)
					put(o + Y * float(part[i][0]) + d * float(part[i][1]), (d * t.y - Y * t.x).normalized(), m, 1.0)
			grid(base, part.size(), n)

	func ball(o: Vector3, r: float, m: Array) -> void:
		var L := []
		for i in 13: L.append([-cos(PI * i / 12.0) * r, maxf(1e-4, sin(PI * i / 12.0) * r)])
		lathe(o, Vector3.UP, L, m, 24)

	func mirror() -> void:   # x -> -x
		for i in V.size(): V[i].x = -V[i].x; N[i].x = -N[i].x; Q[i * 4] = -Q[i * 4]
		for i in range(0, I.size(), 3): var t := I[i]; I[i] = I[i + 1]; I[i + 1] = t

	func mesh() -> ArrayMesh:
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2
		A[Mesh.ARRAY_CUSTOM0] = Q; A[Mesh.ARRAY_INDEX] = I
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, load("res://shaders/ks_captain.tres"))
		return m

static func bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int) -> Array:
	var o := []
	for i in n + 1:
		var u := float(i) / n; var w := 1.0 - u
		o.append(a * (w * w * w) + b * (3 * w * w * u) + c * (3 * w * u * u) + d * (u * u * u))
	return o

## his left side's arm (the right one is its mirror image)
static func arm() -> Mk:
	var k := Mk.new()
	var root := Vector3(0.095, 0.5, -0.215)
	var foot := PIVOT + Vector3(0, -0.128, 0.0)       # under the gun, where the fork grows from
	# the boss on the pack: a stepped brass drum with a red lacquer cap
	var out := Vector3(0.75, 0.45, -0.35).normalized()
	k.lathe(root - out * 0.03, out, [[0.0, 0.05], [0.028, 0.05], [0.028, 0.05], [0.036, 0.044], [0.036, 0.044], [0.05, 0.043], [0.056, 0.036], [0.056, 0.036], [0.06, 0.0]], BRASS)
	# the swan neck: up from the pack, out over the shoulder and down to the fork's foot; thick at the root
	var P := bez(root, root + Vector3(0.07, 0.17, -0.09), foot + Vector3(-0.05, 0.03, -0.24), foot + Vector3(0, -0.012, -0.0), 30)
	var R := []
	for i in P.size(): R.append(lerpf(0.026, 0.019, float(i) / (P.size() - 1)))
	k.tube(P, R, STEEL, 20)
	for u in [3, 15, 26]:   # brass collars round it
		var t: Vector3 = (P[u + 1] - P[u - 1]).normalized(); var r: float = R[u]
		k.lathe(P[u] - t * 0.011, t, [[0.0, r], [0.0, r + 0.006], [0.0, r + 0.006], [0.003, r + 0.01], [0.019, r + 0.01], [0.022, r + 0.006], [0.022, r + 0.006], [0.022, r]], BRASS, 24)
	# a recoil strut beside it: a red cylinder on the pack side, a bright rod into the neck
	var s0 := root + Vector3(0.045, -0.02, 0.015); var s1: Vector3 = P[21]
	var sd := (s1 - s0).normalized(); var sl := s0.distance_to(s1)
	k.ball(s0, 0.017, IRON); k.ball(s1, 0.0245, IRON)
	k.lathe(s0, sd, [[0.0, 0.004], [0.012, 0.015], [0.016, 0.016], [sl * 0.55, 0.016], [sl * 0.55, 0.016], [sl * 0.55 + 0.004, 0.019], [sl * 0.55 + 0.016, 0.019], [sl * 0.55 + 0.02, 0.009]], RED, 20)
	k.tube([s0 + sd * sl * 0.5, s1], [0.0075, 0.0075], STEEL, 12)
	# the fork: a foot, and two horns that rise on either side of the gun to its trunnions
	k.lathe(foot - Vector3(0, 0.03, 0), Vector3.UP, [[0.0, 0.0], [0.0, 0.02], [0.0, 0.02], [0.006, 0.03], [0.03, 0.033], [0.036, 0.027], [0.036, 0.027], [0.046, 0.022], [0.05, 0.0]], BRASS)
	for sg in [-1.0, 1.0]:
		var tr := PIVOT + Vector3(sg * 0.118, 0, 0)
		k.tube(bez(foot + Vector3(sg * 0.01, 0.004, 0), foot + Vector3(sg * 0.075, 0.0, 0), tr + Vector3(sg * 0.012, -0.08, 0), tr, 16), range(17).map(func(i): return lerpf(0.017, 0.013, i / 16.0)), STEEL, 16)
		k.lathe(tr - Vector3(sg * 0.014, 0, 0), Vector3(sg, 0, 0), [[0.0, 0.0], [0.0, 0.021], [0.0, 0.021], [0.004, 0.025], [0.022, 0.025], [0.027, 0.02], [0.027, 0.02], [0.03, 0.012], [0.032, 0.0]], BRASS, 28)
	return k

## the band round a shoulder gun, gun space (y along the barrels, their axis at the origin here)
static func ring() -> Mk:
	var k := Mk.new()
	k.lathe(Vector3(0, -0.02, 0), Vector3.UP, [[0.0, 0.092], [0.0, 0.1], [0.0, 0.1], [0.004, 0.105], [0.036, 0.105], [0.04, 0.1], [0.04, 0.1], [0.04, 0.092], [0.04, 0.092], [0.0, 0.092]], STEEL, 48)
	for y in [-0.016, 0.016]: k.lathe(Vector3(0, y - 0.004, 0), Vector3.UP, [[0.0, 0.104], [0.0, 0.108], [0.004, 0.1105], [0.008, 0.108], [0.008, 0.104]], BRASS, 48)
	return k

func _init() -> void:
	var top: Node3D = (load("res://assets/models/weapons/r_bow_3.scn") as PackedScene).instantiate()
	var w: Node3D = top.get_child(0)
	w.name = "r_bow_4"
	var y := Node3D.new(); y.name = "yoke"; w.add_child(y); y.owner = top
	var L := arm(); var R := arm(); R.mirror()
	for m in [["armL", L], ["armR", R], ["ring", ring()]]:
		var mi := MeshInstance3D.new(); mi.name = m[0]; mi.mesh = (m[1] as Mk).mesh(); y.add_child(mi); mi.owner = top
		print(m[0], " ", mi.mesh.surface_get_array_len(0), " vertices ", mi.mesh.get_aabb())
	var ps := PackedScene.new(); ps.pack(top)
	print("saved ", error_string(ResourceSaver.save(ps, "res://assets/models/weapons/r_bow_4.scn", ResourceSaver.FLAG_COMPRESS)))
	top.free()
	quit()
