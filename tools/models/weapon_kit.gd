extends SceneTree
## The sculpting kit of his weapons (dragon_launchers.gd, long_guns.gd, ...): `Mk` gathers surfaces into one mesh in the layout of
## shaders/ks_dragon.gdshader; a maker extends this file, builds its parts and hangs them in the scenes with `put`.
## Two looks share that shader: ks_dragon.tres (8 bands of engraving, the launchers) and ks_arms.tres (24 bands, everything else; weapon_tex.py).

const SKIN := [Color8(120, 120, 128), 0.2, 1.0, 1.0]
const UNDER := [Color8(30, 20, 26), 0.6, 0.6, 8.0]
const GOLD := [Color8(220, 146, 54), 0.2, 1.0, 2.0]
const RED := [Color8(124, 10, 14), 0.2, 0.0, 3.0]
const STEEL := [Color8(54, 50, 64), 0.32, 0.95, 4.0]
const BRIGHT := [Color8(196, 198, 206), 0.2, 1.0, 9.0]
const SILK := [Color8(74, 12, 18), 0.6, 0.0, 5.0]
const HORN := [Color8(198, 172, 128), 0.34, 0.0, 7.0]
const BONE := [Color8(150, 132, 100), 0.34, 0.0, 7.0]
const SOOT := [Color8(20, 14, 14), 0.8, 0.3, 8.0]
const EYE := [Color8(255, 186, 60), 0.3, 0.0, 6.0]
const FIRE := [Color8(255, 130, 36), 0.4, 0.0, 6.0]

# the other weapons' (ks_arms): kinds 10 oiled wood, 11 metal with dark cuts, 12 dull (stone, leather, feathers, cord), 13 dark metal laid with silver, 14 dark with light in the cuts
const BRASS := [Color8(206, 142, 62), 0.26, 1.0, 2.0]
const COPPER := [Color8(178, 88, 52), 0.28, 1.0, 2.0]
const OAK := [Color8(138, 84, 42), 0.42, 0.0, 10.0]
const WALNUT := [Color8(92, 48, 26), 0.36, 0.0, 10.0]
const BAMBOO := [Color8(176, 138, 74), 0.4, 0.0, 10.0]
const EBONY := [Color8(38, 24, 22), 0.3, 0.0, 10.0]
const IRON := [Color8(96, 94, 104), 0.42, 0.95, 11.0]
const BLADE := [Color8(198, 204, 214), 0.16, 1.0, 11.0]
const BLACK := [Color8(20, 17, 22), 0.2, 0.0, 3.0]
const MOON := [Color8(50, 54, 70), 0.3, 0.95, 13.0]
const LEATHER := [Color8(92, 52, 30), 0.7, 0.0, 12.0]
const ROCK := [Color8(112, 112, 112), 0.85, 0.0, 12.0]
const HEMPC := [Color8(150, 120, 76), 0.85, 0.0, 12.0]
const CORD_RED := [Color8(138, 22, 18), 0.7, 0.0, 12.0]
const PLUME := [Color8(186, 178, 162), 0.8, 0.0, 12.0]
const NIGHT := [Color8(20, 26, 46), 0.34, 0.8, 14.0]
enum { FRET, VINE, CLOUD, SMALL, ROPE, STUD, WRAP, SCALE }
enum { WOOD = 8, DAMASK, WEAVE, HAMMERED, HEMP, WAVES, CORD, STORM, CIRCUIT, FEATHER, HIDE, GEARS, HAMON, DRAGON, RAY, BARK }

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
			var reps := maxf(1.0, roundf(TAU * rm / (8.0 * L))); var half := TAU * rm / (16.0 * L) if band > SCALE and TAU * rm / (8.0 * L) < 0.75 else 0.0; var P := []; var T := []   # (less than one band round it: there and back, mirrored)
			for i in part.size():
				var a := []; var b := []
				for k in n + 1:
					var w := TAU * k / n
					a.append(o + Z * float(part[i][0]) + (X * cos(w) + Y * sin(w)) * maxf(1e-5, part[i][1])); b.append(Vector2(half * absf(2.0 * k / n - 1.0) if half > 0.0 else reps * k / n, D[i] / L))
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

	## a flat piece cut from a sheet: outline (x, y) in the frame t, its front at z = +h / 2, edges bevelled by b.
	## the band runs along x, `bh` metres high from y = y0
	func plate(pts: Array, t: Transform3D, h: float, b: float, m: Array, band := -1, opt := {}) -> void:
		var P := PackedVector2Array(pts); var n := P.size()
		if Geometry2D.is_polygon_clockwise(P): P.reverse()
		var inn := PackedVector2Array(); var lo := 1e9; var hi := -1e9
		for i in n:
			var d0 := (P[i] - P[(i + n - 1) % n]).normalized(); var d1 := (P[(i + 1) % n] - P[i]).normalized(); var a := Vector2(d0.y, -d0.x); var c := Vector2(d1.y, -d1.x); var q := (a + c)
			q = q.normalized() if q.length() > 0.1 else a; inn.append(P[i] - q * b / maxf(0.45, q.dot(a))); lo = minf(lo, P[i].y); hi = maxf(hi, P[i].y)
		if Geometry2D.triangulate_polygon(inn).is_empty(): inn = P
		var bh: float = opt.get("bh", hi - lo); var y0: float = opt.get("y0", lo); var sh: float = opt.get("shade", 1.0); var x0: float = opt.get("x0", 0.0)
		var T3 := Geometry2D.triangulate_polygon(inn); var col: Color = m[0]; col.a = sh
		for s: float in ([1.0, -1.0] if opt.get("back", true) else [1.0]):
			var base := V.size()
			for q in inn: V.append(t * Vector3(q.x, q.y, s * h * 0.5)); N.append((t.basis * Vector3(0, 0, s)).normalized()); C.append(col); U.append(Vector2(m[1], m[2])); U2.append(Vector2(opt.get("glow", 0.0), m[3])); Q.append_array([(q.x + x0) / (8.0 * bh), (q.y - y0) / bh if opt.has("fold") else clampf((q.y - y0) / bh, 0, 1), float(band), 0.3])
			for i in range(0, T3.size(), 3): _tri(base + T3[i], base + T3[i + 1], base + T3[i + 2])
		for i in n:   # bevels and sides, each edge crisp unless the outline bends gently there
			var j := (i + 1) % n; var ring := func(k: int) -> Array: return [inn[k], P[k], P[k], P[k], P[k], inn[k]]
			var z := [h * 0.5, h * 0.5 - b, h * 0.5 - b, -h * 0.5 + b, -h * 0.5 + b, -h * 0.5]; var A: Array = ring.call(i); var B: Array = ring.call(j); var e := (P[j] - P[i]).normalized(); var o := Vector2(e.y, -e.x)
			var ni := _pn(P, i, o); var nj := _pn(P, j, o)
			for g in [0, 2, 4]:
				var base := V.size(); var zn: float = [0.8, 0.0, -0.8][g / 2]
				for w in [[A, g, ni], [B, g, nj], [A, g + 1, ni], [B, g + 1, nj]]:
					var q2: Vector2 = w[0][w[1]]; var nn: Vector2 = w[2]; V.append(t * Vector3(q2.x, q2.y, z[w[1]])); N.append((t.basis * Vector3(nn.x, nn.y, zn)).normalized()); C.append(col); U.append(Vector2(m[1], m[2])); U2.append(Vector2(opt.get("glow", 0.0), m[3])); Q.append_array([0.0, 0.0, -1.0, 0.3])
				_tri(base, base + 1, base + 2); _tri(base + 1, base + 3, base + 2)

	func _pn(P: PackedVector2Array, i: int, o: Vector2) -> Vector2:
		var n := P.size(); var d0 := (P[i] - P[(i + n - 1) % n]).normalized(); var d1 := (P[(i + 1) % n] - P[i]).normalized()
		return (Vector2(d0.y, -d0.x) + Vector2(d1.y, -d1.x)).normalized() if d0.dot(d1) > 0.8 else o

	## a solid through rounded sections: rows of [centre, x axis, y axis, half width, half height, power (2 = ellipse, more = squarer)]
	## the band runs along it, v from its top (0) to its bottom (1) on both sides; bh = the height of a band in metres; fold: that many bands between top and bottom
	func loft(rows: Array, m: Array, band := -1, n := 40, opt := {}) -> void:
		var P := []; var T := []; var L := 0.0; var bh: float = opt.get("bh", 0.06); var u0: float = opt.get("u0", 0.0); var caps: bool = opt.get("caps", true); var fold: float = opt.get("fold", 1.0)
		if caps:
			var a: Array = rows[0].duplicate(); a[3] *= 1e-3; a[4] *= 1e-3; var b: Array = rows[-1].duplicate(); b[3] *= 1e-3; b[4] *= 1e-3; rows = [a] + rows + [b]
		for i in rows.size():
			var r: Array = rows[i]; var A := []; var B := []
			if i: L += (r[0] as Vector3).distance_to(rows[i - 1][0])
			for j in n + 1:
				var f := lerpf(-PI, PI, float(j) / n); var c := cos(f); var s := sin(f); var e: float = 2.0 / r[5]
				A.append(r[0] + r[1] * (r[3] * signf(s) * pow(absf(s), e)) + r[2] * (r[4] * signf(c) * pow(absf(c), e))); B.append(Vector2(L / (8.0 * bh) + u0, absf(f) / PI))
			var d := [0.0]   # v by the way round, or a squarish section crams the pattern into its corners
			for j in range(1, n + 1): d.append(d[-1] + (A[j] as Vector3).distance_to(A[j - 1]))
			if d[-1] > 1e-4: for j in n + 1: B[j].y = absf(d[j] / d[-1] * 2.0 - 1.0) * fold
			P.append(A); T.append(B)
		var q := opt.duplicate(); q.loop_j = true; sheet(P, T, m, band, q)

	## a barrel with n flats: outline = [along, half width across flats]; the band runs along every flat; cols = which flats take it (the others stay plain)
	func prism(o: Vector3, ax: Vector3, up: Vector3, outline: Array, n: int, m: Array, band := -1, opt := {}) -> void:
		var Z := ax.normalized(); var Y := (up - Z * up.dot(Z)).normalized(); var X := Y.cross(Z); var which: Array = opt.get("flats", range(n)); var ch := 0.90; var tn := tan(PI / n); var u0: float = opt.get("u0", 0.0); var bh: float = opt.get("bh", 0.0)   # bh: a band that high runs on over the flats (grain, folds)
		for i in n:
			var w := TAU * i / n; var d := Y * cos(w) + X * sin(w); var s := X * cos(w) - Y * sin(w); var w2 := TAU * (i + 1) / n; var d2 := Y * cos(w2) + X * sin(w2); var s2 := X * cos(w2) - Y * sin(w2)
			var P := []; var T := []; var P2 := []; var T2 := []
			for q in outline:
				var r: float = q[1]; var c := o + Z * float(q[0]); var hw := r * tn * ch; var u: float = q[0] / (16.0 * r * tn) + u0
				P.append([c + d * r - s * hw, c + d * r, c + d * r + s * hw]); var vv := [0.02, 0.5, 0.98]
				if bh > 0.0: u = q[0] / (8.0 * bh) + i * 0.13; var h2 := r * tn / bh; var v0 := lerpf(h2, 1.0 - h2, fposmod(i * 0.37, 1.0)); vv = [v0 - h2, v0, v0 + h2]
				T.append(vv.map(func(v: float) -> Vector2: return Vector2(u, v))); P2.append([c + d * r + s * hw, c + d2 * r - s2 * hw]); T2.append([Vector2.ZERO, Vector2.ZERO])
			sheet(P, T, m, band if i in which else -1, {"face": d, "seed": opt.get("seed", 0.3)}); sheet(P2, T2, m, -1, {"face": (d + d2).normalized(), "seed": 0.3})

	## a toothed wheel about ax at o, `t` thick, with a rim, a hub and spokes
	func gear(o: Vector3, ax: Vector3, r: float, t: float, teeth: int, m: Array, spokes := 5, turn := 0.0, band := -1) -> void:
		var Z := ax.normalized(); var X := Z.cross(Vector3.UP if absf(Z.y) < 0.9 else Vector3.RIGHT).normalized(); var Y := X.cross(Z); var dt := minf(r * 0.16, TAU * r / teeth * 0.55); var pr := []
		for k in teeth:
			for q in [[0.0, 0.0], [0.14, 0.0], [0.28, 1.0], [0.60, 1.0], [0.74, 0.0]]: pr.append([TAU * (k + q[0]) / teeth + turn, r - dt + dt * q[1]])
		pr.append([pr[0][0] + TAU, pr[0][1]]); var ri := r - dt - r * 0.17
		var at := func(q: Array, rr: float, z: float) -> Vector3: return o + (X * cos(q[0]) + Y * sin(q[0])) * rr + Z * z
		var rows := [[-t * 0.5, 0.92], [-t * 0.38, 1.0], [t * 0.38, 1.0], [t * 0.5, 0.92]]; var P := []; var T := []
		for z in rows: P.append(pr.map(func(q: Array) -> Vector3: return at.call(q, lerpf(ri, q[1], z[1]), z[0]))); T.append(pr.map(func(q: Array) -> Vector2: return Vector2(q[0] / TAU, 0.5)))
		sheet(P, T, m, -1, {"loop_j": true})
		for s: float in [1.0, -1.0]:
			sheet([pr.map(func(q: Array) -> Vector3: return at.call(q, lerpf(ri, q[1], 0.92), s * t * 0.5)), pr.map(func(q: Array) -> Vector3: return at.call(q, ri, s * t * 0.5))], [pr.map(func(q: Array) -> Vector2: return Vector2(roundf(TAU * r / (8.0 * r * 0.17)) * q[0] / TAU, 0.0)), pr.map(func(q: Array) -> Vector2: return Vector2(roundf(TAU * r / (8.0 * r * 0.17)) * q[0] / TAU, 1.0))], m, band, {"face": Z * s})
		lathe(o, Z, [[-t * 0.5, ri], [t * 0.5, ri]], m, -1, 32, {"inside": true})
		lathe(o, Z, [[-t * 0.62, 0.0], [-t * 0.62, r * 0.16], [-t * 0.5, r * 0.22], [t * 0.5, r * 0.22], [t * 0.62, r * 0.16], [t * 0.62, 0.0]], m, -1, 20)
		for k in spokes:
			var w := TAU * k / spokes + turn; var d := X * cos(w) + Y * sin(w); tube([o + d * r * 0.15, o + d * r * 0.5, o + d * (ri + r * 0.02)], [[r * 0.07, t * 0.34], [r * 0.045, t * 0.28], [r * 0.07, t * 0.34]], m, -1, 8, {"up": Z, "fixed_up": true})

	## a domed screw with its slot, looking along n
	func screw(o: Vector3, n: Vector3, r: float, m := BRASS, turn := 0.6) -> void:
		var Z := n.normalized(); lathe(o - Z * r * 0.1, Z, [[0.0, r * 1.18], [r * 0.16, r * 1.12], [r * 0.2, r * 0.98], [r * 0.2, r * 0.98], [r * 0.42, r * 0.86], [r * 0.56, r * 0.5], [r * 0.6, 0.0]], m, -1, 16)
		var X := Z.cross(Vector3.UP if absf(Z.y) < 0.9 else Vector3.RIGHT).normalized(); var d := X * cos(turn) + Z.cross(X) * sin(turn)
		tube([o + d * r * 0.72 + Z * r * 0.36, o + Z * r * 0.48, o - d * r * 0.72 + Z * r * 0.36], [[r * 0.13, r * 0.06]], SOOT, -1, 6, {"up": Z, "fixed_up": true, "shade": 0.3})

	## cord wound about the line a-b, `turns` times, lying on radius ra..rb ([across, up] allowed), th thick
	func coil(a: Vector3, b: Vector3, ra: Variant, rb: Variant, turns: float, th: float, m: Array, opt := {}) -> void:
		var Z := (b - a).normalized(); var Y: Vector3 = opt.get("up", Vector3.UP if absf(Z.y) < 0.9 else Vector3.RIGHT); Y = (Y - Z * Y.dot(Z)).normalized(); var X := Y.cross(Z); var n := int(turns * 18.0); var P := []; var hand: float = opt.get("hand", 1.0); var ph: float = opt.get("phase", 0.0)
		var ax: float = ra if ra is float else ra[0]; var ay: float = ra if ra is float else ra[1]; var bx: float = rb if rb is float else rb[0]; var by: float = rb if rb is float else rb[1]
		for i in n + 1: var t := float(i) / n; var w := TAU * turns * t * hand + ph; P.append(a.lerp(b, t) + X * cos(w) * (lerpf(ax, bx, t) + th * 0.6) + Y * sin(w) * (lerpf(ay, by, t) + th * 0.6))
		tube(P, [th], m, ROPE, 7)

	## moves everything made since vertex `from` (mirrored or unevenly scaled frames too)
	func move(t: Transform3D, from := 0) -> void:
		var nb := t.basis.inverse().transposed(); var flip := t.basis.determinant() < 0.0
		for i in range(from, V.size()): V[i] = t * V[i]; N[i] = (nb * N[i]).normalized()
		if flip:
			for i in range(0, I.size(), 3):
				if I[i] >= from: var q := I[i + 1]; I[i + 1] = I[i + 2]; I[i + 2] = q

	## a head ground to four faces: rows of [centre, across, out, half width, half thickness]
	func facets(R: Array, m: Array, band := DAMASK) -> void:
		var hm := 0.0
		for r in R: hm = maxf(hm, r[3])
		for sx: float in [1.0, -1.0]:
			for sy: float in [1.0, -1.0]:
				var P := []; var T := []; var L := 0.0
				for i in R.size():
					var r: Array = R[i]; L += (r[0] as Vector3).distance_to(R[maxi(i - 1, 0)][0])
					P.append([r[0] + r[2] * sy * r[4], r[0] + r[2] * sy * r[4] * 0.55 + r[1] * sx * r[3] * 0.62, r[0] + r[1] * sx * r[3]]); T.append([Vector2(L / (16.0 * hm), 0.5), Vector2(L / (16.0 * hm), 0.5 + sx * 0.29), Vector2(L / (16.0 * hm), 0.5 + sx * 0.47)])
				var c: Array = R[R.size() / 3]; sheet(P, T, m, band, {"face": (c[2] as Vector3) * sy * 2.0 + (c[1] as Vector3) * sx * 0.4})

	## a vane of a feather: from a to b along the shaft, standing out along d; h = its height, back = how far its barbs sweep towards a
	func vane(a: Vector3, b: Vector3, d: Vector3, h: float, m := PLUME, back := 0.5, tip := 0.0) -> void:
		var z := (b - a).normalized(); var x := z.cross(d).normalized(); var n := 22
		for s: float in [1.0, -1.0]:
			var P := []; var T := []
			for i in n + 1:
				var t := i / float(n); var hh := h * pow(sin(PI * clampf(pow(t, 0.62) * 0.97 + 0.03, 0, 1)), 0.55) * (1.0 - 0.25 * t) * (0.55 if absf(t - 0.43) < 0.02 or absf(t - 0.71) < 0.02 else 1.0); var A := []; var B := []
				for j in 6: var q := j / 5.0; A.append(a.lerp(b, t) + d * (hh * q + 0.0002) - z * back * hh * q + x * s * 0.00035 * (1.0 - q * 0.8) + x * tip * hh * q * q); B.append(Vector2(a.distance_to(b) * t / (16.0 * h) * 1.3, 0.5 + q * 0.47))
				P.append(A); T.append(B)
			sheet(P, T, m, FEATHER, {"face": x * s})

	## a five-petalled blossom of metal laid on a surface at o, facing n
	func blossom(o: Vector3, n: Vector3, r: float, m := BRASS, turn := 0.0) -> void:
		var Z := n.normalized(); var X := Z.cross(Vector3.UP if absf(Z.y) < 0.9 else Vector3.RIGHT).normalized(); var Y := Z.cross(X)
		for k in 5:
			var w := TAU * k / 5.0 + turn; var d := X * cos(w) + Y * sin(w); var s := Z.cross(d); var P := []; var T := []
			for i in 6:
				var t := i / 5.0; var A := []; var B := []
				for j in 7:
					var c := lerpf(-1, 1, j / 6.0); var hw := r * 0.42 * sin(PI * pow(t * 0.86 + 0.1, 0.8)); var tip := -r * 0.14 * (1.0 - absf(c)) * smoothstep(0.7, 1.0, t)
					A.append(o + d * (r * (0.12 + 0.88 * t) + tip) + s * hw * c + Z * r * (0.16 * (1.0 - c * c) * sin(PI * minf(t + 0.12, 1.0)) + 0.01 - 0.03 * smoothstep(0.8, 1.0, t))); B.append(Vector2(0.02 * t, 0.5 + 0.3 * c))
				P.append(A); T.append(B)
			sheet(P, T, m, -1, {"face": Z, "shade": [0.5, 0.8, 1, 1, 1, 1]})
		ball(o + Z * r * 0.08, Vector3.ONE * r * 0.17, m, -1, {"n": 8})
		for k in 5: var w := TAU * (k + 0.5) / 5.0 + turn; ball(o + Z * r * 0.14 + (X * cos(w) + Y * sin(w)) * r * 0.30, Vector3.ONE * r * 0.05, m, -1, {"n": 6})

	## a blade along frames [point on the spine, towards the edge, its height, its half thickness]; ridge = where its ridge lies (0 spine .. 1 edge)
	func blade(F: Array, m: Array, band := DAMASK, ridge := 0.42, opt := {}) -> void:
		var L := 0.0; var D := [0.0]
		for i in range(1, F.size()): L += (F[i][0] as Vector3).distance_to(F[i - 1][0]); D.append(L)
		var hm := 0.0
		for f in F: hm = maxf(hm, f[2])
		for s: float in [1.0, -1.0]:
			for part in 3:   # back, flat, the ground edge
				var P := []; var T := []; var face := Vector3.ZERO
				for i in F.size():
					var f: Array = F[i]; var t: Vector3 = ((F[mini(i + 1, F.size() - 1)][0] as Vector3) - F[maxi(i - 1, 0)][0]).normalized(); var e: Vector3 = f[1]; e = (e - t * e.dot(t)).normalized(); var x := t.cross(e) * s; var h: float = f[2]; var w: float = f[3]; face = x
					var q: Array = [[[0.0, 0.0], [0.05, 0.62]], [[0.05, 0.62], [ridge * 0.5, 0.78], [ridge, 1.0]], [[ridge, 1.0], [lerpf(ridge, 1.0, 0.55), 0.50], [1.0, 0.0]]][part]
					P.append(q.map(func(a: Array) -> Vector3: return (f[0] as Vector3) + e * h * a[0] + x * w * a[1])); T.append(q.map(func(a: Array) -> Vector2: return Vector2(D[i] / (8.0 * hm), a[0])))
				var mm: Array = m if part < 2 else (opt.edge if opt.has("edge") else m)
				sheet(P, T, mm, band if part < 2 or not opt.has("edge") else -1, {"face": face})

	func mesh(nm: String, look := "res://shaders/ks_dragon.tres") -> ArrayMesh:
		var A := []; A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_CUSTOM0] = Q; A[Mesh.ARRAY_INDEX] = I
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, load(look), "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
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

## makes a part (kept, so that the scenes share it): assets/models/weapons/<id>.res
var made := {}
func save(id: String, k: Mk, mat := "res://shaders/ks_arms.tres") -> void:
	var p := "res://assets/models/weapons/%s.res" % id; var m := k.mesh(id, mat); var e := ResourceSaver.save(m, p, ResourceSaver.FLAG_COMPRESS)
	if e: push_error("%s: %s" % [id, error_string(e)])
	m.take_over_path(p); made[id] = m

## hangs made parts in a scene: {node name: part}; "-name" hides what the part before replaces
func put(scene: String, parts: Dictionary, f := Callable()) -> void:
	var path := "res://assets/models/%s.scn" % scene; var top: Node = (load(path) as PackedScene).instantiate()
	for n: String in parts:
		var mi := top.find_child(n, true, false) as MeshInstance3D
		if mi == null: push_error("%s has no mesh %s" % [scene, n]); continue
		mi.mesh = made[parts[n]] if parts[n] is String else parts[n]; mi.material_override = null
	if f.is_valid(): f.call(top)
	var ps := PackedScene.new(); ps.pack(top); top.free(); print(scene, ": ", error_string(ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)))
