extends SceneTree
## Builds everything that stands in the land and is not a plant: assets/world/props/<region>/<kind>_<variant>[@far].res (rocks: shaders/world/ks_rock.gdshader,
## buildings and works: shaders/ks_tower.gdshader). Sizes match scripts/world/solids.gd: change a footprint here and there together.
##   godot --headless --path . --script tools/world/scenery.gd -- [--only=rock,house] [--region=spring]

const Kit := preload("res://tools/world/kit.gd")
const REGIONS := {"spring": ["rock", "stones"], "autumn": ["rock", "stones"], "jungle": ["rock", "stones"], "winter": ["rock", "stones"], "ruins": ["rock", "stones"], "volcano": ["rock", "stones", "basalt", "ember"]}
const VARIANTS := {"rock": 4, "stones": 3, "basalt": 3, "ember": 2}
const NO_FAR := ["rock", "stones"]

var B; var reg := ""; var far := false; var vr := 0

func _init() -> void:
	var only := PackedStringArray(); var rg := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--region="): rg = a.substr(9)
	for r in REGIONS:
		if rg != "" and r != rg: continue
		reg = r
		for k: String in REGIONS[r]:
			if only.size() and not only.has(k): continue
			var line := "%s/%s" % [r, k]
			for v in VARIANTS[k]:
				for f in ([false] if k in NO_FAR else [false, true]):
					B = Kit.new(); B.R.seed = hash(k) + v * 101; far = f; vr = v
					var m: ArrayMesh = call("_" + k); ResourceSaver.save(m, "res://assets/world/props/%s/%s_%d%s.res" % [r, k, v, "@far" if f else ""], ResourceSaver.FLAG_COMPRESS)
					line += "  %d%s:%d" % [v, "f" if f else "", m.surface_get_array_index_len(0) / 3]
			print(line)
	quit()

func rf(a: float, b: float) -> float: return B.R.randf_range(a, b)

## ---------------------------------------------------------------------------------------------------------------------- stone
## a boulder: a ball cut by a dozen planes, every edge worn round (the planes' soft minimum); top = the height its crown ends at
func stone(at: Vector3, s: Vector3, top: float, div: int, tone := 0.5, cuts := 13, worn := 11.0) -> void:
	var ns := []; for i in cuts: ns.append([Vector3(rf(-1, 1), rf(-0.55, 1), rf(-1, 1)).normalized(), rf(0.66, 0.98)])
	ns.append([Vector3(rf(-0.12, 0.12), 1, rf(-0.12, 0.12)).normalized(), 0.8])   # a crown one can stand on
	var f := func(d: Vector3) -> Vector3:
		var q := 0.0
		for n in ns: q += pow(maxf(0.0, d.dot(n[0])) / n[1], worn)
		var r := minf(1.12, pow(maxf(q, 1e-9), -1.0 / worn)); return d * r * (1.0 + 0.025 * sin(d.x * 7.0 + d.z * 5.0 + ns[0][1] * 40.0))
	var ts := Kit.sphere(div); var hi := -9.0
	for t in ts: for p: Vector3 in t: hi = maxf(hi, f.call(p).y)
	B.mat(Color(tone, 0, 0)); B._new(); var K: Transform3D = B.T; B.T = B.T.translated_local(at)
	var g := func(p: Vector3) -> Vector3: var q: Vector3 = f.call(p); return Vector3(q.x * s.x, q.y / hi * (top if q.y > 0.0 else 0.4), q.z * s.z)
	for t in ts: B.tri(g.call(t[0]), g.call(t[1]), g.call(t[2]))
	B.T = K

func _rock() -> ArrayMesh:
	B.jit = 0.0
	stone(Vector3.ZERO, Vector3(1.12, 1, 0.98), 0.9, 3, 0.5)
	for i in 3 + vr % 2: var a := i * 2.2 + vr + rf(-0.3, 0.3); var q := rf(0.18, 0.42); stone(Vector3(cos(a) * (1.0 + q * 0.5), -0.03, sin(a) * (0.92 + q * 0.5)), Vector3(q * 1.2, 1, q), q * 0.8, 1 if q < 0.3 else 2, rf(0.42, 0.56), 8, 9.0)
	return B.done(20, 1.2, 70.0)

func _stones() -> ArrayMesh:   # what lies round a boulder and along a shore
	B.jit = 0.0
	for i in 5: var a := i * 2.39996; var d := 0.19 * sqrt(i) * 1.7; var q := rf(0.05, 0.17); stone(Vector3(cos(a) * d, -0.02, sin(a) * d), Vector3(q * 1.25, 1, q), q * 0.75, 1, rf(0.4, 0.62), 7, 9.0)
	return B.done(12, 0.5, 80.0)

func _ember() -> ArrayMesh:   # a lump thrown out by the mountain, still hot inside
	B.jit = 0.0; stone(Vector3.ZERO, Vector3(0.95, 1, 0.8), 0.62, 3 if not far else 1, 0.42, 11, 13.0)
	if not far: for i in 3: var a := i * 2.1 + vr * 0.8; var q := rf(0.14, 0.26); stone(Vector3(cos(a) * 1.0, -0.02, sin(a) * 0.86), Vector3(q * 1.2, 1, q), q * 0.8, 1, 0.36, 8, 9.0)
	var m: ArrayMesh = B.done(16 if not far else 6, 1.0, 70.0, func(a: Array) -> void: _heat(a, 0.62, 0.45)); return m

func _heat(a: Array, top: float, k: float) -> void:   # hot below, dark crust above
	var C: PackedColorArray = a[Mesh.ARRAY_COLOR]; var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in C.size(): var h := clampf(P[i].y / top, 0.0, 1.0); C[i].g = k * smoothstep(0.95, 0.15, h) * (0.6 + 0.4 * sin(P[i].x * 5.0 + P[i].z * 4.0))
	a[Mesh.ARRAY_COLOR] = C

func _basalt() -> ArrayMesh:   # columns packed like honeycomb, broken off in steps, leaning a little apart
	B.jit = 0.12; var s := 0.31; var seen := 0
	for q in range(-3, 4):
		for r in range(-3, 4):
			var x := s * sqrt(3.0) * (q + r * 0.5); var z := s * 1.5 * r; var d := sqrt(x * x + z * z); if d > 1.28: continue
			if far and (q + r * 2) % 2 != 0: continue
			var h: float = (1.0 - d / 1.75) * [4.2, 3.1, 3.6][vr] * rf(0.62, 1.05) + 0.2; if sin(x * 2.3 + vr * 2.0) + cos(z * 1.9 - vr) < -0.7: h *= 0.4
			var lean := Vector3(z, 0, -x) * 0.07; var w := s * (0.985 if not far else 1.35)
			B.mat(Color(rf(0.42, 0.56), 0, 0)); var K: Transform3D = B.T; B.T = B.T * Transform3D(Basis.from_euler(lean), Vector3(x, 0, z))
			B._new(); var g := []; var tl := rf(-0.16, 0.16); var tz := rf(-0.12, 0.12)
			for ring in ([[-0.2, 1.0], [h * 0.5, 0.97], [h - 0.07, 0.97], [h, 0.84]] if not far else [[-0.2, 1.0], [h, 0.95]]):
				var l := PackedVector3Array()
				for i in 6:
					var a := (i + 0.5) / 6.0 * TAU; var p := Vector3(cos(a) * w * ring[1], ring[0], -sin(a) * w * ring[1])
					if ring[0] > h * 0.8: p.y += p.x * tl + p.z * tz
					l.append(p)
				g.append(l)
			B.skin(g, true, true); B.T = K; seen += 1
	if not far: for i in 4: var a := i * 1.7 + vr; var q := rf(0.16, 0.3); stone(Vector3(cos(a) * 1.4, -0.03, sin(a) * 1.4), Vector3(q * 1.3, 1, q), q * 0.8, 1, 0.45, 7, 14.0)
	return B.done(20 if not far else 8, 1.4, 30.0, func(a: Array) -> void: _heat(a, 0.5, 0.35))
