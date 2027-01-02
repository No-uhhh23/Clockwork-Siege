extends "res://tools/models/blades.gd"
## His hammers (hammer0 Rock Club, 1 Stone Maul, 2 Iron Mallet, 3 War Maul, 4 Great Warhammer) and axes (axe0 Woodcutter's, 1 Bearded, 2 Masakari, 3 Twin Hatchets, 4 Twin War Axes).
##   godot --headless --path . --script tools/models/hafts.gd [-- hammer4 axe2]
## +Y up the haft from the right hand's grip, the blow towards +z. Lengths, striking faces, grips and the rocket hammer's nozzles (ham_jets.gd) are V6.2's: every blow lands as before.

const PALE := [Color8(132, 92, 52), 0.5, 0.0, 10.0]
const BARKW := [Color8(96, 72, 52), 0.85, 0.0, 12.0]
const BLACKIRON := [Color8(58, 54, 58), 0.42, 0.95, 11.0]
const INLAID := [Color8(44, 40, 46), 0.34, 0.9, 4.0]
const REDL := [Color8(112, 16, 14), 0.2, 0.0, 3.0]
const HIDE_D := [Color8(74, 44, 30), 0.7, 0.0, 12.0]
const SILK_R := [Color8(118, 18, 18), 0.62, 0.0, 12.0]
const SILK_K := [Color8(34, 26, 26), 0.62, 0.0, 12.0]

func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for id: String in ["hammer0", "hammer1", "hammer2", "hammer3", "hammer4", "axe0", "axe1", "axe2", "axe3", "axe4"]:
		if only and not id in only: continue
		var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/weapons/%s.json" % id)).w; var k := Mk.new(); var n := int(id.right(1))
		if id == "axe4": thunder(k, w.axeTop)
		elif id.begins_with("axe"): axe(k, n, w.axeTop)
		else: [club, maul, mallet, war, rocket][n].call(k, float(w.base) + 0.2)
		save(id, k, "res://shaders/ks_arms_storm.tres" if id == "axe4" else "res://shaders/ks_arms.tres")
		put("weapons/" + id, {id.trim_suffix(str(n)): id})
		var p := "res://assets/models/weapons/%s.json" % id; var s := FileAccess.get_file_as_string(p).replace(",\"hd\":1", ""); var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()
	quit()

static func none(_y: float) -> float: return 0.0

## a grip: hide or silk under two crossing bands; oval rx, rz, its middle at z = cz(y)
static func bound(k: Mk, y0: float, y1: float, rx: float, rz: float, tie: Array, under: Array, ub: int, turns: int, cz: Callable = none, w := 0.0062) -> void:
	var P := []; var T := []
	for i in 19: var y := lerpf(y0, y1, i / 18.0); var q := 0.0010 * sin(PI * i / 18.0); P.append(range(33).map(func(j: int) -> Vector3: var a := TAU * j / 32.0; return Vector3(cos(a) * (rx + q), y, cz.call(y) + sin(a) * (rz + q)))); T.append(range(33).map(func(j: int) -> Vector2: return Vector2((y - y0) / (8.0 * (0.06 if ub == RAY else 0.05)), 2.0 * j / 32.0)))
	k.sheet(P, T, under, ub, {"loop_j": true}); var n := turns * 26
	for sg: float in [1.0, -1.0]:
		for ph in 2:
			var A := []; var N := []
			for i in n + 1:
				var u := float(i) / n; var c := u * turns + 0.5; var a := ph * PI + sg * u * turns * PI + PI / 2.0; var y := lerpf(y0 + 0.008, y1 - 0.008, u); var ov := (int(roundf(c)) + (0 if sg > 0 else 1)) % 2 == 0; var off := 0.0018 + (0.0022 * (1.0 - smoothstep(0.02, 0.30, absf(c - roundf(c)))) if ov else 0.0)
				A.append(Vector3(cos(a) * (rx + off), y, cz.call(y) + sin(a) * (rz + off))); N.append(Vector3(cos(a) / rx, 0, sin(a) / rz).normalized())
			ribbon(k, A, N, w, 0.0011, tie, CORD if tie != HIDE_D else HIDE)
	for y: float in [y0 + 0.002, y1 - 0.002]: k.tube(range(33).map(func(j: int) -> Vector3: var a := TAU * j / 32.0; return Vector3(cos(a) * (rx + 0.0022), y, cz.call(y) + sin(a) * (rz + 0.0022))), [[0.0017, 0.0062]], tie, CORD, 8, {"loop": true, "up": Y, "reps": 6.0})

## a band round the haft with its two lips
static func hoop(k: Mk, y: float, r: float, w: float, m: Array, band: int, z := 0.0, sx := 1.0) -> void:
	var b := k.V.size(); k.lathe(Vector3.ZERO, Y, [[-w / 2 - 0.0030, r - 0.0020], [-w / 2 - 0.0026, r + 0.0032], [-w / 2 - 0.0008, r + 0.0042], [-w / 2 + 0.0010, r + 0.0032], [-w / 2 + 0.0014, r + 0.0018], [-w / 2 + 0.0014, r + 0.0018], [w / 2 - 0.0014, r + 0.0018], [w / 2 - 0.0014, r + 0.0018], [w / 2 - 0.0010, r + 0.0032], [w / 2 + 0.0008, r + 0.0042], [w / 2 + 0.0026, r + 0.0032], [w / 2 + 0.0030, r - 0.0020]], m, band, 36); k.move(Transform3D(Basis.from_scale(Vector3(sx, 1, 1)), Vector3(0, y, z)), b)

static func tassel(k: Mk, o: Vector3, c: Color, l: float, m: Array) -> void:
	var s := [c, 0.75, 0.0, 12.0]; k.tube(bez(o, o + Vector3(0.010, -0.012, 0.004), o + Vector3(-0.006, -0.024, 0.006), o + Vector3(0, -0.036, 0), 12), [0.0019], s, ROPE, 7); var p := o - Y * 0.041
	k.ball(p, Vector3(0.0066, 0.0070, 0.0066), m, -1, {"n": 14}); k.lathe(p, -Y, [[0.004, 0.0058], [0.0072, 0.0074], [0.0120, 0.0074], [0.0135, 0.0060]], m, ROPE, 20)
	for i in 34: var a := TAU * i * 0.381966; var r := 0.0060 * sqrt((i + 0.5) / 34.0); var d := Vector3(cos(a), 0, sin(a)); k.tube([p + d * r * 0.7 - Y * 0.009, p + d * r * 1.3 - Y * 0.028, p + d * r * 1.4 - Y * (0.008 + l + 0.005 * sin(i * 5.1))], [0.0015, 0.0016, 0.0008], s, ROPE, 5)

static func feather(k: Mk, o: Vector3, d: Vector3, side: Vector3, l: float) -> void:
	k.tube([o, o + d * l * 0.5, o + d * l], [0.0013, 0.0009, 0.0003], BONE, -1, 6); for s: float in [1.0, -1.0]: k.vane(o + d * l * 0.2, o + d * l * 1.02, side * s, l * 0.13)

static func spin_at(k: Mk, from: int, y: float, z: float, speed: float) -> void:
	for v in range(from, k.V.size()): k.Q[v * 4] = y; k.Q[v * 4 + 1] = z; k.Q[v * 4 + 2] = -1.0; k.Q[v * 4 + 3] = speed

static func spike(k: Mk, o: Vector3, d: Vector3, side: Vector3, rows: Array, m := BLADE, band := DAMASK) -> void:   # rows [along, half width, half thickness]
	var n := side.cross(d).normalized(); k.facets(rows.map(func(q: Array) -> Array: return [o + d * q[0], side, n, q[1], q[2]]), m, band)

static func turned(k: Mk, y0: float, y1: float, r0: float, r1: float, m: Array, band: int, cz: Callable = none, bh := 0.085) -> void:   # the haft itself
	var R := []; for i in 27: var u := i / 26.0; var y := lerpf(y0, y1, u); R.append([Vector3(0, y, cz.call(y)), X, Z, lerpf(r0, r1, u) + 0.0008 * sin(u * 17.0), lerpf(r0, r1, u) * 1.06 + 0.0008 * sin(u * 17.0), 2.1])
	k.loft(R, m, band, 30, {"bh": bh, "fold": 1.0})

# ---- hammers
## the boulder's skin along a direction: an ellipsoid with faces knocked off it
static func rock_at(d: Vector3, r: Vector3, cuts: Array) -> Vector3:
	var q := 1.0 / sqrt(pow(d.x / r.x, 2) + pow(d.y / r.y, 2) + pow(d.z / r.z, 2)); var s := q
	for c in cuts: var t: float = d.dot(c[0]); if t > 0.05: var h: float = c[1] / t; s = -0.012 * log(exp(-s / 0.012) + exp(-h / 0.012))
	return d * s * (1.0 + 0.012 * sin(d.x * 17.0 + d.y * 9.0) + 0.008 * sin(d.z * 31.0 - d.y * 23.0))

static func club(k: Mk, top: float) -> void:
	var cx := func(y: float) -> Vector3: return Vector3(0.007 * sin(y * 7.0), y, 0.009 * sin(y * 5.3 + 1.0))
	var rad := func(y: float) -> float: return knots([[-0.27, 0.0235], [-0.1, 0.0235], [0.2, 0.0230], [0.5, 0.0250], [top - 0.14, 0.0330]], y)
	var P := []; var T := []; var n := 54
	for i in n + 1:
		var y := lerpf(-0.27, top - 0.135, float(i) / n); var A := []; var B := []
		for j in 27:
			var a := TAU * j / 26.0; var kn := 0.0
			for q in [[0.30, 1.1, 0.030, 0.008], [0.52, 4.0, 0.026, 0.008], [0.19, 2.6, 0.024, 0.006]]: kn += q[3] * exp(-(pow((y - q[0]) / q[2], 2.0) + pow(angle_difference(a, q[1]) / 0.6, 2.0)))
			A.append(cx.call(y) + Vector3(cos(a), 0, sin(a)) * (rad.call(y) * (1.0 + 0.05 * sin(a * 3.0 + y * 8.0) + 0.02 * sin(a * 7.0 - y * 19.0)) + kn)); B.append(Vector2((y + 0.3) * 1.5, j / 26.0))
		P.append(A); T.append(B)
	k.sheet(P, T, BARKW, BARK, {"loop_j": true}); k.lathe(cx.call(-0.27), -Y, [[-0.001, 0.0245], [0.004, 0.0205], [0.004, 0.0205], [0.0055, 0.011], [0.0057, 0.0]], PALE, WOOD, 24)
	for s: float in [1.0, -1.0]:   # the fork that holds the stone
		var C := bez(Vector3(0, top - 0.165, 0), Vector3(s * 0.050, top - 0.135, 0), Vector3(s * 0.140, top - 0.060, 0.006), Vector3(s * 0.114, top + 0.108, 0.004), 20); k.tube(C, range(21).map(func(i: int) -> float: return lerpf(0.0270, 0.0115, i / 20.0) * (1.0 + 0.06 * sin(i * 1.7))), BARKW, BARK, 16, {"reps": 0.42}); k.lathe(C[-1], (C[-1] - C[-3]).normalized(), [[-0.002, 0.0118], [0.002, 0.0095], [0.0035, 0.0]], PALE, WOOD, 16)
	# the stone
	var c := Vector3(0, top + 0.010, 0.012); var r := Vector3(0.112, 0.128, 0.172); var rng := RandomNumberGenerator.new(); rng.seed = 11; var cuts := []
	for i in 15: var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(); cuts.append([d, rng.randf_range(0.84, 0.97) / sqrt(pow(d.x / r.x, 2) + pow(d.y / r.y, 2) + pow(d.z / r.z, 2))])
	cuts.append([Z, 0.158]); var S := []; var U := []; var b := k.V.size()
	for i in 49: var p := PI * i / 48.0; S.append(range(73).map(func(j: int) -> Vector3: var w := TAU * j / 72.0; return c + rock_at(Vector3(sin(p) * cos(w), cos(p), sin(p) * sin(w)), r, cuts))); U.append(range(73).map(func(j: int) -> Vector2: return Vector2(j / 72.0, i / 48.0 * 2.0)))
	k.sheet(S, U, [Color8(104, 100, 96), 0.86, 0.0, 12.0], HAMMERED, {"loop_j": true})
	for v in range(b, k.V.size()):   # moss on its shoulders, a rust-red vein, dark hollows
		var q := (k.V[v] - c) / r; var nse := sin(q.x * 6.0 + 2.0) * sin(q.z * 5.0) + 0.6 * sin(q.x * 13.0 + q.z * 11.0); var g := smoothstep(0.50, 0.80, q.y + nse * 0.20); var col := k.C[v]; var vein := exp(-pow((q.z * 0.8 + q.y * 0.5 + 0.14 * sin(q.x * 6.0) - 0.15) / 0.045, 2.0)) * 0.7
		col = col.lerp(Color8(150, 138, 120), vein).lerp(Color8(64, 72, 40), g * 0.75); col.a = lerpf(0.55, 1.0, smoothstep(-1.0, -0.2, q.y)); k.C[v] = col
	for s: float in [1.0, -1.0]:   # a hunter's mark rubbed into it: a red whorl with rays
		var on := func(a: float, h: float) -> Vector3: var d := Vector3(s * 0.9, sin(a) * h * 1.1 + 0.08, cos(a) * h * 1.1 + 0.50).normalized(); return c + rock_at(d, r, cuts) * 1.004
		k.tube(range(44).map(func(i: int) -> Vector3: var t := i / 43.0; return on.call(t * TAU * 2.1, 0.03 + 0.24 * t)), [[0.0040, 0.0011]], [Color8(128, 32, 20), 0.85, 0.0, 12.0], -1, 7, {"up": X * s, "fixed_up": true})
		for i in 7: var a := TAU * i / 7.0 + 0.2; k.tube([on.call(a, 0.33), on.call(a, 0.38), on.call(a, 0.45)], [[0.0044, 0.0011], [0.0036, 0.0011], [0.0008, 0.0005]], [Color8(128, 32, 20), 0.85, 0.0, 12.0], -1, 7, {"up": X * s, "fixed_up": true})
	# rope: over stone and fork both ways, each turn lying on them
	for tl: float in [0.62, -0.62]:
		for q: float in [-1.5, -0.5, 0.5, 1.5]:
			var A := []
			for i in 65:
				var a := TAU * i / 64.0; var d := Vector3(cos(a), sin(a) * cos(tl) , sin(a) * sin(tl)).normalized(); var o2 := Vector3(0, -sin(tl), cos(tl)) * q * 0.0155; var h := rock_at((d * 0.12 + o2).normalized(), r, cuts).length(); var f := absf(d.x); h = maxf(h, lerpf(h, 0.138, smoothstep(0.86, 0.98, f))); A.append(c + (d * 0.12 + o2).normalized() * (h + 0.0062 + (0.004 if tl < 0 and f > 0.9 else 0.0)))
			k.tube(A, [0.0072], HEMPC, ROPE, 10, {"loop": true})
	for i in 9: k.tube(range(29).map(func(j: int) -> Vector3: var a := TAU * j / 28.0; return Vector3(cos(a) * (0.034 + 0.0016 * i), top - 0.232 + i * 0.0125 + 0.003 * sin(a + i * 2.0), sin(a) * (0.034 + 0.0006 * i))), [0.0068], HEMPC, ROPE, 9, {"loop": true, "up": Y})
	var h0 := Vector3(0.036, top - 0.20, 0.016); k.tube(bez(h0, h0 + Vector3(0.022, -0.03, 0.01), h0 + Vector3(0.004, -0.06, 0.016), h0 + Vector3(0.014, -0.105, 0.008), 14), [0.0058], HEMPC, ROPE, 9); for i in 9: var a := TAU * i / 9.0; var e := h0 + Vector3(0.014, -0.103, 0.008); k.tube([e, e + Vector3(cos(a) * 0.006, -0.014, sin(a) * 0.006), e + Vector3(cos(a) * 0.010, -0.030, sin(a) * 0.010)], [0.0022, 0.0018, 0.0006], HEMPC, ROPE, 5)
	var ch := Vector3(-0.036, top - 0.19, 0.010); k.tube([ch, ch + Vector3(-0.012, -0.03, 0.004), ch + Vector3(-0.012, -0.062, 0.004)], [0.0015], CORD_RED, ROPE, 6); for i in 3: k.ball(ch + Vector3(-0.012, -0.040 - i * 0.010, 0.004), Vector3(0.0052, 0.0044, 0.0052), [BONE, [Color8(128, 32, 20), 0.4, 0.0, 12.0], BONE][i], -1, {"n": 12})
	feather(k, ch + Vector3(-0.012, -0.064, 0.004), Vector3(-0.12, -1, 0.1).normalized(), Z, 0.085); feather(k, ch + Vector3(-0.011, -0.064, 0.002), Vector3(0.14, -1, -0.16).normalized(), Vector3(0.3, 0, 0.95), 0.070)
	bound(k, -0.18, 0.13, 0.0275, 0.0280, HIDE_D, [Color8(104, 66, 40), 0.75, 0.0, 12.0], HIDE, 6, func(y: float) -> float: return 0.009 * sin(y * 5.3 + 1.0)); k.tube(bez(Vector3(0, -0.255, 0.012), Vector3(0.06, -0.31, 0.03), Vector3(-0.05, -0.41, 0.03), Vector3(0, -0.262, -0.012), 20), [0.0036], HIDE_D, HIDE, 8)

static func maul(k: Mk, top: float) -> void:
	var st := [Color8(98, 95, 92), 0.82, 0.0, 12.0]; turned(k, -0.285, top + 0.160, 0.0245, 0.0290, OAK, WOOD); k.lathe(Vector3(0, -0.285, 0), -Y, [[-0.030, 0.0270], [-0.022, 0.0325], [0.000, 0.0345], [0.012, 0.0300], [0.018, 0.018], [0.019, 0.0]], OAK, WOOD, 32)
	# eight dressed faces, a wave cut along each, the ends a drum's
	var w := [[-0.214, 0.0880], [-0.204, 0.0990], [-0.165, 0.1020], [-0.125, 0.0985], [-0.112, 0.0950], [0.112, 0.0950], [0.125, 0.0985], [0.165, 0.1020], [0.204, 0.0990], [0.214, 0.0880]]
	k.prism(Vector3(0, top, 0), Z, Y, w.slice(0, 5), 8, st, WAVES, {}); k.prism(Vector3(0, top, 0), Z, Y, w.slice(4, 6), 8, st, HAMMERED, {"bh": 0.07}); k.prism(Vector3(0, top, 0), Z, Y, w.slice(5), 8, st, WAVES, {"u0": 0.37})
	for s: float in [1.0, -1.0]:
		var o := Vector3(0, top, s * 0.2135); var P := []; for i in 8: var a := TAU * (i + 0.5) / 8.0; P.append(Vector2(cos(a), sin(a)) * 0.0955)
		k.plate(P, Transform3D(Basis(X, Y, Z), o), 0.004, 0.0012, st, HAMMERED, {"bh": 0.19}); var n := Z * s
		k.lathe(o, n, [[0.0015, 0.082], [0.0045, 0.080], [0.0045, 0.080], [0.0045, 0.060], [0.0045, 0.060], [0.0020, 0.057]], st, FRET, 64); commas(k, o + n * 0.001, n, 0.052, [Color8(122, 118, 112), 0.8, 0.0, 12.0])
		# iron straps over the stone, riveted, and his gear in brass between them
		for v in range(8): var a := TAU * v / 8.0; var d := Y * cos(a) + X * sin(a); var e := Y * -sin(a) + X * cos(a); k.screw(Vector3(0, top, s * 0.088) + d * 0.1010, d, 0.0052, IRON, a); k.sheet([[Vector3(0, top, s * 0.088 - 0.0105) + d * 0.0995 - e * 0.0420, Vector3(0, top, s * 0.088 - 0.0105) + d * 0.0995 + e * 0.0420], [Vector3(0, top, s * 0.088 + 0.0105) + d * 0.0995 - e * 0.0420, Vector3(0, top, s * 0.088 + 0.0105) + d * 0.0995 + e * 0.0420]], [[Vector2(v * 0.5, 0), Vector2(v * 0.5 + 0.5, 0)], [Vector2(v * 0.5, 1), Vector2(v * 0.5 + 0.5, 1)]], BLACKIRON, HAMMERED, {"face": d})
		k.prism(Vector3(0, top, s * 0.088), Z, Y, [[-0.0125, 0.0940], [-0.0125, 0.0990], [-0.0115, 0.1005], [-0.0095, 0.1005], [-0.0090, 0.0990]], 8, BLACKIRON); k.prism(Vector3(0, top, s * 0.088), Z, Y, [[0.0090, 0.0990], [0.0095, 0.1005], [0.0115, 0.1005], [0.0125, 0.0990], [0.0125, 0.0940]], 8, BLACKIRON)
	for sx: float in [1.0, -1.0]: for z: float in [-0.160, 0.160]: k.gear(Vector3(sx * 0.1030, top, z), X * sx, 0.030, 0.006, 14, BRASS, 5); k.ball(Vector3(sx * 0.1060, top, z), Vector3(0.004, 0.0075, 0.0075), COPPER, -1, {"n": 14})
	# the sacred rope round its waist, paper streamers on it
	for q in 3: k.tube(range(65).map(func(i: int) -> Vector3: var a := TAU * i / 64.0; var oc := PI / 4.0; var d := fposmod(a + oc / 2.0, oc) - oc / 2.0; var r := 0.1005 / cos(d) * lerpf(1.0, cos(d), 0.5); return Vector3(sin(a) * (r + 0.0065), top + cos(a) * (r + 0.0065), (q - 1) * 0.0245 + 0.002 * sin(a * 3.0 + q))), [0.0125], HEMPC, ROPE, 12, {"loop": true, "up": Z, "reps": 5.0})
	for s: float in [1.0, -1.0]: for z: float in [-0.022, 0.022]:
		var o := Vector3(s * 0.118, top - 0.030, z)
		k.plate([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.016, -0.021), Vector2(0.025, -0.021), Vector2(0.025, -0.043), Vector2(0.034, -0.043), Vector2(0.034, -0.068), Vector2(0.018, -0.068), Vector2(0.018, -0.047), Vector2(0.009, -0.047), Vector2(0.009, -0.025), Vector2(0, -0.025)], Transform3D(Basis(Z * signf(z), Y, -X * signf(z)).rotated(Z, s * 0.12), o), 0.0010, 0.0002, [Color8(150, 142, 126), 0.9, 0.0, 12.0], -1)
	for i in 9: k.tube(range(29).map(func(j: int) -> Vector3: var a := TAU * j / 28.0; return Vector3(cos(a) * 0.0350, top - 0.118 - i * 0.0128 + 0.002 * sin(a + i), sin(a) * 0.0350)), [0.0068], HEMPC, ROPE, 9, {"loop": true, "up": Y})
	for s: float in [1.0, -1.0]: for q: float in [-1.0, 0.0, 1.0]: k.tube(bez(Vector3(q * 0.018, top - 0.118, s * 0.034), Vector3(q * 0.020, top - 0.095, s * 0.060), Vector3(q * 0.014, top - 0.108, s * 0.050), Vector3(q * 0.014, top - 0.104, s * 0.026), 8), [0.0062], HEMPC, ROPE, 8)
	k.plate([Vector2(-0.024, -0.005), Vector2(0.024, -0.005), Vector2(0.020, 0.006), Vector2(-0.020, 0.006)], Transform3D(Basis(Z, Y, -X), Vector3(0, top + 0.164, 0)), 0.008, 0.001, WALNUT, WOOD); hoop(k, 0.19, 0.0255, 0.020, BRASS, VINE); bound(k, -0.22, 0.15, 0.0262, 0.0275, HIDE_D, [Color8(112, 72, 42), 0.75, 0.0, 12.0], HIDE, 7)

static func drum(k: Mk, top: float, O: Array, m: Array, band := -1, n := 72) -> void: k.lathe(Vector3(0, top, 0), Z, O, m, band, n)   # turned about the line of the blow

static func mallet(k: Mk, top: float) -> void:
	turned(k, -0.290, top + 0.150, 0.0240, 0.0280, REDL, CLOUD); var iron := INLAID
	for s: float in [1.0, -1.0]:
		drum(k, top, [[s * 0.030, 0.1290], [s * 0.095, 0.1282], [s * 0.095, 0.1282], [s * 0.160, 0.1262]] if s > 0 else [[-0.160, 0.1262], [-0.095, 0.1282], [-0.095, 0.1282], [-0.030, 0.1290]], iron, STORM)
		var o := Vector3(0, top, s * 0.214); var n := Z * s
		k.lathe(o, n, [[-0.006, 0.1270], [0.006, 0.1262], [0.016, 0.1200], [0.021, 0.1080], [0.021, 0.1080], [0.021, 0.0800], [0.021, 0.0800], [0.017, 0.0770], [0.016, 0.0], ], BLACKIRON, FRET, 72); k.lathe(o, n, [[0.0205, 0.1085], [0.0235, 0.1060], [0.0235, 0.1020], [0.0205, 0.0995]], GOLD, -1, 72); k.lathe(o, n, [[0.0185, 0.0830], [0.0240, 0.0805], [0.0240, 0.0765], [0.0165, 0.0745]], GOLD, ROPE, 72)
		k.lathe(o, n, [[0.0160, 0.0740], [0.0175, 0.0400], [0.0180, 0.0]], [Color8(112, 16, 14), 0.2, 0.0, 3.0], -1, 48); commas(k, o + n * 0.017, n, 0.064, GOLD); for i in 12: var a := TAU * i / 12.0; k.ball(o + n * 0.0215 + (X * cos(a) + Y * sin(a)) * 0.0905, Vector3(0.0062, 0.0062, 0.0050), GOLD, -1, {"n": 12})
	for z: float in [-0.185, 0.0, 0.185]:
		drum(k, top, [[z - 0.030, 0.1240], [z - 0.0295, 0.1370], [z - 0.0260, 0.1415], [z - 0.0215, 0.1400], [z - 0.0200, 0.1372], [z - 0.0200, 0.1372], [z + 0.0200, 0.1372], [z + 0.0200, 0.1372], [z + 0.0215, 0.1400], [z + 0.0260, 0.1415], [z + 0.0295, 0.1370], [z + 0.030, 0.1240]], GOLD, VINE, 72)
		for i in 16: var a := TAU * (i + 0.5) / 16.0; for q: float in [-1.0, 1.0]: k.ball(Vector3(cos(a) * 0.1408, top + sin(a) * 0.1408, z + q * 0.0238), Vector3.ONE * 0.0040, BRIGHT, -1, {"n": 8})
	for i in 8: var a := TAU * (i + 0.5) / 8.0; var d := Vector3(cos(a), sin(a), 0); for z: float in [-0.093, 0.093]: k.loft([[Vector3(0, top, z - 0.062) + d * 0.1282, d.cross(Z), d, 0.0030, 0.0030, 2.4], [Vector3(0, top, z) + d * 0.1292, d.cross(Z), d, 0.0062, 0.0046, 2.4], [Vector3(0, top, z + 0.062) + d * 0.1282, d.cross(Z), d, 0.0030, 0.0030, 2.4]], GOLD, -1, 14); k.blossom(Vector3(0, top, z) + d * 0.1325, d, 0.0135, GOLD, a)
	for s: float in [1.0, -1.0]: k.plate([Vector2(-0.014, -0.13), Vector2(0.014, -0.13), Vector2(0.017, -0.02), Vector2(0.014, 0.10), Vector2(-0.014, 0.10), Vector2(-0.017, -0.02)], Transform3D(Basis(Z * -s, Y, X * s), Vector3(s * 0.0270, top - 0.235, 0)), 0.006, 0.0012, INLAID, VINE, {"bh": 0.034, "fold": 3}); for y: float in [-0.16, -0.24, -0.325]: k.screw(Vector3(s * 0.0300, top + y, 0), X * s, 0.0062, GOLD, y * 40.0)
	hoop(k, top - 0.145, 0.0305, 0.026, GOLD, FRET, 0.0, 1.04); hoop(k, top - 0.365, 0.0300, 0.026, GOLD, FRET, 0.0, 1.04); k.lathe(Vector3(0, top + 0.132, 0), Y, [[0.0, 0.0380], [0.004, 0.0430], [0.012, 0.0400], [0.016, 0.0300], [0.016, 0.0300], [0.026, 0.0240], [0.034, 0.0150], [0.038, 0.0130], [0.044, 0.0180], [0.052, 0.0170], [0.062, 0.0060], [0.064, 0.0]], GOLD, SMALL, 40)
	bound(k, -0.24, 0.15, 0.0260, 0.0275, SILK_K, [Color8(170, 150, 116), 0.42, 0.0, 12.0], RAY, 8); k.lathe(Vector3(0, -0.262, 0), -Y, [[-0.012, 0.0270], [-0.008, 0.0325], [-0.002, 0.0330], [0.000, 0.0310], [0.000, 0.0310], [0.030, 0.0330], [0.040, 0.0280], [0.046, 0.0150], [0.047, 0.0]], GOLD, VINE, 36); tassel(k, Vector3(0.020, -0.302, 0.012), Color8(150, 26, 20), 0.050, GOLD)

static func beak(k: Mk, C: Array, r: float, fl: float, m: Array) -> void:   # a raven's beak out of the back, its ridge sharp
	var P := []; var T := []; var n := C.size()
	for i in n:
		var u := i / float(n - 1); var q := r * pow(1.0 - u, 0.72) + 0.0006; var t: Vector3 = (C[mini(i + 1, n - 1)] - C[maxi(i - 1, 0)]).normalized(); var up := X.cross(t).normalized(); if up.y < 0.0: up = -up
		P.append(range(25).map(func(j: int) -> Vector3: var a := TAU * j / 24.0; var c := cos(a); return C[i] + X * q * fl * signf(c) * pow(absf(c), 1.15) + up * q * sin(a))); T.append(range(25).map(func(j: int) -> Vector2: return Vector2(u * 1.1, 0.5 + 0.48 * sin(TAU * j / 24.0))))
	k.sheet(P, T, m, DAMASK, {"loop_j": true})

static func slab(k: Mk, top: float, O: Array, hx: float, ch: float, m: Array, band: int, o := {}) -> void:   # a forged block: outline in (z, y), faces to +-x
	k.plate(O.map(func(p: Array) -> Vector2: return Vector2(-p[0], p[1])), Transform3D(Basis(-Z, Y, X), Vector3(0, top, 0)), hx * 2.0, ch, m, band, o)

static func war(k: Mk, top: float) -> void:
	turned(k, -0.335, top + 0.115, 0.0245, 0.0295, BLACK, CLOUD)
	slab(k, top, [[-0.120, 0.088], [-0.060, 0.123], [0.100, 0.123], [0.190, 0.116], [0.214, 0.108], [0.214, -0.108], [0.190, -0.116], [0.100, -0.123], [-0.060, -0.123], [-0.120, -0.088]], 0.099, 0.010, INLAID, CLOUD, {"bh": 0.123, "fold": 2})
	for s: float in [1.0, -1.0]:   # the side: a red field in a gold frame, a mask of a demon on it
		var t := Transform3D(Basis(-Z * 1.0, Y, X) if s > 0 else Basis(Z, Y, -X), Vector3(s * 0.100, top, 0.020)); var O := [Vector2(-0.108, 0.070), Vector2(-0.082, 0.090), Vector2(0.082, 0.090), Vector2(0.108, 0.070), Vector2(0.108, -0.070), Vector2(0.082, -0.090), Vector2(-0.082, -0.090), Vector2(-0.108, -0.070)]
		k.plate(O, t, 0.008, 0.0015, REDL, CLOUD, {"bh": 0.09, "fold": 2}); k.tube((O + [O[0]]).map(func(q: Vector2) -> Vector3: return t * Vector3(q.x, q.y, 0.0042)), [0.0042], GOLD, ROPE, 8, {"loop": true, "up": X * s})
		var b := k.V.size(); oni(k); k.move(t * Transform3D(Basis.from_scale(Vector3.ONE * 1.12), Vector3(0, -0.004, 0.004)), b)
	for q in [[-0.088, 0.113], [0.165, 0.119]]:
		for s: float in [1.0, -1.0]:
			k.plate([Vector2(-0.0135, -q[1]), Vector2(0.0135, -q[1]), Vector2(0.0135, q[1]), Vector2(-0.0135, q[1])], Transform3D(Basis(Z * -s, Y, X * s), Vector3(s * 0.1010, top, q[0])), 0.010, 0.0016, GOLD, -1); k.plate([Vector2(-0.100, -0.0135), Vector2(0.100, -0.0135), Vector2(0.100, 0.0135), Vector2(-0.100, 0.0135)], Transform3D(Basis(X * s, Z * -1.0, Y * s), Vector3(0, top + s * (q[1] + 0.0035), q[0])), 0.010, 0.0016, GOLD, FRET)
			for y: float in [-0.8, -0.27, 0.27, 0.8]: k.ball(Vector3(s * 0.1058, top + y * q[1], q[0]), Vector3(0.0050, 0.0068, 0.0068), BRIGHT, -1, {"n": 12})
	# the striking face: nine ground teeth on a black plate
	slab(k, top, [[0.212, 0.118], [0.236, 0.127], [0.246, 0.118], [0.246, -0.118], [0.236, -0.127], [0.212, -0.118]], 0.120, 0.006, BLACKIRON, HAMMERED, {"bh": 0.1})
	for i in range(-1, 2): for j in range(-1, 2):
		var c := Vector3(i * 0.074, top + j * 0.077, 0.243); k.plate([Vector2(-0.034, -0.034), Vector2(0.034, -0.034), Vector2(0.034, 0.034), Vector2(-0.034, 0.034)], Transform3D(Basis(), c), 0.008, 0.002, GOLD if (i + j) % 2 == 0 else COPPER, -1); var R := [0.0305, 0.0305, 0.0235, 0.0006]; var H := [0.003, 0.0060, 0.0190, 0.0570]
		for f in 4: var a := PI / 2.0 * f; var d := X * cos(a) + Y * sin(a); var e := X * -sin(a) + Y * cos(a); k.sheet(range(4).map(func(z: int) -> Array: return [c + d * R[z] - e * R[z] + Z * H[z], c + d * R[z] + Z * H[z], c + d * R[z] + e * R[z] + Z * H[z]]), range(4).map(func(z: int) -> Array: return [Vector2(f * 0.25 - R[z] * 2.0, z / 3.0), Vector2(f * 0.25, z / 3.0), Vector2(f * 0.25 + R[z] * 2.0, z / 3.0)]), BLADE, DAMASK, {"face": d + Z * 0.5})
	beak(k, bez(Vector3(0, top + 0.022, -0.095), Vector3(0, top + 0.045, -0.200), Vector3(0, top + 0.010, -0.300), Vector3(0, top - 0.080, -0.375), 26), 0.062, 0.68, BLADE); k.lathe(Vector3(0, top + 0.026, -0.120), Vector3(0, 0.1, -1), [[-0.014, 0.046], [-0.012, 0.0600], [-0.006, 0.0650], [0.000, 0.0610], [0.0, 0.0610], [0.014, 0.0560], [0.014, 0.0560], [0.018, 0.0580], [0.021, 0.0545], [0.021, 0.046]], GOLD, FRET, 44)
	k.lathe(Vector3(0, top + 0.118, 0), Y, [[0.0, 0.050], [0.004, 0.0570], [0.014, 0.0560], [0.020, 0.0480], [0.020, 0.0480], [0.040, 0.0360], [0.062, 0.0280], [0.062, 0.0280], [0.066, 0.0320], [0.074, 0.0320], [0.080, 0.0240], [0.080, 0.0]], GOLD, CLOUD, 40); spike(k, Vector3(0, top + 0.190, 0), Y, X, [[0.0, 0.016, 0.014], [0.035, 0.026, 0.017], [0.070, 0.021, 0.013], [0.170, 0.0008, 0.0006]])
	for i in 60: var a := TAU * i * 0.381966; var d := Vector3(cos(a), 0, sin(a)); var j := ((i * 7) % 5) * 0.007; var sw := Vector3(0.006 * sin(i * 2.0), 0, 0.006 * cos(i * 3.0)); k.tube(bez(Vector3(0, top - 0.150, 0) + d * 0.030, Vector3(0, top - 0.165, 0) + d * 0.050, Vector3(0, top - 0.215, 0) + d * 0.056 + sw, Vector3(0, top - 0.268 - j, 0) + d * 0.050 + sw * 1.6, 6), [0.0034, 0.0040, 0.0044, 0.0042, 0.0034, 0.0022, 0.0005], [Color8(124 + (i % 3) * 14, 16, 14), 0.7, 0.0, 12.0], ROPE, 5)   # a collar of red horsehair
	hoop(k, top - 0.146, 0.0315, 0.022, GOLD, FRET); hoop(k, top - 0.345, 0.0290, 0.026, GOLD, VINE); hoop(k, 0.205, 0.0280, 0.026, GOLD, VINE)
	bound(k, -0.285, 0.185, 0.0268, 0.0282, SILK_R, [Color8(40, 30, 30), 0.4, 0.0, 12.0], RAY, 10); k.lathe(Vector3(0, -0.335, 0), -Y, [[-0.048, 0.0280], [-0.044, 0.0335], [-0.034, 0.0345], [-0.030, 0.0320], [-0.030, 0.0320], [0.000, 0.0360], [0.012, 0.0380], [0.020, 0.0350], [0.020, 0.0350], [0.040, 0.0240], [0.066, 0.0100], [0.086, 0.0]], GOLD, CLOUD, 36)

## a demon's mask, 0.13 high, facing +z: brows, horns, tusks, burning eyes
static func oni(k: Mk) -> void:
	var P := []; var T := []; var n := 28
	for i in n + 1:
		var v := i / float(n); var A := []; var B := []; var w: float = knots([[0.0, 0.020], [0.15, 0.040], [0.45, 0.051], [0.7, 0.046], [0.88, 0.032], [1.0, 0.016]], v)
		for j in n + 1:
			var u := j / float(n) * 2.0 - 1.0; var x := u * w; var y := lerpf(0.058, -0.062, v); var z := 0.019 * pow(maxf(0.0, 1.0 - pow(absf(u), 2.6)), 0.5) * pow(maxf(0.0, sin(PI * clampf(v * 0.9 + 0.07, 0, 1))), 0.4)
			z += 0.014 * exp(-pow(x / 0.0085, 2.0) - pow((y + 0.006) / 0.016, 2.0)) + 0.006 * exp(-pow((absf(x) - 0.009) / 0.006, 2.0) - pow((y + 0.014) / 0.007, 2.0))   # nose
			z += 0.0085 * exp(-pow((y - 0.026 - absf(x) * 0.35) / 0.0065, 2.0)) * smoothstep(0.046, 0.03, absf(x)) * smoothstep(0.0, 0.008, absf(x)) - 0.0100 * exp(-pow((absf(x) - 0.021) / 0.010, 2.0) - pow((y - 0.012) / 0.0075, 2.0))   # brows, sockets
			z += 0.0060 * exp(-pow((absf(x) - 0.030) / 0.010, 2.0) - pow((y + 0.012) / 0.010, 2.0)) - 0.0110 * exp(-pow(x / 0.023, 4.0) - pow((y + 0.036 - x * x * 6.0) / 0.0070, 2.0)) + 0.004 * exp(-pow(x / 0.014, 2.0) - pow((y + 0.056) / 0.007, 2.0))   # cheeks, mouth, chin
			A.append(Vector3(x, y, maxf(0.0, z))); B.append(Vector2(0.2, 0.5))
		P.append(A); T.append(B)
	k.sheet(P, T, GOLD, -1, {"face": Z})
	for s: float in [1.0, -1.0]:
		k.ball(Vector3(s * 0.021, 0.0115, 0.0110), Vector3(0.0066, 0.0044, 0.0040), FIRE, -1, {"n": 12, "glow": 1.3}); k.tube(bez(Vector3(s * 0.026, 0.044, 0.012), Vector3(s * 0.036, 0.062, 0.022), Vector3(s * 0.060, 0.068, 0.020), Vector3(s * 0.066, 0.088, 0.016), 12), range(13).map(func(i: int) -> float: return lerpf(0.0082, 0.0006, pow(i / 12.0, 1.1))), BONE, ROPE, 12)
		k.tube(bez(Vector3(s * 0.015, -0.042, 0.014), Vector3(s * 0.019, -0.034, 0.022), Vector3(s * 0.020, -0.026, 0.022), Vector3(s * 0.0175, -0.018, 0.020), 8), range(9).map(func(i: int) -> float: return lerpf(0.0040, 0.0004, i / 8.0)), BONE, -1, 9)
		for i in 2: k.tube([Vector3(s * (0.004 + i * 0.006), -0.0295, 0.012), Vector3(s * (0.004 + i * 0.006), -0.034, 0.014)], [0.0026, 0.0018], BONE, -1, 7)

static func rocket(k: Mk, top: float) -> void:
	var HOT := [Color8(255, 112, 30), 0.4, 0.0, 6.0]; turned(k, -0.350, top - 0.010, 0.0260, 0.0330, BLACK, DRAGON, none, 0.085)
	slab(k, top, [[-0.220, 0.100], [-0.150, 0.165], [0.170, 0.165], [0.235, 0.130], [0.235, -0.130], [0.170, -0.165], [-0.150, -0.165], [-0.220, -0.100]], 0.125, 0.018, INLAID, CLOUD, {"bh": 0.11, "fold": 3})
	for z: float in [-0.147, 0.180]:   # two gold straps about the furnace
		for s: float in [1.0, -1.0]:
			k.plate([Vector2(-0.0125, -0.168), Vector2(0.0125, -0.168), Vector2(0.0125, 0.168), Vector2(-0.0125, 0.168)], Transform3D(Basis(Z * -s, Y, X * s), Vector3(s * 0.1265, top, z)), 0.010, 0.0016, GOLD, -1); k.plate([Vector2(-0.128, -0.0125), Vector2(0.128, -0.0125), Vector2(0.128, 0.0125), Vector2(-0.128, 0.0125)], Transform3D(Basis(X * s, -Z, Y * s), Vector3(0, top + s * 0.1675, z)), 0.010, 0.0016, GOLD, FRET)
			for y in 7: k.ball(Vector3(s * 0.1318, top - 0.145 + y * 0.0483, z), Vector3(0.0048, 0.0066, 0.0066), BRIGHT if y % 2 else COPPER, -1, {"n": 12})
	for s: float in [1.0, -1.0]:   # the furnace door: fire behind a wheel that turns
		var n := X * s; var o := Vector3(s * 0.125, top, 0.016)
		k.lathe(o, n, [[-0.004, 0.1270], [0.010, 0.1255], [0.016, 0.1200], [0.016, 0.1200], [0.017, 0.1030], [0.017, 0.1030], [0.012, 0.0975], [0.001, 0.0960]], GOLD, FRET, 72); k.lathe(o, n, [[0.0155, 0.1215], [0.0195, 0.1195], [0.0195, 0.1165], [0.0155, 0.1145]], COPPER, ROPE, 72)
		for i in 12: var a := TAU * (i + 0.5) / 12.0; k.ball(o + n * 0.0165 + (Y * cos(a) + Z * sin(a)) * 0.1215, Vector3(0.0045, 0.0052, 0.0052), BRIGHT, -1, {"n": 10})
		k.lathe(o, n, [[0.0015, 0.0965], [0.0020, 0.0700], [0.0020, 0.0]], HOT, -1, 40, {"glow": 1.5}); for i in 9: var a := TAU * i / 9.0; k.tube(range(7).map(func(j: int) -> Vector3: var q := j / 6.0; var w := a + 0.5 * q; return o + n * 0.0030 + (Y * cos(w) + Z * sin(w)) * lerpf(0.090, 0.030, q)), [[0.0052, 0.0016], [0.0062, 0.0018], [0.0054, 0.0016], [0.0046, 0.0016], [0.0036, 0.0014], [0.0024, 0.0012], [0.0006, 0.0006]], [Color8(120, 26, 10), 0.5, 0.0, 6.0], -1, 7, {"up": n, "fixed_up": true, "glow": 1.0})
		var b := k.V.size(); k.gear(o + n * 0.0115, n, 0.0880, 0.0100, 18, [Color8(66, 60, 62), 0.34, 1.0, 16.0], 6); k.gear(o + n * 0.0175, n, 0.0430, 0.0080, 12, [Color8(214, 146, 58), 0.24, 1.0, 16.0], 5); for i in 6: var a := TAU * (i + 0.5) / 6.0; k.ball(o + n * 0.0175 + (Y * cos(a) + Z * sin(a)) * 0.0655, Vector3.ONE * 0.0050, [Color8(214, 146, 58), 0.24, 1.0, 16.0], -1, {"n": 10})
		spin_at(k, b, top, 0.016, 1.4 * s); k.ball(o + n * 0.0215, Vector3(0.0120, 0.0150, 0.0150), HOT, -1, {"n": 18, "glow": 1.2})
	# the striking disc: a neck, a chased rim, teeth, his three commas
	drum(k, top, [[0.222, 0.1480], [0.238, 0.1500], [0.256, 0.1340], [0.285, 0.1370], [0.300, 0.1500]], BLACKIRON, SMALL); drum(k, top, [[0.298, 0.1500], [0.318, 0.1740], [0.330, 0.1960]], GOLD, CLOUD, 84); drum(k, top, [[0.330, 0.1960], [0.336, 0.2070], [0.340, 0.2085], [0.340, 0.2085], [0.376, 0.2100], [0.376, 0.2100], [0.382, 0.2080], [0.390, 0.1950], [0.390, 0.1950], [0.394, 0.1880], [0.394, 0.1470], [0.394, 0.1470], [0.398, 0.1430], [0.398, 0.1090], [0.398, 0.1090]], [Color8(52, 48, 54), 0.34, 0.95, 4.0], DRAGON, 96); drum(k, top, [[0.398, 0.1100], [0.399, 0.0]], REDL, -1, 64)
	for q in [[0.137, 0.258, 0.0075], [0.2100, 0.342, 0.0045], [0.2100, 0.377, 0.0045], [0.187, 0.3960, 0.0045], [0.145, 0.3975, 0.0045], [0.112, 0.3985, 0.0070]]: k.tube(range(85).map(func(i: int) -> Vector3: var a := TAU * i / 84.0; return Vector3(cos(a) * q[0], top + sin(a) * q[0], q[1])), [q[2]], GOLD, ROPE, 9, {"loop": true, "up": Z})
	commas(k, Vector3(0, top, 0.398), Z, 0.100, GOLD)
	for i in 8: var a := TAU * (i + 0.5) / 8.0; var c := Vector3(cos(a) * 0.167, top + sin(a) * 0.167, 0.392); k.lathe(c, Z, [[-0.001, 0.0210], [0.005, 0.0190], [0.007, 0.0165]], GOLD, -1, 20); spike(k, c + Z * 0.004, Z, Vector3(-sin(a), cos(a), 0), [[0.0, 0.0150, 0.0150], [0.010, 0.0130, 0.0130], [0.036, 0.0005, 0.0005]])
	for i in 16: var a := TAU * i / 16.0; var d := Vector3(cos(a), sin(a), 0); k.ball(Vector3(0, top, 0.359) + d * 0.1990 + Z * 0.0315, Vector3.ONE * 0.0050, BRIGHT, -1, {"n": 8})
	# four engines: copper trumpets with cooling fins, blue fire deep in them (their mouths: ham_jets.gd)
	for x: float in [-0.078, 0.078]: for y: float in [-0.095, 0.095]:
		var C := bez(Vector3(x, top + y, -0.195), Vector3(x, top + y, -0.235), Vector3(x * 1.10, top + y * 1.14, -0.285), Vector3(x * 1.16, top + y * 1.2, -0.325), 20); var d: Vector3 = (C[-1] - C[-3]).normalized()
		k.tube(C, range(21).map(func(i: int) -> float: return 0.026 + 0.021 * pow(i / 20.0, 3.0)), COPPER, SMALL, 24); k.tube([C[-1] + d * 0.001, C[-3], C[-7]], [0.0430, 0.0350, 0.0200], SOOT, -1, 24, {"shade": 0.5}); k.lathe(C[-1], d, [[-0.006, 0.0460], [-0.003, 0.0520], [0.002, 0.0525], [0.004, 0.0480], [0.002, 0.0420]], GOLD, ROPE, 32)
		for i: int in [3, 6, 9, 12]: k.lathe(C[i], (C[i + 1] - C[i - 1]).normalized(), [[-0.0022, 0.024], [-0.0018, 0.0330 + i * 0.0004], [0.0018, 0.0330 + i * 0.0004], [0.0022, 0.024]], GOLD if i % 2 else BLACKIRON, -1, 28)
		k.lathe(C[-1], d, [[-0.0085, 0.0385], [-0.0060, 0.0200], [-0.0050, 0.0]], [Color8(40, 140, 255), 0.4, 0.0, 6.0], -1, 24, {"glow": 1.5})
	k.lathe(Vector3(0, top, -0.212), -Z, [[0.0, 0.070], [0.006, 0.0720], [0.014, 0.0660], [0.014, 0.0660], [0.030, 0.0560], [0.030, 0.0560], [0.034, 0.0590], [0.040, 0.0560], [0.040, 0.030]], GOLD, CLOUD, 40); spike(k, Vector3(0, top, -0.240), -Z, X, [[0.0, 0.046, 0.046], [0.022, 0.056, 0.056], [0.060, 0.036, 0.036], [0.182, 0.0008, 0.0008]])
	for q in [[0.070, 0.185, 0.075, 18, 2.0, [Color8(214, 146, 58), 0.24, 1.0, 16.0]], [-0.058, 0.181, 0.056, 14, -2.67, [Color8(168, 172, 184), 0.24, 1.0, 16.0]]]:   # the works on its back turn
		var b := k.V.size(); k.gear(Vector3(0.030, top + q[1], q[0]), X, q[2], 0.022, q[3], q[5], 6, 0.1); spin_at(k, b, top + q[1], q[0], q[4]); k.lathe(Vector3(-0.015, top + q[1], q[0]), X, [[0.0, 0.0], [0.0, 0.0100], [0.090, 0.0100], [0.090, 0.0]], GOLD, -1, 20)
		for x: float in [-0.008, 0.068]: k.plate([Vector2(-0.024, -0.030), Vector2(0.024, -0.030), Vector2(0.015, 0.018), Vector2(0.0, 0.026), Vector2(-0.015, 0.018)], Transform3D(Basis(-Z, Y, X), Vector3(x, top + q[1] - 0.005, q[0])), 0.011, 0.002, BLACKIRON, HAMMERED); k.screw(Vector3(x + signf(x) * 0.007, top + q[1], q[0]), X * signf(x), 0.0085, COPPER)
	for s: float in [1.0, -1.0]: k.tube(bez(Vector3(s * 0.064, top - 0.150, 0), Vector3(s * 0.058, top - 0.25, 0.010), Vector3(s * 0.038, top - 0.32, 0), Vector3(s * 0.041, 0.285, 0), 22), [0.0105], COPPER, ROPE, 14, {"reps": 6.0})
	for y: float in [top - 0.195, top - 0.36, 0.27]: hoop(k, y, 0.0365, 0.030, GOLD, FRET, 0.0, 1.42); for s: float in [1.0, -1.0]: k.screw(Vector3(s * 0.0545, y, 0), X * s, 0.0075, BRIGHT, y * 30.0)
	bound(k, -0.300, 0.235, 0.0285, 0.0300, SILK_R, [Color8(40, 30, 30), 0.4, 0.0, 12.0], RAY, 11); k.lathe(Vector3(0, -0.352, 0), -Y, [[-0.050, 0.0300], [-0.046, 0.0365], [-0.034, 0.0375], [-0.030, 0.0340], [-0.030, 0.0340], [0.008, 0.0400], [0.022, 0.0450], [0.030, 0.0420], [0.030, 0.0420], [0.046, 0.0320], [0.058, 0.0160], [0.062, 0.0]], GOLD, CLOUD, 40)
	for i in 10: var a := TAU * i / 10.0; var d := Vector3(cos(a), 0, sin(a)); spike(k, Vector3(0, -0.376, 0) + d * 0.038, (d - Y * 0.25).normalized(), Vector3(-sin(a), 0, cos(a)), [[0.0, 0.0085, 0.0080], [0.010, 0.0080, 0.0075], [0.034, 0.0005, 0.0005]], GOLD, -1)

# ---- axes
## a dragon in relief on the cheek of the last axe: it climbs the crescent after a burning pearl. P(s, t) = the cheek, sg = which side
static func dragon(k: Mk, P: Callable, sg: float, GOLD := GOLD, COPPER := COPPER, FIRE := FIRE, glow := 1.3) -> void:
	var n := X * sg; var on := func(s: float, t: float, h: float) -> Vector3: var q: Vector3 = P.call(s, t); return Vector3(sg * (q.x + h), q.y, q.z)
	var A := []; var R := []; var N := 64
	for i in N + 1:
		var u := i / float(N); A.append(on.call(lerpf(0.93, 0.20, u), 0.47 + 0.115 * sin(u * 13.5 + 0.4) * (0.5 + 0.5 * sin(PI * minf(1.0, u * 1.2))), 0.0012)); var r := 0.0016 + 0.0108 * pow(sin(PI * minf(1.0, 0.03 + u * 0.66)), 0.85) * (1.0 - 0.22 * smoothstep(0.85, 1.0, u)); R.append([r, r * 0.72])
	k.tube(A, R, GOLD, SMALL, 14, {"up": n, "fixed_up": true})
	for i in range(4, N - 1, 2):   # the comb on its back
		var d: Vector3 = (A[i + 1] - A[i - 1]).normalized(); var e := d.cross(n) * sg; var r: float = R[i][0]; k.tube([A[i] + e * r * 0.75, A[i] + e * (r * 1.25 + 0.0030) - d * 0.0025, A[i] + e * (r * 1.4 + 0.0070) - d * 0.0070], [[0.0034, 0.0016], [0.0022, 0.0012], [0.0003, 0.0003]], COPPER, -1, 7, {"up": n, "fixed_up": true})
	for q in [[20, 1.0], [27, -1.0], [44, 1.0], [50, -1.0]]:   # legs, three claws and a spur
		var i: int = q[0]; var d: Vector3 = (A[i + 1] - A[i - 1]).normalized(); var e := d.cross(n) * sg * float(q[1]); var r: float = R[i][0]; var kn: Vector3 = A[i] + e * (r + 0.010) - d * 0.006; var f: Vector3 = A[i] + e * (r + 0.014) + d * 0.016
		k.tube([A[i], A[i] + e * r * 0.9 - d * 0.003, kn, (kn + f) * 0.5 + e * 0.001, f], [[0.0072, 0.0048], [0.0070, 0.0046], [0.0046, 0.0036], [0.0036, 0.0030], [0.0034, 0.0030]], GOLD, SMALL, 10, {"up": n, "fixed_up": true})
		for c: float in [-0.9, -0.1, 0.7, 2.6]: var v := d * cos(c) + e * sin(c); k.tube([f, f + v * 0.0070 + n * 0.0012, f + (v * 0.0125 + d * 0.0015)], [0.0021, 0.0016, 0.0002], BRIGHT, -1, 7)
	var h: Vector3 = A[N]; var d: Vector3 = (A[N] - A[N - 2]).normalized(); var e := d.cross(n) * sg   # the head: brow, snout, jaw, horns, mane, whiskers
	k.loft([[h - d * 0.004, e, n, 0.0100, 0.0070, 2.2], [h + d * 0.004, e, n, 0.0122, 0.0086, 2.3], [h + d * 0.011, e, n, 0.0100, 0.0078, 2.3], [h + d * 0.018, e, n, 0.0068, 0.0060, 2.4], [h + d * 0.027, e, n, 0.0064, 0.0056, 2.3], [h + d * 0.031, e, n, 0.0046, 0.0038, 2.2]], GOLD, SMALL, 20, {"bh": 0.02})
	for q: float in [1.0, -1.0]:
		k.ball(h + d * 0.0075 + e * q * 0.0068 + n * 0.0058, Vector3.ONE * 0.0023, FIRE, -1, {"n": 10, "glow": 1.3}); k.tube([h + d * 0.014 + e * q * 0.0045 + n * 0.0070, h + d * 0.008 + e * q * 0.0078 + n * 0.0082, h + d * 0.001 + e * q * 0.0100 + n * 0.0070], [0.0010, 0.0022, 0.0008], COPPER, -1, 7); k.ball(h + d * 0.0285 + e * q * 0.0030 + n * 0.0044, Vector3.ONE * 0.0019, GOLD, -1, {"n": 8})
		k.tube(bez(h + e * q * 0.0070 + n * 0.0060, h - d * 0.012 + e * q * 0.0150 + n * 0.0080, h - d * 0.024 + e * q * 0.0120 + n * 0.0075, h - d * 0.036 + e * q * 0.0200 + n * 0.0050, 12), range(13).map(func(i: int) -> float: return lerpf(0.0030, 0.0004, i / 12.0)), BONE, ROPE, 8)
		k.tube(bez(h + d * 0.026 + e * q * 0.0055 + n * 0.003, h + d * 0.040 + e * q * 0.016 + n * 0.005, h + d * 0.018 + e * q * 0.030 + n * 0.005, h + d * 0.030 + e * q * 0.040 + n * 0.003, 14), range(15).map(func(i: int) -> float: return lerpf(0.0013, 0.0003, i / 14.0)), BRIGHT, -1, 6)
		for m in 4: k.tube(bez(h - d * 0.002 + e * q * (0.004 + 0.002 * m), h - d * (0.012 + 0.002 * m) + e * q * (0.009 + 0.004 * m) + n * 0.003, h - d * (0.018 + 0.002 * m) + e * q * (0.008 + 0.004 * m) + n * 0.002, h - d * (0.030 - 0.003 * m) + e * q * (0.013 + 0.004 * m) + n * 0.001, 8), [0.0022, 0.0023, 0.0021, 0.0019, 0.0016, 0.0013, 0.0010, 0.0006, 0.0002], COPPER, -1, 6)
		for m in 3: k.tube([h + d * (0.018 + m * 0.005) + e * q * 0.0062 + n * 0.0015, h + d * (0.018 + m * 0.005) + e * q * 0.0090 - n * 0.0003], [0.0013, 0.0003], BRIGHT, -1, 6)
	var pl: Vector3 = on.call(0.075, 0.50, 0.0040); k.ball(pl, Vector3(0.0070, 0.0095, 0.0095), FIRE, -1, {"n": 18, "glow": 1.2})
	for i in 7: var a := TAU * i / 7.0; var v := Y * cos(a) + Z * sin(a); var w := n.cross(v); k.tube([pl + v * 0.0095 - n * 0.002, pl + v * 0.0140 + w * 0.0030 - n * 0.002, pl + v * 0.0160 + w * 0.0090 - n * 0.002], [[0.0030, 0.0016], [0.0022, 0.0014], [0.0003, 0.0003]], GOLD, -1, 7, {"up": n, "fixed_up": true})

## the point of the cheek that lies at (y, z), lifted a little; the relief is drawn flat and laid on with this
static func onto(P: Callable, y: float, z: float, sg: float, lift := 0.0004) -> Vector3:
	var st := Vector2(0.5, 0.45)
	for i in 14:
		var q: Vector3 = P.call(st.x, st.y); var a: Vector3 = (P.call(st.x + 0.01, st.y) - q) * 100.0; var b: Vector3 = (P.call(st.x, st.y + 0.01) - q) * 100.0
		var d := a.y * b.z - a.z * b.y; if absf(d) < 1e-9: break
		var ey := y - q.y; var ez := z - q.z; st += Vector2((ey * b.z - ez * b.y) / d, (a.y * ez - a.z * ey) / d) * 0.8; st = st.clamp(Vector2(0.0, 0.1), Vector2(1.0, 0.72))
	var c: Vector3 = P.call(st.x, st.y); return Vector3((c.x + lift) * sg, y, z)
## a stem from a that winds up round c (flat points: x = forward, y = up), with leaves along it if asked
static func curl(k: Mk, P: Callable, sg: float, a: Vector2, c: Vector2, r: float, turn: float, w: float, m: Array, leaves := 0, turns := 1.6) -> void:
	var L: Array = []; var d := (c - a).normalized(); var side := Vector2(-d.y, d.x) * -turn; var t0 := (side).angle(); var into := c + side * r
	for i in 16: var u := i / 16.0; L.append(a.lerp(into - d * a.distance_to(into) * 0.45, u).lerp((into - d * a.distance_to(into) * 0.45).lerp(into, u), u))
	for i in 36: var u := i / 35.0; var w1 := t0 + turn * TAU * turns * u; L.append(c + Vector2(cos(w1), sin(w1)) * r * (1.0 - 0.78 * u))
	var n := L.size(); k.tube(L.map(func(q: Vector2) -> Vector3: return onto(P, q.y, q.x, sg)), range(n).map(func(i: int) -> Array: var u := i / float(n - 1); return [w * (0.35 + 0.85 * sin(PI * minf(u * 0.8 + 0.12, 1.0))), w * 0.75]), m, -1, 7, {"up": X * sg, "fixed_up": true})
	var e: Vector2 = L[n - 1]; k.ball(onto(P, e.y, e.x, sg), Vector3(w * 1.0, w * 1.7, w * 1.7), m, -1, {"n": 10})
	for i in leaves:
		var q: Vector2 = L[4 + i * 7]; var q2: Vector2 = L[5 + i * 7]; var f := (q2 - q).normalized(); var o := Vector2(-f.y, f.x) * (1.0 if i % 2 else -1.0); var tip := q + f * w * 5.5 + o * w * 7.0; var A := []
		for j in 7: var u := j / 6.0; var z := q.lerp(tip, u) + f * sin(PI * u) * -w * 1.1; A.append(onto(P, z.y, z.x, sg))
		k.tube(A, range(7).map(func(j: int) -> Array: return [w * 1.9 * sin(PI * pow(j / 6.0 * 0.93 + 0.05, 0.75)) + 0.0001, w * 0.7]), m, -1, 7, {"up": X * sg, "fixed_up": true})
## what the smith laid on the first four axes' cheeks: chiselled pine, a vine, clouds with plum blossom, rolling waves
static func cheek(k: Mk, P: Callable, sg: float, si: int, top: float, m: Array) -> void:
	var at := func(s: float, t: float) -> Vector2: var q: Vector3 = P.call(s, t); return Vector2(q.z, q.y)
	var line := func(A: Array, w: float) -> void: k.tube(A.map(func(q: Vector2) -> Vector3: return onto(P, q.y, q.x, sg, 0.0002)), [[w, w * 0.6]], m, -1, 6, {"up": X * sg, "fixed_up": true})
	match si:
		0:   # a pine bough, a few strokes of the chisel
			var A: Vector2 = at.call(0.80, 0.34); var B: Vector2 = at.call(0.16, 0.56); var bow := (B - A).orthogonal() * 0.16; var L := range(13).map(func(i: int) -> Vector2: var u := i / 12.0; return A.lerp(B, u) + bow * sin(PI * u)); line.call(L, 0.0012)
			for i in range(1, 12):
				var f: Vector2 = (L[i + 1] - L[i - 1]).normalized()
				for h: float in [-1.0, 1.0]:
					for g in 2: var d := f.rotated(h * (0.55 + 0.45 * g)); line.call([L[i], L[i] + d * 0.007, L[i] + d * (0.0135 - 0.0006 * i)], 0.0006)
		1:   # a vine that fills the beard
			for q in [[0.50, 0.34, 0.24, 0.50, 0.0155, 1.0, 2], [0.50, 0.36, 0.74, 0.52, 0.0200, -1.0, 3], [0.28, 0.34, 0.08, 0.56, 0.0085, 1.0, 1], [0.62, 0.53, 0.90, 0.58, 0.0125, -1.0, 2], [0.42, 0.52, 0.50, 0.57, 0.0085, 1.0, 0]]:
				curl(k, P, sg, at.call(q[0], q[1]), at.call(q[2], q[3]), q[4], q[5] * 1.0, 0.0016, m, q[6])
		2:   # clouds, and plum blossom between them
			for q in [[0.42, 0.34, 0.20, 0.50, 0.0240, 1.0], [0.24, 0.42, 0.07, 0.56, 0.0150, 1.0], [0.60, 0.36, 0.80, 0.50, 0.0250, -1.0], [0.74, 0.40, 0.93, 0.56, 0.0150, -1.0], [0.34, 0.56, 0.42, 0.56, 0.0120, 1.0], [0.66, 0.58, 0.60, 0.58, 0.0120, -1.0]]:
				curl(k, P, sg, at.call(q[0], q[1]), at.call(q[2], q[3]), q[4], q[5], 0.0024, m, 0, 1.5)
			for q in [[0.51, 0.55, 0.0125], [0.32, 0.60, 0.0085], [0.70, 0.61, 0.0085], [0.13, 0.63, 0.0070], [0.88, 0.63, 0.0070]]: var c: Vector2 = at.call(q[0], q[1]); k.blossom(onto(P, c.y, c.x, sg, 0.0006), X * sg, q[2], m, q[0] * 9.0)
		3:   # waves that roll up the blade, each crest curling over, foam ahead of it
			for q in [[0.96, 0.44, 0.74, 0.54, 0.0150], [0.76, 0.34, 0.50, 0.54, 0.0165], [0.52, 0.34, 0.28, 0.54, 0.0150], [0.30, 0.34, 0.10, 0.56, 0.0115]]:
				var a: Vector2 = at.call(q[0], q[1]); var c: Vector2 = at.call(q[2], q[3])
				for g in 2: curl(k, P, sg, a + Vector2(0.0, 0.0045 * g), c, q[4] * (1.0 - 0.34 * g), 1.0, 0.0017 - 0.0004 * g, m, 0, 1.1 - 0.2 * g)
				for j in 3: var z: Vector2 = c + Vector2(cos(1.1 + j * 0.55), sin(1.1 + j * 0.55)) * (q[4] + 0.0045); k.ball(onto(P, z.y, z.x, sg, 0.0), Vector3(0.0012, 0.0020 - 0.0004 * j, 0.0020 - 0.0004 * j), BRIGHT, -1, {"n": 8})

static func axe(k: Mk, si: int, top: float) -> void:
	var R0: float = [0.16, 0.2, 0.28, 0.21, 0.32][si]; var up: float = [0.6, 0.62, 0.95, 0.85, 1.12][si]; var dn: float = [0.62, 1.2, 1.2, 1.0, 1.36][si]; var ky: float = [0.95, 1.15, 1.12, 1.1, 1.14][si]; var eh: float = [0.05, 0.05, 0.06, 0.05, 0.066][si]; var TH: float = [0.03, 0.028, 0.03, 0.024, 0.034][si] * 0.8; var k4 := si == 4
	var G: Array = [BLACKIRON, BRASS, GOLD, GOLD, GOLD][si]; var body: Array = [[Color8(74, 70, 76), 0.45, 0.9, 11.0], BLACKIRON, INLAID, BLUED, [Color8(34, 24, 28), 0.3, 0.8, 4.0]][si]; var fb: int = [-1, -1, -1, WAVES, -1][si]; var gb: int = [HAMMERED, VINE, CLOUD, WAVES, FRET][si]
	var P := func(s: float, t: float) -> Vector3:
		var a := lerpf(up, -dn, s); var r := R0 * (1.0 + (0.1 * pow(absf(s - 0.45) * 1.9, 3.0) if k4 else 0.0)); var e := Vector2(0.02 + r * cos(a) + (0.02 if k4 else 0.0), r * ky * sin(a)); var ay := lerpf(eh, -eh, s); var c := Vector2(e.x * 0.55, ay * 0.55 + e.y * 0.16); var w := 1.0 - t
		var x := 0.0001 if t >= 1.0 else TH * (0.17 + 0.83 * pow(1.0 - t, 1.25)) * (pow((1.0 - t) / 0.24, 0.9) if t > 0.76 else 1.0) * (1.0 - 0.55 * pow(absf(2.0 * s - 1.0), 26.0))
		return Vector3(x, top + w * w * ay + 2.0 * w * t * c.y + t * t * e.y, w * w * 0.02 + 2.0 * w * t * c.x + t * t * e.x)
	# the haft, bent to the hand
	var hz := func(y: float) -> float: return knots([[-0.245, 0.022], [-0.2, 0.012], [-0.08, 0.0], [0.2, 0.008], [top * 0.66, -0.004], [top + 0.085, 0.0]], y)
	var H := []; for i in 33: var u := i / 32.0; var y := lerpf(-0.245, top + 0.085, u); var r := 0.030 - u * 0.09 if u < 0.1 else 0.021 + 0.0015 * sin(u * 9.0); H.append([Vector3(0, y, hz.call(y)), X, Z, r * 0.88, r * 1.10, 2.2])
	k.loft(H, [OAK, WALNUT, REDL, [Color8(18, 52, 44), 0.2, 0.0, 3.0], BLACK][si], WOOD if si < 2 else CLOUD, 30, {"bh": 0.07, "fold": 1.0})
	if si < 2: k.lathe(Vector3(0, -0.247, 0.022), -Y, [[-0.010, 0.028], [-0.004, 0.0325], [0.006, 0.0325], [0.014, 0.0270], [0.019, 0.0140], [0.020, 0.0]], BLACKIRON if si == 0 else BRASS, HAMMERED if si == 0 else VINE, 32)
	else: k.lathe(Vector3(0, -0.240, 0.021), -Y, [[-0.010, 0.0270], [-0.008, 0.0325], [0.000, 0.0335], [0.002, 0.0310], [0.002, 0.0310], [0.018, 0.0325], [0.026, 0.0290], [0.033, 0.0170], [0.035, 0.0]], GOLD, VINE, 36)
	var tie: Array = [HIDE_D, HIDE_D, SILK_K, silk(Color8(24, 62, 52)), SILK_R][si]; bound(k, -0.19, 0.14, 0.0222, 0.0262, tie, [Color8(112, 72, 42), 0.75, 0.0, 12.0] if si < 2 else ([Color8(40, 30, 30), 0.4, 0.0, 12.0] if k4 else RAY_W), HIDE if si < 2 else RAY, 7, hz, 0.0058)
	if si: for y: float in [0.165, top * 0.6, top - 0.14]: hoop(k, y, 0.0242, 0.018, G, gb, hz.call(y), 0.92)
	if si >= 2:
		for s: float in [1.0, -1.0]: k.plate([Vector2(-0.010, -0.085), Vector2(0.010, -0.085), Vector2(0.013, 0.0), Vector2(0.010, 0.085), Vector2(-0.010, 0.085), Vector2(-0.013, 0.0)], Transform3D(Basis(Z * -s, Y, X * s), Vector3(s * 0.0205, top - 0.160, 0)), 0.005, 0.001, INLAID, VINE, {"bh": 0.026, "fold": 3}); for y: float in [-0.100, -0.160, -0.220]: k.screw(Vector3(s * 0.0230, top + y, 0), X * s, 0.0050, GOLD, y * 50.0)
	if si >= 3: tassel(k, Vector3(0.0, -0.272, 0.022), Color8(150, 26, 20) if k4 else Color8(44, 110, 80), 0.070, GOLD)
	# the head
	var NS := 120; var inner := 0.20; var t1 := 0.67; var ts0 := [0.0, 0.07, 0.14, inner]; var ts1 := [inner, 0.28, 0.36, 0.44, 0.52, 0.60, t1]; var ts2 := [t1, 0.715, 0.7599]; var ts3 := [0.7601, 0.79, 0.83, 0.88, 0.94, 0.985, 1.0]
	var Lt := 0.0; var Dt := [0.0]; for j in NS: Lt += (P.call(j / float(NS), 1.0) as Vector3).distance_to(P.call((j + 1) / float(NS), 1.0)); Dt.append(Lt)
	for sg: float in [1.0, -1.0]:
		var lay := func(ts: Array, m: Array, band: int, uk: Callable, v0: float, v1: float, o: Dictionary) -> void:
			var A := []; var B := []
			for j in NS + 1: A.append(ts.map(func(t: float) -> Vector3: var q: Vector3 = P.call(j / float(NS), t); q.x *= sg; return q)); B.append(ts.map(func(t: float) -> Vector2: return Vector2(uk.call(j), lerpf(v0, v1, (t - ts[0]) / (ts[-1] - ts[0])))))
			o.face = X * sg; k.sheet(A, B, m, band, o)
		lay.call(ts0, body, -1, func(_j: int) -> float: return 0.0, 0.0, 1.0, {}); 
		var F := []; var B2 := []; var bh: float = [0.10, 0.085, 0.085, 0.075, 0.1][si]   # the engraving lies flat on the cheek
		for j in NS + 1:
			F.append(ts1.map(func(t: float) -> Vector3: var q: Vector3 = P.call(j / float(NS), t); q.x *= sg; return q))
			B2.append(ts1.map(func(t: float) -> Vector2: var q: Vector3 = P.call(j / float(NS), t); return Vector2((q.y - top) / (8.0 * bh) + 0.03, (q.z - 0.072) / bh)))
		k.sheet(F, B2, body, fb, {"face": X * sg}); lay.call(ts2, body, -1, func(_j: int) -> float: return 0.0, 0.0, 1.0, {})
		lay.call(ts3, [Color8(74, 74, 84) if si < 4 else Color8(96, 78, 64), 0.18, 0.95, 15.0], HAMON, func(j: int) -> float: return Dt[j] / (26.0 * 0.24 * R0), 0.40, 1.0, {"glow": 0.3 if k4 else 0.0})
		for q in ([[t1 + 0.012, 0.0026], [0.755, 0.0014], [inner, 0.0018]] if si else [[0.755, 0.0012]]): k.tube(range(NS - 1).map(func(j: int) -> Vector3: var c: Vector3 = P.call((j + 1) / float(NS), q[0]); c.x = (c.x + 0.0004) * sg; return c), range(NS - 1).map(func(j: int) -> float: return q[1] * (0.35 + 0.65 * sqrt(sin(PI * clampf(j / float(NS - 2), 0.02, 0.98))))), G if si else BRIGHT, ROPE if q[1] > 0.0024 else -1, 7)
		if si: for j in [0.14, 0.32, 0.5, 0.68, 0.86] if si < 4 else [0.08, 0.20, 0.32, 0.44, 0.56, 0.68, 0.80, 0.92]: var c: Vector3 = P.call(j, t1 + 0.048); c.x *= sg; k.ball(c, Vector3(0.0030, 0.0046, 0.0046) * (1.0 if si > 1 else 0.8), BRIGHT if si < 4 else FIRE, -1, {"n": 10, "glow": 0.0 if si < 4 else 0.9})
		# his sign by the eye
		var n := X * sg; var cr: float = [0.0, 0.019, 0.026, 0.021, 0.029][si]; var c: Vector3 = P.call(0.5, inner * 0.62 if not k4 else inner * 0.6)
		if si: c = Vector3(sg * (c.x + 0.0012), c.y, c.z + cr * 0.55); k.lathe(c - n * 0.003, n, [[0.0, cr * 1.12], [0.0040, cr * 1.10], [0.0052, cr * 1.00], [0.0052, cr * 1.00], [0.0042, cr * 0.94], [0.0042, 0.0]], G, -1, 32); k.gear(c + n * 0.0028, n, cr * 0.86, 0.0034, 12, G, 0); commas(k, c + n * 0.0016, n, cr * 0.50, G) if si < 4 else k.ball(c + n * 0.002, Vector3(0.0070, 0.0125, 0.0125), FIRE, -1, {"n": 18, "glow": 1.3})
		if k4: dragon(k, P, sg)
		else: cheek(k, P, sg, si, top, G if si else BRIGHT)
	for s: float in [0.0, 1.0]:   # its top and bottom edges
		var A := range(25).map(func(i: int) -> Vector3: return P.call(s, i / 24.0)); k.sheet(A.map(func(q: Vector3) -> Array: return [q, Vector3(-q.x, q.y, q.z)]), A.map(func(_q: Vector3) -> Array: return [Vector2.ZERO, Vector2.ZERO]), body, -1, {"face": Y if s == 0.0 else -Y})
	# the eye that holds the haft
	var b := k.V.size(); k.lathe(Vector3.ZERO, Y, [[-eh * 1.5, 0.020], [-eh * 1.46, 0.034], [-eh * 1.2, 0.039], [-eh, 0.0405], [-eh, 0.0405], [eh, 0.0405], [eh, 0.0405], [eh * 1.2, 0.039], [eh * 1.46, 0.034], [eh * 1.5, 0.020]], BLACKIRON if si < 2 else INLAID, [HAMMERED, HAMMERED, FRET, WAVES, HEMP][si], 44)
	if si: for y: float in [-1.22, 1.22]: k.tube(range(41).map(func(i: int) -> Vector3: var a := TAU * i / 40.0; return Vector3(cos(a) * 0.0408, eh * y, sin(a) * 0.0408)), [0.0054], G, ROPE, 9, {"loop": true, "up": Y})
	k.move(Transform3D(Basis.from_scale(Vector3(0.87, 1, 1.05)), Vector3(0, top, 0)), b)
	if si <= 1:   # a plain poll to knock wedges home, the wedge itself
		slab(k, top, [[-0.030, eh * 0.92], [-0.074, eh * 0.84], [-0.080, eh * 0.74], [-0.080, -eh * 0.74], [-0.074, -eh * 0.84], [-0.030, -eh * 0.92]], 0.024, 0.004, BLACKIRON, HAMMERED, {"bh": 0.09}); k.plate([Vector2(-0.016, -0.006), Vector2(0.016, -0.006), Vector2(0.014, 0.006), Vector2(-0.014, 0.006)], Transform3D(Basis(Z, Y, -X), Vector3(0, top + 0.087, 0)), 0.006, 0.001, WALNUT, WOOD)
	else:
		beak(k, bez(Vector3(0, top, -0.030), Vector3(0, top + 0.022, -0.105), Vector3(0, top + 0.000, -0.165), Vector3(0, top - 0.050, -0.230 if k4 else -0.190), 22), 0.036 if k4 else 0.029, 0.64, BLADE); var bb := k.V.size(); var r := 0.0365 if k4 else 0.030; k.lathe(Vector3.ZERO, -Z, [[0.0, r - 0.006], [0.001, r + 0.004], [0.005, r + 0.006], [0.009, r + 0.003], [0.009, r + 0.003], [0.019, r + 0.001], [0.019, r + 0.001], [0.021, r + 0.003], [0.024, r], [0.024, r - 0.008]], GOLD, ROPE, 32); k.move(Transform3D(Basis.from_scale(Vector3(0.68, 1, 1)), Vector3(0, top + 0.004, -0.040)), bb)
	if si == 2 or si == 4:
		k.lathe(Vector3(0, top + eh * 1.5, 0), Y, [[-0.002, 0.0340], [0.002, 0.0365], [0.007, 0.0345], [0.007, 0.0345], [0.018, 0.0260], [0.030, 0.0200], [0.030, 0.0200], [0.033, 0.0225], [0.037, 0.0200], [0.037, 0.0]], GOLD, CLOUD, 32); var h := 0.17 if k4 else 0.13; spike(k, Vector3(0, top + eh * 1.5 + 0.030, 0), Y, Z, [[0.0, 0.0165, 0.0095], [0.026, 0.0245, 0.0130], [0.052, 0.0190, 0.0100], [h, 0.0006, 0.0004]])
	elif si == 3: k.lathe(Vector3(0, top + eh * 1.5, 0), Y, [[-0.002, 0.0340], [0.002, 0.0360], [0.007, 0.0340], [0.007, 0.0340], [0.014, 0.0260], [0.020, 0.0120], [0.022, 0.0]], GOLD, WAVES, 32)

# ---- Raijin's Twin Axes (Jan 2, 2027, Noah: "way cooler ... Think Thor's axes")
## A great crescent of storm steel whose cutting edge hangs free of its cheek, held there by gold claws and standing lightning; the thunder god's drum for a poll;
## a bolt for a spike; lightning running in the cuts of haft and cheek. The light's strength is ks_arms_storm.tres `surge` (CapStorm raises it as the storm gathers).
const BOLT := [Color8(120, 196, 255), 0.4, 0.0, 6.0]
const STORMS := [Color8(70, 158, 255), 0.26, 0.9, 17.0]
const NIGHTS := [Color8(34, 42, 66), 0.26, 0.95, 13.0]
const SILVERS := [Color8(176, 188, 208), 0.2, 1.0, 9.0]

static func thunder(k: Mk, top: float) -> void:
	var R0 := 0.355; var up := 1.24; var dn := 1.44; var ky := 1.15; var eh := 0.066; var TH := 0.030
	var P := func(s: float, t: float) -> Vector3:
		var a := lerpf(up, -dn, s); var far := pow(absf(s - 0.47) * 1.95, 3.2); var r := R0 * (1.0 + 0.24 * far); var e := Vector2(0.046 + r * cos(a), r * ky * sin(a)); var ay := lerpf(eh, -eh, s); var c := Vector2(e.x * 0.50, ay * 0.5 + e.y * 0.13); var w := 1.0 - t
		var x := 0.0001 if t >= 1.0 else TH * (0.20 + 0.80 * pow(1.0 - t, 1.2)) * (pow((1.0 - t) / 0.22, 0.85) if t > 0.78 else 1.0) * (1.0 - 0.5 * pow(absf(2.0 * s - 1.0), 22.0))
		return Vector3(x, top + w * w * ay + 2.0 * w * t * c.y + t * t * e.y, w * w * 0.02 + 2.0 * w * t * c.x + t * t * e.x)
	var T2 := func(s: float) -> float: return 0.755 + 0.238 * pow(smoothstep(0.52, 1.0, absf(2.0 * s - 1.0)), 1.3)   # the edge's back runs out to a point at both horns
	# the haft: black lacquer split by lightning, silver rings, blue silk, a drum for a pommel
	var hz := func(y: float) -> float: return knots([[-0.245, 0.022], [-0.2, 0.012], [-0.08, 0.0], [0.2, 0.008], [top * 0.66, -0.004], [top + 0.085, 0.0]], y)
	var H := []; for i in 33: var u := i / 32.0; var y := lerpf(-0.245, top + 0.085, u); var r := 0.030 - u * 0.09 if u < 0.1 else 0.0222 + 0.0015 * sin(u * 9.0); H.append([Vector3(0, y, hz.call(y)), X, Z, r * 0.92, r * 1.10, 2.2])
	k.loft(H, STORMS, STORM, 30, {"bh": 0.07, "fold": 1.0, "glow": 2.2})
	k.lathe(Vector3(0, -0.238, 0.021), -Y, [[-0.012, 0.0270], [-0.009, 0.0345], [0.000, 0.0365], [0.003, 0.0335], [0.003, 0.0335], [0.024, 0.0350], [0.024, 0.0350], [0.028, 0.0380], [0.034, 0.0355], [0.037, 0.0290], [0.037, 0.0290], [0.035, 0.0]], GOLD, CLOUD, 40)
	commas(k, Vector3(0, -0.2735, 0.021), -Y, 0.026, BOLT); bound(k, -0.19, 0.14, 0.0228, 0.0266, silk(Color8(26, 40, 92)), [Color8(74, 96, 132), 0.42, 0.0, 12.0], RAY, 7, hz, 0.0058)
	for y: float in [0.165, top * 0.6, top - 0.150]: hoop(k, y, 0.0254, 0.020, GOLD, FRET, hz.call(y), 0.92)
	for g: float in [0.0, PI]:   # a vein of light climbing round the haft between the rings
		for q in [[0.185, top * 0.6 - 0.02, 1.25], [top * 0.6 + 0.02, top - 0.17, 0.75]]:
			k.tube(range(30).map(func(i: int) -> Vector3: var u := i / 29.0; var a: float = g + u * TAU * q[2] + (0.34 if i % 4 < 2 else -0.34) * (1.0 if i % 2 else 0.6); var y := lerpf(q[0], q[1], u); return Vector3(cos(a) * 0.0235, y, hz.call(y) + sin(a) * 0.0268)), [0.0021], BOLT, -1, 6, {"glow": 2.0})
	tassel(k, Vector3(0.0, -0.278, 0.022), Color8(96, 176, 236), 0.085, GOLD)
	# the head
	var NS := 120; var inner := 0.20; var t1 := 0.60; var t2 := 0.755; var s0 := 0.0; var ts0 := [0.0, 0.07, 0.14, inner]; var ts1 := [inner, 0.28, 0.36, 0.44, 0.52, t1]; var ts3 := [0.0, 0.14, 0.30, 0.50, 0.74, 0.93, 1.0]
	var Lt := 0.0; var Dt := [0.0]; for j in NS: Lt += (P.call(j / float(NS), 1.0) as Vector3).distance_to(P.call((j + 1) / float(NS), 1.0)); Dt.append(Lt)
	for sg: float in [1.0, -1.0]:
		var lay := func(ts: Array, m: Array, band: int, uk: Callable, v0: float, v1: float, o: Dictionary) -> void:
			var A := []; var B := []
			for j in NS + 1: A.append(ts.map(func(t: float) -> Vector3: var q: Vector3 = P.call(j / float(NS), t); q.x *= sg; return q)); B.append(ts.map(func(t: float) -> Vector2: return Vector2(uk.call(j), lerpf(v0, v1, (t - ts[0]) / (ts[-1] - ts[0])))))
			o.face = X * sg; k.sheet(A, B, m, band, o)
		lay.call(ts0, NIGHTS, -1, func(_j: int) -> float: return 0.0, 0.0, 1.0, {})
		var F := []; var B2 := []; var bh := 0.115
		for j in NS + 1:
			F.append(ts1.map(func(t: float) -> Vector3: var q: Vector3 = P.call(j / float(NS), t); q.x *= sg; return q))
			B2.append(ts1.map(func(t: float) -> Vector2: var q: Vector3 = P.call(j / float(NS), t); return Vector2((q.y - top) / (8.0 * bh) + 0.03, (q.z - 0.072) / bh)))
		k.sheet(F, B2, STORMS, STORM, {"face": X * sg, "glow": 1.5})
		var E1 := []; var E2 := []
		for j in NS + 1: var t0: float = T2.call(j / float(NS)); E1.append(ts3.map(func(f: float) -> Vector3: var q: Vector3 = P.call(j / float(NS), lerpf(t0, 1.0, f)); q.x *= sg; return q)); E2.append(ts3.map(func(f: float) -> Vector2: return Vector2(Dt[j] / (26.0 * 0.24 * R0), lerpf(0.40, 1.0, (lerpf(t0, 1.0, f) - t2) / (1.0 - t2)))))
		k.sheet(E1, E2, [Color8(112, 148, 196), 0.16, 0.95, 15.0], HAMON, {"face": X * sg, "glow": 1.5})
		for q in [[t1 - 0.010, 0.0042, GOLD], [-1.0, 0.0032, SILVERS], [inner, 0.0022, GOLD]]: k.tube(range(NS - 1).map(func(j: int) -> Vector3: var u := (j + 1) / float(NS); var c: Vector3 = P.call(u, q[0] if q[0] > 0.0 else minf(0.999, (T2.call(u) as float) + 0.010)); c.x = (c.x + 0.0006) * sg; return c), range(NS - 1).map(func(j: int) -> float: return q[1] * (0.35 + 0.65 * sqrt(sin(PI * clampf(j / float(NS - 2), 0.02, 0.98))))), q[2], ROPE if q[1] > 0.0024 else -1, 8)
		var n := X * sg; var cr := 0.034; var c: Vector3 = P.call(0.5, inner * 0.6); c = Vector3(sg * (c.x + 0.0014), c.y, c.z + cr * 0.55)   # the drum's three commas, alight in a wheel
		k.lathe(c - n * 0.003, n, [[0.0, cr * 1.14], [0.0050, cr * 1.12], [0.0064, cr * 1.00], [0.0064, cr * 1.00], [0.0046, cr * 0.94], [0.0046, 0.0]], GOLD, -1, 40); k.gear(c + n * 0.0030, n, cr * 0.92, 0.0036, 16, SILVERS, 0); var g0 := k.V.size(); commas(k, c + n * 0.0022, n, cr * 0.64, BOLT); for v in range(g0, k.V.size()): k.U2[v].x = 2.0
		dragon(k, func(s: float, t: float) -> Vector3: return P.call(s, t * 0.92), sg, GOLD, SILVERS, BOLT, 2.4)
	# the two rims that face each other across the gap
	for q in [[t1, 1.0], [t2, -1.0]]:
		var A := range(NS + 1).map(func(j: int) -> Vector3: return P.call(j / float(NS), q[0] if q[1] > 0.0 else T2.call(j / float(NS)))); k.sheet(A.map(func(p: Vector3) -> Array: return [p, Vector3(-p.x, p.y, p.z)]), A.map(func(_p: Vector3) -> Array: return [Vector2.ZERO, Vector2.ZERO]), NIGHTS, -1, {"face": Z * q[1]})
	for s: float in [0.0, 1.0]:   # top and bottom ends of both pieces
		for span in [[s0, t1], [T2.call(s), 1.0]]:
			var A := range(17).map(func(i: int) -> Vector3: return P.call(s, lerpf(span[0], span[1], i / 16.0))); k.sheet(A.map(func(q: Vector3) -> Array: return [q, Vector3(-q.x, q.y, q.z)]), A.map(func(_q: Vector3) -> Array: return [Vector2.ZERO, Vector2.ZERO]), NIGHTS, -1, {"face": Y if s == 0.0 else -Y})
	for s: float in [0.075, 0.28, 0.5, 0.72, 0.925]:   # gold claws that hold the edge
		var a: Vector3 = P.call(s, t1 - 0.05); var b: Vector3 = P.call(s, minf(0.97, (T2.call(s) as float) + 0.055)); a.x = 0.0; b.x = 0.0; var d := (b - a).normalized(); var w := 0.0125 if s > 0.1 and s < 0.9 else 0.0085; var xa: float = (P.call(s, t1) as Vector3).x; var xb: float = (P.call(s, T2.call(s)) as Vector3).x
		k.loft([[a, d.cross(X), X, w * 0.5, xa + 0.0016, 2.4], [a.lerp(b, 0.25), d.cross(X), X, w * 1.25, xa + 0.0040, 2.6], [a.lerp(b, 0.5), d.cross(X), X, w * 0.62, xa + 0.0016, 2.4], [a.lerp(b, 0.76), d.cross(X), X, w * 1.05, xb + 0.0030, 2.6], [b, d.cross(X), X, w * 0.12, xb * 0.7 + 0.001, 2.2]], GOLD, VINE, 20, {"bh": 0.02})
	var rng := RandomNumberGenerator.new(); rng.seed = 8
	for i in 8:   # standing lightning in the gap: a stout bolt and a thin one in each window
		var q := i / 2; var sa: float = [0.105, 0.305, 0.525, 0.745][q]; var sb: float = [0.255, 0.475, 0.695, 0.895][q]; var n := 8 if i % 2 == 0 else 11; var L := []; var side := 1.0
		for j in n:
			side = -side if rng.randf() < 0.78 else side; var u := clampf((j + rng.randf_range(-0.38, 0.38)) / float(n - 1), 0.0, 1.0); var sv := lerpf(sa, sb, u); L.append((P.call(sv, lerpf(t1, T2.call(sv), 0.5 + side * rng.randf_range(0.04, 0.38))) as Vector3) * Vector3(0, 1, 1) + X * rng.randf_range(-0.004, 0.004))
		k.tube(L, range(n).map(func(j: int) -> float: return (0.0010 + 0.0034 * sin(PI * (j + 0.5) / n)) * (1.0 if i % 2 == 0 else 0.45)), BOLT, -1, 6, {"glow": 2.6})
	# the eye that holds the haft
	var b0 := k.V.size(); k.lathe(Vector3.ZERO, Y, [[-eh * 1.5, 0.020], [-eh * 1.46, 0.034], [-eh * 1.2, 0.040], [-eh, 0.0420], [-eh, 0.0420], [eh, 0.0420], [eh, 0.0420], [eh * 1.2, 0.040], [eh * 1.46, 0.034], [eh * 1.5, 0.020]], NIGHTS, CLOUD, 44)
	for y: float in [-1.22, 1.22]: k.tube(range(41).map(func(i: int) -> Vector3: var a := TAU * i / 40.0; return Vector3(cos(a) * 0.0422, eh * y, sin(a) * 0.0422)), [0.0060], GOLD, ROPE, 9, {"loop": true, "up": Y})
	k.move(Transform3D(Basis.from_scale(Vector3(0.9, 1, 1.05)), Vector3(0, top, 0)), b0)
	# the poll: the thunder god's drum, struck end outward, in the grip of four claws
	var o := Vector3(0, top, 0.0); var r := 0.074
	k.lathe(o, -Z, [[0.030, 0.030], [0.036, 0.044], [0.046, 0.046], [0.046, 0.046], [0.050, 0.054], [0.058, r * 0.92], [0.064, r * 0.96]], GOLD, CLOUD, 48)
	k.lathe(o, -Z, [[0.064, r * 0.94], [0.082, r * 1.02], [0.108, r * 1.05], [0.134, r * 1.02], [0.152, r * 0.94]], STORMS, STORM, 64, {"glow": 1.5})
	for z: float in [0.066, 0.150]:
		k.lathe(o, -Z, [[z - 0.010, r * 0.95], [z - 0.0095, r * 1.10], [z - 0.006, r * 1.15], [z + 0.006, r * 1.15], [z + 0.0095, r * 1.10], [z + 0.010, r * 0.95]], GOLD, FRET, 64)
		for i in 14: var a := TAU * (i + 0.5) / 14.0; k.ball(o + Vector3(cos(a) * r * 1.15, sin(a) * r * 1.15, -z), Vector3.ONE * 0.0048, SILVERS, -1, {"n": 8})
	k.lathe(o, -Z, [[0.160, r * 0.96], [0.157, r * 0.90], [0.157, r * 0.90], [0.160, r * 0.45], [0.161, 0.0]], [Color8(26, 32, 52), 0.3, 0.6, 3.0], -1, 48); var g1 := k.V.size(); commas(k, o - Z * 0.1605, -Z, r * 0.74, BOLT); for v in range(g1, k.V.size()): k.U2[v].x = 2.2
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0; var d := Vector3(cos(a), sin(a), 0)
		k.tube(bez(o + d * 0.040 - Z * 0.034, o + d * 0.112 - Z * 0.052, o + d * 0.116 - Z * 0.150, o + d * 0.066 - Z * 0.214, 18), range(19).map(func(j: int) -> Array: var u := j / 18.0; return [0.0115 * pow(1.0 - u, 0.6) + 0.0003, 0.0085 * pow(1.0 - u, 0.6) + 0.0003]), SILVERS, DAMASK, 12, {"up": d})
	# the spike: a bolt of bright steel, and two swept horns beside it
	var ty := top + eh * 1.5; k.lathe(Vector3(0, ty, 0), Y, [[-0.002, 0.0350], [0.002, 0.0385], [0.008, 0.0365], [0.008, 0.0365], [0.020, 0.0275], [0.034, 0.0215], [0.034, 0.0215], [0.038, 0.0245], [0.043, 0.0210], [0.043, 0.0]], GOLD, CLOUD, 36)
	var zig := [Vector2(-0.020, 0.030), Vector2(0.018, 0.030), Vector2(0.030, 0.100), Vector2(0.012, 0.094), Vector2(0.030, 0.158), Vector2(0.013, 0.152), Vector2(0.016, 0.262), Vector2(-0.022, 0.138), Vector2(-0.005, 0.143), Vector2(-0.030, 0.076), Vector2(-0.010, 0.082)]
	k.plate(zig, Transform3D(Basis(-Z, Y, X), Vector3(0, ty, 0)), 0.017, 0.0062, [Color8(150, 186, 232), 0.16, 1.0, 9.0], -1, {"glow": 0.35})
	for s: float in [1.0, -1.0]: k.tube(bez(Vector3(0, ty + 0.012, s * 0.026), Vector3(0, ty + 0.022, s * 0.070), Vector3(0, ty + 0.070, s * 0.082), Vector3(0, ty + 0.128, s * 0.062), 14), range(15).map(func(j: int) -> Array: var u := j / 14.0; return [0.0088 * pow(1.0 - u, 0.7) + 0.0003, 0.0062 * pow(1.0 - u, 0.7) + 0.0003]), GOLD, ROPE, 10, {"up": X, "fixed_up": true})
