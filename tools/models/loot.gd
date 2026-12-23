extends SceneTree
## Coins and gems (assets/models/loot/{coin,ruby,sapphire,emerald,diamond}.scn), built from scratch:
##   godot --headless --path . --script tools/models/loot.gd
## A coin is an old square-holed mon with a raised rim; its cog and its four characters are relief (assets/fx/coin.png, tools/fx/fx_tex.py coin).
## A gem is cut like the real stone, one flat normal a facet; shaders/ks_gem.gdshader draws the light that wanders about inside it.
const OUT := "res://assets/models/loot/"
var P: PackedVector3Array; var N: PackedVector3Array; var U: PackedVector2Array

func _init() -> void:
	save("coin", coin(), load("res://shaders/ks_coin.tres"))
	save("ruby", gem(cushion(12, 0.27, 0.23), 0.62, [[1.0, 0.0], [0.80, 0.075], [0.56, 0.115]], [[0.62, -0.13], [0.0, -0.235]]), mat(Color("#ff1230"), Color("#3c0014")))
	save("sapphire", gem(pear(16, 0.235), 0.6, [[1.0, 0.0], [0.80, 0.07], [0.52, 0.11]], [[0.58, -0.14], [0.0, -0.25]]), mat(Color("#1f6dff"), Color("#030a48")))
	save("emerald", gem(step_cut(0.25, 0.18, 0.075), 0.6, [[1.0, 0.0], [0.86, 0.06], [0.70, 0.105], [0.60, 0.115]], [[0.74, -0.09], [0.45, -0.17], [0.12, -0.215]], false), mat(Color("#10e070"), Color("#00301c")))
	save("diamond", gem(cushion(16, 0.26, 0.26), 0.6, [[1.0, 0.0], [0.82, 0.065], [0.54, 0.105]], [[0.55, -0.15], [0.0, -0.265]]), mat(Color("#dff4ff"), Color("#34557c")))
	print("LOOT MODELS saved"); quit()

func mat(c: Color, deep: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ks_gem.gdshader")
	var a := c.srgb_to_linear(); var b := deep.srgb_to_linear()
	m.set_shader_parameter("tint", Vector3(a.r, a.g, a.b)); m.set_shader_parameter("deep", Vector3(b.r, b.g, b.b)); return m

func save(id: String, me: ArrayMesh, m: Material) -> void:
	me.surface_set_material(0, m); me.resource_name = id
	var r := Node3D.new(); r.name = id; var mi := MeshInstance3D.new(); mi.name = "mesh"; mi.mesh = me; r.add_child(mi); mi.owner = r
	var ps := PackedScene.new(); ps.pack(r); ResourceSaver.save(ps, OUT + id + ".scn", ResourceSaver.FLAG_COMPRESS); print(id, " ", me.surface_get_array_len(0) / 3, " triangles"); r.free()

func begin() -> void: P = []; N = []; U = []
func face(q: Array, n := Vector3.ZERO, u: Array = []) -> void:   # a flat polygon, seen from the side its normal points to
	var nn := n
	if nn == Vector3.ZERO: nn = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
	for i in range(1, q.size() - 1):
		for j in [0, i, i + 1]: P.append(q[j]); N.append(nn); U.append(u[j] if u.size() else Vector2(-1, -1))
func done() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

# --- outlines, seen from above
func cushion(n: int, rx: float, rz: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var a := TAU * i / n; var c := cos(a); var s := sin(a); var k := pow(pow(absf(c), 2.5) + pow(absf(s), 2.5), -1 / 2.5) if rx != rz else 1.0
		o.append(Vector2(c * k * rx, s * k * rz))
	return o
func pear(n: int, r: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n: var a := TAU * i / n; var t := (1 - sin(a)) * 0.5; o.append(Vector2(cos(a) * r * (1.0 - 0.55 * (1 - t) * (1 - t)) , sin(a) * r * 1.2 * (1.0 if sin(a) < 0 else 1.12)))
	return o
func step_cut(x: float, z: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, -z + c), Vector2(x, z - c), Vector2(x - c, z), Vector2(-x + c, z), Vector2(-x, z - c), Vector2(-x, -z + c), Vector2(-x + c, -z), Vector2(x - c, -z)])

## crown and pavilion are rings of the outline [scale, height]; brilliant = every other ring turned half a facet, so the facets are kites and triangles
func gem(o: PackedVector2Array, _t: float, crown: Array, pav: Array, brilliant := true) -> ArrayMesh:
	begin(); var n := o.size()
	var at := func(ring: Array, i: int, half: bool) -> Vector3:
		var p := o[posmod(i, n)]
		if half: p = (p + o[posmod(i + 1, n)]) * 0.5 * 1.02
		return Vector3(p.x * ring[0], ring[1], p.y * ring[0])
	var girdle := 0.014
	for i in n:   # the girdle
		var a: Vector3 = at.call([1.0, girdle], i, false); var b: Vector3 = at.call([1.0, girdle], i + 1, false); var d := Vector3(0, -2 * girdle, 0); _out([a, b, b + d, a + d])
	for side in [crown, [[1.0, 0.0]] + pav]:
		var up: float = girdle if side == crown else -girdle; var h := false
		for j in side.size() - 1:
			var A: Array = [side[j][0], side[j][1] + up]; var B: Array = [side[j + 1][0], side[j + 1][1] + up]
			for i in n:
				if B[0] == 0.0: _out([at.call(A, i, h), at.call(A, i + 1, h), Vector3(0, B[1], 0)])
				elif not brilliant: _out([at.call(A, i, false), at.call(A, i + 1, false), at.call(B, i + 1, false), at.call(B, i, false)])
				else:
					_out([at.call(A, i, h), at.call(A, i + 1, h), at.call(B, i if not h else i + 1, not h)])
					_out([at.call(A, i + 1, h), at.call(B, i if not h else i + 1, not h), at.call(B, i + 1 if not h else i + 2, not h)])
			if brilliant: h = not h
		if side[-1][0] > 0.0:   # the table
			var q := []
			for i in n: q.append(at.call([side[-1][0], side[-1][1] + up], i, h))
			_out(q)
	return done()
func _out(q: Array) -> void:   # facing away from the middle
	var c := Vector3.ZERO
	for p in q: c += p
	var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
	if n.length() < 1e-9: return
	if n.dot(c / q.size()) < 0: q.reverse(); n = -n
	face(q, n.normalized())

func coin() -> ArrayMesh:   # it stands on its edge, its face along z
	begin(); var S := 24; var R := 0.26; var H := 0.075; var T := 0.030
	var ring := func(r: float, i: int, z: float) -> Vector3: var a := TAU * i / S; return Vector3(cos(a) * r, sin(a) * r, z)
	var sq := func(i: int, z: float, k := 1.0) -> Vector3:   # the same angle on the square
		var a := TAU * i / S; var c := cos(a); var s := sin(a); var m := H * k / maxf(absf(c), absf(s)); return Vector3(c * m, s * m, z)
	var uv := func(p: Vector3) -> Vector2: return Vector2(p.x, -p.y) / (2 * R) + Vector2(0.5, 0.5)
	for sd in [1.0, -1.0]:
		for i in S:
			var prof := [[ring.call(R, i, sd * T * 0.55), ring.call(R, i + 1, sd * T * 0.55), 0.5], [ring.call(R * 0.95, i, sd * T), ring.call(R * 0.95, i + 1, sd * T), 1.0], [ring.call(R * 0.86, i, sd * T), ring.call(R * 0.86, i + 1, sd * T), 1.0],
				[ring.call(R * 0.82, i, sd * T * 0.62), ring.call(R * 0.82, i + 1, sd * T * 0.62), 1.0], [sq.call(i, sd * T * 0.62, 1.25), sq.call(i + 1, sd * T * 0.62, 1.25), 1.0], [sq.call(i, sd * T * 0.95, 1.0), sq.call(i + 1, sd * T * 0.95, 1.0), 1.0]]
			for j in prof.size() - 1:
				var q := [prof[j][0], prof[j][1], prof[j + 1][1], prof[j + 1][0]]; var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
				if n.z * sd < 0: q.reverse(); n = -n
				var u := q.map(func(p): return uv.call(p)) if j == 3 else []
				if sd < 0 and u.size(): u = q.map(func(p): return uv.call(Vector3(-p.x, p.y, 0)))
				face(q, n, u)
	for i in S:
		var a: Vector3 = ring.call(R, i, T * 0.55); var b: Vector3 = ring.call(R, i + 1, T * 0.55); var n := Vector3(a.x + b.x, a.y + b.y, 0).normalized(); var d := Vector3(0, 0, -T * 1.1); var q := [a, a + d, b + d, b]
		if (q[2] - q[0]).cross(q[1] - q[0]).dot(n) < 0: q.reverse()
		face(q, n)
		a = sq.call(i, T * 0.95); b = sq.call(i + 1, T * 0.95); n = -Vector3(a.x + b.x, a.y + b.y, 0).normalized(); d = Vector3(0, 0, -T * 1.9); q = [a, a + d, b + d, b]
		if (q[2] - q[0]).cross(q[1] - q[0]).dot(n) < 0: q.reverse()
		face(q, n)
	return done()
