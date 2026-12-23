extends SceneTree
## Raises the mountains on the horizon, one ring a region, and the fire mountain: assets/world/peaks/<region>.res, volcano_cone.res (shaders/world/ks_peaks.gdshader).
##   godot --headless --path . --script tools/world/peaks.gd [-- --only=<region>]
## spring: soft folds and one great snow-capped cone; autumn: wooded ridges behind each other; jungle: towers of limestone among low hills (_karst); winter: sharp alps; ruins: worn table
## mountains; volcano: black teeth.

const NA := 384
var F := FastNoiseLite.new(); var G := FastNoiseLite.new(); var R := RandomNumberGenerator.new(); var towers := []

func _init() -> void:
	F.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; F.fractal_type = FastNoiseLite.FRACTAL_RIDGED; F.fractal_octaves = 5; F.frequency = 0.0011
	G.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; G.fractal_type = FastNoiseLite.FRACTAL_FBM; G.fractal_octaves = 4; G.frequency = 0.0009
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	for reg in ["spring", "autumn", "jungle", "winter", "ruins", "volcano"]: if only in ["", reg]: _ring(reg)
	if only == "": _cone()
	quit()

func _h(reg: String, x: float, z: float, s: float) -> float:   # s 0 .. 1 from the near edge to the far one
	var r := F.get_noise_2d(x, z) * 0.5 + 0.5; var b := G.get_noise_2d(x + 900, z) * 0.5 + 0.5; var fine := F.get_noise_2d(x * 3.1, z * 3.1) * 0.5 + 0.5
	var near := exp(-pow((s - 0.22) / 0.13, 2.0)); var far := exp(-pow((s - 0.74) / 0.2, 2.0))
	match reg:
		"spring": return near * (70 + 190 * b) + far * (120 + 330 * pow(r, 1.3) * (0.5 + b)) + fine * 26 * far + _fuji(x, z)
		"autumn": return near * (90 + 240 * b + 60 * r) + far * (170 + 420 * pow(b, 1.2) + 150 * r)
		"winter": return near * (130 + 420 * pow(r, 1.5)) + far * (380 + 900 * pow(r, 1.6) * (0.55 + 0.8 * b)) + fine * 110 * (near + far) * r
		"ruins": var t := smoothstep(0.42, 0.56, b); return near * (60 + 170 * smoothstep(0.5, 0.6, b) + 30 * r) + far * (90 + 360 * t + 60 * fine)
		"volcano": return near * (70 + 300 * pow(r, 2.4)) + far * (150 + 620 * pow(r, 2.2)) + fine * 45 * r * (near + far)
	return near * (50 + 90 * b) + far * (90 + 170 * b)   # jungle: low wooded hills, the towers of rock stand among them (_karst)

func _fuji(x: float, z: float) -> float:
	var a := 2.2; var d := Vector2(x - cos(a) * 3150.0, z - sin(a) * 3150.0); var r := d.length() / 1250.0; if r >= 1.0: return 0.0
	return 1380.0 * pow(1.0 - maxf(r, 0.075) , 2.1) * (1.0 + 0.05 * sin(d.angle() * 13.0 + F.get_noise_2d(x, z) * 3.0) * smoothstep(0.05, 0.4, r)) - 16.0 * smoothstep(0.075, 0.0, r)

func _ring(reg: String) -> void:
	F.seed = hash(reg); G.seed = hash(reg) + 5; R.seed = hash(reg); towers = []
	var na := NA
	if reg == "jungle":
		na = NA / 2   # soft hills need fewer points
		for i in 20:   # families of rock: a great one and one or two smaller at its side, some near and some far
			var a := (i + R.randf_range(-0.35, 0.35)) / 20.0 * TAU; var d := R.randf_range(2380, 2680) if i % 2 else R.randf_range(2900, 3350); var c: Vector2 = Vector2(cos(a), sin(a)) * d; var big: float = R.randf_range(0.6, 1.0) * d / 2700.0
			towers.append([c.x, c.y, 125.0 * big, 720.0 * big])
			for q in 2:   # one or both shoulders grown together with the great one, the other apart
				var k := R.randf_range(0.5, 0.86); var o: Vector2 = Vector2(-sin(a), cos(a)).rotated(R.randf_range(-0.6, 0.6)) * (1.0 if (q + i) % 2 else -1.0) * (R.randf_range(95, 135) if q == 0 or i % 3 == 0 else R.randf_range(250, 400)) * big
				towers.append([c.x + o.x, c.y + o.y, 125.0 * big * lerpf(k, 1.0, 0.3), 720.0 * big * k])
	const NR := 22; var H := []
	var at := func(i: int, j: int) -> Vector2: var a := (i + 0.5 * (j % 2)) / na * TAU; var r := 2150.0 + 1650.0 * j / NR; return Vector2(cos(a) * r, sin(a) * r)
	for j in NR + 1:
		var row := PackedFloat32Array()
		for i in na: var p: Vector2 = at.call(i, j); row.append(_h(reg, p.x, p.y, j / float(NR)) - 60.0 if j > 0 else -120.0)
		H.append(row)
	_mesh("res://assets/world/peaks/%s.res" % reg, na, NR, at, H, func(_i: int, _j: int) -> float: return 0.0, 6, 22)

func _mesh(path: String, na: int, nr: int, at: Callable, H: Array, lava: Callable, rmin: int, _m: int) -> void:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var top := 1.0
	for r in H: for h in r: top = maxf(top, h)
	for t in towers: top = maxf(top, t[3])
	for j in nr + 1:
		for i in na: var p: Vector2 = at.call(i, j); P.append(Vector3(p.x, H[j][i], p.y))
	N.resize(P.size())
	for j in nr:
		for i in na:
			var k := (i + 1) % na; var a := j * na + i; var b := j * na + k; var c := (j + 1) * na + i; var d := (j + 1) * na + k
			for t in ([[a, b, c], [b, d, c]] if j % 2 == 0 else [[a, b, d], [a, d, c]]):
				var n := (P[t[1]] - P[t[0]]).cross(P[t[2]] - P[t[0]]); if n.y < 0: n = -n
				for v in t: N[v] += n
				I.append_array([t[0], t[1], t[2]] if rmin >= 0 else [t[0], t[2], t[1]])
	for j in nr + 1:
		for i in na:
			var o := j * na + i; N[o] = N[o].normalized(); var m := 0.0; var q := 0   # shade: lower than its surroundings
			for e in [[-2, 0], [2, 0], [0, -1], [0, 1], [1, 1], [-1, -1]]: var y := clampi(j + e[1], 0, nr); m += H[y][posmod(i + e[0], na)]; q += 1
			C.append(Color(clampf(0.72 + (P[o].y - m / q) / (0.13 * top), 0.0, 1.0), lava.call(i, j), clampf(P[o].y / top, 0, 1)))
	for t in towers: _karst(t, top, P, N, C, I)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_INDEX] = I
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); ResourceSaver.save(me, path, ResourceSaver.FLAG_COMPRESS); print(path, " ", I.size() / 3, " triangles, ", roundi(top), " m")

## one tower of limestone (t = x, z, radius, height): sheer, waisted sides with bulges and gullies, a round wooded crown, scree at its foot
func _karst(t: Array, top: float, P: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, I: PackedInt32Array) -> void:
	const S := 12; const V := [[0.0, 1.55], [0.1, 1.16], [0.24, 0.98], [0.45, 0.9], [0.64, 0.86], [0.78, 0.74], [0.88, 0.57], [0.95, 0.36], [0.99, 0.16], [1.0, 0.0]]
	var o := P.size(); var lean: Vector2 = Vector2.from_angle(R.randf() * TAU) * t[2] * 0.22; var long := R.randf_range(0.72, 1.0); var turn := R.randf() * TAU; var sd := R.randf() * 5000.0
	for j in V.size():
		var u: float = V[j][0]
		for i in S:
			var a := (i + 0.5 * (j % 2)) / S * TAU; var e := Vector2(cos(a), sin(a))
			var g := G.get_noise_3d(e.x * 640 + sd, u * 1000, e.y * 640) * 1.3; var f := F.get_noise_3d(e.x * 650 + sd, u * 130, e.y * 650)   # shoulders and bulges; gullies that run down
			var side := smoothstep(1.0, 0.86, u)
			var r: float = t[2] * V[j][1] * (1.0 + g * 0.8 * lerpf(0.5, 1.0, side) + f * 0.2 * side)
			var p: Vector2 = Vector2(e.x * r, e.y * r * long).rotated(turn) + lean * u * u
			P.append(Vector3(t[0] + p.x, t[3] * u - 30.0 * (1.0 - u), t[1] + p.y)); N.append(Vector3.ZERO)
			var wood := maxf(smoothstep(0.5, 0.82, u + g * 0.5), smoothstep(0.08, 0.32, g) * 0.9)   # woods hold on the crown and the ledges, bare cliffs between
			C.append(Color(clampf(0.7 + g * 0.9 + f * 0.7, 0.0, 1.0), 0.0, lerpf(1.0, 0.0, wood)))
	for j in V.size() - 1:
		for i in S:
			var k := (i + 1) % S; var a := o + j * S + i; var b := o + j * S + k; var c := o + (j + 1) * S + i; var d := o + (j + 1) * S + k
			for q in ([[a, b, c], [b, d, c]] if j % 2 == 0 else [[a, b, d], [a, d, c]]):
				var n := (P[q[2]] - P[q[0]]).cross(P[q[1]] - P[q[0]])
				if n.length_squared() < 1.0: continue
				if n.dot(P[q[0]] + P[q[1]] + P[q[2]] - 3.0 * Vector3(t[0], t[3] * 0.3, t[1])) < 0: n = -n
				for v in q: N[v] += n
				I.append_array(q)
	for i in range(o, P.size()): N[i] = N[i].normalized() if i < P.size() - S else Vector3.UP

## the fire mountain: a cone worn by gullies that fork on their way down, a broken crater full of fire, lava in five of the gullies
func _cone() -> void:
	F.seed = 77; G.seed = 91; const A := 160; const J := 54; const R0 := 285.0; const RC := 27.0; const HT := 175.0; var H := []; var L := []; var beds := [0.35, 1.5, 2.7, 4.3, 5.4]
	var rad := func(j: int) -> float: return 0.0 if j == 0 else 6.0 + (R0 - 6.0) * pow((j - 1) / float(J - 1), 1.5)
	var at := func(i: int, j: int) -> Vector2: var a := (i + 0.5 * (j % 2)) / A * TAU; var r: float = rad.call(j); return Vector2(cos(a) * r, sin(a) * r)
	for j in J + 1:
		var row := PackedFloat32Array(); var lr := PackedFloat32Array(); var r: float = rad.call(j); var f := r / R0
		for i in A:
			var a := (i + 0.5 * (j % 2)) / A * TAU; var p := Vector2(cos(a), sin(a)); var wob := G.get_noise_2d(p.x * 900 + r * 4, p.y * 900 - r * 3) * 0.5
			var h := HT * pow(maxf(0.0, 1.0 - maxf(r - RC, 0.0) / (R0 - RC)), 1.9)
			if r < RC: h = HT - 24.0 * (1.0 - pow(r / RC, 3.0))
			h += exp(-pow((r - RC) / 5.0, 2.0)) * (3.0 + 11.0 * absf(G.get_noise_2d(p.x * 1500, p.y * 1500 + 300)))   # a broken rim
			var g1 := absf(sin(a * 7.0 + wob * 5.0 + f * 1.6)); var g2 := absf(sin(a * 17.0 + wob * 9.0 - f * 2.0)); var g3 := F.get_noise_2d(p.x * r * 11.0, p.y * r * 11.0)
			var run := smoothstep(0.08, 0.3, f) * (1.0 - smoothstep(0.75, 1.0, f)); h += ((g1 - 0.6) * 15.0 + (g2 - 0.6) * 8.0 * smoothstep(0.2, 0.5, f) + g3 * 7.0) * run + G.get_noise_2d(p.x * r * 5.0, p.y * r * 5.0) * 22.0 * smoothstep(0.35, 0.9, f)
			var hot := 0.0
			for q in beds.size():
				var c: float = beds[q] + 0.10 * sin(f * 9.0 + q * 2.0) + 0.05 * sin(f * 23.0 + q); var len: float = [0.62, 0.5, 0.7, 0.55, 0.66][q]; var dd := absf(angle_difference(a, c)) * maxf(r, 20.0); var w := 4.5 + 7.0 * f
				hot = maxf(hot, smoothstep(w * 1.5, w * 0.3, dd) * (1.0 - smoothstep(len * 0.6, len, f)))
			if r < RC * 0.86: hot = 1.0
			elif r < RC * 1.05: hot *= 0.5
			row.append(h - hot * 5.0 * smoothstep(RC, RC * 1.6, r) - smoothstep(0.8, 1.0, f) * 14.0); lr.append(hot)
		H.append(row); L.append(lr)
	_mesh("res://assets/world/peaks/volcano_cone.res", A, J, at, H, func(i: int, j: int) -> float: return L[j][i], 1, 1)
