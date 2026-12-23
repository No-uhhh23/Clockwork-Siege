extends RefCounted
## Building blocks for the scenery of tools/world/scenery.gd: solids drawn by shaders/ks_tower.gdshader (its header has the vertex layout; colours here
## are always the vertex's own, slot 63). Everything is collected as loose triangles; done() welds them, smooths what bends by less than CREASE, and
## bakes soft shade (how much sky each corner sees) into COLOR.a.

enum { PLAIN, METAL, WOODX, WOODY, WOODZ, STONE, TILE, STRAW, PLASTER, CLOTH }
const CREASE := 38.0

var T := Transform3D.IDENTITY            # where the next piece goes
var R := RandomNumberGenerator.new()
var col := Color.WHITE; var cls := 0; var rough := 0.9; var metal := 0.0; var glow := 0.0; var jit := 0.06
var plain := false                       # far versions: every box sharp-edged, a quarter of the triangles
var spin := [Vector4.ZERO, Vector4.ZERO] # ks_deform's CUSTOM0 / CUSTOM1 (cloth that flaps)
var V := PackedVector3Array(); var M := PackedInt32Array()   # corners, and per triangle the material
var mats := []

func mat(c, k := PLAIN, r := 0.9, m := 0.0, g := 0.0) -> void:
	col = Color(c) if c is String else c; cls = k; rough = r; metal = m; glow = g

func tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	V.append_array([T * a, T * b, T * c]); M.append(mats.size() - 1)

func _new(k := 1.0) -> void:   # each piece is a shade of its own
	var f := k * (1.0 + R.randf_range(-jit, jit)); var g := R.randf_range(-jit, jit) * 0.25
	mats.append([Color(clampf(col.r * f * (1.0 + g), 0, 1), clampf(col.g * f, 0, 1), clampf(col.b * f * (1.0 - g), 0, 1)), cls, rough, metal, glow, spin[0], spin[1]])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nu := 1, nv := 1) -> void:   # a-b-c-d counter-clockwise seen from outside
	for i in nu:
		for j in nv:
			var f := func(u: float, v: float) -> Vector3: return a.lerp(b, u).lerp(d.lerp(c, u), v)
			var p: Vector3 = f.call(i / float(nu), j / float(nv)); var q: Vector3 = f.call((i + 1.0) / nu, j / float(nv)); var r: Vector3 = f.call((i + 1.0) / nu, (j + 1.0) / nv); var s: Vector3 = f.call(i / float(nu), (j + 1.0) / nv)
			tri(p, q, r); tri(p, r, s)

## a box with softened edges. at = its centre, s = its size, bv = the bevel (0 = sharp), e = turned by (Euler radians), nu = cuts along each side
func box(at: Vector3, s: Vector3, bv := 0.03, e := Vector3.ZERO, cut := 0.0) -> void:
	_new(); var K := T; T = T * Transform3D(Basis.from_euler(e), at); var h := s * 0.5; var b := 0.0 if plain else minf(bv, minf(h.x, minf(h.y, h.z)) * 0.8)
	for ax in 3:
		var u := Vector3.ZERO; var v := Vector3.ZERO; var n := Vector3.ZERO; n[ax] = 1; u[(ax + 1) % 3] = 1; v[(ax + 2) % 3] = 1
		var hu: float = h[(ax + 1) % 3]; var hv: float = h[(ax + 2) % 3]; var hn: float = h[ax]
		for sg: float in [1.0, -1.0]:
			var U := u * (hu - b); var W := v * (hv - b); var o := n * hn * sg
			var cu := maxi(1, roundi(hu * 2.0 / cut)) if cut > 0.0 else 1; var cv := maxi(1, roundi(hv * 2.0 / cut)) if cut > 0.0 else 1
			if sg > 0: quad(o - U - W, o + U - W, o + U + W, o - U + W, cu, cv)
			else: quad(o - U + W, o + U + W, o + U - W, o - U - W, cu, cv)
			if b > 0.0:   # the bevel between this face and the next axis' face
				for sv: float in [1.0, -1.0]:
					var a0 := o + v * sv * (hv - b) * 1.0 + u * (hu - b); var c0 := n * (hn - b) * sg + v * sv * hv + u * (hu - b); var U2 := u * (hu - b) * 2.0
					if sg * sv > 0: quad(a0 - U2, a0, c0, c0 - U2)
					else: quad(c0 - U2, c0, a0, a0 - U2)
	if b > 0.0:
		for x: float in [1.0, -1.0]:
			for y: float in [1.0, -1.0]:
				for z: float in [1.0, -1.0]:
					var g := Vector3(x, y, z); var p := g * h; var i := p - g * b
					var a := Vector3(p.x, i.y, i.z); var c := Vector3(i.x, p.y, i.z); var d := Vector3(i.x, i.y, p.z)
					if x * y * z > 0: tri(a, c, d)
					else: tri(a, d, c)
	T = K

## a beam from a to b, w wide and t thick, its broad side facing up as far as it can
func beam(a: Vector3, b: Vector3, w: float, t: float, bv := 0.02, roll := 0.0) -> void:
	var d := b - a; var L := d.length(); if L < 1e-4: return
	var y := d / L; var x := y.cross(Vector3.UP) if absf(y.y) < 0.99 else Vector3.RIGHT; x = x.normalized(); var z := x.cross(y)
	var K := T; T = T * Transform3D(Basis(x, y, z).rotated(y, roll), (a + b) * 0.5); var k0 := cls
	if cls in [WOODX, WOODY, WOODZ]: cls = WOODY if absf(y.y) > 0.6 else (WOODX if absf(y.x) > absf(y.z) else WOODZ)
	box(Vector3.ZERO, Vector3(w, L, t), bv); cls = k0; T = K

## a shape turned round the y axis: rings of [y, radius]; sides, wob = how uneven, flat = its corners stay hard (sides < 9)
func turn(at: Vector3, rings: Array, sides := 12, wob := 0.0, cap := true, e := Vector3.ZERO) -> void:
	_new(); var K := T; T = T * Transform3D(Basis.from_euler(e), at); var g := []
	var k := []; for i in sides: k.append(1.0 + R.randf_range(-wob, wob))
	for r in rings:
		var l := PackedVector3Array()
		for i in sides: var a := (i + 0.5) / sides * TAU; l.append(Vector3(cos(a) * r[1] * k[i], r[0], -sin(a) * r[1] * k[i]))
		g.append(l)
	skin(g, true, cap); T = K

func tube(pts: Array, r0: float, r1: float, sides := 6) -> void:
	_new(); var g := []; var up := Vector3.RIGHT if absf((pts[-1] - pts[0]).normalized().y) > 0.9 else Vector3.UP
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var x := d.cross(up).normalized(); var z := d.cross(x); var l := PackedVector3Array(); var r := lerpf(r0, r1, i / float(pts.size() - 1))
		for k in sides: var a := k / float(sides) * TAU; l.append(pts[i] + (x * cos(a) + z * sin(a)) * r)
		g.append(l)
	skin(g, true, true)

## a skin over loops of equally many points, bottom to top, each running counter-clockwise seen from the top
func skin(g: Array, closed := true, cap := false) -> void:
	for j in g.size() - 1:
		var a: PackedVector3Array = g[j]; var b: PackedVector3Array = g[j + 1]; var n := a.size()
		for i in (n if closed else n - 1):
			var k := (i + 1) % n
			if not a[i].is_equal_approx(a[k]): tri(a[i], a[k], b[k])
			if not b[i].is_equal_approx(b[k]): tri(a[i], b[k], b[i])
	if cap:
		for e in 2:
			var l: PackedVector3Array = g[0] if e == 0 else g[-1]; var c := Vector3.ZERO; for p in l: c += p / l.size()
			if l[0].distance_to(c) < 1e-4: continue
			for i in l.size():
				if e == 0: tri(c, l[(i + 1) % l.size()], l[i])
				else: tri(c, l[i], l[(i + 1) % l.size()])

## a roof: half = its eaves' half size (x, z), y0 = eave height, y1 = ridge height, rx = the ridge's half length, sag = how hollow the slope is, lift = how far
## the corners curl up, th = thickness at the eaves, hip = how far up the gable starts (1 = a full hip)
func roof(half: Vector2, y0: float, y1: float, rx: float, sag := 0.25, lift := 0.18, th := 0.16, rows := 5, seg := 5) -> void:
	_new()
	var loop := func(t: float, drop: float) -> PackedVector3Array:   # t 0 eave .. 1 ridge
		var hx := lerpf(half.x, rx, t); var hz := lerpf(half.y, 0.02, t); var y := lerpf(y0, y1, lerpf(t, t * t, sag)) - drop; var l := PackedVector3Array()
		for s in 4:
			var c0: Vector2 = [Vector2(hx, hz), Vector2(hx, -hz), Vector2(-hx, -hz), Vector2(-hx, hz)][s]; var c1: Vector2 = [Vector2(hx, -hz), Vector2(-hx, -hz), Vector2(-hx, hz), Vector2(hx, hz)][s]
			for i in seg: var u := i / float(seg); var p := c0.lerp(c1, u); var k := absf(u * 2.0 - 1.0); l.append(Vector3(p.x, y + lift * k * k * k * (1.0 - t) * (1.0 - t), p.y))
		return l
	var g := [loop.call(0.1, th * 1.6), loop.call(0.0, th)]
	for j in rows + 1: g.append(loop.call(j / float(rows), 0.0))
	skin(g, true, false)

func ico(at: Vector3, r: Vector3, div := 2) -> void:
	_new(); var K := T; T = T.translated_local(at); for t in sphere(div): tri(t[0] * r, t[1] * r, t[2] * r)
	T = K

static func sphere(div: int) -> Array:   # triangles of unit vectors
	var f := (1.0 + sqrt(5.0)) / 2.0; var v := []
	for p in [[-1, f, 0], [1, f, 0], [-1, -f, 0], [1, -f, 0], [0, -1, f], [0, 1, f], [0, -1, -f], [0, 1, -f], [f, 0, -1], [f, 0, 1], [-f, 0, -1], [-f, 0, 1]]: v.append(Vector3(p[0], p[1], p[2]).normalized())
	var o := []
	for t in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]: o.append([v[t[0]], v[t[1]], v[t[2]]])
	for k in div:
		var q := []
		for t in o: var a: Vector3 = (t[0] + t[1]).normalized(); var b: Vector3 = (t[1] + t[2]).normalized(); var c: Vector3 = (t[2] + t[0]).normalized(); q.append_array([[t[0], a, c], [t[1], b, a], [t[2], c, b], [a, b, c]])
		o = q
	return o

## the finished mesh. rays = how finely the shade is baked (0 = none), reach = how far a wall shades, ground = the field closes it off below y = 0
func done(rays := 24, reach := 2.2, crease := CREASE, extra := Callable()) -> ArrayMesh:
	var n := V.size() / 3; var fn := PackedVector3Array(); fn.resize(n); var at := {}
	for i in n:
		fn[i] = (V[i * 3 + 2] - V[i * 3]).cross(V[i * 3 + 1] - V[i * 3])   # (Godot's front faces run clockwise; tri() is given counter-clockwise)
		fn[i] = -fn[i]
		for k in 3: var q := Vector3i((V[i * 3 + k] * 2000.0).round()); if not at.has(q): at[q] = []
		for k in 3: at[Vector3i((V[i * 3 + k] * 2000.0).round())].append(i)
	var bvh := TriangleMesh.new(); var fine := rays > 0 and bvh.create_from_faces(V); var cc := cos(deg_to_rad(crease)); var dirs := []
	for i in rays: var y := (i + 0.5) / rays; var a := i * 2.39996; var s := sqrt(1.0 - y * y); dirs.append(Vector3(cos(a) * s, y, sin(a) * s))
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var K0 := PackedFloat32Array(); var K1 := PackedFloat32Array(); var I := PackedInt32Array(); var seen := {}; var flap := false
	for i in n:
		var m: Array = mats[M[i]]; var f := fn[i].normalized(); if fn[i].length_squared() < 1e-14: continue
		for k: int in [0, 2, 1]:
			var p := V[i * 3 + k]; var q := Vector3i((p * 2000.0).round()); var nn := Vector3.ZERO
			for j: int in at[q]:
				if M[j] == M[i] and fn[j].normalized().dot(f) > cc: nn += fn[j]
			nn = nn.normalized(); var key := [q, Vector3i((nn * 50.0).round()), M[i]]
			if not seen.has(key):
				seen[key] = P.size(); var ao := 1.0
				if fine:
					var bs := Basis(Quaternion(Vector3.UP, nn)) if nn.y > -0.999 else Basis(Vector3.RIGHT, PI); var hit := 0.0; var tot := 0.0; var o := p + nn * 0.02 + (f * 0.01)
					for d: Vector3 in dirs:
						var w := d.y; var r := bs * d; tot += w
						if r.y < 0.0 and o.y > 0.0 and -o.y / r.y < reach: hit += w * (0.55 - 0.55 * (-o.y / r.y) / reach)
						var h := bvh.intersect_segment(o, o + r * reach)
						if not h.is_empty(): hit += w * (1.0 - o.distance_to(h.position) / reach) * 0.95
					ao = clampf(1.0 - hit / tot * 1.15, 0.12, 1.0)
				P.append(p); N.append(nn); C.append(Color(m[0], ao)); U.append(Vector2(m[2], m[3])); U2.append(Vector2(m[4], 100.0 + m[1] * 64.0 + 63.0))
				for j in 4: K0.append(m[5][j]); K1.append(m[6][j])
				if m[5] != Vector4.ZERO: flap = true
			I.append(seen[key])
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_INDEX] = I
	if flap: a[Mesh.ARRAY_CUSTOM0] = K0; a[Mesh.ARRAY_CUSTOM1] = K1
	if extra.is_valid(): extra.call(a)
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, ((Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)) if flap else 0)
	return me
