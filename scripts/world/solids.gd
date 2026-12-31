class_name KsSolids
extends RefCounted
## What stands in the captain's way in a realm: boulders, tree trunks, basalt, lanterns, houses and ruins, read off the realm's
## props (World.map.props), in a 6 m grid (a query looks at a handful). Foes and troops never meet these: Nav and Units keep them off rocks and groves
## as a whole, and no road passes within a metre of one (checked for all 12 realms).
## [x, z, half width, half depth (0 = round), cos, sin, foot height, top height, dome (a boulder he can stand on), outer radius]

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
const ROCK_R := 0.9    # a boulder's drawn foot against World.rock_solids' radius
const ROCK_H := 0.8

var trunks := 0
var _g := {}

func build(W: Node) -> void:
	for s in W.rock_solids:
		var r: float = s[2] * ROCK_R
		_add([s[0], s[1], r, 0.0, 1.0, 0.0, W.height(s[0], s[1]), s[3] * ROCK_H, true, r])
	for p in W.map.props + W.country:
		if p.kind == "torii":   # two posts to walk between
			for t in p.pts: for sg: float in [-2.2, 2.2]: _add([t[0] + cos(float(t[3])) * sg * t[4], t[2] - sin(float(t[3])) * sg * t[4], 0.32 * t[4], 0.0, 1.0, 0.0, t[1], 4.0 * t[4], false, 0.32 * t[4]])
		var k: String = p.kind
		var R: Variant = ROUND.get(k); var B: Variant = BOX.get(k)
		if R == null and B == null: continue
		for t in p.pts:
			if Vector2(t[0], t[2]).length() > REACH: continue
			var sc: float = t[4]
			if R: _add([t[0], t[2], R[0] * sc, 0.0, 1.0, 0.0, t[1], R[1] * sc, k == "ember", R[0] * sc]); trunks += 1
			elif KsFooting.has(k) and t.size() > 8:   # with the terrace it stands on, which is wider where the land falls away
				var q := KsFooting.block(k, t); var c := cos(float(t[3])); var s := sin(float(t[3])); var hx := maxf(q[2], B[0]) * sc; var hz := maxf(q[3], B[1]) * sc
				_add([t[0] + (q[0] * c + q[1] * s) * sc, t[2] + (q[1] * c - q[0] * s) * sc, hx, hz, c, s, t[1], B[2] * sc, false, Vector2(hx, hz).length()])
			else: _add([t[0], t[2], B[0] * sc, B[1] * sc, cos(float(t[3])), sin(float(t[3])), t[1], B[2] * sc, false, Vector2(B[0], B[1]).length() * sc])

func _add(o: Array) -> void:
	var r: float = o[9] + 1.5   # (the widest body that asks)
	for i in range(floori((o[0] - r) / CELL), floori((o[0] + r) / CELL) + 1):
		for j in range(floori((o[1] - r) / CELL), floori((o[1] + r) / CELL) + 1):
			var k := Vector2i(i, j)
			if not _g.has(k): _g[k] = []
			_g[k].append(o)

func near(x: float, z: float) -> Array: return _g.get(Vector2i(floori(x / CELL), floori(z / CELL)), [])

## the push that takes a body (radius rad, feet at y) out of everything it stands in
func push(x: float, z: float, rad: float, y: float) -> Vector2:
	var p := Vector2(x, z)
	for o in near(x, z):
		if y > o[6] + o[7] * (0.55 if o[8] else 0.95): continue   # over it (or up on the boulder)
		var d := p - Vector2(o[0], o[1])
		if o[3] == 0.0:
			var r: float = o[2] + (minf(rad, SLIM_BODY) if o[2] < SLIM else rad); var l := d.length()   # (an automaton shoulders between tree trunks: by its full width it wedged fast in a grove)
			if l < r: p += (d / l if l > 0.001 else Vector2(1, 0)) * (r - l)
			continue
		var c: float = o[4]; var s: float = o[5]
		var a := d.x * c - d.y * s; var b := d.x * s + d.y * c   # into its own frame
		var qa := clampf(a, -o[2], o[2]); var qb := clampf(b, -o[3], o[3])
		var na := a - qa; var nb := b - qb; var l2 := sqrt(na * na + nb * nb)
		if l2 >= rad: continue
		if l2 > 0.001: na = qa + na / l2 * rad; nb = qb + nb / l2 * rad   # out over the nearest face or round the corner
		elif o[2] - absf(a) < o[3] - absf(b): na = signf(a) * (o[2] + rad); nb = b
		else: na = a; nb = signf(b) * (o[3] + rad)
		p = Vector2(o[0] + na * c + nb * s, o[1] - na * s + nb * c)
	return p - Vector2(x, z)

## the top of a boulder under his feet (-INF: none, or he is beside it)
func top_at(x: float, z: float, y: float) -> float:
	var best := -INF
	for o in near(x, z):
		if not o[8] or y < o[6] + o[7] * 0.5: continue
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
			if o[3] == 0.0: ins = d.length() < o[2] + m
			else: ins = absf(d.x * o[4] - d.y * o[5]) < o[2] + m and absf(d.x * o[5] + d.y * o[4]) < o[3] + m
			if ins: return maxf(0.12, k - (0.2 if k < 1.4 else 0.4))
		k += 0.2
	return back
