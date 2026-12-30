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
	hot_shot(); save("shell")
	turned(ball(0.051, 6, ["ffb849", 0.4, 0.0, 5.0]), 8); save("pellet")
	tetsuhau(); save("bomb")
	siege_shell(); save("bigshell")
	turned(ball(0.5, 14, ["7d776d", 0.95, 0.0, 0.0]), 22, Vector3.ZERO, 0.13); save("boulder")
	quit()

## the Great Cannon's round: iron heated in the forge before it is loaded. Glowing behind, where the powder burned it, under a broken crust of scale; dark iron in front
func hot_shot() -> void:
	turned(ball(0.24, 26, IRON), 40)
	for i in V.size():
		var u := V[i] / 0.24; var q := u * 5.5
		var n := sin(q.x * 1.3 + 1.7 * sin(q.y * 1.1 + 0.6)) * sin(q.y * 1.7 + 1.4 * sin(q.z * 1.3)) + 0.6 * sin(q.z * 2.3 + q.x * 1.9 + 2.0) * sin(q.y * 2.9 - q.x)
		var h := clampf(0.42 - u.z * 0.75 - n * 0.55, 0.0, 1.0)   # 0 = cold iron, 1 = yellow-hot
		var c := Color("4a413b").lerp(Color("c22c08"), smoothstep(0.25, 0.5, h)).lerp(Color("ff9a30"), smoothstep(0.55, 1.0, h))
		C[i] = c; U[i] = Vector2(0.5, 0.75 * (1.0 - smoothstep(0.2, 0.5, h))); U2[i] = Vector2(2.4 * smoothstep(0.3, 1.0, h), -1)
	fire(Vector3(0, 0, -0.05), 1.15, 0.25, 0.21, 0.4)

## the Bomb Mortar's tetsuhau: a dark glazed pot in a net of straw rope, an iron collar, and a fuse that spits fire as it turns over
func tetsuhau() -> void:
	var GLAZE := ["5a3426", 0.28, 0.1, 0.0]; var ROPE := ["b98d50", 0.9, 0.0, 0.0]; var STEEL := ["6f675f", 0.4, 0.7, 0.0]
	turned(ball(0.33, 18, GLAZE), 32)
	hoop(0.335, 0.024, Basis(Vector3.RIGHT, PI / 2), ROPE)
	for a: float in [0.0, PI / 4, PI / 2, PI * 0.75]: hoop(0.335, 0.017, Basis(Vector3.UP, a), ROPE)
	for y: float in [-0.19, 0.19]: ring_at(y, sqrt(0.335 * 0.335 - y * y), 0.015, ROPE)
	ring_at(0.322, 0.085, 0.034, STEEL)
	for k in 5: turned(ball(0.026, 6, ["8a6a40", 0.9, 0.0, 0.0]), 8, Vector3(0.012 * sin(k * 1.4), 0.34 + 0.026 * k, 0.012 * cos(k * 1.4)))
	turned(ball(0.045, 8, ["ffb849", 0.4, 0.0, 5.0]), 12, Vector3(0, 0.475, 0))
	fire(Vector3(0, 0.475, 0), 0.95, 0.17, 0.2, 0.18)

## the Province-Breaker's great shell: blued steel cut with gold, three rows of brass studs that ride the rifling (they show it spinning), a stepped brass
## fuse in front, and behind, where its gunner sees it, a brass base with six vents burning round a white-hot heart
func siege_shell() -> void:
	var STEEL := ["59606b", 0.34, 0.6, 0.0]; var DARK := ["3a3d45", 0.45, 0.6, 0.0]; var GOLD := ["d9a54a", 0.28, 0.9, 0.0]; var COPPER := ["b5663a", 0.35, 0.85, 0.0]
	var EMBER := ["ff6a1a", 0.4, 0.0, 3.4]; var CORE := ["ffc860", 0.4, 0.0, 4.5]
	var S := [[-0.33, 0.0, CORE], [-0.335, 0.085, CORE], [-0.345, 0.085, EMBER], [-0.4, 0.115, EMBER], [-0.4, 0.115, GOLD], [-0.425, 0.13, GOLD], [-0.425, 0.15, GOLD], [-0.4, 0.165, GOLD]]
	S += [[-0.4, 0.165, DARK], [-0.4, 0.262, DARK], [-0.4, 0.262, COPPER], [-0.415, 0.275, COPPER], [-0.405, 0.3, COPPER], [-0.375, 0.318, COPPER], [-0.32, 0.32, COPPER], [-0.31, 0.306, COPPER]]
	S += [[-0.31, 0.306, STEEL], [-0.235, 0.306, STEEL], [-0.235, 0.313, GOLD], [-0.215, 0.313, GOLD], [-0.215, 0.306, STEEL], [0.15, 0.306, STEEL], [0.15, 0.313, GOLD], [0.17, 0.313, GOLD], [0.17, 0.306, STEEL]]
	for i in 10: var u := i / 9.0; S.append([0.17 + 0.33 * u, 0.306 - 0.166 * pow(u, 1.9), STEEL])
	S += [[0.5, 0.15, GOLD], [0.53, 0.15, GOLD], [0.54, 0.125, GOLD], [0.6, 0.115, GOLD], [0.6, 0.095, COPPER], [0.65, 0.085, COPPER], [0.65, 0.07, GOLD], [0.7, 0.05, GOLD], [0.715, 0.0, GOLD]]
	turned(S, 40)
	for k in 6:   # the vents
		var a := TAU * k / 6; var o := Vector3(cos(a), sin(a), 0) * 0.213
		turned([[-0.408, 0.0, CORE], [-0.406, 0.02, CORE], [-0.401, 0.034, EMBER]], 12, o)
		ring_z(o + Vector3(0, 0, -0.402), 0.038, 0.009, GOLD)
	for r in 3:   # the studs, set along the twist of the rifling
		for k in 8:
			var a := TAU * k / 8 + r * 0.2; var o := Vector3(cos(a), sin(a), 0)
			stud(o * 0.304 + Vector3(0, 0, -0.13 + r * 0.115), o, 0.032, GOLD)
	fire(Vector3(0, 0, -0.38), 1.9, 0.34, 0.32, 0.62)

func ring_at(y: float, r: float, w: float, part: Array) -> void:
	var n := V.size(); hoop(r, w, Basis(Vector3.RIGHT, PI / 2), part)
	for i in range(n, V.size()): V[i] += Vector3(0, y, 0)
func ring_z(at: Vector3, r: float, w: float, part: Array) -> void:
	var n := V.size(); hoop(r, w, Basis(), part)
	for i in range(n, V.size()): V[i] += at
## a round-headed stud standing on a side: a dome along o
func stud(at: Vector3, o: Vector3, r: float, part: Array) -> void:
	var n := V.size(); var P := []
	for i in 5: var a := PI / 2 + PI / 2 * i / 4.0; P.append([-r * 0.55 * cos(a), r * sin(a), part])
	turned(P, 10); var B := Basis(Vector3.BACK.cross(o).normalized(), Vector3.BACK, o)
	for i in range(n, V.size()): V[i] = B * V[i] + at; N[i] = B * N[i]; var t := B * Vector3(T[i * 4], T[i * 4 + 1], T[i * 4 + 2]); T[i * 4] = t.x; T[i * 4 + 1] = t.y; T[i * 4 + 2] = t.z

## the fire it drags (shaders/fx/shell_fire.gdshader): a tail len long and w to each side from `at`; from behind a fire out to R round a body of radius rim
var _fire := []
func fire(at: Vector3, len: float, w: float, rim: float, R: float) -> void: _fire = [at, len, w, minf(rim, R * 0.9), R]
func add_fire(m: ArrayMesh) -> void:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for y in 9: for x: float in [-1.0, 1.0]: v.append(_fire[0]); u.append(Vector2(x, y / 8.0)); u2.append(Vector2(_fire[1], _fire[2])); c.append(Color(1, 1, 1, 0))
	for y in 8: var a := y * 2; ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: v.append(_fire[0]); u.append(q); u2.append(Vector2(_fire[3] / _fire[4], _fire[4])); c.append(Color(1, 1, 1, 1))
	ix.append_array([18, 19, 20, 19, 21, 20])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/fx/shell_fire.gdshader"); mat.render_priority = 5
	m.surface_set_material(1, mat); m.surface_set_name(1, "fire"); _fire = []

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
	if _fire: add_fire(m)
	mi.mesh = m
	var out := PackedScene.new(); out.pack(root); ResourceSaver.save(out, DIR + name + ".scn", ResourceSaver.FLAG_COMPRESS)
	V.clear(); N.clear(); C.clear(); U.clear(); U2.clear(); T.clear(); I.clear()
