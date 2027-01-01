class_name GamePath
extends RefCounted
## A foe's route (V6.2 GamePath, game.js 8110-8170): a Catmull-Rom curve through traced points, sampled every STEP m with
## tangents. Foes walk it by distance s and a lateral lane offset. World (makePaths) fills ext_s, ground, lift, cap, y, spawn, gi
## after construction; a bare path (stub routes) has ground = false, so heights come from y[] (filled with 0 unless set).

var idx := 0
var STEP := 0.25
var n := 2
var L := 0.0
var x := PackedFloat32Array()
var z := PackedFloat32Array()
var y := PackedFloat32Array()
var tx := PackedFloat32Array()
var tz := PackedFloat32Array()
var lift := PackedByteArray()      # 1 = on a bridge deck (height from y[])
var cap := PackedFloat32Array()    # lane half-width cap per sample (empty = uncapped)
var ground := false                # heights follow the terrain under each lane
var ext_s := 0.0                   # where the column crosses the banner line (the field begins)
var spawn := 0
var gi := 0

## Output of at(): reuse one per caller.
class Out:
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var tx := 0.0
	var tz := 1.0
	var lift := 0

func _init(pts: PackedVector2Array = PackedVector2Array(), p_idx := 0) -> void:
	idx = p_idx
	if pts.size() < 2:
		return
	var poly := catmull_rom(pts, 0.25)
	var cum := PackedFloat32Array([0.0])
	for i in range(1, poly.size()):
		cum.append(cum[i - 1] + poly[i].distance_to(poly[i - 1]))
	var tot := cum[cum.size() - 1]
	n = maxi(2, int(floor(tot / STEP)) + 1)
	L = (n - 1) * STEP
	x.resize(n); z.resize(n); y.resize(n); tx.resize(n); tz.resize(n)
	var j := 0
	for i in n:
		var s := i * STEP
		while j < cum.size() - 2 and cum[j + 1] < s:
			j += 1
		var f := (s - cum[j]) / maxf(1e-6, cum[j + 1] - cum[j])
		x[i] = lerpf(poly[j].x, poly[j + 1].x, f)
		z[i] = lerpf(poly[j].y, poly[j + 1].y, f)
	for i in n:
		var a := maxi(0, i - 2)
		var b := mini(n - 1, i + 2)
		var dx := x[b] - x[a]
		var dz := z[b] - z[a]
		var l := sqrt(dx * dx + dz * dz)
		if l == 0.0: l = 1.0
		tx[i] = dx / l; tz[i] = dz / l
	_ease(); _ease()

const EASE := 6   # samples (1.5 m) to each side
## The road's middle may turn on a spot, but those who walk beside it swing round its corner: with the bare direction a boar on the outside
## covered 4 to 5 m for each one of road, 1.8 m in one step (Jan 1, 2027). At both ends the direction stays what it is.
func _ease() -> void:
	var ax := PackedFloat32Array([0.0]); var az := PackedFloat32Array([0.0])   # running sums
	for i in n: ax.append(ax[i] + tx[i]); az.append(az[i] + tz[i])
	for i in n:
		var w := mini(EASE, mini(i, n - 1 - i)); var d := Vector2(ax[i + w + 1] - ax[i - w], az[i + w + 1] - az[i - w])
		if d.length_squared() > 1e-6: d = d.normalized(); tx[i] = d.x; tz[i] = d.y

## Centripetal Catmull-Rom through P (V6.2 catmullRom), spacing ~`step` m between output points.
static func catmull_rom(P: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if P.size() < 3:
		return P
	var pts := PackedVector2Array()
	pts.append(P[0] * 2.0 - P[1])
	pts.append_array(P)
	pts.append(P[P.size() - 1] * 2.0 - P[P.size() - 2])
	for i in range(1, pts.size() - 2):
		var p0 := pts[i - 1]; var p1 := pts[i]; var p2 := pts[i + 1]; var p3 := pts[i + 2]
		var t0 := 0.0
		var t1 := t0 + maxf(1e-4, pow(p0.distance_to(p1), 0.5))
		var t2 := t1 + maxf(1e-4, pow(p1.distance_to(p2), 0.5))
		var t3 := t2 + maxf(1e-4, pow(p2.distance_to(p3), 0.5))
		var seg := maxi(2, int(ceil(maxf(1e-4, p1.distance_to(p2)) / step * 1.5)))
		for k in seg:
			var t := t1 + (t2 - t1) * k / float(seg)
			var A1 := (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
			var A2 := (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
			var A3 := (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
			var B1 := (t2 - t) / (t2 - t0) * A1 + (t - t0) / (t2 - t0) * A2
			var B2 := (t3 - t) / (t3 - t1) * A2 + (t - t1) / (t3 - t1) * A3
			out.append((t2 - t) / (t2 - t1) * B1 + (t - t1) / (t2 - t1) * B2)
	out.append(P[P.size() - 1])
	return out

## Position at distance s with lateral offset lat (V6.2 at()).
func at(s: float, lat: float, o: Out) -> Out:
	if s > L:
		# through a breach, on toward the keep
		at(L, lat, o)
		var d := s - L
		o.x += o.tx * d; o.z += o.tz * d
		o.y = FoeMath.height(o.x, o.z); o.lift = 0
		return o
	var f := clampf(s, 0.0, L) / STEP
	var i := mini(n - 2, int(f))
	var t := f - i
	if cap.size() == n:
		var c := cap[i] + (cap[i + 1] - cap[i]) * t
		lat = clampf(lat, -c, c)
	var ttx := lerpf(tx[i], tx[i + 1], t)
	var ttz := lerpf(tz[i], tz[i + 1], t)
	o.x = lerpf(x[i], x[i + 1], t) - ttz * lat
	o.z = lerpf(z[i], z[i + 1], t) + ttx * lat
	var lifted := 0
	if lift.size() == n:
		lifted = lift[i if t < 0.5 else i + 1]
	o.y = FoeMath.height(o.x, o.z) if (ground and lifted == 0) else lerpf(y[i], y[i + 1], t)
	o.tx = ttx; o.tz = ttz; o.lift = lifted
	return o

## at() without the height (o.y stays as it was): for callers that only steer
func at_flat(s: float, lat: float, o: Out) -> Out:
	var f := clampf(s, 0.0, L) / STEP
	var i := mini(n - 2, int(f))
	var t := f - i
	if cap.size() == n:
		var c := cap[i] + (cap[i + 1] - cap[i]) * t
		lat = clampf(lat, -c, c)
	var ttx := lerpf(tx[i], tx[i + 1], t)
	var ttz := lerpf(tz[i], tz[i + 1], t)
	o.x = lerpf(x[i], x[i + 1], t) - ttz * lat
	o.z = lerpf(z[i], z[i + 1], t) + ttx * lat
	o.tx = ttx; o.tz = ttz
	if s > L: o.x += ttx * (s - L); o.z += ttz * (s - L)
	return o

## Nearest sample to a point: {i, s, d}.
func nearest(px: float, pz: float) -> Dictionary:
	var best := 1e18
	var bi := 0
	for i in range(0, n, 8):
		var d := (x[i] - px) ** 2 + (z[i] - pz) ** 2
		if d < best: best = d; bi = i
	for i in range(maxi(0, bi - 10), mini(n - 1, bi + 10) + 1):
		var d := (x[i] - px) ** 2 + (z[i] - pz) ** 2
		if d < best: best = d; bi = i
	return {"i": bi, "s": bi * STEP, "d": sqrt(best)}
