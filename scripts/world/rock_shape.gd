class_name KsRockShape
extends RefCounted
## The shape of a boulder as it is drawn, for KsSolids: how high its stone stands over each point of its plan, and the outline it stands on the land with.
## Read off the mesh itself once per mesh (a few ms, while the realm loads), so that a rebuilt rock is right by itself.

const N := 33          # samples across the plan...
const HALF := 1.7      # ...from -HALF to HALF at scale 1
const CLOSE := 2       # samples: a crack narrower than about twice this is stepped over, he does not fall into the split boulder's
const LOW := 0.12      # m over the land: what reaches out lower than this he steps over
static var _seen := {}   # mesh path -> shape

var top := PackedFloat32Array()   # N x N heights at scale 1 (-9: no stone)
var high := 0.0
var _v := PackedVector3Array()      # its corners, and the edges between them
var _edges := PackedInt32Array()

static func of(m: Mesh) -> KsRockShape:
	var k: Variant = m.resource_path if m.resource_path != "" else m.get_instance_id()
	if not _seen.has(k): _seen[k] = KsRockShape.new(); _seen[k]._read(m)
	return _seen[k]

func _read(m: Mesh) -> void:
	var F := m.get_faces(); var raw := PackedFloat32Array(); raw.resize(N * N); raw.fill(-9.0); var st := HALF * 2.0 / (N - 1)
	var id := {}
	for i in range(0, F.size(), 3):
		var a := F[i]; var b := F[i + 1]; var c := F[i + 2]
		var n := []
		for p: Vector3 in [a, b, c]:
			if not id.has(p): id[p] = _v.size(); _v.append(p)
			n.append(id[p])
		for k in 3: if n[k] < n[(k + 1) % 3]: _edges.append(n[k]); _edges.append(n[(k + 1) % 3])   # (the triangle beside it has it the other way round)
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(den) < 1e-9: continue
		for ix in range(maxi(0, ceili((minf(a.x, minf(b.x, c.x)) + HALF) / st)), mini(N - 1, floori((maxf(a.x, maxf(b.x, c.x)) + HALF) / st)) + 1):
			for iz in range(maxi(0, ceili((minf(a.z, minf(b.z, c.z)) + HALF) / st)), mini(N - 1, floori((maxf(a.z, maxf(b.z, c.z)) + HALF) / st)) + 1):
				var x := ix * st - HALF; var z := iz * st - HALF
				var u := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / den; var v := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / den
				if u < -1e-4 or v < -1e-4 or u + v > 1.0001: continue
				var k := iz * N + ix; raw[k] = maxf(raw[k], u * a.y + v * b.y + (1.0 - u - v) * c.y)
	for h in raw: high = maxf(high, h)
	top = _sweep(_sweep(raw, true), false)   # grown, then shrunk again: only cracks and notches are filled

func _sweep(s: PackedFloat32Array, up: bool) -> PackedFloat32Array:
	for axis in 2:
		var o := s.duplicate()
		for j in N:
			for i in N:
				var h := s[j * N + i if axis == 0 else i * N + j]
				for q in range(maxi(0, i - CLOSE), mini(N - 1, i + CLOSE) + 1):
					var g := s[j * N + q if axis == 0 else q * N + j]; h = maxf(h, g) if up else minf(h, g)
				o[j * N + i if axis == 0 else i * N + j] = h
		s = o
	return s

## the stone's height over (x, z) in its own frame at scale 1, -9 where there is none
func at(x: float, z: float) -> float:
	var u := (x + HALF) / (HALF * 2.0) * (N - 1); var v := (z + HALF) / (HALF * 2.0) * (N - 1)
	if u < 0.0 or v < 0.0 or u >= N - 1 or v >= N - 1: return -9.0
	var i := int(u); var j := int(v); var k := j * N + i; var a := top[k]; var b := top[k + 1]; var c := top[k + N]; var d := top[k + N + 1]
	if minf(minf(a, b), minf(c, d)) < -5.0: return [a, b, c, d][int(u - i > 0.5) + 2 * int(v - j > 0.5)]   # at the rim: the nearest sample
	return lerpf(lerpf(a, b, u - i), lerpf(c, d, u - i), v - j)

## the outline (convex, in the world's x and z, without its last point twice) of all its stone that stands LOW or more over the land at T
func outline(T: Transform3D, land: Callable) -> PackedVector2Array:
	var P := PackedVector2Array(); var V := T * _v; var H := PackedFloat32Array(); H.resize(V.size())
	for i in V.size():
		H[i] = V[i].y - land.call(V[i].x, V[i].z) - LOW
		if H[i] >= 0.0: P.append(Vector2(V[i].x, V[i].z))
	for i in range(0, _edges.size(), 2):
		var a := _edges[i]; var b := _edges[i + 1]
		if H[a] * H[b] < 0.0: var m := V[a].lerp(V[b], H[a] / (H[a] - H[b])); P.append(Vector2(m.x, m.z))
	if P.size() < 3: return PackedVector2Array()
	var C := Geometry2D.convex_hull(P); C.remove_at(C.size() - 1)
	# a side shorter than a few cm is of no use to anybody
	var out := PackedVector2Array()
	for p in C: if out.is_empty() or out[-1].distance_to(p) > 0.05: out.append(p)
	return out
