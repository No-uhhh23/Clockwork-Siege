extends SceneTree
## Grows the trees and plants of every realm: assets/world/props/<region>/<kind>_<variant>[@far].res (ArrayMesh), drawn by shaders/world/ks_flora.gdshader.
##   godot --headless --path . --script tools/world/flora.gd -- [--only=sakura,pine] [--region=spring]
## A crown is a soft dark core wrapped in leaf cards (assets/world/flora/leaves.png) that turn to the camera and take the light of the round crown,
## not of the flat card: full and soft from every side for ~1-2k triangles. Stems are real tubes with bark.
## Vertex layout: COLOR = sRGB colour, a = baked shade. NORMAL = the light's normal. UV = atlas / bark. UV2 = a card's corner (model units), 0 on solids.
##   CUSTOM0 = (what: 0 bark, 1 card that faces the camera, 2 leaf shape as modelled, 3 smooth core), phase 0..1, how far it sways, glow)

const VARIANTS := {"sakura": 3, "pine": 3, "maple": 3, "ginkgo": 2, "bamboo": 2, "jtree": 3, "palm": 2, "fern": 2, "snowpine": 3, "deadtree": 3, "burnt": 2, "shrub": 3, "grass": 3, "reed": 2, "lily": 2}
const REGIONS := {
	"spring": ["sakura", "pine", "bamboo", "shrub", "grass", "reed", "lily"], "autumn": ["maple", "ginkgo", "pine", "shrub", "grass", "reed"],
	"jungle": ["jtree", "palm", "fern", "bamboo", "grass", "reed", "lily"], "winter": ["snowpine", "deadtree", "grass", "reed"],
	"ruins": ["pine", "deadtree", "shrub", "grass", "reed", "lily"], "volcano": ["burnt", "grass"],
}
enum { BLOSSOM, NEEDLE, MAPLE, GINKGO, BROAD, BAMBOO, FROND, BLADES, PLUME }

var R := RandomNumberGenerator.new()
var P: PackedVector3Array; var N: PackedVector3Array; var C: PackedColorArray; var U: PackedVector2Array; var U2: PackedVector2Array; var K: PackedFloat32Array; var I: PackedInt32Array
var reg := ""; var far := false; var vr := 0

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
				for f in ([false] if k in ["grass", "shrub", "reed", "lily"] or (k == "bamboo" and r == "spring") else [false, true]):
					R.seed = hash(k) + v * 101; far = f; vr = v
					_clear(); call("_" + k); _save("res://assets/world/props/%s/%s_%d%s.res" % [r, k, v, "@far" if f else ""])
					line += "  %d%s:%d" % [v, "f" if f else "", I.size() / 3]
			print(line)
	quit()

func _clear() -> void:
	P = PackedVector3Array(); N = PackedVector3Array(); C = PackedColorArray(); U = PackedVector2Array(); U2 = PackedVector2Array(); K = PackedFloat32Array(); I = PackedInt32Array()

func _save(path: String) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_INDEX] = I
	var c := PackedByteArray(); c.resize(K.size())
	for i in K.size(): c[i] = int(clampf(K[i], 0.0, 1.0) * 255.0)
	a[Mesh.ARRAY_CUSTOM0] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var bb := m.get_aabb().grow(0.8); m.custom_aabb = bb   # cards reach past their centres
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)

func _v(p: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2, what: float, ph: float, sway: float, glow := 0.0) -> void:
	P.append(p); N.append(n.normalized() if n.length_squared() > 1e-9 else Vector3.UP); C.append(c); U.append(uv); U2.append(uv2)
	K.append(what / 4.0); K.append(ph); K.append(sway); K.append(glow)

func rf(a: float, b: float) -> float: return R.randf_range(a, b)
func col(h: String, a := 1.0) -> Color: var c := Color(h); c.a = a; return c
func shade(c: Color, k: float) -> Color: return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1), c.a)
func pick(a: Array) -> Color: return col(a[R.randi() % a.size()])

## a bent tapering tube through pts, r0 at the root .. r1 at the tip; flare = the root spreads
func tube(pts: Array, r0: float, r1: float, c0: Color, c1: Color, sides := 7, flare := 0.0, what := 0.0, knob := 0.0, glow := 0.0) -> void:
	if far: sides = 4
	var b := P.size(); var n := pts.size(); var side := Vector3.RIGHT; var run := 0.0; var ph := R.randf()
	for i in n:
		var t: float = i / float(n - 1); var p: Vector3 = pts[i]
		var d: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = (side - d * side.dot(d)).normalized(); var up := d.cross(side)
		if i: run += p.distance_to(pts[i - 1])
		var r := lerpf(r0, r1, pow(t, 0.85)) + flare * pow(1.0 - t, 7.0)
		for s in sides + 1:
			var a := s / float(sides) * TAU; var e := 1.0
			if knob > 0.0: e += knob * sin(a * 3.0 + i * 1.7 + ph * 6.0) + (flare * 1.3 * pow(1.0 - t, 7.0) * maxf(0.0, sin(a * 4.0 + ph * 6.0)))
			var o := side * cos(a) + up * sin(a)
			_v(p + o * r * e, o, Color(c0.lerp(c1, t), clampf(0.55 + p.y * 0.35, 0.5, 1.0)), Vector2(s / float(sides) * maxf(1.0, roundf(r0 * 6.0)), run * 0.5), Vector2.ZERO, what, ph, clampf(p.y * 0.05, 0, 1), glow)
	for i in n - 1:
		for s in sides:
			var q := b + i * (sides + 1) + s; var w := q + sides + 1
			I.append_array([q, w, q + 1, q + 1, w, w + 1])

## points of a wandering branch
func path(p: Vector3, d: Vector3, L: float, n: int, wob: float, up := 0.0) -> Array:
	var o := [p]
	for i in n:
		d = (d + Vector3(rf(-wob, wob), rf(-wob, wob) + up, rf(-wob, wob))).normalized(); p += d * L / n; o.append(p)
	return o

const CELL := Vector2(0.25, 1.0 / 3.0)
## a leaf card at p. n = the light's normal, s = half size
func card(p: Vector3, n: Vector3, s: float, cell: int, c: Color, ao := 1.0, sway := 0.3, roll := 9.0, asp := 1.0) -> void:
	var b := P.size(); var a := roll if roll < 8.0 else rf(-PI, PI); var o := Vector2(cell % 4, cell / 4) * CELL; var ph := R.randf(); c.a = ao
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_v(p, n, c, o + Vector2(q.x * 0.49 + 0.5, 0.5 - q.y * 0.49) * CELL, (q * Vector2(asp, 1.0)).rotated(a) * s, 1.0, ph, sway)
	I.append_array([b, b + 1, b + 2, b, b + 2, b + 3])

## a ball (squashed by r) of core + cards. up = how much the light treats it as part of a bigger crown centred at cc
func puff(p: Vector3, r: Vector3, cell: int, cols: Array, n: int, s: float, cc: Vector3, core: Color, under := 0.55, roll := 9.0) -> void:
	# the core: a low dome that stops you seeing through
	var b := P.size(); var snow := n == 0; var A := (4 if far else 6) if snow else 5 if far else 8; var B := (2 if far else 3) if snow else 3 if far else 5
	if not snow and far: n = maxi(5, int(n * 0.2)); s *= 1.75
	for j in B + 1:
		var e := j / float(B) * 0.7 * PI - 0.2 * PI if snow else (j / float(B) - 0.5) * PI
		for i in A + 1:
			var a := i / float(A) * TAU; var d := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a)); var k := 1.0 if snow else 0.72 + 0.09 * sin(a * 3.0 + p.x * 7.0)
			_v(p + d * r * k, (d / r).lerp((p + d * r - cc).normalized(), 0.4), Color(shade(core, 0.72 + 0.28 * d.y), 0.45 + 0.35 * (d.y * 0.5 + 0.5)), Vector2(a, e), Vector2.ZERO, 3.0, 0.5, clampf(p.y * 0.05, 0, 1))
	for j in B:
		for i in A:
			var q := b + j * (A + 1) + i; var w := q + A + 1
			I.append_array([q, w, q + 1, q + 1, w, w + 1])
	var ga := rf(0, TAU)
	for i in n:
		var y := 1.0 - (i + 0.5) / n * (1.0 + under); var q := sqrt(maxf(0.0, 1.0 - y * y)); var a := i * 2.39996 + ga
		var d := Vector3(cos(a) * q, y, sin(a) * q); var at := p + d * r * rf(0.8, 1.02)
		var nn := (d / r).normalized().lerp((at - cc).normalized(), 0.5); nn.y += 0.15
		var k := 0.5 + 0.5 * d.y
		card(at, nn, s * rf(0.8, 1.2), cell, shade(pick(cols), lerpf(0.74, 1.08, k)), lerpf(0.55, 1.0, k), 0.35, roll)

## a bent leaf strip: root p, first direction d, length L, half width w, droop g
func strip(p: Vector3, d: Vector3, L: float, w: float, g: float, n: int, cell: int, c: Color, c2: Color, sway := 0.5, fold := 0.25, root := 0.55) -> void:
	var b := P.size(); var o := Vector2(cell % 4, cell / 4) * CELL if cell >= 0 else Vector2.ZERO; var ph := R.randf(); var q := p; var v := d.normalized()
	for i in n + 1:
		var t := i / float(n); var sd := v.cross(Vector3.UP); sd = sd.normalized() if sd.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, ph * TAU); var nn := sd.cross(v).normalized()
		var ww := w * (1.0 if cell >= 0 else (1.0 - t * t) * (root + (1.0 - root) * sin(minf(1.0, t * 2.0) * PI * 0.5)))
		for s in [-1.0, 1.0]:
			_v(q + sd * s * ww + nn * absf(s) * ww * fold, nn + sd * s * 0.45 + Vector3.UP * 0.35, Color(c.lerp(c2, t), lerpf(0.5, 1.0, minf(1.0, t * 1.6))), o + Vector2(s * 0.49 + 0.5, 1.0 - t * 0.985) * CELL if cell >= 0 else Vector2(0.5 + s * 0.5, t), Vector2.ZERO, 2.0 if cell >= 0 else 2.4, ph, clampf(t * sway, 0, 1))
		v = (v + Vector3.DOWN * g / n).normalized(); q += v * L / n
	for i in n: I.append_array([b + i * 2, b + i * 2 + 2, b + i * 2 + 1, b + i * 2 + 1, b + i * 2 + 2, b + i * 2 + 3])

## ---------------------------------------------------------------------------------------------------------------------- the trees
func _spread(h: float, lean: float, bark: Color, tip: Color, r0: float, nb: int, reach: float, rise: float, wob := 0.22) -> Array:   # trunk + boughs; returns the bough ends
	var a0 := rf(0, TAU); var d := Vector3(cos(a0) * lean, 1, sin(a0) * lean)
	var tr := path(Vector3(0, -0.12, 0), d, h, 6 if not far else 3, wob)
	tube(tr, r0, r0 * 0.55, bark, tip, 9, r0 * 0.9, 0.0, 0.07)
	var ends := []
	for i in nb:
		var a := a0 + 0.6 + i * TAU / nb + rf(-0.3, 0.3); var from: Vector3 = tr[tr.size() - 1 - (i % 2 if not far else 0)]
		var b := path(from, Vector3(cos(a), rise * rf(0.7, 1.3), sin(a)), reach * rf(0.8, 1.15), 4 if not far else 2, 0.3, 0.05)
		tube(b, r0 * 0.5, r0 * 0.16, tip, tip, 6, 0.0, 0.0, 0.05); ends.append(b[b.size() - 1])
	ends.append(tr[tr.size() - 1] + Vector3(rf(-0.2, 0.2), reach * 0.75, rf(-0.2, 0.2)))
	return ends

func _broadleaf(ends: Array, r: float, flat: float, cell: int, cols: Array, core: Color, n: int, s: float) -> void:
	var cc := Vector3.ZERO
	for e in ends: cc += e / ends.size()
	cc.y -= r * 0.8
	for e in ends:
		var k := rf(0.82, 1.14)
		puff(e, Vector3(r * k, r * k * flat, r * k), cell, cols, n, s, cc, core)

func _sakura() -> void:
	var e := _spread(2.3 + vr * 0.2, 0.28, col("#5b4038"), col("#6f5047"), 0.24, 4 + vr % 2, 1.45, 0.62)
	_broadleaf(e, 1.0, 0.72, BLOSSOM, ["#ffc6d5", "#ffd0dc", "#fdbccc", "#ffdbe4"], col("#c98aa0"), 64, 0.33)
	if not far:   # sprays that hang from the boughs
		for k in e:
			for i in 5: card(k + Vector3(rf(-0.6, 0.6), rf(-0.7, -0.4), rf(-0.6, 0.6)), Vector3(rf(-1, 1), 0.2, rf(-1, 1)), 0.24, BLOSSOM, pick(["#ffc3d6", "#f9a9c4"]), 0.75, 0.9)

func _maple() -> void:
	var pal: Array = [["#c8321c", "#e0502a", "#b02318", "#ee7a34"], ["#d9641f", "#ec8c30", "#c4461c", "#f2a83c"], ["#a81e1c", "#cc3420", "#8e1a1c", "#dd5a2a"]][vr]
	var e := _spread(2.0, 0.2, col("#4e3a30"), col("#604638"), 0.23, 5, 1.35, 0.7)
	_broadleaf(e, 0.98, 0.7, MAPLE, pal, shade(col(pal[2]), 0.72), 44, 0.42)

func _ginkgo() -> void:
	var bark := col("#6a5a48"); var tr := path(Vector3(0, -0.12, 0), Vector3(rf(-0.06, 0.06), 1, 0), 4.6, 7 if not far else 3, 0.06)
	tube(tr, 0.21, 0.05, bark, shade(bark, 1.1), 8, 0.16, 0.0, 0.06)
	var cc := Vector3(0, 2.6, 0); var n := 8 if not far else 5
	for i in n:
		var t := i / float(n - 1); var a := i * 2.4 + vr; var r := lerpf(0.98, 0.5, t) * (0.75 if i == 0 else 1.0); var o := lerpf(0.72, 0.0, t * t)
		var p := Vector3(cos(a) * o, lerpf(2.1, 5.45, t), sin(a) * o)
		if not far: tube([Vector3(0, p.y - 0.7, 0), p.lerp(Vector3(0, p.y - 0.7, 0), 0.4), p], 0.06, 0.03, bark, bark, 5)
		puff(p, Vector3(r, r * 0.86, r), GINKGO, ["#f0c23a", "#e2ab28", "#f7d65c", "#cfa02c", "#dcb93e"], 36, 0.38, cc, col("#a87a1c"))

func _pine() -> void:   # a black pine as a gardener shapes it: a trunk that wanders, flat clouds of needles
	var g: Array = {"spring": ["#3f6b3a", "#4e7d42", "#345c36", "#5d8a48"], "autumn": ["#4a6434", "#5a7338", "#3c5630", "#6b7f3e"], "ruins": ["#48603a", "#566c40", "#3c5236", "#66774a"]}[reg]
	var bark := col("#5a4234"); var a0 := vr * 2.1 + 0.4; var bend := [0.55, 0.3, 0.75][vr] as float; var tr := []
	var H := [3.7, 4.1, 3.3][vr] as float; var m := 8 if not far else 4
	for i in m + 1:
		var t := i / float(m); tr.append(Vector3(cos(a0) * sin(t * 4.4) * bend + rf(-0.05, 0.05), -0.12 + t * H, sin(a0) * sin(t * 4.4) * bend + rf(-0.05, 0.05)))
	tube(tr, 0.25, 0.07, bark, shade(bark, 1.15), 9, 0.24, 0.0, 0.09)
	var pads := 7 if not far else 4; var cc := Vector3(0, H * 0.45, 0)
	for i in pads:
		var t := 0.4 + 0.6 * i / float(pads - 1); var a := a0 + i * 2.5; var from: Vector3 = tr[int(round(t * m))]; var L := lerpf(1.5, 0.0, pow((t - 0.4) / 0.6, 1.5)) * rf(0.85, 1.1)
		var p := from + Vector3(cos(a) * L, 0.22, sin(a) * L)
		if L > 0.2: tube([from + Vector3(0, -0.12, 0), from.lerp(p, 0.55) + Vector3(0, 0.12, 0), p + Vector3(0, -0.12, 0)], 0.09, 0.04, bark, bark, 6)
		var r := lerpf(1.12, 0.72, (t - 0.4) / 0.6) * rf(0.9, 1.08)
		puff(p, Vector3(r, r * 0.36, r), NEEDLE, g, 40, 0.36, cc + Vector3(p.x, 0, p.z) * 0.6, shade(col(g[2]), 0.62), 0.25, 0.0)

func _shrub() -> void:   # azaleas, fire bush, briar
	var L: Dictionary = {"spring": {"c": ["#5d8c3c", "#6d9c46", "#4c7a36"], "k": "#39602a", "f": ["#e86a94", "#f3a2bc", "#ffffff"]}, "autumn": {"c": ["#b8532a", "#cf7a32", "#96402a"], "k": "#6a3220", "f": ["#f0b040", "#d8402c", "#f0b040"]},
		"ruins": {"c": ["#67803e", "#788c48", "#566e38"], "k": "#3e5228", "f": ["#d8d0ff", "#f0ecd8", "#b8a8e8"]}}[reg]
	var q := [Vector3(0, 0.3, 0), Vector3(0.52, 0.22, 0.2), Vector3(-0.4, 0.24, 0.36), Vector3(-0.15, 0.2, -0.42)]
	for i in 2 + vr:
		var r := rf(0.46, 0.6) * (1.0 if i == 0 else 0.8); puff(q[i], Vector3(r, r * 0.8, r), BROAD, L.c, 22, 0.25, Vector3(0, -0.4, 0), col(L.k), 0.4)
		for k in (9 if vr != 1 else 3): var a := rf(0, TAU); var e := rf(0.2, 1.3); var d := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)); card(q[i] + d * r * Vector3(1, 0.85, 1) * 1.03, d, 0.1, BLOSSOM, col(L.f[vr]), 1.0, 0.4)

func _bamboo() -> void:
	var n := 9
	for i in n:
		var a := i * 2.4; var q := 0.28 + 0.95 * sqrt(i / float(n)) if i else 0.1; var h := rf(4.6, 7.0); var lean := Vector3(cos(a), 0, sin(a)); var o := lean * q; var g := pick(["#7f9f3e", "#8fae48", "#6f9238", "#a3b356"]); var pts := []; var m := 7 if not far else 3
		if far and i % 2: continue
		for k in m + 1: var t := k / float(m); pts.append(o + Vector3(0, t * h - 0.1, 0) + lean * t * t * rf(0.5, 0.7))
		tube(pts, 0.065, 0.02, g, shade(g, 1.12), 6)
		if not far:
			for k in range(1, 7):   # the joints
				var p: Vector3 = pts[k]; tube([p + Vector3(0, -0.035, 0), p, p + Vector3(0, 0.035, 0)], lerpf(0.075, 0.035, k / 7.0), lerpf(0.075, 0.035, k / 7.0), col("#dfe0a8"), col("#5e7a34"), 6)
		for k in (15 if not far else 4):
			var t := lerpf(0.36, 1.0, k / (14.0 if not far else 3.0)); var p := o + Vector3(0, t * h - 0.1, 0) + lean * t * t * 0.6; var b := rf(0, TAU); var r := rf(0.25, 0.6) * (1.25 - t * 0.7)
			card(p + Vector3(cos(b) * r, rf(-0.1, 0.1), sin(b) * r), Vector3(cos(b), 0.9, sin(b)), rf(0.36, 0.52) * (1.0 if not far else 1.7), BAMBOO, shade(pick(["#5f8c34", "#719c3e", "#54802e", "#84a84a"]), rf(0.85, 1.1)), lerpf(0.7, 1.0, t), 0.9, rf(-0.3, 0.3))

func _jtree() -> void:   # a rain-forest giant: buttress roots, layered umbrellas, hanging vines
	var bark := col("#5c4a38"); var H := 7.0 + vr * 0.35; var tr := path(Vector3(0, -0.15, 0), Vector3(rf(-0.08, 0.08), 1, rf(-0.08, 0.08)), H, 7 if not far else 3, 0.07)
	tube(tr, 0.34, 0.15, bark, shade(bark, 1.2), 10, 0.3, 0.0, 0.07)
	if not far:
		for i in 5:
			var a := i * TAU / 5 + rf(-0.2, 0.2); var d := Vector3(cos(a), 0, sin(a)); tube([Vector3(0, 1.5, 0) + d * 0.2, Vector3(0, 0.75, 0) + d * 0.42, Vector3(0, 0.25, 0) + d * 0.75, Vector3(0, -0.15, 0) + d * 1.25], 0.07, 0.11, bark, shade(bark, 0.8), 5)
	var ends := []; var nb := 6
	for i in nb:
		var a := i * TAU / nb + rf(-0.25, 0.25); var from: Vector3 = tr[tr.size() - 1 - (i % 3 if not far else 0)]; var L := rf(1.3, 2.0)
		var b := path(from, Vector3(cos(a), 0.45, sin(a)), L, 3 if not far else 2, 0.16); tube(b, 0.12, 0.05, shade(bark, 1.1), shade(bark, 1.2), 6); ends.append(b[b.size() - 1])
	ends.append(Vector3(0, H + 0.9, 0)); var cc := Vector3(0, H - 2.4, 0)
	for e in ends:
		var r := rf(1.05, 1.4); puff(e, Vector3(r, r * 0.5, r), BROAD, ["#4f8a34", "#5f9c3c", "#3f7630", "#74aa46"], 46, 0.5, cc, col("#28501f"), 0.35)
	if not far:
		for i in 7:
			var e: Vector3 = ends[i % nb]; var p := e + Vector3(rf(-0.8, 0.8), -0.35, rf(-0.8, 0.8)); var L := rf(1.4, 3.6); tube([p, p + Vector3(0.05, -L * 0.5, 0.04), p + Vector3(0, -L, 0)], 0.018, 0.012, col("#4a6a30"), col("#5e7e38"), 3)
			for k in 9:   # leaves in turn left and right, smaller toward the tip
				var a := k * 2.4 + i; var u := (k + 0.6) / 9.0; strip(p + Vector3(0.05 * sin(u * PI), -L * u, 0), Vector3(cos(a), 0.15, sin(a)), rf(0.16, 0.24) * (1.15 - 0.5 * u), 0.055, 1.1, 2, -1, col("#3f6a2c"), pick(["#6a9a40", "#7dac48", "#5a8a38"]), 0.5, 0.25)

func _palm() -> void:
	var a0 := rf(0, TAU); var pts := []; var H := 5.2 + vr * 0.3; var m := 9 if not far else 4; var bark := col("#7a634a")
	for i in m + 1: var t := i / float(m); pts.append(Vector3(cos(a0) * t * t * 0.9, -0.12 + t * H, sin(a0) * t * t * 0.9))
	tube(pts, 0.2, 0.12, bark, shade(bark, 1.15), 8, 0.14)
	var top: Vector3 = pts[m]
	if not far:
		for i in range(1, 9): var p: Vector3 = pts[i]; tube([p + Vector3(0, -0.06, 0), p + Vector3(0, 0.03, 0), p + Vector3(0, 0.035, 0)], lerpf(0.18, 0.13, i / 9.0), lerpf(0.21, 0.15, i / 9.0), shade(bark, 0.8), shade(bark, 1.25), 8)   # old leaf scars
		for i in 5: var a := i * 1.3; puff(top + Vector3(cos(a) * 0.17, -0.12, sin(a) * 0.17), Vector3(0.12, 0.14, 0.12), BROAD, ["#8a6a34"], 0, 0.1, top, col("#8a5f30"))
	var n := 14 if not far else 8
	for i in n:
		var a := i * 2.39996; var up := lerpf(1.3, -0.1, i / float(n)); strip(top, Vector3(cos(a), up, sin(a)), rf(2.3, 2.9), 0.52, 1.5, 6 if not far else 3, FROND, shade(pick(["#5b9a3a", "#6aa942", "#4c8834"]), 0.85), pick(["#83bb4c", "#93c456", "#a5bf55"]), 0.7, 0.35)

func _fern() -> void:
	var n := 11 if not far else 7
	for i in n:
		var a := i * 2.39996 + rf(-0.2, 0.2); var in_ := i / float(n)
		strip(Vector3(cos(a) * 0.06, -0.12, sin(a) * 0.06), Vector3(cos(a), lerpf(0.75, 2.2, in_), sin(a)), rf(1.15, 1.5) * lerpf(1.0, 0.75, in_), 0.24, 1.7, 5 if not far else 3, FROND, col("#2f6426"), pick(["#6aa840", "#5c9a3a", "#7db84c"]), 0.5, 0.3)
	if vr == 1 and not far: for i in 4: var a := i * 1.7; card(Vector3(cos(a) * 0.25, 0.75 + 0.15 * i, sin(a) * 0.25), Vector3(0, 1, 0.3), 0.13, BLOSSOM, col("#ff8a4a"), 1.0, 0.8)

func _snowpine() -> void:   # a tall fir, every bough bowed under its own snow
	var bark := col("#4c3a30"); var H := [5.8, 5.1, 6.3][vr] as float; tube([Vector3(0, -0.12, 0), Vector3(0.03, H * 0.5, 0.02), Vector3(0, H, 0)], 0.17, 0.02, bark, bark, 7, 0.1)
	var tiers := 13 if not far else 6
	for i in tiers:
		var t := i / float(tiers - 1); var y := lerpf(1.2, H - 0.1, pow(t, 0.8)); var r := lerpf(1.85, 0.2, pow(t, 0.9)) * rf(0.9, 1.1); var A := 8 if not far else 5; var tw := rf(0, 1); var b := P.size()
		for j in 2:   # the dark inside of the tier
			for k in A + 1: var a := (k + tw) / A * TAU; var rr := r * 0.62 if j == 0 else 0.03; _v(Vector3(cos(a) * rr, y - r * 0.3 if j == 0 else y + 0.22, sin(a) * rr), Vector3(cos(a), 0.6, sin(a)), Color(col("#1b332c"), 0.55), Vector2(k, j), Vector2.ZERO, 3.0, 0.5, clampf(y * 0.03, 0, 1))
		for k in A: I.append_array([b + k, b + k + A + 1, b + k + 1, b + k + 1, b + k + A + 1, b + k + A + 2])
		var n := maxi(5, int(lerpf(12, 6, t))) if not far else maxi(4, int(lerpf(7, 4, t)))
		for k in n:
			var a := (k + tw) / float(n) * TAU + rf(-0.12, 0.12); var L := r * rf(0.88, 1.12); var d := Vector3(cos(a), rf(0.02, 0.3), sin(a)); var o := Vector3(0, y + 0.12 + rf(-0.07, 0.07), 0); var w := lerpf(0.46, 0.18, t) * (1.0 if not far else 1.5); var g := lerpf(1.0, 0.7, t)
			strip(o, d, L, w, g, 3 if not far else 2, FROND, col("#21443a"), pick(["#3f7562", "#4a8069", "#35664f"]), 0.25, -0.35)
			if R.randf() < 0.86: strip(o + Vector3(0, 0.06, 0), d, L * rf(0.70, 0.90), w * rf(0.50, 0.72), g, 4 if not far else 2, -1, col("#e4edf7"), col("#ffffff"), 0.25, -0.42, 0.08)   # a smooth pillow of snow on each bough, the needles standing out round it

func _bare(bark: Color, tip: Color, H: float, depth: int, snow: bool, moss := false) -> void:
	var grow := func(self_: Callable, p: Vector3, d: Vector3, L: float, r: float, k: int) -> void:
		var b := path(p, d, L, 4 if not far else 2, 0.26, 0.06); tube(b, r, r * 0.55, bark if k == depth else tip, tip, 8 if k == depth else 5, r * 0.8 if k == depth else 0.0, 0.0, 0.1 if k == depth else 0.04)
		if snow and k < depth and not far:   # snow lies along the boughs
			var s := b.duplicate(); for i in s.size(): s[i] += Vector3(0, r * 0.55, 0)
			tube(s, r * 0.8, r * 0.5, col("#eaf2fb"), col("#ffffff"), 5, 0.0, 3.0)
		if moss and k == depth and not far:
			for i in 6: var q: Vector3 = b[1 + i % 3]; card(q + Vector3(rf(-0.2, 0.2), rf(-0.3, 0.3), rf(-0.2, 0.2)), Vector3(rf(-1, 1), 0.5, rf(-1, 1)), 0.2, BROAD, pick(["#6d8440", "#5c7438"]), 0.8, 0.2)
		if k <= 0 or (far and k <= depth - 2): return
		for i in (3 if k == depth else 2):
			var a := i * 2.2 + rf(0, 1.4) + k; var e: Vector3 = b[b.size() - 1 - (i if i < 2 and not far else 0)]
			self_.call(self_, e, (d + Vector3(cos(a), rf(0.1, 0.6), sin(a)) * 0.95).normalized(), L * rf(0.55, 0.72), r * 0.5, k - 1)
	grow.call(grow, Vector3(0, -0.12, 0), Vector3(rf(-0.2, 0.2), 1, rf(-0.2, 0.2)), H * 0.5, 0.2, depth)

func _deadtree() -> void: _bare(col("#6a5c50") if reg == "ruins" else col("#50443e"), col("#7c6c5e") if reg == "ruins" else col("#5e5048"), 3.3, 3, reg == "winter", reg == "ruins")

func _burnt() -> void:   # a charred trunk, split open, still burning inside
	var H := [3.0, 2.5][vr] as float; var tr := path(Vector3(0, -0.12, 0), Vector3(rf(-0.15, 0.15), 1, rf(-0.15, 0.15)), H, 6 if not far else 3, 0.14)
	tube(tr, 0.24, 0.07, col("#26201e"), col("#171414"), 8, 0.2, 0.0, 0.16)
	for i in 4:
		var a := i * 1.9 + vr; tube(path(tr[tr.size() - 2 - (i % 3 if not far else 0)], Vector3(cos(a), 0.6, sin(a)), rf(0.6, 1.2), 3 if not far else 1, 0.35), 0.075, 0.012, col("#221d1b"), col("#141212"), 5)
	for i in (3 if not far else 1):   # embers in the split
		var a := i * 2.1; var o := Vector3(cos(a), 0, sin(a)); var s := []; for k in 4: var q: Vector3 = tr[mini(k, tr.size() - 1)]; s.append(q + Vector3(0, 0.25, 0) + o * lerpf(0.24, 0.15, k / 3.0))
		tube(s, 0.035, 0.008, col("#ff7a24"), col("#ff4a10"), 4, 0.0, 3.0, 0.0, 1.0)

func _reed() -> void:   # cattails with their feet in the water
	var L: Array = {"spring": ["#466f34", "#8aa84c", "#4a2f1f"], "jungle": ["#2f6a2c", "#7aa844", "#4a2f1f"], "autumn": ["#8a7434", "#d0b25a", "#54331f"], "winter": ["#8f8262", "#cdbf98", "#5c4633"], "ruins": ["#66703a", "#a8a65c", "#463122"]}[reg]
	for i in 10 + vr * 3:
		var a := i * 2.39996 + rf(-0.3, 0.3); var o := Vector3(cos(a), 0, sin(a)) * 0.11 * sqrt(i + 1.0); strip(o + Vector3(0, -0.4, 0), Vector3(cos(a), rf(3.5, 7.0), sin(a)), rf(1.3, 2.0), 0.04, 0.5, 4, -1, col(L[0]), col(L[1]).lerp(col(L[0]), rf(0, 0.4)), 0.7, 0.2)
	for i in 4 + vr:
		var a := i * 2.1 + 0.4; var q := rf(0.08, 0.3); var h := rf(1.35, 1.85); var t := Vector3(cos(a) * q * 1.5, h, sin(a) * q * 1.5); tube([Vector3(cos(a) * q, -0.4, sin(a) * q), t], 0.013, 0.010, col(L[0]), col(L[1]), 3)
		tube([t + Vector3(0, -0.02, 0), t + Vector3(0, 0.02, 0), t + Vector3(0, 0.19, 0), t + Vector3(0, 0.215, 0)], 0.034, 0.029, col(L[2]), shade(col(L[2]), 1.25), 6); tube([t + Vector3(0, 0.21, 0), t + Vector3(0, 0.36, 0)], 0.008, 0.003, col(L[1]), col(L[1]), 3)

func _lily() -> void:   # pads on the water, a lotus among them
	for i in 6 + vr * 2:
		var a := i * 2.39996 + rf(-0.2, 0.2); var c := Vector3(cos(a), 0, sin(a)) * 0.36 * sqrt(i + 0.3) * rf(0.95, 1.15) + Vector3(0, 0.02 + 0.004 * i, 0); var r := rf(0.2, 0.36); var cut := rf(0, TAU); var b := P.size(); var g: Color = pick(["#3c7038", "#4a7d3c", "#2f6034"])
		if i % 5 == 4: g = col("#8d8a3a")   # an old one, going yellow
		_v(c, Vector3.UP, shade(g, 1.25), Vector2.ZERO, Vector2.ZERO, 3.0, 0.5, 0.0)
		for q: Array in [[0.80, 0.004, 0.10], [1.0, 0.03, 0.55]]:   # the leaf with its veins, then a rim turned up, wine red underneath
			for k in 17:
				var e := cut + 0.16 + k / 16.0 * (TAU - 0.32); var w: float = r * q[0] * (1.0 + 0.04 * sin(k * 2.3 + i)); var sh := (1.0 if k % 2 == 0 else 0.72) if q[0] < 0.9 else 0.8
				_v(c + Vector3(cos(e) * w, q[1], sin(e) * w), Vector3(cos(e) * -q[2], 1, sin(e) * -q[2]), shade(g, sh) if q[0] < 0.9 else shade(g.lerp(col("#7a3b30"), 0.5), sh), Vector2.ZERO, Vector2.ZERO, 3.0, 0.5, 0.0)
		for k in 16: I.append_array([b, b + 1 + k, b + 2 + k, b + 1 + k, b + 18 + k, b + 19 + k, b + 1 + k, b + 19 + k, b + 2 + k])
	for f in 1 + vr:
		var c := Vector3(0.42 - f * 0.9, 0.1, 0.25 + f * 0.3); var pk := col(["#f7b6cf", "#fff2f4"][f % 2])
		for ring in 3:
			for k in 7 - ring: var a := (k + ring * 0.5) / (7.0 - ring) * TAU; strip(c + Vector3(0, -0.03 + ring * 0.02, 0), Vector3(cos(a), 0.55 + ring * 0.8, sin(a)), 0.21 - ring * 0.03, 0.055, -0.6, 2, -1, shade(pk, 0.86), pk, 0.05, 0.4)
		puff(c + Vector3(0, 0.05, 0), Vector3(0.035, 0.03, 0.035), BLOSSOM, ["#f2c94a"], 0, 0.1, c, col("#f2c94a"))

func _grass() -> void:   # what stands taller than the meadow: seed grass, wild flowers, reeds
	var L: Dictionary = {"spring": {"a": "#4d7a34", "b": "#8fb350", "s": "#d9cf96", "f": ["#ff8fb4", "#ffffff", "#ffd75e", "#c79bff"]}, "autumn": {"a": "#7c7a34", "b": "#c9b052", "s": "#f3e6c4", "f": ["#e4482c", "#f6b23c", "#e4482c", "#fff0d0"]}, "jungle": {"a": "#2f6626", "b": "#6fa43e", "s": "#c9d48a", "f": ["#ff7a3c", "#ffcf4a", "#ff5a78", "#ffffff"]},
		"winter": {"a": "#8c8468", "b": "#cfc4a0", "s": "#ffffff", "f": ["#ffffff", "#dfeaff", "#b8a888", "#ffffff"]}, "ruins": {"a": "#66703a", "b": "#a3a35a", "s": "#dcd2ac", "f": ["#d8d0ff", "#fff6da", "#a890e0", "#d8d0ff"]}, "volcano": {"a": "#2c2422", "b": "#5c463a", "s": "#8a5236", "f": ["#c4461c", "#8e3a20", "#d8662c", "#7a3a28"]}}[reg]
	var n: int = [9, 7, 8][vr]; var h: float = [0.95, 0.62, 1.15][vr]
	for i in n:
		var a := i * 2.39996 + rf(-0.3, 0.3); var d := Vector3(cos(a), rf(2.2, 4.5), sin(a)); var o := Vector3(cos(a), 0, sin(a)) * rf(0.02, 0.16); strip(o + Vector3(0, -0.05, 0), d, h * rf(0.65, 1.0), 0.028, 0.9, 3, -1, col(L.a), col(L.b).lerp(col(L.a), rf(0, 0.35)), 0.8, 0.3)
	for i in ([4, 4, 5][vr] as int):
		var a := i * 2.1 + 0.7; var q := rf(0.08, 0.3) if vr == 1 else rf(0.04, 0.14); var t := Vector3(cos(a) * q, h * rf(0.85, 1.15), sin(a) * q); tube([Vector3(cos(a) * q * 0.3, -0.05, sin(a) * q * 0.3), t * Vector3(0.6, 0.55, 0.6), t], 0.011, 0.008, col(L.a), col(L.b), 3)
		if vr == 1: _flower(t, Vector3(cos(a) * 0.5, 1, sin(a) * 0.5).normalized(), col(L.f[i % 4]), i)
		else:   # a plume of silver grass: one card, bowed one way or the other
			card(t + Vector3(0, 0.10, 0), Vector3(cos(a), 1, sin(a)), rf(0.19, 0.25), PLUME, shade(col(L.s), rf(0.86, 1.02)), 1.0, 0.8, rf(-0.25, 0.25), 1.0 if i % 2 else -1.0)

## one flower at the end of its stalk, the realm's own: cosmos, spider lilies, hibiscus, iris; in snow the seed heads of last year; on burnt land a pod still aglow
func _flower(t: Vector3, up: Vector3, c: Color, i: int) -> void:
	var sd := up.cross(Vector3.RIGHT).normalized(); var fw := up.cross(sd); var a0 := rf(0, TAU)
	var ray := func(k: float, rise: float) -> Vector3: return sd * cos(a0 + k) + fw * sin(a0 + k) + up * rise
	match reg:
		"autumn":   # six thin petals rolled right back, long threads standing out past them
			for k in 6: strip(t, ray.call(k * TAU / 6, 0.9), 0.15, 0.014, 2.3, 2, -1, shade(c, 0.8), c, 0.9, 0.3)
			for k in 4: strip(t, ray.call(k * TAU / 4 + 0.4, 1.2), 0.17, 0.005, -0.9, 1, -1, c, col("#ffd9a0"), 0.9, 0.0)
		"winter":
			for k in 5: var d: Vector3 = ray.call(k * TAU / 5, 1.4).normalized(); tube([t, t + d * 0.08, t + d * 0.09, t + d * 0.12], 0.004, 0.012, col("#8c8468"), col("#f4f8ff"), 4)
		"volcano":
			for k in 3: strip(t, ray.call(k * TAU / 3, 1.6), 0.09, 0.022, -1.2, 2, -1, col("#2c2422"), col("#4a332a"), 0.9, 0.4)
			tube([t, t + up * 0.03, t + up * 0.055], 0.012, 0.006, col("#ff7a2a"), col("#ffb050"), 5, 0.0, 0.0, 0.0, 0.8)
		"ruins":    # iris: three petals up, three hanging
			for k in 3: strip(t, ray.call(k * TAU / 3, 2.6), 0.10, 0.034, -1.0, 2, -1, shade(c, 0.8), c, 0.9, 0.4); strip(t, ray.call(k * TAU / 3 + 1.05, 0.7), 0.13, 0.042, 2.2, 2, -1, col("#f2d36a"), shade(c, 0.86), 0.9, -0.2)
		_:
			var big := reg == "jungle"; var n := 5 if big else 6
			for k in n: strip(t, ray.call(k * TAU / n, 0.35 if i % 2 else 0.6), 0.115 if big else 0.10, 0.044 if big else 0.034, 0.7, 2, -1, shade(c, 0.82), c.lerp(Color.WHITE, 0.12), 0.9, 0.2)
			if big: tube([t, t + up * 0.09], 0.007, 0.010, col("#ffe9a0"), col("#ffc23a"), 4)
			else: tube([t - up * 0.002, t + up * 0.020], 0.026, 0.014, col("#d99c20"), col("#f2c23a"), 5)
