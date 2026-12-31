class_name KsFooting
extends RefCounted
## The dry-stone terraces that houses and ruins stand on: level on top, down into the ground on every side, wider toward the foot. One mesh per kind
## (tools/world/scenery.gd, _base_*) in a MultiMesh; ks_footing.gdshader pulls its four corners down to the land by the instance's custom data.
## A placed building is [x, y, z, turn, scale, d0, d1, d2, d3]: d = how far below its top the terrace's corners reach, in its own metres, in the order
## (+x +z), (-x +z), (+x -z), (-x -z). tools/world/site_buildings.gd writes them into world.json; fit() works them out for what is placed at load.

const HALF := {"house": Vector2(2.6, 2.32), "ruinhouse": Vector2(2.46, 1.91), "ruinwall": Vector2(3.13, 0.5), "hut": Vector2(1.6, 1.25)}   # of the terrace's top (a hut stands on stilts)
const TOP := 0.24     # the terrace's top over the building's origin...
const PROUD := 0.13   # ...and over the highest ground under it
const SINK := 0.4     # how deep the foot goes into the ground
const SHADER := preload("res://shaders/world/ks_footing.gdshader")

## how far the wall has stepped out d metres down (the shader's `out_at`: change both)
static func batter(d: float) -> float: return 0.13 * d + 0.035 * d * d

static func has(kind: String) -> bool: return kind in ["house", "ruinhouse", "ruinwall"]

## sets a building's height and its terrace's corners. ground.call(x, z) -> Vector2(lowest, highest) of the land there. Returns the tallest side, unscaled
static func fit(kind: String, t: Array, ground: Callable) -> float:
	var H: Vector2 = HALF[kind]; var s: float = t[4]; var c := cos(float(t[3])); var n := sin(float(t[3])); var hi := -INF
	for i in 7:
		for j in 5:
			var a := (i / 3.0 - 1.0) * H.x * s; var b := (j / 2.0 - 1.0) * H.y * s; hi = maxf(hi, ground.call(t[0] + a * c + b * n, t[2] - a * n + b * c).y)
	var y := hi + (PROUD - TOP) * s; var top := hi + PROUD * s; var d := [0.0, 0.0, 0.0, 0.0]; var o := [0.0, 0.0, 0.0, 0.0]
	for k in 3:   # the deeper, the wider, and so again a little deeper
		for q in 4:
			var a: float = (1.0 if q % 2 == 0 else -1.0) * (H.x + o[q]) * s; var b: float = (1.0 if q < 2 else -1.0) * (H.y + o[q]) * s
			d[q] = maxf(PROUD, (top - ground.call(t[0] + a * c + b * n, t[2] - a * n + b * c).x) / s); o[q] = batter(d[q])
	var short := 0.0; var tall := 0.0   # between the corners the land may lie lower than the line from one to the next
	for q in 4:
		var e: Array = [[0, 1], [1, 3], [3, 2], [2, 0]][q]
		for i in 9:
			var u := i / 8.0; var dd := lerpf(d[e[0]], d[e[1]], u); var w := batter(dd)
			var p0 := Vector2(1 if e[0] % 2 == 0 else -1, 1 if e[0] < 2 else -1); var p1 := Vector2(1 if e[1] % 2 == 0 else -1, 1 if e[1] < 2 else -1); var p := p0.lerp(p1, u) * (H + Vector2(w, w)) * s
			var g: float = (top - ground.call(t[0] + p.x * c + p.y * n, t[2] - p.x * n + p.y * c).x) / s; short = maxf(short, g - dd); tall = maxf(tall, g)
	t[1] = snappedf(y, 0.001); t.resize(9)
	for q in 4: t[5 + q] = snappedf(d[q] + short + SINK / s, 0.001)
	return tall

## [centre x, centre z, half width, half depth] in the building's own metres of what stands in the captain's way at the terrace's foot
static func block(kind: String, t: Array) -> Array:
	var H: Vector2 = HALF[kind]; var w := []; for q in 4: w.append(batter(maxf(0.0, t[5 + q] - SINK / t[4])) * 0.8)
	var xp := H.x + maxf(w[0], w[2]); var xm := H.x + maxf(w[1], w[3]); var zp := H.y + maxf(w[0], w[1]); var zm := H.y + maxf(w[2], w[3])
	return [(xp - xm) * 0.5, (zp - zm) * 0.5, (xp + xm) * 0.5, (zp + zm) * 0.5]
