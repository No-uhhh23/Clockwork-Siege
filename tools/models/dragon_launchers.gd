extends SceneTree
## The sling line's last form, the Dragon Launchers: each gun's body, drum and rocket, sculpted in code (real overlapping scales, dragon heads,
## curved spines) and engraved by shaders/ks_dragon.gdshader with assets/fx/dragon_engrave.png (tools/models/dragon_tex.py).
## Writes assets/models/weapons/dragon_{body,drum,rocket}.res and hangs them in both scenes that show the guns: fpv/w_rocket.scn (his own eyes) and
## weapons/r_sling_4.scn (his body); the left gun is the right one's mirror image. Nodes, sizes and muzzles stay V6.2's.
##   godot --headless --path . --script tools/models/dragon_launchers.gd
## Gun space: -z ahead, y up, x > 0 the right gun's outer side; the barrel's axis is at AX.

const AX := Vector3(0, 0.112, 0)
const SKIN := [Color8(120, 120, 128), 0.2, 1.0, 1.0]
const UNDER := [Color8(30, 20, 26), 0.6, 0.6, 8.0]
const GOLD := [Color8(220, 146, 54), 0.2, 1.0, 2.0]
const RED := [Color8(124, 10, 14), 0.2, 0.0, 3.0]
const STEEL := [Color8(54, 50, 64), 0.32, 0.95, 4.0]
const BRIGHT := [Color8(196, 198, 206), 0.2, 1.0, 9.0]
const SILK := [Color8(74, 12, 18), 0.6, 0.0, 5.0]
const HORN := [Color8(198, 172, 128), 0.34, 0.0, 7.0]
const SOOT := [Color8(20, 14, 14), 0.8, 0.3, 8.0]
const EYE := [Color8(255, 186, 60), 0.3, 0.0, 6.0]
const FIRE := [Color8(255, 130, 36), 0.4, 0.0, 6.0]
enum { FRET, VINE, CLOUD, SMALL, ROPE, STUD, WRAP, SCALE }

class Mk:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	var U := PackedVector2Array(); var U2 := PackedVector2Array(); var Q := PackedFloat32Array(); var I := PackedInt32Array()

	## a surface through rows of points P[i][j], smooth all over; uv[i][j] = (u, v); loop_i / loop_j: closed that way (last row / column = the first again)
	## cols: only these columns (the normals still know the rest); face: which way is out for an open sheet; shade[i] = baked shade of a row
	func sheet(P: Array, uv: Array, m: Array, band: int, o := {}) -> void:
		var R := P.size(); var K: int = P[0].size(); var li: bool = o.get("loop_i", false); var lj: bool = o.get("loop_j", false)
		var nor := []; var sum := 0.0
		for i in R:
			var row := PackedVector3Array(); var mid := Vector3.ZERO
			for p: Vector3 in P[i]: mid += p / K
			for j in K:
				var c: Vector3 = P[i][j]
				var n := _step(P, i, j, 0, 1, R, K, li, lj).cross(_step(P, i, j, 1, 0, R, K, li, lj))
				n = n.normalized() if n.length_squared() > 1e-22 else Vector3.ZERO
				row.append(n); sum += n.dot(o.face if o.has("face") else c - mid)
			nor.append(row)
		if sum < 0.0: for i in R: for j in K: nor[i][j] = -nor[i][j]
		for i in R:   # a pole takes the mean of the row beside it
			for j in K:
				if nor[i][j] == Vector3.ZERO:
					var s := Vector3.ZERO
					for q: Vector3 in nor[i + 1 if i + 1 < R else i - 1]: s += q
					nor[i][j] = s.normalized() if s.length_squared() > 1e-8 else Vector3.UP
		var j0: int = o.get("cols", [0, K - 1])[0]; var j1: int = o.get("cols", [0, K - 1])[1]; var w := j1 - j0 + 1
		var b := V.size(); var sh: Variant = o.get("shade", 1.0); var col: Color = m[0]; var glow: float = o.get("glow", 0.0); var seed_: float = o.get("seed", 0.0)
		for i in R:
			for j in range(j0, j1 + 1):
				V.append(P[i][j]); N.append(nor[i][j]); col.a = sh[i] if sh is Array else sh; C.append(col)
				U.append(Vector2(m[1], m[2])); U2.append(Vector2(glow, m[3])); var t: Vector2 = uv[i][j]; Q.append_array([t.x, t.y, float(band), seed_])
		for i in R - 1:
			for j in w - 1:
				var q := b + i * w + j; _tri(q, q + 1, q + w); _tri(q + 1, q + w + 1, q + w)

	func _step(P: Array, i: int, j: int, di: int, dj: int, R: int, K: int, li: bool, lj: bool) -> Vector3:
		var c: Vector3 = P[i][j]; var E := [c, c]
		for s in 2:
			var a := i; var b := j
			for t in 4:
				a += di * (1 if s else -1); b += dj * (1 if s else -1)
				if li: a = posmod(a, R - 1) if a < 0 or a >= R else a
				if lj: b = posmod(b, K - 1) if b < 0 or b >= K else b
				if a < 0 or b < 0 or a >= R or b >= K: break
				if c.distance_squared_to(P[a][b]) > 1e-13: E[s] = P[a][b]; break
		return E[1] - E[0]

	func _tri(a: int, b: int, c: int) -> void:
		var x := (V[b] - V[a]).cross(V[c] - V[a])
		if x.length_squared() < 1e-20: return
		if x.dot(N[a] + N[b] + N[c]) > 0.0: I.append_array([a, c, b])
		else: I.append_array([a, b, c])

	## a lathe about the line from o along ax; outline = [along, radius] pairs, a crisp edge where a point is given twice; the band runs round it
	func lathe(o: Vector3, ax: Vector3, outline: Array, m: Array, band := -1, n := 40, opt := {}) -> void:
		var Z := ax.normalized(); var X := Z.cross(Vector3.UP if absf(Z.y) < 0.9 else Vector3.RIGHT).normalized(); var Y := X.cross(Z); var st := 0
		for e in outline.size():
			if e < outline.size() - 1 and outline[e] != outline[e + 1]: continue
			var part := outline.slice(st, e + 1); st = e + 1
			if part.size() < 2: continue
			var L := 0.0; var D := [0.0]; var rm := 0.0
			for i in range(1, part.size()): L += Vector2(part[i][0], part[i][1]).distance_to(Vector2(part[i - 1][0], part[i - 1][1])); D.append(L); rm = maxf(rm, part[i][1])
			var reps := maxf(1.0, roundf(TAU * rm / (8.0 * L))); var P := []; var T := []
			for i in part.size():
				var a := []; var b := []
				for k in n + 1:
					var w := TAU * k / n
					a.append(o + Z * float(part[i][0]) + (X * cos(w) + Y * sin(w)) * maxf(1e-5, part[i][1])); b.append(Vector2(reps * k / n, D[i] / L))
				P.append(a); T.append(b)
			var q := opt.duplicate(); q.loop_j = true
			if opt.get("inside", false): q.face = Vector3.ZERO
			_lathe_sheet(P, T, m, band, q, o, Z, part)

	func _lathe_sheet(P: Array, T: Array, m: Array, band: int, q: Dictionary, _o: Vector3, Z: Vector3, part: Array) -> void:
		var b := V.size(); var ib := I.size()
		sheet(P, T, m, band, q)
		# which side is out: to the left of the outline as it runs along the axis
		var a := Vector2(part[0][0], part[0][1]); var c := Vector2(part[1][0], part[1][1]); var d := (c - a).normalized(); var k := 0
		var rad: Vector3 = (P[0][0] + P[1][0]) * 0.5; rad -= _o; rad -= Z * rad.dot(Z); rad = rad.normalized()
		var want := rad * d.x - Z * d.y
		if q.get("inside", false): want = -want
		if (N[b] + N[b + P[0].size()]).dot(want) < 0.0:
			for i in range(b, V.size()): N[i] = -N[i]
			k = ib
			while k < I.size(): var t := I[k + 1]; I[k + 1] = I[k + 2]; I[k + 2] = t; k += 3

	## a tube along pts with radii r ([across, up] or one number each); reps of the band along it, v round it
	func tube(pts: Array, r: Array, m: Array, band := -1, n := 10, opt := {}) -> void:
		var P := []; var T := []; var up: Vector3 = opt.get("up", Vector3(0.13, 0.97, 0.21)); var loop: bool = opt.get("loop", false); var L := 0.0; var M := pts.size(); var D := [0.0]
		for i in range(1, M): L += pts[i].distance_to(pts[i - 1]); D.append(L)
		var r0: Variant = r[mini(r.size() - 1, r.size() / 3)]; var rr: float = r0 if r0 is float else maxf(r0[0], r0[1]); var reps: float = opt.get("reps", L / (8.0 * TAU * rr))
		if loop: reps = maxf(1.0, roundf(reps))
		for i in M:
			var a: Vector3 = pts[i - 1] if i > 0 else (pts[M - 2] if loop else pts[0]); var b: Vector3 = pts[i + 1] if i < M - 1 else (pts[1] if loop else pts[M - 1])
			var t := (b - a).normalized(); var U_ := (up - t * up.dot(t)).normalized(); var S := t.cross(U_)
			if not opt.get("fixed_up", false) and not loop: up = U_
			var q: Variant = r[mini(i, r.size() - 1)]; var rx: float = q if q is float else q[0]; var ry: float = q if q is float else q[1]
			var A := []; var B := []
			for k in n + 1: var w := TAU * k / n; A.append(pts[i] + S * (cos(w) * maxf(rx, 1e-5)) + U_ * (sin(w) * maxf(ry, 1e-5))); B.append(Vector2(reps * D[i] / L, float(k) / n))
			P.append(A); T.append(B)
		var q2 := opt.duplicate(); q2.loop_j = true; q2.loop_i = loop
		sheet(P, T, m, band, q2)

	## a section (points [x, y, v], v jumping where a point is given twice) drawn along a closed path; frames[i] = [origin, x axis, y axis]
	func sweep(frames: Array, sec: Array, m: Array, band: int, hgt: float, opt := {}) -> void:
		var P := []; var T := []; var L := 0.0
		for i in range(1, frames.size()): L += frames[i][0].distance_to(frames[i - 1][0])
		var reps := maxf(1.0, roundf(L / (8.0 * hgt))); var d := 0.0
		for i in frames.size():
			if i: d += frames[i][0].distance_to(frames[i - 1][0])
			var A := []; var B := []
			for s in sec: A.append(frames[i][0] + frames[i][1] * s[0] + frames[i][2] * s[1]); B.append(Vector2(reps * d / L, s[2]))
			P.append(A); T.append(B)
		var q := opt.duplicate(); q.loop_j = true
		sheet(P, T, m, band, q)

	func ball(o: Vector3, r: Vector3, m: Array, band := -1, opt := {}) -> void:
		var P := []; var T := []; var n: int = opt.get("n", 16); var ax: Vector3 = opt.get("slit", Vector3.ZERO)
		for i in n / 2 + 1:
			var A := []; var B := []; var p := PI * i / (n / 2)
			for k in n + 1:
				var w := TAU * k / n; var d := Vector3(sin(p) * cos(w), cos(p), sin(p) * sin(w)); A.append(o + d * r); B.append(Vector2(d.dot(ax), 0) if ax != Vector3.ZERO else Vector2(float(k) / n, float(i) / (n / 2)))
			P.append(A); T.append(B)
		var q := opt.duplicate(); q.loop_j = true; sheet(P, T, m, band, q)

	## one scale lying on surf.call(s, z) -> [point, normal]: root at (s, z), its tip towards +z; half width a, length L
	func scale(surf: Callable, s: float, z: float, a: float, L: float, rng: RandomNumberGenerator, cols: int, thick := 1.0) -> void:
		var P := []; var T := []; var tile := rng.randi() % 8; var tilt := rng.randf_range(0.85, 1.25); var roll := rng.randf_range(-0.12, 0.12); var sh := []
		for Y: float in [0.3, 0.58, 0.8, 0.93, 1.0]:
			var w := pow(1.0 - pow(Y, 1.9), 0.78); var wu := sqrt(1.0 - Y * Y); var A := []; var B := []
			for j in cols:
				var c := lerpf(-1.0, 1.0, float(j) / (cols - 1)); var g: Array = surf.call(s + c * w * a, z + Y * L)
				var h := 0.0006 + (Y * 0.0030 * tilt + (1.0 - c * c * w * w) * 0.0017 + exp(-pow(c * w / 0.2, 2.0)) * 0.0009 * (1.0 - Y * 0.5) + c * w * roll * 0.002 - pow(Y, 7.0) * 0.0016) * thick
				A.append(g[0] + g[1] * h); B.append(Vector2((tile + 0.5 + c * wu * 0.495) / 8.0, Y))
			P.append(A); T.append(B); sh.append(lerpf(0.3, 1.0, smoothstep(0.3, 0.75, Y)))
		var m: Array = SKIN.duplicate(); var v := rng.randf_range(0.82, 1.15); var c0: Color = m[0]; m[0] = Color(c0.r * v, c0.g * v, c0.b * v)
		sheet(P, T, m, SCALE, {"face": surf.call(s, z + L * 0.5)[1], "shade": sh, "seed": rng.randf()})

	func mesh(nm: String) -> ArrayMesh:
		var A := []; A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_CUSTOM0] = Q; A[Mesh.ARRAY_INDEX] = I
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, load("res://shaders/ks_dragon.tres"), "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		im.generate_lods(60.0, 25.0, [])
		var m := im.get_mesh(); m.resource_name = nm
		print(nm, ": ", V.size(), " vertices, ", I.size() / 3, " triangles, ", im.get_surface_lod_count(0), " lighter ones, ", m.get_aabb())
		return m

static func bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int) -> Array:
	var o := []
	for i in n + 1: var u := float(i) / n; var w := 1.0 - u; o.append(a * (w * w * w) + b * (3 * w * w * u) + c * (3 * w * u * u) + d * (u * u * u))
	return o

## a curve through [at, value] knots, smooth
static func knots(K: Array, t: float) -> float:
	for i in K.size() - 1:
		if t <= K[i + 1][0] or i == K.size() - 2: return cubic_interpolate(K[i][1], K[i + 1][1], K[maxi(0, i - 1)][1], K[mini(K.size() - 1, i + 2)][1], clampf((t - K[i][0]) / (K[i + 1][0] - K[i][0]), 0, 1))
	return 0.0

# ------------------------------------------------------------------ the housing
static var _arc := PackedVector3Array()   # (x, y, arc length from the top) down his right side, unit taper
static func _profile(s: float, k: float) -> Vector2:   # the point s metres round from the top
	if _arc.is_empty():
		var L := 0.0; var was := Vector2.ZERO
		for i in 721:
			var a := PI * i / 720.0; var p := Vector2(0.0575 * pow(maxf(0.0, sin(a)), 2.0 / 3.2), 0.0655 * signf(cos(a)) * pow(absf(cos(a)), 2.0 / 3.2))
			if i: L += p.distance_to(was)
			was = p; _arc.append(Vector3(p.x, p.y, L))
	var q := absf(s) / k; var lo := 0; var hi := 720
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if _arc[mid].z < q: lo = mid
		else: hi = mid
	var t := clampf((q - _arc[lo].z) / maxf(1e-7, _arc[hi].z - _arc[lo].z), 0, 1); var r := _arc[lo].lerp(_arc[hi], t)
	return Vector2(r.x * signf(s) * k, 0.1115 + r.y * k)

static func _taper(z: float) -> float: return lerpf(0.86, 1.0, smoothstep(-0.40, -0.27, z)) * lerpf(1.0, 0.86, smoothstep(0.30, 0.39, z))
static func housing(s: float, z: float) -> Array:
	var k := _taper(z); var p := _profile(s, k); var a := _profile(s - 0.0008, k); var b := _profile(s + 0.0008, k); var t := b - a
	var p2 := _profile(s, _taper(z + 0.001)); var n := Vector3(-t.y, t.x, 0).normalized(); var dz := Vector3(p2.x - p.x, p2.y - p.y, 0.001).normalized()
	return [Vector3(p.x, p.y, z), (n - dz * n.dot(dz)).normalized()]

## the gold frame on each side: half its height at z
static func frame_h(z: float) -> float:
	return 0.0465 * pow(clampf((z + 0.50) / 0.20, 0, 1), 0.62) * pow(clampf((0.445 - z) / 0.11, 0, 1), 0.5)

static func body() -> Mk:
	var k := Mk.new(); var rng := RandomNumberGenerator.new(); rng.seed = 5
	# what the scales lie on
	var P := []; var T := []; _profile(0.0, 1.0); var half := _arc[720].z
	for i in 25:
		var z := lerpf(-0.405, 0.385, i / 24.0); var A := []; var B := []
		for j in 49: var g := housing(lerpf(-half, half, j / 48.0) * _taper(z), z); A.append(g[0]); B.append(Vector2.ZERO)
		P.append(A); T.append(B)
	k.sheet(P, T, UNDER, -1, {"loop_j": true, "shade": 0.35})
	# dragon skin: rows from the tail forward, so every tip lies over the next root
	var z0 := 0.372; var row := 0
	while z0 > -0.405:
		var tk := _taper(z0); var n := 9; var top := 0.0625 * tk; var w := top * 2.0 / n
		for i in range(-6, 6):
			var s := (i + 0.5 + (0.5 if row % 2 else 0.0)) * w
			if absf(s) > top + w * 0.8: continue
			k.scale(housing, s, z0 - 0.0195, w * 0.55, 0.0225, rng, 7)
		if row % 3 != 2:   # the belly's are larger
			var zb := 0.372 - (row - row / 3) * 0.0158
			if zb > -0.40:
				var tb := _taper(zb); var wb := 0.0175 * tb
				for i in range(-4, 4):
					var s := (i + 0.5 + (0.5 if (row - row / 3) % 2 else 0.0)) * wb
					if absf(s) > 0.056 * tb: continue
					k.scale(housing, half * tb - absf(s) if s >= 0.0 else -(half * tb - absf(s)), zb - 0.026, wb * 0.55, 0.031, rng, 5, 1.2)
		z0 -= 0.0107; row += 1
	# gold collars at both ends of the skin
	for z: float in [-0.372, 0.350]:
		var F := []; var tz := _taper(z)
		for i in 97:
			var g := housing(lerpf(-half, half, i / 96.0) * tz, z); F.append([g[0] + Vector3(g[1].x, g[1].y, 0).normalized() * 0.0026, Vector3(0, 0, 1), Vector3(g[1].x, g[1].y, 0).normalized()])
		k.sweep(F, [[-0.0075, -0.005, 0.0], [-0.0088, 0.0, 0.0], [-0.0066, 0.0034, 0.1], [-0.003, 0.0044, 0.3], [0.003, 0.0044, 0.7], [0.0066, 0.0034, 0.9], [0.0088, 0.0, 1.0], [0.0075, -0.005, 1.0], [-0.0075, -0.005, 0.0]], GOLD, STUD, 0.0155)
	for sx: float in [1.0, -1.0]: _side(k, sx)
	_spines(k)
	_barrel(k)
	_bell(k)
	for a: float in [90.0, 210.0, 330.0]: _head(k, deg_to_rad(a))
	_sight(k)
	_grip(k)
	return k

static func _side(k: Mk, sx: float) -> void:
	# the red plate, domed, gold clouds in the lacquer
	var P := []; var T := []; var M := 60; var bulge := func(z: float, t: float) -> Vector3:
		var h := frame_h(z); return Vector3(sx * (0.0625 + 0.0062 * (1.0 - pow(absf(t), 2.6)) * clampf(h / 0.03, 0, 1)), 0.113 + t * h, z)
	for i in M + 1:
		var z := lerpf(-0.498, 0.444, i / float(M)); var A := []; var B := []
		for j in 15: var t := lerpf(-1.0, 1.0, j / 14.0); A.append(bulge.call(z, t)); B.append(Vector2(z * 1.55 + 0.1, 0.5 + t * frame_h(z) / 0.0465 * 0.5))
		P.append(A); T.append(B)
	k.sheet(P, T, RED, CLOUD, {"face": Vector3(sx, 0, 0)})
	var back := P.map(func(r: Array) -> Array: return [r[0], r[7], r[14]].map(func(v: Vector3) -> Vector3: return Vector3(sx * 0.0615, v.y, v.z)))   # its back, or the ground shows between it and the skin
	k.sheet(back, T, UNDER, -1, {"face": Vector3(-sx, 0, 0), "shade": 0.3})
	# the frame round it: one loop of gold, a key fret cut in its faces, a rope along its inner edge
	var pts := []; var n := 72
	for i in n + 1: var a := PI * i / n; pts.append(-0.0295 - cos(a) * 0.4705)   # closer together at the ends
	var loop := []
	for z: float in pts: loop.append(Vector3(sx * 0.0635, 0.113 + frame_h(z), z))
	for i in range(n - 1, -1, -1): loop.append(Vector3(sx * 0.0635, 0.113 - frame_h(pts[i]), pts[i]))
	var F := []; var R := loop.size()
	for i in R:
		var d: Vector3 = loop[(i + 1) % (R - 1)] - loop[posmod(i - 1, R - 1)]; d.x = 0; d = d.normalized(); var out := Vector3(0, d.z, -d.y)   # (the loop runs back along the top, so this looks away from its middle)
		F.append([loop[i], Vector3(sx, 0, 0), out])
	k.sweep(F, [[-0.0066, -0.0046, 0.0], [-0.0066, 0.0038, 0.0], [-0.0056, 0.0054, 0.0], [-0.0056, 0.0054, 0.0], [0.0048, 0.0054, 1.0], [0.0066, 0.0036, 0.0], [0.0076, 0.0018, 0.06], [0.0076, -0.0042, 0.94], [0.0062, -0.0056, 1.0], [-0.0066, -0.0046, 0.0]], GOLD, FRET, 0.0112, {"loop_i": true})
	var rope := []
	for f in F: rope.append(f[0] + f[1] * 0.0062 - f[2] * 0.0068)
	k.tube(rope, [0.0017], GOLD, ROPE, 6, {"loop": true, "up": Vector3(sx, 0, 0)})
	# seven arrowheads, each a curved blade with a raised back
	for i in 7:
		var z := -0.300 + i * 0.070
		for sy: float in [1.0, -1.0]:
			var q := func(dz: float, t: float) -> Vector3: return bulge.call(z + dz, t * sy) + Vector3(sx * 0.0008, 0, 0)
			var C_ := []; var r := []
			for j in 13: var u := j / 12.0; C_.append(q.call(-0.018 + 0.040 * pow(u, 1.5), u * 0.60)); r.append([0.0031 * (1.0 - pow(u, 2.2)) + 0.0001, 0.0021 * (1.0 - pow(u, 3.0)) + 0.0001])
			k.tube(C_, r, GOLD, -1, 8, {"up": Vector3(sx, 0, 0), "fixed_up": true})
		k.ball(bulge.call(z + 0.012, 0.0) + Vector3(sx * 0.0008, 0, 0), Vector3(0.0016, 0.0026, 0.0026), GOLD, -1, {"n": 10})
	# the three commas of thunder in their ring
	var c := Vector3(sx * 0.0685, 0.113, 0.243); var ax := Vector3(sx, 0, 0)
	k.lathe(c, ax, [[0.0, 0.0285], [0.003, 0.0285], [0.0044, 0.0272], [0.0044, 0.0272], [0.0050, 0.0264], [0.0050, 0.0200], [0.0044, 0.0192], [0.0044, 0.0192], [0.0024, 0.0186]], GOLD, STUD, 56)
	k.lathe(c, ax, [[0.0026, 0.0187], [0.0030, 0.010], [0.0031, 0.0]], STEEL, VINE, 40)
	for i in 3:
		var A := []; var r := []
		for j in 15: var u := j / 14.0; var w := TAU * i / 3.0 + sx * u * 2.3; var rr := lerpf(0.0078, 0.0152, pow(u, 0.7)); A.append(c + ax * 0.0032 + Vector3(0, cos(w), sin(w)) * rr); r.append([0.0048 * pow(1.0 - u, 0.7) + 0.0001, 0.0030 * pow(1.0 - u, 0.7) + 0.0001])
		k.tube(A, r, GOLD, -1, 10, {"up": ax, "fixed_up": true}); k.ball(A[0], Vector3(0.0030, 0.0048, 0.0048), GOLD)
	k.tube(range(41).map(func(j: int) -> Vector3: return c + ax * 0.0042 + Vector3(0, cos(TAU * j / 40.0), sin(TAU * j / 40.0)) * 0.0277), [0.0013], GOLD, ROPE, 8, {"loop": true, "up": ax})

## the spines down its back, each in a gold socket, swept towards the tail
static func _spines(k: Mk) -> void:
	for i in 8:
		var z := -0.243 + i * 0.078; var h := lerpf(0.022, 0.044, i / 7.0); var y := 0.1765; var P := []; var T := []; var red := i % 2 == 0
		for a in 15:
			var t := a / 14.0; var w := 1.0 - t; var mid := Vector3(0, y - 0.003 + (h + 0.003) * (1.0 - pow(w, 1.35)), z + h * 1.15 * pow(t, 1.9))
			var lz := (0.0225 + i * 0.0008) * pow(w, 0.85) + 0.0002; var lx := 0.0052 * pow(w, 0.75) + 0.0001; var A := []; var B := []
			for j in 21:
				var q := TAU * j / 20.0; var c := cos(q); var s := sin(q)
				A.append(mid + Vector3(lx * s * (0.55 + 0.45 * absf(s)) * (1.0 + 0.10 * sin(t * 26.0) * w), 0, lz * c)); B.append(Vector2(t * h / 0.18 + i * 0.25, 0.5 + 0.46 * c * pow(w, 0.85)))
			P.append(A); T.append(B)
		k.sheet(P, T, RED if red else GOLD, CLOUD if red else VINE, {"loop_j": true, "shade": range(15).map(func(a: int) -> float: return lerpf(0.45, 1.0, smoothstep(0.0, 0.25, a / 14.0)))})
		var S := []
		for j in 33: var q := TAU * j / 32.0; S.append(Vector3(sin(q) * 0.0078, y + 0.0036, z + cos(q) * 0.0265))
		k.tube(S, [0.0024], GOLD, ROPE, 8, {"loop": true, "up": Vector3.UP})

static func _barrel(k: Mk) -> void:
	var f := Vector3(0, 0, -1)   # outlines run ahead from AX
	k.lathe(AX, f, [[0.37, 0.0505], [0.452, 0.0505]], STEEL, VINE, 64)
	k.lathe(AX, f, [[0.385, 0.0505], [0.386, 0.0535], [0.390, 0.0542], [0.394, 0.0535], [0.395, 0.0505]], GOLD, ROPE, 64)
	k.lathe(AX, f, [[0.444, 0.0505], [0.446, 0.0550], [0.450, 0.0565], [0.468, 0.0575], [0.473, 0.0568], [0.475, 0.0550], [0.4755, 0.0510], [0.474, 0.0485], [0.468, 0.0475]], GOLD, STUD, 72)
	k.lathe(AX, f, [[0.469, 0.0476], [0.40, 0.0468], [0.33, 0.0465]], STEEL, FRET, 48, {"inside": false, "shade": [0.8, 0.4, 0.15]})
	k.lathe(AX, f, [[0.335, 0.047], [0.335, 0.0]], SOOT, -1, 32, {"shade": 0.1})

static func _bell(k: Mk) -> void:
	var f := Vector3(0, 0, 1)
	k.lathe(AX, f, [[0.36, 0.0500], [0.385, 0.0500], [0.405, 0.0515], [0.43, 0.0550], [0.46, 0.0605], [0.49, 0.0655], [0.507, 0.0675]], STEEL, VINE, 72)
	for q in [[0.392, 0.0520], [0.436, 0.0575]]: k.lathe(AX, f, [[q[0] - 0.005, q[1] - 0.004], [q[0] - 0.004, q[1]], [q[0], q[1] + 0.0013], [q[0] + 0.004, q[1] + 0.001], [q[0] + 0.005, q[1] - 0.003]], GOLD, ROPE, 64)
	k.lathe(AX, f, [[0.495, 0.0655], [0.497, 0.0690], [0.502, 0.0705], [0.510, 0.0705], [0.514, 0.0690], [0.5145, 0.0660], [0.512, 0.0645]], GOLD, STUD, 72)
	k.lathe(AX, f, [[0.5125, 0.0648], [0.49, 0.0615], [0.46, 0.0560], [0.43, 0.0490], [0.425, 0.0470]], [Color8(150, 92, 52), 0.3, 1.0, 2.0], FRET, 64, {"shade": [1.0, 0.85, 0.6, 0.5, 0.5]})
	k.lathe(AX, f, [[0.424, 0.050], [0.424, 0.050], [0.424, 0.034], [0.426, 0.0]], FIRE, -1, 32, {"glow": 2.2})
	for i in 10:   # the turbine in its throat
		var w := TAU * i / 10.0; var d := Vector3(cos(w), sin(w), 0); var t := Vector3(-sin(w), cos(w), 0); var A := []; var r := []
		for j in 7: var u := j / 6.0; A.append(AX + Vector3(0, 0, 0.437) + d * lerpf(0.010, 0.049, u) + t * 0.010 * u * u); r.append([0.0012, lerpf(0.004, 0.009, u)])
		k.tube(A, r, GOLD, -1, 8, {"up": (Vector3(0, 0, 1) + t * 0.8).normalized(), "fixed_up": true})
	k.lathe(AX, f, [[0.428, 0.013], [0.440, 0.0125], [0.452, 0.007], [0.458, 0.0]], GOLD, SMALL, 24)
	for i in 4:   # tail fins
		var w := PI / 4.0 + i * PI / 2.0; var d := Vector3(cos(w), sin(w), 0); var s := Vector3(-sin(w), cos(w), 0)
		for g in 2:
			var P := []; var T := []
			for a in 13:
				var t := a / 12.0; var q := 1.0 - t; var m: Vector3 = AX + d * (0.047 + (0.046 - g * 0.006) * (1.0 - pow(q, 1.3))) + Vector3(0, 0, 0.375 + 0.082 * pow(t, 1.7) + g * 0.004); var A := []; var B := []
				for j in 17: var e := TAU * j / 16.0; A.append(m + s * sin(e) * (0.0040 + g * 0.0022) * pow(q, 0.7) + Vector3(0, 0, cos(e) * (0.042 - g * 0.014) * pow(q, 0.8))); B.append(Vector2(t * 0.25 + i * 0.25, 0.5 + 0.46 * cos(e) * pow(q, 0.8)))
				P.append(A); T.append(B)
			k.sheet(P, T, RED if g else GOLD, CLOUD if g else VINE, {"loop_j": true})

## one of the three dragons whose jaws are the muzzle; a = where round the barrel it lies
static func _head(k: Mk, a: float) -> void:
	var r_ := Vector3(cos(a), sin(a), 0); var w_ := Vector3(-sin(a), cos(a), 0)
	var at := func(w: float, r: float, z: float) -> Vector3: return AX + r_ * r + w_ * w + Vector3(0, 0, z)
	var top := [[0.0, 0.0640], [0.16, 0.0735], [0.32, 0.0865], [0.42, 0.0935], [0.53, 0.0885], [0.68, 0.0830], [0.82, 0.0850], [0.91, 0.0850], [0.97, 0.0740], [1.0, 0.0560]]
	var bot := [[0.0, 0.0520], [0.2, 0.0530], [0.42, 0.0575], [0.6, 0.0610], [0.8, 0.0605], [0.92, 0.0570], [0.97, 0.0520], [1.0, 0.0485]]
	var wid := [[0.0, 0.0140], [0.16, 0.0190], [0.34, 0.0275], [0.46, 0.0262], [0.60, 0.0212], [0.74, 0.0190], [0.86, 0.0205], [0.94, 0.0165], [0.98, 0.0090], [1.0, 0.0015]]
	var zz := func(t: float) -> float: return lerpf(-0.335, -0.618, t) + 0.004 * smoothstep(0.95, 1.0, t)
	var bump := func(t: float, f: float, t0: float, f0: float, st: float, sf: float) -> float: return exp(-pow((t - t0) / st, 2.0) - pow((absf(f) - f0) / sf, 2.0))
	var P := []; var T := []; var M := 42; var J := 36; var sh := []
	for i in M + 1:
		var t := 1.0 - pow(1.0 - i / float(M), 1.25); var hi := knots(top, t); var lo := knots(bot, t); var hw := knots(wid, t); var mr := (hi + lo) * 0.5; var hr := (hi - lo) * 0.5; var A := []; var B := []
		for j in J + 1:
			var f := lerpf(-PI, PI, j / float(J)); var c := cos(f); var s := sin(f)
			var x := hw * signf(s) * pow(absf(s), 0.78); var y := mr + hr * signf(c) * pow(absf(c), 0.8 if c > 0.0 else 0.45); var d := 0.0
			d += 0.0070 * bump.call(t, f, 0.40, 0.95, 0.09, 0.28)      # brows
			d -= 0.0050 * bump.call(t, f, 0.505, 1.38, 0.05, 0.30)     # eye sockets
			d += 0.0044 * bump.call(t, f, 0.885, 0.80, 0.035, 0.30)    # nostrils
			d -= 0.0030 * bump.call(t, f, 0.915, 0.95, 0.014, 0.16)
			d += 0.0022 * exp(-pow(f / 0.16, 2.0)) * smoothstep(0.05, 0.3, t) * (1.0 - smoothstep(0.8, 0.95, t)) * (1.0 + 0.5 * sin(t * 75.0))   # a notched crest
			d += 0.0026 * exp(-pow((absf(f) - 2.02) / 0.16, 2.0)) * smoothstep(0.35, 0.5, t) * (1.0 - smoothstep(0.93, 1.0, t))   # the lip
			d += 0.0030 * bump.call(t, f, 0.27, 1.55, 0.09, 0.40)      # cheek
			d -= 0.0013 * bump.call(t, f, 0.72, 1.25, 0.12, 0.22)
			var n := Vector2(s, c * 0.9).normalized(); A.append(at.call(x + n.x * d, y + n.y * d, zz.call(t))); B.append(Vector2(t * 0.305 / 0.36, absf(f) / PI))
		P.append(A); T.append(B)
	var j0 := roundi((PI - 2.25) / TAU * J); var o := {"loop_j": true}
	o.cols = [j0, J - j0]; k.sheet(P, T, GOLD, SMALL, o)
	o.cols = [0, j0]; k.sheet(P, T, RED, -1, o); o.cols = [J - j0, J]; k.sheet(P, T, RED, -1, o)   # the roof of its mouth
	for s: float in [1.0, -1.0]:
		var ez: float = zz.call(0.50); var eye: Vector3 = at.call(s * 0.0212, 0.0795, ez)
		k.ball(eye, Vector3.ONE * 0.0064, EYE, -2, {"glow": 1.5, "slit": Vector3(0, 0, 1), "n": 20})
		var nrm: Vector3 = (w_ * s * 0.9 + r_ * 0.45).normalized(); var ux := Vector3(0, 0, 1); var uy := nrm.cross(ux).normalized(); ux = uy.cross(nrm); var lid := []
		for j in 25: var q := TAU * j / 24.0; lid.append(eye + nrm * 0.0024 + ux * cos(q) * 0.0076 + uy * sin(q) * 0.0058)
		k.tube(lid, [0.0014], GOLD, ROPE, 8, {"loop": true, "up": nrm})
		# horns: ringed, sweeping back; a small pair under them
		for g in 2:
			var h0: Vector3 = at.call(s * (0.0135 + g * 0.0075), 0.0835 - g * 0.009, zz.call(0.30 - g * 0.05)); var L := 0.105 - g * 0.045
			var A := bez(h0, h0 + r_ * 0.016 + w_ * s * 0.004 + Vector3(0, 0, L * 0.25), h0 + r_ * (0.020 - g * 0.006) + w_ * s * 0.020 + Vector3(0, 0, L * 0.65), h0 + r_ * (0.010 + g * 0.002) + w_ * s * (0.021 + g * 0.004) + Vector3(0, 0, L), 30); var r := []
			for j in 31: var u := j / 30.0; r.append((0.0062 - g * 0.0020) * pow(1.0 - u, 0.8) * (1.0 + 0.11 * sin(u * 62.0) * (1.0 - u)) + 0.0002)
			k.tube(A, r, GOLD if g else HORN, -1, 12)
			if g == 0: k.tube(A.slice(0, 4), [0.0078, 0.0082, 0.0082, 0.0070], GOLD, STUD, 14, {"reps": 0.3})
		# a mane of red flames behind the cheek
		for g in 4:
			var b0: Vector3 = at.call(s * (0.0180 - 0.001 * g), 0.0790 - 0.0072 * g, zz.call(0.20 - 0.02 * (g % 2))); var L := [0.060, 0.072, 0.062, 0.044][g] as float; var dr := [0.010, 0.002, -0.004, -0.007][g] as float; var A := []; var r := []
			for j in 15: var u := j / 14.0; A.append(b0 + Vector3(0, 0, L * u) + w_ * s * (0.016 * sin(u * 2.2) + 0.002) + r_ * (dr * u + 0.004 * sin(u * 5.0))); r.append([0.0060 * sin(PI * pow(u * 0.93 + 0.07, 0.55)) + 0.0001, 0.0018 * (1.0 - u) + 0.0003])
			k.tube(A, r, RED if g % 2 == 0 else GOLD, CLOUD if g % 2 == 0 else VINE, 10, {"up": w_ * s, "fixed_up": true, "reps": 0.16})
		# fangs, a long pair in front
		for g in 5:
			var t := [0.90, 0.80, 0.72, 0.64, 0.57][g] as float; var L := [0.0165, 0.0085, 0.0100, 0.0080, 0.0070][g] as float; var f0: Vector3 = at.call(s * (knots(wid, t) * 0.80), knots(bot, t) + 0.0025, zz.call(t)); var r := []
			var A := bez(f0, f0 - r_ * L * 0.4 - Vector3(0, 0, 0.002), f0 - r_ * L * 0.8 - Vector3(0, 0, 0.001) - w_ * s * 0.001, f0 - r_ * L + Vector3(0, 0, 0.004) - w_ * s * 0.002, 8)
			for j in 9: r.append((0.0030 if g == 0 else 0.0021) * pow(1.0 - j / 8.0, 0.75) + 0.0001)
			k.tube(A, r, HORN, -1, 9)
		# whiskers
		var q0: Vector3 = at.call(s * 0.0195, 0.0765, zz.call(0.86)); var W := bez(q0, q0 + w_ * s * 0.020 - Vector3(0, 0, 0.006), q0 + w_ * s * 0.024 + r_ * 0.012 + Vector3(0, 0, 0.040), q0 + w_ * s * 0.013 + r_ * 0.018 + Vector3(0, 0, 0.082), 22)
		k.tube(W, range(23).map(func(j: int) -> float: return 0.0014 * pow(1.0 - j / 22.0, 0.6) + 0.0002), GOLD, -1, 7)

static func _sight(k: Mk) -> void:
	var c := Vector3(-0.048, 0.200, -0.12); var ring := []
	for j in 49: var q := TAU * j / 48.0; ring.append(c + Vector3(cos(q), sin(q), 0) * 0.0192)
	k.tube(ring, [0.0021], GOLD, ROPE, 10, {"loop": true, "up": Vector3(0, 0, 1)})
	for i in 4: var d := Vector3(cos(PI / 2 * i), sin(PI / 2 * i), 0); k.tube(bez(c + d * 0.0185, c + d * 0.015, c + d * 0.012, c + d * 0.0085, 6), [0.0015, 0.0013, 0.0011, 0.0009, 0.0006, 0.0004, 0.0002], GOLD, -1, 8)
	k.ball(c, Vector3.ONE * 0.0038, EYE, -1, {"glow": 1.4})
	k.tube(bez(Vector3(-0.0445, 0.168, -0.108), Vector3(-0.050, 0.172, -0.118), Vector3(-0.044, 0.177, -0.123), c - Vector3(0, 0.0192, 0), 12), range(13).map(func(j: int) -> Array: return [lerpf(0.0062, 0.0028, j / 12.0), lerpf(0.0050, 0.0026, j / 12.0)]), GOLD, VINE, 12, {"reps": 0.12})

static func _grip(k: Mk) -> void:
	# the keel under the housing: dark steel, a key fret of gold down both flanks
	var F := []
	for i in 21: var z := lerpf(-0.362, 0.362, i / 20.0); var e := pow(clampf((0.362 - absf(z)) / 0.03, 0, 1), 0.5); F.append([Vector3(0, 0.050, z), Vector3(1, 0, 0) * lerpf(0.35, 1.0, e), Vector3(0, 1, 0) * lerpf(0.5, 1.0, e)])
	k.sweep(F, [[-0.013, -0.0130, 0.0], [0.013, -0.0130, 1.0], [0.0165, -0.0095, 0.0], [0.0180, 0.0, 0.5], [0.0165, 0.0180, 1.0], [-0.0165, 0.0180, 1.0], [-0.0180, 0.0, 0.5], [-0.0165, -0.0095, 0.0], [-0.013, -0.0130, 0.0]], STEEL, FRET, 0.026)
	for y: float in [0.0405, 0.0600]: for s: float in [1.0, -1.0]: k.tube(range(25).map(func(i: int) -> Vector3: return Vector3(s * 0.0178, y, lerpf(-0.345, 0.345, i / 24.0))), [0.0016], GOLD, ROPE, 7)
	# the handle, silk crossed over ray skin
	var P := []; var T := []
	for i in 17:
		var u := i / 16.0; var c := Vector3(0, lerpf(0.045, -0.080, u), lerpf(0.0, 0.010, u) + 0.004 * sin(u * PI)); var s := 1.0 + 0.10 * cos(u * TAU) + 0.05 * u; var A := []; var B := []
		for j in 29: var q := TAU * j / 28.0; A.append(c + Vector3(signf(cos(q)) * pow(absf(cos(q)), 0.8) * 0.0150 * s, 0, signf(sin(q)) * pow(absf(sin(q)), 0.8) * 0.0225 * s)); B.append(Vector2(u * 0.13, j / 28.0))
		P.append(A); T.append(B)
	k.sheet(P, T, SILK, WRAP, {"loop_j": true})
	for q in [[0.036, 0.0, 0.0195, 0.0270], [-0.081, 0.0105, 0.0185, 0.0270]]:
		var R := []
		for j in 33: var w := TAU * j / 32.0; R.append(Vector3(cos(w) * (q[2] as float - 0.002), q[0], q[1] as float + sin(w) * (q[3] as float - 0.002)))
		k.tube(R, [[0.0034, 0.0044]], GOLD, STUD, 10, {"loop": true, "up": Vector3.UP})
	k.ball(Vector3(0, -0.0835, 0.0105), Vector3(0.0165, 0.0095, 0.0245), GOLD, SMALL, {"n": 24})
	k.tube(bez(Vector3(0, 0.038, -0.080), Vector3(0, -0.010, -0.100), Vector3(0, -0.034, -0.060), Vector3(0, -0.014, -0.018), 24), [[0.0042, 0.0019]], GOLD, VINE, 10, {"up": Vector3(0, 1, 0.1)})
	k.tube(bez(Vector3(0, 0.038, -0.046), Vector3(0, 0.022, -0.052), Vector3(0, 0.010, -0.050), Vector3(0, 0.000, -0.040), 12), [[0.0030, 0.0030]], BRIGHT, -1, 8)

## the drum of rockets under the barrel; its axis is z
static func drum() -> Mk:
	var k := Mk.new(); var f := Vector3(0, 0, -1); var rng := RandomNumberGenerator.new(); rng.seed = 9
	k.lathe(Vector3.ZERO, f, [[0.085, 0.0410], [0.225, 0.0410]], UNDER, -1, 48, {"shade": 0.35})
	var surf := func(s: float, z: float) -> Array: var w := s / 0.0412; var d := Vector3(cos(w), sin(w), 0); return [d * 0.0412 + Vector3(0, 0, z), d]
	for row in 11:
		for i in 18: k.scale(surf, (i + (0.5 if row % 2 else 0.0)) * TAU * 0.0412 / 18, -0.114 - row * 0.0092, 0.0082, 0.0205, rng, 5, 0.8)
	for z: float in [0.0835, 0.2120]: k.lathe(Vector3.ZERO, f, [[z, 0.040], [z, 0.0455], [z, 0.0455], [z + 0.0015, 0.0472], [z + 0.0115, 0.0472], [z + 0.0130, 0.0455], [z + 0.0130, 0.0455], [z + 0.0130, 0.039]], GOLD, STUD, 64)
	k.lathe(Vector3.ZERO, f, [[0.2235, 0.0405], [0.2240, 0.0230], [0.2250, 0.0]], STEEL, VINE, 48)
	k.lathe(Vector3.ZERO, f, [[0.222, 0.010], [0.230, 0.0095], [0.235, 0.0055], [0.237, 0.0]], GOLD, SMALL, 24)
	k.lathe(Vector3.ZERO, -f, [[-0.0845, 0.041], [-0.082, 0.020], [-0.080, 0.0]], GOLD, VINE, 48)
	for i in 14: var w := TAU * i / 14.0; k.ball(Vector3(cos(w) * 0.034, sin(w) * 0.034, -0.0835), Vector3(0.0036, 0.0036, 0.0028), BRIGHT, -1, {"n": 8})
	for i in 6:
		var w := TAU * i / 6.0; var c := Vector3(cos(w), sin(w), 0) * 0.0255
		k.lathe(c, f, [[0.221, 0.0112], [0.236, 0.0110], [0.246, 0.0090], [0.256, 0.0052], [0.262, 0.0018], [0.264, 0.0]], RED, CLOUD, 20)
		k.lathe(c, f, [[0.2225, 0.0112], [0.2240, 0.0134], [0.2290, 0.0134], [0.2305, 0.0112]], GOLD, ROPE, 24)
		k.lathe(c, f, [[0.2575, 0.0046], [0.264, 0.0020], [0.268, 0.0]], BRIGHT, -1, 12)
	return k

## the rocket that waits in the muzzle
static func rocket() -> Mk:
	var k := Mk.new(); var f := Vector3(0, 0, -1)
	k.lathe(AX, f, [[0.360, 0.030], [0.364, 0.0405], [0.430, 0.0410], [0.462, 0.0398], [0.490, 0.0350], [0.514, 0.0265], [0.534, 0.0150], [0.545, 0.0070]], RED, CLOUD, 48)
	k.lathe(AX, f, [[0.4255, 0.0405], [0.4270, 0.0432], [0.4370, 0.0432], [0.4385, 0.0405]], GOLD, STUD, 56)
	k.lathe(AX, f, [[0.4935, 0.0335], [0.4955, 0.0350], [0.5015, 0.0328], [0.5025, 0.0300]], GOLD, ROPE, 48)
	k.lathe(AX, f, [[0.530, 0.0165], [0.534, 0.0172], [0.538, 0.0140], [0.5385, 0.0115]], GOLD, ROPE, 32)
	k.lathe(AX, f, [[0.536, 0.0122], [0.552, 0.0062], [0.564, 0.0020], [0.568, 0.0]], BRIGHT, -1, 24)
	return k

# ------------------------------------------------------------------ the hornets' nest on his back ("back" node: +y up, -z away from him)
## the shell's outline: half its width at height y
static func shell_w(y: float) -> float:
	var u := clampf((y + 0.012) / 0.188, -1.0, 1.0)
	return maxf(0.002, 0.112 * pow(1.0 - pow(absf(u), 3.0), 0.42) * (1.0 + 0.10 * u - 0.05))

## a pod's axis: where it stands, which way it points; its radius h metres up
static func pod_at(sx: float) -> Array: return [Vector3(sx * 0.115, 0.1875, -0.1015), Vector3(sx * 0.25, 0.938, -0.2376).normalized()]
static func pod_r(h: float) -> float: return lerpf(0.076, 0.103, clampf(h / 0.227, -0.2, 1.0))

static func pack() -> Mk:
	var k := Mk.new(); var rng := RandomNumberGenerator.new(); rng.seed = 12
	# the shell's side: a wall of scales from the plate on his back to the gold frame
	var out := []; var H := 40   # once round the outline: down his left (x > 0), up his right
	for i in H + 1: var y := -0.012 + 0.188 * cos(PI * i / H); out.append(Vector2(shell_w(y), y))
	for i in range(H, -1, -1): out.append(Vector2(-out[i].x, out[i].y))
	var C2 := []; var L := 0.0   # [point, outward, length so far], closed
	out.append(out[0])
	for i in out.size():
		if i: L += out[i].distance_to(out[i - 1])
		var d: Vector2 = (out[mini(i + 1, out.size() - 1)] - out[maxi(i - 1, 0)]).normalized(); C2.append([out[i], Vector2(-d.y, d.x), L])
	if C2[20][1].x < 0.0: for c in C2: c[1] = -c[1]
	C2[0][1] = Vector2(0, 1); C2[-1][1] = Vector2(0, 1)
	var wall := func(s: float, z: float) -> Array:   # z: how far out from his back, tips towards him
		var q := fposmod(s, L); var i := 1
		while i < C2.size() - 1 and C2[i][2] < q: i += 1
		var a: Array = C2[i - 1]; var b: Array = C2[i]; var t: float = (q - a[2]) / maxf(1e-6, b[2] - a[2]); var o: Vector2 = a[0].lerp(b[0], t); var n: Vector2 = a[1].lerp(b[1], t).normalized(); o += n * 0.008 * smoothstep(-0.075, -0.02, z)
		return [Vector3(o.x, o.y, z), Vector3(n.x, n.y, 0)]
	var P := []; var T := []
	for z: float in [-0.100, -0.075, -0.02, -0.006]:
		P.append(range(81).map(func(j: int) -> Vector3: return wall.call(L * (j % 80) / 80.0, z)[0])); T.append(range(81).map(func(_j: int) -> Vector2: return Vector2.ZERO))
	k.sheet(P, T, UNDER, -1, {"loop_j": true, "shade": 0.35})
	var nw := 42
	for row in 6:
		for i in nw: k.scale(wall, (i + (0.5 if row % 2 else 0.0)) * L / nw, -0.036 - row * 0.0125, L / nw * 0.55, 0.028, rng, 5, 1.2)
	# the red plate on it, domed, gold clouds in the lacquer
	var face := func(y: float, t: float, r := 1.0) -> Vector3: return Vector3(t * shell_w(y) * r, y, -0.100 - 0.022 * (1.0 - pow(absf(t), 2.4)) * smoothstep(-0.2, -0.13, y) * (1.0 - smoothstep(0.09, 0.176, y) * 0.7))
	P = []; T = []
	for i in 41:
		var y := lerpf(-0.199, 0.175, i / 40.0); var A := []; var B := []
		for j in 21: var t := lerpf(-1.0, 1.0, j / 20.0); A.append(face.call(y, t)); B.append(Vector2(y * 0.57 + 0.38, 0.5 + 0.5 * t * shell_w(y) / 0.112))
		P.append(A); T.append(B)
	k.sheet(P, T, RED, CLOUD, {"face": Vector3(0, 0, -1)})
	# its gold frame, key fret and rope, as on the guns
	var F := []; var rope := []
	for c in C2: var n := Vector3(c[1].x, c[1].y, 0); F.append([Vector3(c[0].x, c[0].y, -0.101) - n * 0.003, Vector3(0, 0, -1), n])
	k.sweep(F, [[-0.010, -0.010, 0.0], [-0.010, 0.008, 0.0], [-0.008, 0.0105, 0.0], [-0.008, 0.0105, 0.0], [0.0075, 0.0105, 1.0], [0.0105, 0.0075, 0.0], [0.0120, 0.0045, 0.05], [0.0120, -0.0085, 0.95], [0.0095, -0.0110, 1.0], [-0.010, -0.010, 0.0]], GOLD, FRET, 0.018, {"loop_i": true})
	for f in F: rope.append(f[0] + f[1] * 0.0085 - f[2] * 0.0135)
	k.tube(rope, [0.0028], GOLD, ROPE, 7, {"loop": true, "up": Vector3(0, 0, -1)})
	# the furnace in its middle: a studded ring, turbine blades, fire behind them
	var c := Vector3(0, 0.020, -0.116); var f := Vector3(0, 0, -1)
	k.lathe(c, f, [[0.0, 0.060], [0.006, 0.060], [0.010, 0.057], [0.010, 0.057], [0.0125, 0.055], [0.0125, 0.042], [0.010, 0.040], [0.010, 0.040], [0.000, 0.038]], GOLD, STUD, 64)
	k.lathe(c, f, [[0.0055, 0.0395], [0.0055, 0.020], [0.007, 0.0]], FIRE, -1, 32, {"glow": 2.2})
	k.lathe(c, f, [[0.008, 0.0115], [0.015, 0.0110], [0.021, 0.0065], [0.023, 0.0]], GOLD, SMALL, 24)
	for i in 9:
		var w := TAU * i / 9.0; var d := Vector3(cos(w), sin(w), 0); var t := Vector3(-sin(w), cos(w), 0); var A := []; var r := []
		for j in 7: var u := j / 6.0; A.append(c + f * 0.012 + d * lerpf(0.009, 0.0395, u) + t * 0.012 * u * u); r.append([0.0012, lerpf(0.0030, 0.0062, u)])
		k.tube(A, r, GOLD, -1, 8, {"up": (f + t * 0.8).normalized(), "fixed_up": true})
	# ribs of gold below it, swept down like a dragon's belly
	for i in 5:
		var y := -0.070 - i * 0.0235; var w := 0.60 - i * 0.02; var A := []; var r := []
		for j in 17: var t := lerpf(-1.0, 1.0, j / 16.0); A.append(face.call(y - 0.014 * (1.0 - t * t), t * w) + f * 0.0012); r.append([0.0050 * pow(1.0 - t * t, 0.5) + 0.0002, 0.0034 * pow(1.0 - t * t, 0.5) + 0.0002])
		k.tube(A, r, GOLD, VINE, 10, {"up": f, "fixed_up": true, "reps": 0.5})
	# spines down its ridge, above the furnace
	for i in 2: _thorn(k, face.call(0.098 + i * 0.030, 0.0) + Vector3(0, 0, 0.003), f, Vector3.UP, 0.030 - i * 0.006, 0.014, 0.0042, i % 2 == 0, 0.25 * i)
	# the plate against his back
	P = []; T = []
	for i in 13: var y := lerpf(-0.199, 0.175, i / 12.0); P.append([-1.0, 0.0, 1.0].map(func(t: float) -> Vector3: return Vector3(t * (shell_w(y) + 0.007), y, -0.008))); T.append([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	k.sheet(P, T, UNDER, -1, {"face": Vector3(0, 0, 1), "shade": 0.4})
	for sx: float in [1.0, -1.0]:
		# a gold pipe from the shell to the pod, and the strap over his shoulder
		var pipe := bez(Vector3(sx * 0.068, -0.128, -0.104), Vector3(sx * 0.150, -0.120, -0.132), Vector3(sx * 0.142, -0.050, -0.128), Vector3(sx * 0.158, 0.010, -0.114), 16)
		pipe.append_array(bez(pipe.pop_back(), Vector3(sx * 0.170, 0.055, -0.104), Vector3(sx * 0.168, 0.100, -0.104), Vector3(sx * 0.140, 0.135, -0.104), 10))
		k.tube(pipe, [0.0088], STEEL, ROPE, 12, {"reps": 1.6})
		for u in [1, 12, 22]:
			var t: Vector3 = (pipe[u + 1] - pipe[u - 1]).normalized(); k.lathe(pipe[u] - t * 0.006, t, [[0.0, 0.0088], [0.001, 0.0122], [0.006, 0.0134], [0.011, 0.0122], [0.012, 0.0088]], GOLD, STUD, 24)
		var strap := [[0.099, 0.170, -0.045], [0.103, 0.190, -0.022], [0.108, 0.209, 0.0], [0.1125, 0.227, 0.021], [0.117, 0.237, 0.042], [0.118, 0.239, 0.065], [0.119, 0.236, 0.084], [0.120, 0.231, 0.102], [0.120, 0.223, 0.120], [0.120, 0.211, 0.139], [0.119, 0.196, 0.160], [0.117, 0.174, 0.182], [0.115, 0.147, 0.200], [0.112, 0.118, 0.221], [0.109, 0.084, 0.240]].map(func(a: Array) -> Vector3: var q := Vector3(0, a[1] - 0.115, a[2] - 0.092).normalized() * 0.0095; return Vector3(sx * a[0], a[1], a[2]) + q)   # (clear of his shirt)
		k.tube(strap, [[0.0140, 0.0060]], SILK, WRAP, 14, {"up": Vector3(0, 0.6, -0.8), "reps": 1.1})
		_pod(k, sx, rng)
	return k

## a spine of its own: from `at`, standing along `n`, swept towards `back`
static func _thorn(k: Mk, at: Vector3, n: Vector3, back: Vector3, h: float, half: float, thick: float, red: bool, u0: float) -> void:
	var P := []; var T := []; var side := n.cross(back).normalized()
	for a in 11:
		var t := a / 10.0; var w := 1.0 - t; var mid := at + n * h * (1.0 - pow(w, 1.35)) + back * h * 0.9 * pow(t, 1.9); var A := []; var B := []
		for j in 15: var q := TAU * j / 14.0; A.append(mid + side * sin(q) * (thick * pow(w, 0.75) + 0.0001) + back * cos(q) * (half * pow(w, 0.85) + 0.0002)); B.append(Vector2(t * h / 0.18 + u0, 0.5 + 0.46 * cos(q) * pow(w, 0.85)))
		P.append(A); T.append(B)
	k.sheet(P, T, RED if red else GOLD, CLOUD if red else VINE, {"loop_j": true})
	k.tube(range(21).map(func(j: int) -> Vector3: var q := TAU * j / 20.0; return at + n * 0.002 + side * sin(q) * (thick + 0.0016) + back * cos(q) * (half + 0.0016)), [0.0019], GOLD, ROPE, 6, {"loop": true, "up": n})

static func _pod(k: Mk, sx: float, rng: RandomNumberGenerator) -> void:
	var o: Vector3 = pod_at(sx)[0]; var ax: Vector3 = pod_at(sx)[1]; var X := Vector3(1, 0, 0); X = (X - ax * X.dot(ax)).normalized(); var Z := X.cross(ax)
	var surf := func(s: float, z: float) -> Array:   # z = how far DOWN the pod, so the scales hang
		var w := s / 0.09; var d := X * cos(w) + Z * sin(w); return [o - ax * z + d * (pod_r(-z) - 0.003), d]
	k.lathe(o, ax, [[-0.004, 0.072], [0.227, 0.099]], UNDER, -1, 40, {"shade": 0.35})
	for row in 11:
		for i in 22: k.scale(surf, (i + (0.5 if row % 2 else 0.0)) * TAU * 0.09 / 22, -0.226 + row * 0.0205, TAU * 0.09 / 22 * 0.55, 0.0450, rng, 5, 1.5)
	# its bowl, rings and mouth
	k.lathe(o, ax, [[-0.066, 0.0], [-0.064, 0.030], [-0.054, 0.050], [-0.034, 0.066], [-0.008, 0.074]], STEEL, VINE, 48)
	k.lathe(o, ax, [[-0.0735, 0.0], [-0.071, 0.008], [-0.066, 0.011], [-0.060, 0.022]], GOLD, SMALL, 24)
	k.lathe(o, ax, [[-0.012, 0.072], [-0.011, 0.080], [-0.006, 0.0835], [0.006, 0.0845], [0.011, 0.082], [0.012, 0.074]], GOLD, STUD, 60)
	k.lathe(o, ax, [[0.212, 0.098], [0.213, 0.1065], [0.218, 0.1105], [0.234, 0.1115], [0.240, 0.1085], [0.241, 0.102], [0.240, 0.0985], [0.234, 0.0975]], GOLD, FRET, 72)
	k.lathe(o, ax, [[0.233, 0.0985], [0.234, 0.040], [0.235, 0.0]], STEEL, VINE, 48)
	for q in [[0.0150, 0.0845], [0.2085, 0.1030]]: k.tube(range(61).map(func(j: int) -> Vector3: var w := TAU * j / 60.0; return o + ax * q[0] + (X * cos(w) + Z * sin(w)) * q[1]), [0.0030], GOLD, ROPE, 6, {"loop": true, "up": ax})
	# seven tubes, a hornet in each
	for i in 7:
		var w := TAU * i / 6.0; var m := o + ax * 0.234 + (X * cos(w) + Z * sin(w)) * (0.0 if i == 6 else 0.064)
		k.lathe(m, ax, [[-0.001, 0.0290], [0.006, 0.0285], [0.012, 0.0275], [0.0145, 0.0260], [0.0145, 0.0225], [0.012, 0.0215]], GOLD, ROPE, 20)
		k.lathe(m, ax, [[0.013, 0.0217], [0.001, 0.0215], [0.001, 0.0215], [0.001, 0.0]], SOOT, -1, 14, {"shade": 0.15})
		k.lathe(m, ax, [[0.000, 0.0165], [0.018, 0.0165], [0.030, 0.0140], [0.042, 0.0080], [0.050, 0.0030]], RED, CLOUD, 16)
		k.lathe(m, ax, [[0.0155, 0.0160], [0.0165, 0.0180], [0.0200, 0.0178], [0.0210, 0.0155]], GOLD, -1, 16)
		k.lathe(m, ax, [[0.044, 0.0072], [0.053, 0.0025], [0.058, 0.0]], BRIGHT, -1, 12)
	# flames climb it: six red blades edged with gold
	for i in 6:
		var w := TAU * (i + 0.5) / 6.0; var d := X * cos(w) + Z * sin(w)
		for g in 2:
			var A := []; var r := []; var L := 0.165 - g * 0.030
			for j in 15: var u := j / 14.0; var h := 0.006 + L * u; var v := w + sin(u * 3.4) * 0.10 * (1.0 - u * 0.4); var e := X * cos(v) + Z * sin(v); A.append(o + ax * h + e * (pod_r(h) + 0.0040 + g * 0.0036)); r.append([(0.0265 - g * 0.0110) * pow(sin(PI * pow(u * 0.88 + 0.12, 0.62)), 0.8) + 0.0002, 0.0040 * (1.0 - u * 0.8)])
			k.tube(A, r, GOLD if g == 0 else RED, VINE if g == 0 else CLOUD, 12, {"up": d, "fixed_up": true, "reps": 0.45})
	# three claws hold its mouth, curving out and up
	for i in 3:
		var w := TAU * i / 3.0 + (0.5 if sx > 0.0 else PI - 0.5); var d := X * cos(w) + Z * sin(w); var a := o + ax * 0.190 + d * 0.101
		var A := bez(a, a + ax * 0.040 + d * 0.030, a + ax * 0.085 + d * 0.046, a + ax * 0.118 + d * 0.020, 20); var r := []
		for j in 21: var u := j / 20.0; r.append([0.0125 * pow(1.0 - u, 0.75) + 0.0002, 0.0088 * pow(1.0 - u, 0.75) * (1.0 + 0.08 * sin(u * 50.0) * (1.0 - u)) + 0.0002])
		k.tube(A, r, HORN, -1, 12, {"up": d, "fixed_up": true})
		k.tube(A.slice(0, 7), [[0.0155, 0.0115], [0.0162, 0.0122], [0.0160, 0.0120], [0.0152, 0.0114], [0.0144, 0.0108], [0.0136, 0.0102], [0.0118, 0.0086]], GOLD, SMALL, 14, {"up": d, "fixed_up": true, "reps": 0.12})

func _init() -> void:
	var made := {}
	for q in [["body", body], ["drum", drum], ["rocket", rocket], ["pack", pack]]:
		var p := "res://assets/models/weapons/dragon_%s.res" % q[0]; var m: ArrayMesh = (q[1].call() as Mk).mesh("dragon_" + q[0])
		print("  saved ", error_string(ResourceSaver.save(m, p, ResourceSaver.FLAG_COMPRESS))); m.take_over_path(p); made[q[0]] = m
	for path: String in ["res://assets/models/fpv/w_rocket.scn", "res://assets/models/weapons/r_sling_4.scn"]:
		var top: Node = (load(path) as PackedScene).instantiate(); var n := 0
		for mi: MeshInstance3D in top.find_children("Mesh*", "MeshInstance3D", true, false):
			var id := int(String(mi.name).trim_prefix("Mesh")); id = maxi(id, 1)   # Mesh, Mesh2, Mesh3 = the right gun's body, drum, rocket; 4, 5, 6 the left's
			mi.mesh = made[["body", "drum", "rocket"][(id - 1) % 3]]; n += 1
			if id > 3: mi.transform = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
		var ps := PackedScene.new(); ps.pack(top); top.free()
		print(path, ": ", n, " meshes, ", error_string(ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)))
	var pp := "res://assets/models/tpa/rocket.scn"; var t: Node = (load(pp) as PackedScene).instantiate()   # the hornets' nest
	(t.find_child("Mesh", true, false) as MeshInstance3D).mesh = made.pack
	var q := PackedScene.new(); q.pack(t); t.free(); print(pp, ": ", error_string(ResourceSaver.save(q, pp, ResourceSaver.FLAG_COMPRESS)))
	quit()
