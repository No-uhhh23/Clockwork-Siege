class_name KsSolids
extends RefCounted
## What stands in the captain's way in a realm: boulders, tree trunks, basalt, lanterns, houses and ruins, read off the realm's
## props (World.map.props), in a 6 m grid (a query looks at a handful). Foes and troops never meet these: Nav and Units keep them off rocks and groves
## as a whole, and no road passes within a metre of one (checked for all 12 realms).
## [x, z, half width, half depth (0 = round), cos, sin, foot height, top height, dome (a boulder he can stand on), outer radius]
## A boulder, a stand of basalt and an ember stone have three more: its outline on the land (world x and z, convex), its KsRockShape, and its place as drawn [x, y, z, turn, scale]

const CELL := 6.0
const SLIM := 0.45      # m: a trunk thinner than this meets only the middle of a wide body...
const SLIM_BODY := 0.6  # ...this much of it
const REACH := 170.0   # he turns back at World.PLAY.roam (160)
## per prop kind, in metres at scale 1, as agreed with the models' side (scripts/world props are built to fit inside these): a round
## one's radius and height, a box's half width, half depth and height (turned by rotY)
const ROUND := {"pine": [0.27, 4.4], "snowpine": [0.2, 5.9], "sakura": [0.26, 4.8], "maple": [0.25, 4.5], "ginkgo": [0.22, 6.1], "deadtree": [0.22, 3.6],
	"burnt": [0.24, 3.2], "jtree": [0.4, 9.1], "palm": [0.21, 6.0], "bamboo": [0.7, 7.1], "basalt": [1.0, 3.3], "lantern": [0.45, 2.5], "ember": [0.7, 0.6], "well": [1.05, 0.9]}
const BOX := {"house": [2.6, 2.1, 3.8], "hut": [1.9, 1.5, 4.0], "ruinhouse": [2.5, 1.9, 3.4], "ruinwall": [3.0, 0.35, 3.3],
	"wreck": [3.4, 1.3, 3.0], "cart": [1.3, 0.8, 1.0], "jizo": [1.1, 0.3, 1.1], "hayrack": [2.6, 0.5, 1.7], "woodpile": [1.5, 0.6, 1.4]}   # (World.country)
const ROCK_R := 0.9    # (a boulder without a mesh of its own is a plain round: against World.rock_solids' radius and top)
const ROCK_H := 0.8
const NOOK := 0.15     # m: the most he is moved along a nook in one push (further he popped through a gap just too narrow for him)
const ON_ROCK := 0.5   # of its height: with his feet over this he is up on a boulder, else beside it

var trunks := 0
var _g := {}

func build(W: Node) -> void:
	var drawn := []
	for p in W.map.props:
		if not p.kind in ["rock", "basalt", "ember"]: continue
		var M: Array = W._prop_meshes(p, false); var pts: Array = p.pts
		if p.far: pts = pts.filter(W._in_reach)   # (each place has the same one of the kind's shapes as World._build_props gives it)
		for i in (pts.size() if M.size() else 0):
			var t: Array = pts[i]
			if Vector2(t[0], t[2]).length() <= REACH and _stone(W, t, M[i % M.size()], p.kind != "basalt"): drawn.append(Vector2(t[0], t[2]))
	for s in W.rock_solids:
		if drawn.any(func(q): return q.distance_squared_to(Vector2(s[0], s[1])) < 0.25): continue
		var r: float = s[2] * ROCK_R
		_add([s[0], s[1], r, 0.0, 1.0, 0.0, W.height(s[0], s[1]), s[3] * ROCK_H, true, r])
	for p in W.map.props + W.country:
		if p.kind == "torii":   # two posts to walk between
			for t in p.pts: for sg: float in [-2.2, 2.2]: _add([t[0] + cos(float(t[3])) * sg * t[4], t[2] - sin(float(t[3])) * sg * t[4], 0.32 * t[4], 0.0, 1.0, 0.0, t[1], 4.0 * t[4], false, 0.32 * t[4]])
		var k: String = p.kind
		var R: Variant = ROUND.get(k); var B: Variant = BOX.get(k)
		if R == null and B == null: continue
		for t in p.pts:
			if Vector2(t[0], t[2]).length() > REACH or k in ["basalt", "ember"] and drawn.has(Vector2(t[0], t[2])): continue
			var sc: float = t[4]
			if R: _add([t[0], t[2], R[0] * sc, 0.0, 1.0, 0.0, t[1], R[1] * sc, k == "ember", R[0] * sc]); trunks += 1
			elif KsFooting.has(k) and t.size() > 8:   # with the terrace it stands on, which is wider where the land falls away
				var q := KsFooting.block(k, t); var c := cos(float(t[3])); var s := sin(float(t[3])); var hx := maxf(q[2], B[0]) * sc; var hz := maxf(q[3], B[1]) * sc
				_add([t[0] + (q[0] * c + q[1] * s) * sc, t[2] + (q[1] * c - q[0] * s) * sc, hx, hz, c, s, t[1], B[2] * sc, false, Vector2(hx, hz).length()])
			else: _add([t[0], t[2], B[0] * sc, B[1] * sc, cos(float(t[3])), sin(float(t[3])), t[1], B[2] * sc, false, Vector2(B[0], B[1]).length() * sc])

## a boulder, a stand of basalt or an ember stone is as solid as it is drawn: a round of the map's radius let him stand up to a metre inside the long ones (Noah, Dec 31)
func _stone(W: Node, t: Array, m: Mesh, stand: bool) -> bool:
	var S := KsRockShape.of(m); var at := Vector2(t[0], t[2])
	var P := S.outline(Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * t[4]), Vector3(t[0], t[1], t[2])), W.height)
	if P.size() < 3: return false
	var r := 0.0
	for p in P: r = maxf(r, p.distance_to(at))
	var y: float = W.height(t[0], t[2]); _add([t[0], t[2], r, 0.0, 1.0, 0.0, y, t[1] + S.high * t[4] - y, stand, r, P, S, t])
	return true

## from a boulder's outline to p: [how far outside (under 0: inside), the way out]
static func _off(P: PackedVector2Array, p: Vector2) -> Array:
	var best := INF; var way := Vector2.ZERO; var inside := true; var a := P[-1]; var edge := Vector2.ZERO
	for b in P:
		if (b - a).cross(p - a) < 0.0: inside = false
		var c := Geometry2D.get_closest_point_to_segment(p, a, b); var l := c.distance_squared_to(p)
		if l < best:
			best = l; way = p - c if l > 1e-6 else Vector2.ZERO
			if l <= 1e-6: edge = (b - a).orthogonal().normalized()   # (on the line itself)
		a = b
	best = sqrt(best)
	if way == Vector2.ZERO: return [0.0, edge]
	return [-best, -way.normalized()] if inside else [best, way.normalized()]

func _add(o: Array) -> void:
	var r: float = o[9] + 1.5   # (the widest body that asks)
	for i in range(floori((o[0] - r) / CELL), floori((o[0] + r) / CELL) + 1):
		for j in range(floori((o[1] - r) / CELL), floori((o[1] + r) / CELL) + 1):
			var k := Vector2i(i, j)
			if not _g.has(k): _g[k] = []
			_g[k].append(o)

## out of the way: a tree that has been felled (KsFell)
func take(o: Array) -> void:
	for k in _g: _g[k].erase(o)

func near(x: float, z: float) -> Array: return _g.get(Vector2i(floori(x / CELL), floori(z / CELL)), [])

## p outside of o for a body of radius rad with its feet at y (p itself: it does not touch it)
func _out(o: Array, p: Vector2, rad: float, y: float) -> Vector2:
	if y > o[6] + o[7] * ((ON_ROCK if o.size() > 10 else 0.55) if o[8] else 0.95): return p   # over it (or up on the boulder)
	var d := p - Vector2(o[0], o[1])
	if o.size() > 10:
		if d.length() >= o[2] + rad: return p
		var q := _off(o[10], p)
		return p + q[1] * (rad - q[0]) if q[0] < rad else p
	if o[3] == 0.0:
		var r: float = o[2] + (minf(rad, SLIM_BODY) if o[2] < SLIM else rad); var l := d.length()   # (an automaton shoulders between tree trunks: by its full width it wedged fast in a grove)
		return p + (d / l if l > 0.001 else Vector2(1, 0)) * (r - l) if l < r else p
	var c: float = o[4]; var s: float = o[5]
	var a := d.x * c - d.y * s; var b := d.x * s + d.y * c   # into its own frame
	var qa := clampf(a, -o[2], o[2]); var qb := clampf(b, -o[3], o[3])
	var na := a - qa; var nb := b - qb; var l2 := sqrt(na * na + nb * nb)
	if l2 >= rad: return p
	if l2 > 0.001: na = qa + na / l2 * rad; nb = qb + nb / l2 * rad   # out over the nearest face or round the corner
	elif o[2] - absf(a) < o[3] - absf(b): na = signf(a) * (o[2] + rad); nb = b
	else: na = a; nb = signf(b) * (o[3] + rad)
	return Vector2(o[0] + na * c + nb * s, o[1] - na * s + nb * c)

## the push that takes a body (radius rad, feet at y) out of everything it stands in. Where there is no room at all it can be nothing: ask deep()
func push(x: float, z: float, rad: float, y: float) -> Vector2:
	var p := Vector2(x, z); var N := near(x, z); var left := NOOK
	for turn in 4:   # (out of one may be into the next: boulders and trees stand close)
		var was := p; var hits := 0; var n0 := Vector2.ZERO; var c0 := 0.0; var n1 := Vector2.ZERO; var c1 := 0.0
		for o in N:
			var q := _out(o, p, rad, y)
			if q == p: continue
			hits += 1; n0 = n1; c0 = c1; n1 = (q - p).normalized(); c1 = n1.dot(q); p = q
		if hits > 1 and n0.dot(p) < c0 - 0.002 and absf(n0.cross(n1)) > 0.05:   # a nook between two: to where both let him stand, else each pushed him a little into the other
			var at := Vector2(c0 * n1.y - c1 * n0.y, c1 * n0.x - c0 * n1.x) / n0.cross(n1); var v := (at - p).limit_length(left); p += v; left -= v.length()
		if hits < 2 and turn == 0 or p.distance_squared_to(was) < 1e-6: break
	return p - Vector2(x, z)

## how deep a body stands in the one it is deepest in (0: it is free)
func deep(x: float, z: float, rad: float, y: float) -> float:
	var p := Vector2(x, z); var most := 0.0
	for o in near(x, z): most = maxf(most, p.distance_to(_out(o, p, rad, y)))
	return most

## the top of a boulder under his feet (-INF: none, or he is beside it)
func top_at(x: float, z: float, y: float) -> float:
	var best := -INF
	for o in near(x, z):
		if not o[8] or y < o[6] + o[7] * (ON_ROCK - 0.05): continue
		if o.size() > 10:
			var t: Array = o[12]; var d: Vector2 = Vector2(x - o[0], z - o[1]).rotated(t[3]) / t[4]
			var h: float = o[11].at(d.x, d.y)
			if h > 0.0: best = maxf(best, t[1] + h * t[4])
			continue
		var q: float = Vector2(x - o[0], z - o[1]).length() / o[2]
		if q < 1.0: best = maxf(best, o[6] + o[7] * sqrt(1.0 - q * q))
	return best

## how far back from (x, z) along the ground direction (dx, dz) the camera can go: rise = its height over y0 at each metre back
func cam_back(x: float, y0: float, z: float, dx: float, dz: float, back: float, rise: float) -> float:
	var k := 0.2
	while k <= back:
		var px := x + dx * k; var pz := z + dz * k; var py := y0 + rise * k
		for o in near(px, pz):
			if o[7] < 1.5 or o[2] < 0.5 or py > o[6] + o[7] + 0.3: continue   # (trees fade out of the way by themselves)
			var d := Vector2(px - o[0], pz - o[1])
			var ins: bool; var m := 0.22 if k < 1.4 else 0.35   # (his back to a wall: the eye fits between; it used to stand inside the house)
			if o.size() > 10: ins = d.length() < o[2] + m and _off(o[10], Vector2(px, pz))[0] < m
			elif o[3] == 0.0: ins = d.length() < o[2] + m
			else: ins = absf(d.x * o[4] - d.y * o[5]) < o[2] + m and absf(d.x * o[5] + d.y * o[4]) < o[3] + m
			if ins: return maxf(0.12, k - (0.2 if k < 1.4 else 0.4))
		k += 0.2
	return back
