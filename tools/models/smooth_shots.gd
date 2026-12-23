extends SceneTree
## The round shots (orb, fireball, cannonball, bomb, great shell, pellet, boulder) as smooth turned bodies. V6.2's were 20- and 80-sided dice, and a
## tower's own camera looks right at them. Same size, colours and vertex format as before, so nothing else changes and no new pipeline is needed.
##   godot --headless --path . --script tools/models/smooth_shots.gd
## Everything flies along +z. A profile is a list of [z, radius, part]; a part is [colour, roughness, metal, glow].

const DIR := "res://assets/models/projectiles/"
const IRON := ["2a2623", 0.45, 0.85, 0.0]
const BRASS := ["c4923e", 0.3, 1.0, 0.0]

var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var T := PackedFloat32Array(); var I := PackedInt32Array()

func _init() -> void:
	var spirit := ["2fb99a", 0.4, 0.0, 1.5]; var heart := ["8ff0d8", 0.4, 0.0, 2.0]
	turned(drop(0.2, 0.34, spirit, heart), 18); save("orb")
	turned(drop(0.2, 0.3, ["ff8a2a", 0.4, 0.0, 2.4], ["ffd27a", 0.4, 0.0, 3.2]), 18); save("fireball")
	turned(ball(0.24, 14, IRON), 22); save("shell")
	turned(ball(0.051, 6, ["ffb849", 0.4, 0.0, 5.0]), 8); save("pellet")
	# the bomb: a paper ball bound with rope, its fuse burning on top
	turned(ball(0.34, 14, ["b8936a", 0.6, 0.0, 0.0]), 24)
	for a: float in [0.0, PI / 2]: hoop(0.342, 0.026, Basis(Vector3.UP, a), ["5a3c22", 0.85, 0.0, 0.0])
	hoop(0.342, 0.026, Basis(Vector3.RIGHT, PI / 2), ["5a3c22", 0.85, 0.0, 0.0])
	turned(ball(0.05, 6, ["ffb849", 0.4, 0.0, 6.0]), 8, Vector3(0, 0.381, 0)); save("bomb")
	# the great shell: a turned iron body, two brass driving bands, a long brass nose
	var S := [[-0.4, 0.0, IRON], [-0.4, 0.25, IRON], [-0.375, 0.29, IRON], [-0.33, 0.305, IRON]]
	S += [[-0.33, 0.32, BRASS], [-0.25, 0.32, BRASS], [-0.25, 0.302, IRON], [-0.2, 0.302, IRON], [-0.2, 0.32, BRASS], [-0.14, 0.32, BRASS], [-0.14, 0.305, IRON], [0.2, 0.305, IRON], [0.27, 0.298, IRON]]
	for i in 9: var u := i / 8.0; S.append([0.27 + 0.405 * u, 0.298 * sqrt(1.0 - pow(u, 1.8)), BRASS])
	turned(S, 24); save("bigshell")
	turned(ball(0.5, 14, ["7d776d", 0.95, 0.0, 0.0]), 22, Vector3.ZERO, 0.13); save("boulder")
	quit()

static func ball(r: float, n: int, part: Array) -> Array:
	var P := []
	for i in n + 1: var a := PI * i / n; P.append([-r * cos(a), r * sin(a), part])
	return P

## a ball with its tail drawn out behind it; paler toward the front
static func drop(r: float, tail: float, back: Array, front: Array) -> Array:
	var P := []
	for i in 17:
		var a := PI * i / 16.0; var z := -cos(a); var w := sin(a)
		var part := back.duplicate(); var k := smoothstep(-0.2, 0.9, z)
		part[0] = Color(str(back[0])).lerp(Color(str(front[0])), k).to_html(false); part[3] = lerpf(back[3], front[3], k)
		P.append([z * r if z > 0 else z * tail, r * (w if z > 0 else w * (1.0 + z * 0.45)), part])
	return P

func turned(P: Array, seg: int, at := Vector3.ZERO, rough := 0.0) -> void:
	var b := V.size(); var n := P.size()
	for i in n:
		# the slope from the neighbours that belong to the same run (a step in z or a change of part is an edge)
		var i0 := i - 1 if i > 0 and P[i - 1][2][1] == P[i][2][1] and P[i - 1][2][2] == P[i][2][2] else i
		var i1 := i + 1 if i < n - 1 and P[i + 1][2][1] == P[i][2][1] and P[i + 1][2][2] == P[i][2][2] else i
		var dz: float = P[i1][0] - P[i0][0]; var dr: float = P[i1][1] - P[i0][1]
		var part: Array = P[i][2]
		for j in seg + 1:
			var a := TAU * j / seg; var o := Vector3(cos(a), sin(a), 0)
			var nn := (o * dz - Vector3(0, 0, dr)).normalized()
			if float(P[i][1]) < 1e-4: nn = Vector3(0, 0, -1.0 if i == 0 else 1.0)
			vert(o * float(P[i][1]) + Vector3(0, 0, P[i][0]), nn, part, at, rough)
	for i in n - 1:
		for j in seg:
			var a := b + i * (seg + 1) + j; var c := a + seg + 1
			I.append_array([a, c, a + 1, a + 1, c, c + 1])

func hoop(r: float, w: float, B: Basis, part: Array) -> void:
	var b := V.size()
	for i in 25:
		var a := TAU * i / 24; var o := Vector3(cos(a), sin(a), 0)
		for j in 7: var q := TAU * j / 6; var nn := o * cos(q) + Vector3(0, 0, sin(q)); vert(B * (o * r + nn * w), B * nn, part, Vector3.ZERO, 0.0)
	for i in 24:
		for j in 6: var a := b + i * 7 + j; I.append_array([a, a + 1, a + 7, a + 1, a + 8, a + 7])

func vert(p: Vector3, n: Vector3, part: Array, at: Vector3, rough: float) -> void:
	if rough > 0.0:   # a boulder: worn hollows and shoulders, no flat faces
		var h := func(q: Vector3) -> float: return 1.0 + rough * (sin(q.x * 7.0 + 1.3) * sin(q.y * 6.0 + 0.4) + 0.7 * sin(q.z * 8.0 + q.x * 5.0) + 0.45 * sin(q.y * 13.0 - q.z * 9.0)) - rough * 0.4
		var e := 0.02; var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized(); var t2 := n.cross(t1)
		var f := func(q: Vector3) -> Vector3: var d := q.normalized(); return d * 0.5 * float(h.call(d * 0.5))
		var c: Vector3 = f.call(p); var m: Vector3 = ((f.call(p + t1 * e) as Vector3) - c).cross((f.call(p + t2 * e) as Vector3) - c).normalized()
		p = c; n = m if m.dot(n) > 0 else -m
	V.append(p + at); N.append(n); C.append(Color(str(part[0]))); U.append(Vector2(part[1], part[2])); U2.append(Vector2(part[3], -1))
	var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized(); T.append_array([t.x, t.y, t.z, 1.0])

func save(name: String) -> void:
	var ps: PackedScene = load(DIR + name + ".scn"); var root := ps.instantiate(); var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var old: ArrayMesh = mi.mesh; var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TANGENT] = T; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_INDEX] = I
	# (a tiny face the wrong way round would show as a hole: check the winding against the normals)
	var bad := 0
	for k in range(0, I.size(), 3):
		var q := (V[I[k + 2]] - V[I[k]]).cross(V[I[k + 1]] - V[I[k]])
		if q.length() > 1e-9 and q.dot(N[I[k]] + N[I[k + 1]] + N[I[k + 2]]) < 0: bad += 1
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if old.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES else 0)
	m.surface_set_material(0, old.surface_get_material(0)); m.surface_set_name(0, "ks"); m.resource_name = old.resource_name
	print("%-9s %4d vertices (was %d), %d triangles, turned inside out: %d, format %s, size %s" % [name, V.size(), old.surface_get_array_len(0), I.size() / 3, bad, "same" if m.surface_get_format(0) == old.surface_get_format(0) else "OTHER", m.get_aabb().size])
	mi.mesh = m
	var out := PackedScene.new(); out.pack(root); ResourceSaver.save(out, DIR + name + ".scn", ResourceSaver.FLAG_COMPRESS)
	V.clear(); N.clear(); C.clear(); U.clear(); U2.clear(); T.clear(); I.clear()
