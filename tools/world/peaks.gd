extends SceneTree
## Raises the mountains on the horizon, one ring a region, and the fire mountain: assets/world/peaks/<region>.res, volcano_cone.res (shaders/world/ks_peaks.gdshader).
##   godot --headless --path . --script tools/world/peaks.gd
## spring: soft folds and one great snow-capped cone; autumn: wooded ridges behind each other; jungle: karst towers; winter: sharp alps; ruins: worn table
## mountains; volcano: black teeth.

const NA := 384
var F := FastNoiseLite.new(); var G := FastNoiseLite.new(); var R := RandomNumberGenerator.new(); var towers := []

func _init() -> void:
	F.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; F.fractal_type = FastNoiseLite.FRACTAL_RIDGED; F.fractal_octaves = 5; F.frequency = 0.0011
	G.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; G.fractal_type = FastNoiseLite.FRACTAL_FBM; G.fractal_octaves = 4; G.frequency = 0.0009
	for reg in ["spring", "autumn", "jungle", "winter", "ruins", "volcano"]: _ring(reg)
	_cone(); quit()

func _h(reg: String, x: float, z: float, s: float) -> float:   # s 0 .. 1 from the near edge to the far one
	var r := F.get_noise_2d(x, z) * 0.5 + 0.5; var b := G.get_noise_2d(x + 900, z) * 0.5 + 0.5; var fine := F.get_noise_2d(x * 3.1, z * 3.1) * 0.5 + 0.5
	var near := exp(-pow((s - 0.22) / 0.13, 2.0)); var far := exp(-pow((s - 0.74) / 0.2, 2.0))
	match reg:
		"spring": return near * (70 + 190 * b) + far * (120 + 330 * pow(r, 1.3) * (0.5 + b)) + fine * 26 * far + _fuji(x, z)
		"autumn": return near * (90 + 240 * b + 60 * r) + far * (170 + 420 * pow(b, 1.2) + 150 * r)
		"winter": return near * (130 + 420 * pow(r, 1.5)) + far * (380 + 900 * pow(r, 1.6) * (0.55 + 0.8 * b)) + fine * 110 * (near + far) * r
		"ruins": var t := smoothstep(0.42, 0.56, b); return near * (60 + 170 * smoothstep(0.5, 0.6, b) + 30 * r) + far * (90 + 360 * t + 60 * fine)
		"volcano": return near * (70 + 300 * pow(r, 2.4)) + far * (150 + 620 * pow(r, 2.2)) + fine * 45 * r * (near + far)
	var k := near * 60 + far * 110 + 60 * b * (near + far)   # jungle
	for t in towers: var d: float = Vector2(x - t[0], z - t[1]).length() / t[2]; if d < 1.9: k = maxf(k, t[3] * (1.0 - smoothstep(0.35, 1.25, d + (fine - 0.5) * 0.35)) + 40 * (1.9 - d))
	return k

func _fuji(x: float, z: float) -> float:
	var a := 2.2; var d := Vector2(x - cos(a) * 3150.0, z - sin(a) * 3150.0); var r := d.length() / 1250.0; if r >= 1.0: return 0.0
	return 1380.0 * pow(1.0 - maxf(r, 0.075) , 2.1) * (1.0 + 0.05 * sin(d.angle() * 13.0 + F.get_noise_2d(x, z) * 3.0) * smoothstep(0.05, 0.4, r)) - 16.0 * smoothstep(0.075, 0.0, r)

func _ring(reg: String) -> void:
	F.seed = hash(reg); G.seed = hash(reg) + 5; R.seed = hash(reg); towers = []
	if reg == "jungle": for i in 74: var a := R.randf() * TAU; var d := R.randf_range(2350, 3350); towers.append([cos(a) * d, sin(a) * d, R.randf_range(75, 190), R.randf_range(230, 560) * (d / 2700.0)])
	const NR := 22; var H := []
	var at := func(i: int, j: int) -> Vector2: var a := (i + 0.5 * (j % 2)) / NA * TAU; var r := 2150.0 + 1650.0 * j / NR; return Vector2(cos(a) * r, sin(a) * r)
	for j in NR + 1:
		var row := PackedFloat32Array()
		for i in NA: var p: Vector2 = at.call(i, j); row.append(_h(reg, p.x, p.y, j / float(NR)) - 60.0 if j > 0 else -120.0)
		H.append(row)
	_mesh("res://assets/world/peaks/%s.res" % reg, NA, NR, at, H, func(_i: int, _j: int) -> float: return 0.0, 6, 22)

func _mesh(path: String, na: int, nr: int, at: Callable, H: Array, lava: Callable, rmin: int, _m: int) -> void:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var top := 1.0
	for r in H: for h in r: top = maxf(top, h)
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
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_INDEX] = I
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); ResourceSaver.save(me, path, ResourceSaver.FLAG_COMPRESS); print(path, " ", I.size() / 3, " triangles, ", roundi(top), " m")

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
