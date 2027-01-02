extends "res://tools/models/weapon_kit.gd"
## His blades: w0 the stick, w1 the plain sword, w2 the wooden sword, w3..w12 the katanas of his armour looks, evo1..4 + evo4t the evolved ones.
##   godot --headless --path . --script tools/models/blades.gd [-- w5 evo3]
## +Y up the blade from the right hand's grip, the edge towards +z, the flats face +-x. Lengths, curve and grip are the .json's (V6.2's): every cut lands as before.
## Each blade: a dark polished flat with its own engraving, a ridge line, a misted temper line, a gilt collar, a guard of its own, ray skin under crossed silk, a charm under the silk.

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const GY := 0.0595   # the guard
const Y0 := 0.066    # the blade's foot
const SILVER := [Color8(176, 184, 200), 0.2, 1.0, 2.0]
const RAY_W := [Color8(196, 184, 156), 0.42, 0.0, 12.0]
const HABAKI := [Color8(222, 156, 72), 0.3, 0.8, 9.0]
const BLUED := [Color8(70, 80, 108), 0.24, 0.95, 13.0]
const DARK := [Color8(54, 52, 60), 0.26, 0.95, 4.0]

static func silk(c: Color) -> Array: return [c, 0.62, 0.0, 12.0]
static func lit(c: Color) -> Array: return [c, 0.3, 0.8, 17.0]

## body = the steel; flat / fb = the flat's metal and pattern, rep = its stretch; ridge = where the ridge lies; groove = [metal, pattern] of its floor; tie, under = silk, ray skin;
## fit / kb = the fittings' metal and pattern; guard = its shape; charm = under the silk; glow = light on the edge; lamp = light in the flat's cuts
static func looks() -> Dictionary: return {
	w3 = {body = Color8(109, 115, 130), flat = [Color8(140, 146, 160), 0.26, 0.95, 11.0], fb = DAMASK, tie = silk(Color8(52, 40, 34)), under = RAY_W, fit = [Color8(84, 78, 78), 0.45, 0.95, 11.0], kb = HAMMERED, guard = "iron", charm = "gear"},
	w4 = {body = Color8(106, 115, 132), flat = [Color8(140, 148, 164), 0.24, 0.95, 11.0], fb = ROPE, tie = silk(Color8(44, 32, 30)), under = RAY_W, fit = BRASS, kb = VINE, guard = "leaf", charm = "gear"},
	w5 = {body = Color8(101, 118, 144), flat = BLUED, fb = WAVES, tie = silk(Color8(24, 34, 56)), under = RAY_W, fit = BRASS, kb = WAVES, guard = "waves", charm = "wave"},
	w6 = {body = Color8(109, 112, 130), flat = DARK, fb = -1, sow = true, tie = silk(Color8(84, 40, 24)), under = RAY_W, fit = COPPER, kb = VINE, guard = "blossom", charm = "blossom"},
	w7 = {body = Color8(101, 103, 124), flat = DARK, fb = FRET, groove = [GOLD, ROPE], tie = silk(Color8(34, 28, 30)), under = RAY_W, fit = GOLD, kb = FRET, guard = "gear", charm = "gear", tassel = Color8(150, 120, 60)},
	w8 = {body = Color8(98, 112, 147), flat = BLUED, fb = STORM, groove = [SILVER, ROPE], tie = silk(Color8(20, 26, 48)), under = RAY_W, fit = GOLD, kb = STORM, guard = "storm", charm = "commas", tassel = Color8(206, 192, 160)},
	w9 = {body = Color8(115, 135, 170), flat = lit(Color8(140, 200, 255)), fb = STORM, lamp = 1.5, tie = silk(Color8(32, 42, 66)), under = [Color8(150, 176, 204), 0.4, 0.0, 12.0], fit = SILVER, kb = CLOUD, guard = "wheel", charm = "commas", tassel = Color8(150, 196, 236), glow = 0.35},
	w10 = {body = Color8(164, 121, 98), flat = [Color8(66, 18, 14), 0.2, 0.3, 3.0], fb = CLOUD, groove = [FIRE, -1, 0.9], tie = silk(Color8(140, 24, 18)), under = [Color8(40, 32, 32), 0.4, 0.0, 12.0], fit = GOLD, kb = CLOUD, guard = "flame", charm = "dragon", tassel = Color8(160, 28, 20), glow = 0.45},
	w11 = {body = Color8(199, 147, 77), flat = BLACK, fb = HEMP, groove = [GOLD, ROPE], tie = silk(Color8(126, 20, 24)), under = [Color8(190, 150, 80), 0.36, 0.3, 12.0], fit = GOLD, kb = HEMP, guard = "sun", charm = "blossom", tassel = Color8(168, 30, 24), glow = 0.35},
	w12 = {body = Color8(208, 147, 72), flat = BLACK, fb = DRAGON, ridge = 0.5, tie = silk(Color8(128, 16, 18)), under = [Color8(34, 26, 28), 0.36, 0.0, 12.0], fit = GOLD, kb = CLOUD, guard = "dragon", charm = "dragon", tassel = Color8(214, 164, 62), glow = 0.6},
	evo1 = {body = Color8(121, 141, 167), flat = BLUED, fb = CLOUD, tie = silk(Color8(176, 190, 196)), under = [Color8(38, 96, 130), 0.4, 0.0, 12.0], fit = SILVER, kb = CLOUD, guard = "cloud", charm = "wave", tassel = Color8(96, 176, 220), glow = 0.25},
	evo2 = {body = Color8(92, 135, 135), flat = [Color8(10, 52, 44), 0.2, 0.2, 3.0], fb = VINE, groove = [GOLD, ROPE], tie = silk(Color8(18, 58, 50)), under = [Color8(56, 148, 118), 0.36, 0.0, 12.0], fit = GOLD, kb = VINE, guard = "horns", charm = "dragon", tassel = Color8(42, 168, 130), glow = 0.25},
	evo3 = {body = Color8(106, 109, 164), flat = lit(Color8(150, 160, 255)), fb = STORM, lamp = 1.3, tie = silk(Color8(38, 32, 62)), under = [Color8(104, 96, 160), 0.4, 0.0, 12.0], fit = SILVER, kb = STORM, guard = "wheel", charm = "commas", glow = 0.5},
	evo4 = {body = Color8(211, 176, 118), flat = BLACK, fb = DRAGON, ridge = 0.52, tie = silk(Color8(38, 24, 22)), under = [Color8(190, 132, 50), 0.36, 0.4, 12.0], fit = GOLD, kb = CLOUD, guard = "rays", charm = "dragon", tassel = Color8(186, 52, 32), glow = 0.6}}

func _initialize() -> void:
	var only := OS.get_cmdline_user_args(); var L := looks()
	for id: String in ["w0", "w1", "w2"] + L.keys():
		if only and not id in only: continue
		var bl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/weapons/%s.json" % id)).look.blade
		var k: Mk = stick() if id == "w0" else plain(bl) if id == "w1" else wooden(bl) if id == "w2" else katana(id, L[id], bl)
		hang(id, k)
		if id == "evo4": hang("evo4t", k)
	quit()

func hang(id: String, k: Mk) -> void:
	var part := "blade_" + id.trim_suffix("t"); if not made.has(part): save(part, k)
	put("weapons/" + id, {("Mesh" if id in ["w0", "w1", "w2"] else "katana"): part}, func(top: Node) -> void:
		for m: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false): if m.mesh != made[part]: m.free())
	var p := "res://assets/models/weapons/%s.json" % id; var s := FileAccess.get_file_as_string(p).replace(",\"hd\":1", "")   # (its own material now, not the captain's)
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()

static func scroll(k: Mk, o: Vector3, a: Vector3, b: Vector3, r: float, turns: float, th: float, m: Array, n := 26) -> void:   # a curl in the plane a, b
	var P := []; var R := []
	for i in n: var u := i / float(n - 1); var w := TAU * turns * u; var q := r * (1.0 - 0.88 * pow(u, 0.8)); P.append(o + a * cos(w) * q + b * sin(w) * q); R.append(th * (1.0 - 0.45 * u))
	k.tube(P, R, m, -1, 8); k.ball(P[-1], Vector3.ONE * th * 1.15, m, -1, {"n": 8})

static func commas(k: Mk, o: Vector3, n: Vector3, r: float, m: Array) -> void:
	var a := n.cross(Y if absf(n.y) < 0.9 else X).normalized(); var b := n.cross(a)
	for i in 3:
		var A := []; var R := []
		for j in 13: var u := j / 12.0; var w := TAU * i / 3.0 + u * 2.5; A.append(o + (a * cos(w) + b * sin(w)) * r * lerpf(0.46, 0.92, pow(u, 0.7))); R.append([r * 0.25 * pow(1.0 - u, 0.75) + 0.0001, r * 0.10 * pow(1.0 - u, 0.75) + 0.0001])
		k.tube(A, R, m, -1, 8, {"up": n, "fixed_up": true}); k.ball(A[0], Vector3.ONE * r * 0.24 - n.abs() * r * 0.14, m, -1, {"n": 12})

## flat silk along points with their normals: half width w, half thickness h
static func ribbon(k: Mk, P: Array, N: Array, w: float, h: float, m: Array, band := CORD, tw := Callable()) -> void:
	var S := []; var T := []; var L := 0.0
	for i in P.size():
		if i: L += (P[i] as Vector3).distance_to(P[i - 1])
		var t: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var n: Vector3 = N[i]; var s := t.cross(n).normalized(); n = s.cross(t); var A := []; var B := []; var f: float = tw.call(i) if tw.is_valid() else 1.0
		for j in 13: var a := TAU * j / 12.0; var c := cos(a); A.append(P[i] + s * w * f * signf(c) * pow(absf(c), 0.5) + n * (h * (1.5 - 0.5 * f) * signf(sin(a)) * pow(absf(sin(a)), 0.7))); B.append(Vector2(L / (16.0 * w), 0.5 - 0.5 * c))
		S.append(A); T.append(B)
	k.sheet(S, T, m, band, {"loop_j": true})

# ---- the grip: from py (its foot) to 0.045, oval, a little waisted
const RX := 0.0158
const RZ := 0.0222
static func at(py: float, hl: float, a: float, y: float, off: float) -> Vector3:
	var w := 1.0 - 0.06 * sin(clampf((y - py) / hl, 0, 1) * PI); return Vector3(cos(a) * (RX * w + off), y, sin(a) * (RZ * w + off))

static func grip(k: Mk, s: Dictionary, py: float, hl: float, turns: int) -> void:
	var P := []; var T := []
	for i in 25:
		var y := lerpf(py, 0.045, i / 24.0); P.append(range(33).map(func(j: int) -> Vector3: return at(py, hl, TAU * j / 32.0, y, 0.0))); T.append(range(33).map(func(j: int) -> Vector2: return Vector2((y - py) / (8.0 * 0.060), 2.0 * j / 32.0)))
	k.sheet(P, T, s.under, RAY, {"loop_j": true})
	var n := turns * 28; var y0 := py + 0.014; var y1 := 0.034   # two bands of silk cross on either flat, over and under by turns, pinched where they cross
	for sg: float in [1.0, -1.0]:
		for ph in 2:
			var A := []; var N := []
			for i in n + 1:
				var u := float(i) / n; var q := u * turns; var a := ph * PI + sg * q * PI + PI / 2.0; var y := lerpf(y0, y1, u)
				var c := q + 0.5; var near := absf(c - roundf(c)); var over := (int(roundf(c)) + (0 if sg > 0 else 1)) % 2 == 0
				A.append(at(py, hl, a, y, 0.0013 + (0.0022 * (1.0 - smoothstep(0.02, 0.30, near)) if over else 0.0))); N.append(Vector3(cos(a) / RX, 0, sin(a) / RZ).normalized())
			ribbon(k, A, N, 0.0060, 0.00100, s.tie, CORD, func(i: int) -> float: var c := float(i) / n * turns + 0.5; return lerpf(0.62, 1.0, smoothstep(0.0, 0.34, absf(c - roundf(c)))))
	for y: float in [y0 - 0.002, y1 + 0.002]: k.tube(range(33).map(func(j: int) -> Vector3: return at(py, hl, TAU * j / 32.0, y, 0.0016)), [[0.0011, 0.0046]], s.tie, CORD, 8, {"loop": true, "up": Y, "reps": 6.0})
	# the charm under the silk, one on each flat
	for sx: float in [1.0, -1.0]:
		var o := Vector3(sx * (RX + 0.0016), py + hl * (0.42 if sx > 0 else 0.62), 0); var n2 := X * sx
		match s.charm:
			"gear": k.gear(o + n2 * 0.001, n2, 0.0088, 0.0024, 12, s.fit, 5)
			"blossom": k.blossom(o, n2, 0.0105, s.fit)
			"commas": k.lathe(o - n2 * 0.001, n2, [[0.0, 0.0098], [0.0016, 0.0092], [0.0018, 0.0]], s.fit, -1, 24); commas(k, o + n2 * 0.001, n2, 0.0086, GOLD if s.fit == SILVER else BRIGHT)
			"wave": for i in 3: scroll(k, o + Y * (i - 1) * 0.0085 + Z * (0.002 if i % 2 else -0.002), Z * (1.0 if i % 2 else -1.0), Y, 0.0052, 1.2, 0.0014, s.fit, 18)
			"dragon":   # a little dragon that winds up the grip
				var A := []; var R := []
				for i in 25: var u := i / 24.0; A.append(o + Y * lerpf(-0.026, 0.024, u) + Z * sin(u * 11.0) * 0.0062 * (1.0 - 0.3 * u) + n2 * (0.0006 + 0.0012 * sin(u * 22.0))); R.append([0.0009 + 0.0022 * sin(PI * minf(1.0, u * 0.62 + 0.05)), 0.0008 + 0.0019 * sin(PI * minf(1.0, u * 0.62 + 0.05))])
				k.tube(A, R, s.fit, SMALL, 8, {"up": n2, "fixed_up": true}); var h: Vector3 = A[-1]; k.ball(h + Y * 0.0022, Vector3(0.0030, 0.0048, 0.0033), s.fit, -1, {"n": 12}); k.ball(h + Y * 0.0062, Vector3(0.0020, 0.0030, 0.0021), s.fit, -1, {"n": 10})
				for sz: float in [1.0, -1.0]: k.tube([h + Y * 0.001 + Z * sz * 0.0024, h - Y * 0.004 + Z * sz * 0.0052 + n2 * 0.0012, h - Y * 0.0095 + Z * sz * 0.0058 + n2 * 0.001], [0.0009, 0.0007, 0.0002], s.fit, -1, 6); k.ball(h + Y * 0.0036 + Z * sz * 0.0024 + n2 * 0.0016, Vector3.ONE * 0.0008, EYE, -1, {"n": 6, "glow": 1.0})
				for i in [5, 10, 15, 20]: k.tube([A[i], A[i] + Z * signf(sin(i / 24.0 * 11.0)) * -0.0052 + n2 * 0.0006, A[i] + Z * signf(sin(i / 24.0 * 11.0)) * -0.0072 + Y * 0.003], [0.0011, 0.0008, 0.0002], s.fit, -1, 6)

static func collar(k: Mk, y0: float, prof: Array, m: Array, band: int) -> void:   # a turned fitting, oval as the grip is; prof = [y, half depth]
	if m[3] == 2.0: m = [(m[0] as Color).lightened(0.03), 0.28, 0.82, 2.0]   # (upright gold mirrors the dark ground: less of a mirror)
	var from := k.V.size(); k.lathe(Vector3.ZERO, Y, prof.map(func(q: Array) -> Array: return [q[0], q[1]]), m, band, 40); k.move(Transform3D(Basis.from_scale(Vector3(RX / RZ * 1.06, 1, 1)), Vector3(0, y0, 0)), from)

static func fittings(k: Mk, s: Dictionary, py: float) -> void:
	collar(k, 0.0, [[0.0330, 0.0235], [0.0340, 0.0250], [0.0352, 0.0250], [0.0352, 0.0250], [0.0358, 0.0244], [0.0484, 0.0244], [0.0484, 0.0244], [0.0488, 0.0252], [0.0500, 0.0252], [0.0512, 0.0232]], s.fit, s.kb)
	collar(k, py, [[-0.0180, 0.0], [-0.0178, 0.0100], [-0.0165, 0.0160], [-0.0140, 0.0200], [-0.0140, 0.0200], [-0.0100, 0.0226], [0.0100, 0.0240], [0.0100, 0.0240], [0.0108, 0.0250], [0.0128, 0.0250], [0.0140, 0.0236]], s.fit, s.kb)
	match s.charm:   # and its sign on the pommel
		"blossom": k.blossom(Vector3(0, py - 0.0178, 0), -Y, 0.0100, s.fit)
		"commas", "wave", "dragon": commas(k, Vector3(0, py - 0.0178, 0), -Y, 0.0085, s.fit)
		_: k.gear(Vector3(0, py - 0.0185, 0), -Y, 0.0085, 0.0026, 10, s.fit, 4)
	for sx: float in [1.0, -1.0]: k.tube([Vector3(sx * 0.0178, py + 0.002, 0.0045), Vector3(sx * 0.0196, py - 0.003, 0), Vector3(sx * 0.0178, py + 0.002, -0.0045)], [0.0016], s.tie, ROPE, 7)
	if s.has("tassel"):
		var c := [s.tassel, 0.75, 0.0, 12.0]; var o := Vector3(0.0125, py - 0.080, -0.014)
		k.tube(bez(Vector3(0.0175, py + 0.002, -0.010), Vector3(0.030, py - 0.030, -0.026), Vector3(0.004, py - 0.050, -0.020), o + Y * 0.006, 16), [0.0017], c, ROPE, 7)
		k.ball(o, Vector3(0.0056, 0.0062, 0.0056), s.fit, -1, {"n": 14}); k.lathe(o, -Y, [[0.004, 0.0050], [0.0062, 0.0062], [0.0100, 0.0062], [0.0112, 0.0050]], s.fit, ROPE, 20)
		for i in 26:
			var a := TAU * i * 0.381966; var r := 0.0050 * sqrt((i + 0.5) / 26.0); var d := Vector3(cos(a), 0, sin(a)); var l := 0.040 + 0.004 * sin(i * 5.1)
			k.tube([o + d * r * 0.7 - Y * 0.008, o + d * r * 1.25 - Y * 0.022, o + d * r * 1.35 - Y * (0.008 + l)], [0.0013, 0.0014, 0.0008], c, ROPE, 5)

# ---- the guards, each seen from above and below
static func ring(k: Mk, f: Callable, r: float, th: float, hy: float, m: Array, band := -1, n := 96, y := GY) -> void:   # a rim along the outline r * f(a)
	k.tube(range(n + 1).map(func(i: int) -> Vector3: var a := TAU * i / n; return Vector3(cos(a) * f.call(a) * r * 0.95, y, 0.002 + sin(a) * f.call(a) * r)), [[th, hy]], m, band, 10, {"loop": true, "up": Y})

static func guard(k: Mk, s: Dictionary, r0: float) -> void:
	var f := func(_a: float) -> float: return 1.0
	match s.guard:
		"leaf": f = func(a: float) -> float: return 0.90 + 0.12 * pow(absf(cos(2.0 * a)), 0.7)
		"waves": f = func(a: float) -> float: return 0.95 + 0.06 * cos(4.0 * a)
		"blossom", "dragon": f = func(a: float) -> float: return 0.90 + 0.13 * pow(absf(cos(2.5 * a)), 0.8)
		"storm", "cloud": f = func(a: float) -> float: return 0.92 + 0.08 * absf(cos(3.0 * a))
		"flame": f = func(a: float) -> float: return 0.93 + 0.05 * cos(6.0 * a)
		"horns": f = func(a: float) -> float: return 0.84 + 0.08 * cos(2.0 * a)
		"rays", "sun": f = func(_a: float) -> float: return 0.82
	var t := Transform3D(Basis(X, Z, -Y), Vector3(0, GY, 0.002))   # plate x, y -> x, z
	var out := func(q: float, n: int) -> Array: return range(n).map(func(i: int) -> Vector2: var a := TAU * i / n; return Vector2(cos(a) * f.call(a) * r0 * 0.95, sin(a) * f.call(a) * r0) * q)
	var o := Vector3(0, GY, 0.002); var M: Array = s.fit; var ground: Array = [Color8(44, 38, 40), 0.5, 0.9, 11.0] if s.guard == "iron" else (BLACK if not M in [SILVER, BRASS, COPPER] else (BLUED if M == SILVER else [Color8(50, 38, 34), 0.36, 0.9, 4.0]))
	var P := func(a: float, r: float) -> Vector3: return o + Vector3(cos(a) * r * 0.95, 0, sin(a) * r)
	var open: bool = s.guard in ["waves", "blossom", "gear", "wheel", "sun", "flame"]
	# the heart of it, where blade and grip meet
	if open: k.plate(out.call(0.56, 64), t, 0.0062, 0.0010, ground, s.kb, {"bh": r0 * 0.56})
	else: k.plate(out.call(0.97, 96), t, 0.0060, 0.0010, ground, s.kb, {"bh": r0 * 0.66 if s.guard != "iron" else r0, "fold": 3})
	for h: float in [-1.0, 1.0]:
		var q := Transform3D(Basis.from_scale(Vector3(0.78, 1, 1.12)), o); var b := k.V.size(); k.lathe(Vector3.ZERO, Y * h, [[0.003, 0.0258], [0.0050, 0.0254], [0.0056, 0.0244], [0.0058, 0.0]], GOLD if M != SILVER else SILVER, -1, 48); k.lathe(Vector3.ZERO, Y * h, [[0.0052, 0.0262], [0.0036, 0.0274], [0.0026, 0.0262]], COPPER if M != SILVER else GOLD, -1, 48); k.move(q, b)
	match s.guard:
		"iron":
			ring(k, f, r0, 0.0036, 0.0042, [Color8(74, 66, 66), 0.5, 0.95, 11.0], HAMMERED)
			for h: float in [-1.0, 1.0]: for i in 6: var a := TAU * (i + 0.5) / 6.0; k.screw(P.call(a, r0 * 0.80) + Y * h * 0.0030, Y * h, 0.0030, COPPER, a)
		"leaf":
			ring(k, f, r0, 0.0036, 0.0042, M, ROPE, 120)
			for h: float in [-1.0, 1.0]: for i in 4: var a := TAU * (i + 0.5) / 4.0; k.gear(P.call(a, r0 * 0.74) + Y * h * 0.0034, Y * h, 0.0068, 0.0022, 9, M, 4)
		"waves":
			ring(k, f, r0, 0.0038, 0.0042, M, ROPE, 120); ring(k, f, r0 * 0.60, 0.0024, 0.0042, M, -1, 72)
			for i in 10: var a := TAU * i / 10.0; var d := Vector3(cos(a), 0, sin(a)); var e := Vector3(-sin(a), 0, cos(a)); scroll(k, P.call(a, r0 * 0.79), -d, e, r0 * 0.155, 1.25, 0.0021, M, 22); k.tube([P.call(a - 0.16, r0 * 0.60), P.call(a - 0.24, r0 * 0.78), P.call(a - 0.14, r0 * 0.96)], [0.0018, 0.0024, 0.0018], M, -1, 7)
		"blossom":
			ring(k, f, r0, 0.0038, 0.0042, M, ROPE, 120); ring(k, f, r0 * 0.60, 0.0022, 0.0040, M, -1, 80)
			for i in 5:
				var a := TAU * (i + 0.5) / 5.0 + TAU / 20.0 * 0.0; for h: float in [-1.0, 1.0]: k.blossom(P.call(a, r0 * 0.745) + Y * h * 0.0016, Y * h, 0.0098, GOLD, a)
				var b := TAU * i / 5.0; k.tube([P.call(b, r0 * 0.58), P.call(b + 0.10, r0 * 0.78), P.call(b, r0 * 1.0)], [0.0026, 0.0018, 0.0026], M, -1, 8)
				for q: float in [-1.0, 1.0]: k.ball(P.call(b + q * 0.20, r0 * 0.80), Vector3(0.0034, 0.0026, 0.0034), M, -1, {"n": 10})
		"gear", "wheel":
			ring(k, f, r0 * 0.90, 0.0046, 0.0042, M, FRET if s.guard == "gear" else -1, 96); ring(k, f, r0 * 0.58, 0.0022, 0.0042, M, -1, 72); var n := 18
			for i in n: var a := TAU * i / n; k.loft([[P.call(a, r0 * 0.93), Vector3(-sin(a), 0, cos(a)), Y, 0.0052, 0.0036, 5.0], [P.call(a, r0 * 1.02), Vector3(-sin(a), 0, cos(a)), Y, 0.0042, 0.0034, 5.0], [P.call(a, r0 * 1.06), Vector3(-sin(a), 0, cos(a)), Y, 0.0032, 0.0026, 5.0]], M, -1, 16)
			for i in 8:
				var a := TAU * i / 8.0
				if s.guard == "gear": k.tube([P.call(a, r0 * 0.56), P.call(a + 0.05, r0 * 0.72), P.call(a, r0 * 0.90)], [0.0034, 0.0020, 0.0034], M, -1, 8)
				else: k.tube([P.call(a, r0 * 0.56), P.call(a + 0.20, r0 * 0.70), P.call(a + 0.14, r0 * 0.80), P.call(a + 0.34, r0 * 0.92)], [0.0032, 0.0026, 0.0024, 0.0012], M, -1, 8)
			for i in 4: var a := TAU * (i + 0.5) / 4.0; for h: float in [-1.0, 1.0]: k.ball(P.call(a, r0 * 0.90) + Y * h * 0.0040, Vector3.ONE * 0.0030, EYE if s.guard == "gear" else [Color8(150, 200, 255), 0.3, 0.0, 6.0], -1, {"n": 10, "glow": 0.9})
		"storm", "cloud":
			ring(k, f, r0, 0.0036, 0.0042, M, ROPE, 120)
			for h: float in [-1.0, 1.0]: for i in 6: var a := TAU * (i + 0.5) / 6.0; if s.guard == "storm": commas(k, P.call(a, r0 * 0.78) + Y * h * 0.0032, Y * h, 0.0075, M)
			if s.guard == "cloud": for i in 6: var a := TAU * i / 6.0; var d := Vector3(cos(a), 0, sin(a)); var e := Vector3(-sin(a), 0, cos(a)); for q: float in [-1.0, 1.0]: scroll(k, P.call(a + q * 0.16, r0 * 0.98), e * q, d, r0 * 0.17, 1.3, 0.0027, M, 26)
		"flame":
			ring(k, f, r0 * 0.60, 0.0028, 0.0044, M, -1, 80)
			for i in 12: var a := TAU * i / 12.0; var l := r0 * (1.10 if i % 2 == 0 else 0.98); k.tube([P.call(a, r0 * 0.58), P.call(a + 0.18, r0 * 0.74), P.call(a + 0.10, r0 * 0.90), P.call(a + 0.26, l)], [[0.0062, 0.0032], [0.0068, 0.0032], [0.0042, 0.0026], [0.0003, 0.0003]], M if i % 2 == 0 else COPPER, -1, 10, {"up": Y, "fixed_up": true})
			ring(k, f, r0 * 0.82, 0.0020, 0.0024, M, -1, 96)
		"sun":
			ring(k, f, r0 * 0.72, 0.0026, 0.0044, M, -1, 80)
			for i in 16: var a := TAU * i / 16.0; for h: float in [0.0]: k.loft([[P.call(a, r0 * 0.58), Vector3(-sin(a), 0, cos(a)), Y, 0.0036, 0.0026, 2.0], [P.call(a, r0 * 0.80), Vector3(-sin(a), 0, cos(a)), Y, 0.0072, 0.0038, 2.0], [P.call(a, r0 * 0.96), Vector3(-sin(a), 0, cos(a)), Y, 0.0084, 0.0036, 2.0], [P.call(a, r0 * 1.04), Vector3(-sin(a), 0, cos(a)), Y, 0.0052, 0.0022, 2.0]], M, -1, 16)   # chrysanthemum petals
		"rays":
			ring(k, f, r0, 0.0040, 0.0046, M, ROPE, 96)
			for i in 20: var a := TAU * i / 20.0; var l := r0 * (1.22 if i % 2 == 0 else 1.0); var e := Vector3(-sin(a), 0, cos(a)); k.loft([[P.call(a, r0 * 0.80), e, Y, 0.0056, 0.0034, 1.6], [P.call(a, lerpf(r0 * 0.8, l, 0.5)), e, Y, 0.0046, 0.0028, 1.4], [P.call(a, l), e, Y, 0.0003, 0.0003, 1.4]], M, -1, 14)
			for h: float in [-1.0, 1.0]: for i in 8: k.ball(P.call(TAU * (i + 0.5) / 8.0, r0 * 0.70) + Y * h * 0.0032, Vector3(0.0032, 0.0020, 0.0032), FIRE, -1, {"n": 10, "glow": 0.9})
		"horns":
			ring(k, f, r0, 0.0036, 0.0042, M, ROPE, 96)
			for q: float in [-1.0, 1.0]:
				k.tube(bez(o + Z * q * 0.028, o + Z * q * 0.070 - Y * 0.004, o + Z * q * 0.108 + Y * 0.030, o + Z * q * 0.086 + Y * 0.086, 22), range(23).map(func(i: int) -> float: return lerpf(0.0090, 0.0008, pow(i / 22.0, 1.3))), M, SCALE - 4, 14); var b: Vector3 = o + Z * q * 0.050 + Y * 0.0005
				for r: float in [0.0, 0.010]: k.lathe(b + Z * q * r, Z * q, [[-0.003, 0.0090], [-0.002, 0.0112], [0.002, 0.0112], [0.003, 0.0090]], M, -1, 24)
				scroll(k, o + Z * q * 0.068 - Y * 0.014, Y, Z * q, 0.0125, 1.25, 0.0032, M, 26); k.ball(o + Z * q * 0.036 + Y * 0.0085, Vector3.ONE * 0.0042, [Color8(60, 220, 160), 0.3, 0.0, 6.0], -1, {"n": 12, "glow": 0.9})
		"dragon":   # it lies round the rim and bites its tail
			ring(k, f, r0, 0.0030, 0.0036, M, ROPE, 120); var A := []; var R := []
			for i in 73: var u := i / 72.0; var a := lerpf(0.25, TAU - 0.12, u); A.append(P.call(a, r0 * (1.0 + 0.045 * sin(u * 26.0))) + Y * 0.0034 * cos(u * 26.0)); R.append(0.0014 + 0.0042 * sin(PI * minf(1.0, u * 0.60 + 0.03)))
			k.tube(A, R, M, SMALL, 12); var h: Vector3 = A[-1]; var d: Vector3 = (A[-1] - A[-3]).normalized(); var e := d.cross(Y).normalized()
			k.loft([[h - d * 0.002, e, Y, 0.0058, 0.0056, 2.2], [h + d * 0.005, e, Y, 0.0066, 0.0060, 2.4], [h + d * 0.011, e, Y, 0.0044, 0.0042, 2.4], [h + d * 0.017, e, Y, 0.0036, 0.0032, 2.2]], M, -1, 18)
			for q: float in [-1.0, 1.0]: k.tube([h + e * q * 0.004, h - d * 0.010 + e * q * 0.0085 + Y * 0.004, h - d * 0.022 + e * q * 0.009 + Y * 0.008], [0.0016, 0.0012, 0.0002], M, -1, 7); k.ball(h + d * 0.007 + e * q * 0.0048 + Y * 0.0036, Vector3.ONE * 0.0014, FIRE, -1, {"n": 8, "glow": 1.2})
			for i in range(8, 66, 6): var u := i / 72.0; var a := lerpf(0.25, TAU - 0.12, u); k.tube([A[i], P.call(a - 0.06, r0 * 1.13)], [[0.0030, 0.0012], [0.0002, 0.0002]], M, -1, 7, {"up": Y, "fixed_up": true})

# ---- the blade
static func edge(k: Mk, s: Dictionary, bl: Dictionary, tier: int, ev: int) -> Dictionary:
	var L: float = bl.len; var nar: float = [0.7, 0.62, 0.66, 0.94, 0.72][ev]; var pl: float = [0.05, 0.075, 0.085, 0.1, 0.16][ev]
	var w0 := float(bl.w) * 1.04 + 0.002 if ev else 0.0335 + 0.0006 * tier; var w1 := w0 * nar; var th := float(bl.get("th", 0.0084)) if ev else 0.0078; var cv: float = bl.curve; var pt := 1.0 - pl / L; var rg: float = s.get("ridge", 0.38)
	var by := func(t: float) -> float: return Y0 + 0.024 + t * (L - 0.024)
	var bz := func(t: float) -> float: return -cv * pow(t, 1.75) - 0.002
	var bw := func(t: float) -> float: return lerpf(w0, w1, t)
	var wt := func(t: float) -> float: var q := clampf((t - pt) / (1.0 - pt), 0, 1); return bw.call(t) * sqrt(maxf(0.0, 1.0 - pow(q, 1.8)))
	var tk := func(t: float) -> float: var q := clampf((t - pt) / (1.0 - pt), 0, 1); return th * 0.5 * (1.0 - 0.25 * t) * (1.0 - 0.8 * q * q)
	var ts := []; var n := 64 + 23
	for i in 64: ts.append(pt * i / 64.0)
	for i in 23: ts.append(lerpf(pt, 1.0, sin(i / 22.0 * PI / 2.0)))
	var thick := func(u: float) -> float: return lerpf(0.0, 0.46, u / 0.06) if u < 0.06 else (lerpf(0.46, 1.0, (u - 0.06) / (rg - 0.06)) if u <= rg else 1.0 - pow((u - rg) / (1.0 - rg), 1.25) * 0.985)
	var gr: bool = s.has("groove"); var g0 := lerpf(0.06, rg, 0.30); var g1 := lerpf(0.06, rg, 0.74); var gt := 0.90   # a groove runs up the flat and ends round
	var rep: float = s.get("rep", 1.0); var fh := w0 * (rg - 0.06)
	var strip := func(us: Array, m: Array, band: int, sx: float, from: int, to: int, uk: float, v0: float, v1: float, dep: Callable, o: Dictionary) -> void:
		var P := []; var T := []
		for i in range(from, to):
			var t: float = ts[i]; var y: float = by.call(t); var z: float = bz.call(t); var w: float = wt.call(t); var h: float = tk.call(t)
			P.append(us.map(func(u: float) -> Vector3: return Vector3(sx * maxf(0.00001, h * thick.call(u) - dep.call(t, u)), y, z + u * w))); T.append(us.map(func(u: float) -> Vector2: return Vector2((y - Y0) / uk, lerpf(v0, v1, (u - us[0]) / (us[-1] - us[0])))))
		o.face = X * sx; k.sheet(P, T, m, band, o)
	var no := func(_t: float, _u: float) -> float: return 0.0
	var steel := [s.body, 0.17, 0.95, 15.0]
	for sx: float in [1.0, -1.0]:
		strip.call([0.0, 0.03, 0.06], [s.body.lightened(0.12), 0.2, 0.95, 9.0], -1, sx, 0, n, 1.0, 0, 1, no, {})
		var fo := {"glow": s.get("lamp", 0.0), "seed": 0.2}
		if gr:
			var d := func(t: float, u: float) -> float: var q := (u - g0) / (g1 - g0); return th * 0.17 * sqrt(maxf(0.0, 1.0 - pow(absf(q * 2.0 - 1.0), 3.0))) * smoothstep(gt + 0.012, gt, t)
			strip.call([0.06, lerpf(0.06, g0, 0.5), g0], s.flat, -1, sx, 0, n, 1.0, 0, 1, no, {}); strip.call([g1, lerpf(g1, rg, 0.5), rg], s.flat, -1, sx, 0, n, 1.0, 0, 1, no, {})
			var us := range(9).map(func(i: int) -> float: return lerpf(g0, g1, i / 8.0)); var e := 0
			while ts[e] < gt + 0.012: e += 1
			strip.call(us, s.groove[0], s.groove[1], sx, 0, e + 1, 8.0 * w0 * (g1 - g0), 0, 1, d, {"glow": s.groove[2] if s.groove.size() > 2 else 0.0, "shade": 0.8}); strip.call(us, s.flat, -1, sx, e, n, 1.0, 0, 1, no, {})
			for u: float in [g0, g1]:   # its lips
				var A := []; for i in range(0, e + 1): var t: float = ts[i]; A.append(Vector3(sx * (tk.call(t) * thick.call(u) + 0.0001), by.call(t), bz.call(t) + u * wt.call(t)))
				k.tube(A, [0.0006], s.fit, -1, 5)
		else:
			var e := 64   # the pattern ends before the point, or it would be squeezed into it
			var us := range(6).map(func(i: int) -> float: return lerpf(0.06, rg, i / 5.0)); var uk := 8.0 * fh * rep
			if s.fb == DRAGON: uk = (by.call(pt) - Y0) / roundf((by.call(pt) - Y0) / (8.0 * fh))   # whole dragons
			strip.call(us, s.flat, s.fb, sx, 0, e + 1, uk, 0.0, 1.0, no, fo); strip.call(us, s.flat, -1, sx, e, n, 1.0, 0, 1, no, {})
		if s.has("sow"):   # blossoms laid in the flat, drifting up it
			for i in 17: var t := 0.05 + i * 0.05; var u := lerpf(0.06, rg, 0.5 + 0.12 * sin(i * 2.4)); k.blossom(Vector3(sx * tk.call(t) * thick.call(u), by.call(t), bz.call(t) + u * wt.call(t)), X * sx, fh * (0.34 if i % 3 else 0.46), GOLD if i % 3 else COPPER, i * 1.3)
		var R := []; for i in n - 1: var t: float = ts[i]; R.append(Vector3(sx * tk.call(t), by.call(t), bz.call(t) + rg * wt.call(t)))   # the ridge catches the light
		k.tube(R, [0.00042 if not ev else 0.0007], [s.body.lightened(0.5), 0.14, 1.0, 9.0], -1, 5)
		var vs := range(9).map(func(i: int) -> float: return lerpf(rg, 1.0, i / 8.0)); var g: float = s.get("glow", 0.0)
		strip.call(vs, steel, HAMON, sx, 0, 65, 12.0 * w0, rg * 0.6, 1.0, no, {"glow": g}); strip.call(vs, [s.body.lightened(0.10), 0.15, 0.95, 15.0], HAMON, sx, 64, n, 12.0 * w0, 0.30, 1.0, no, {"glow": g})
		var yk := []; for i in 9: var u := lerpf(rg, 1.0, i / 8.0); yk.append(Vector3(sx * (tk.call(pt) * thick.call(u) + 0.0002), by.call(pt), bz.call(pt) + u * wt.call(pt)))   # the line where the point begins
		k.tube(yk, [0.0004], [s.body.lightened(0.6), 0.14, 1.0, 9.0], -1, 5)
	# the collar at its foot, gilt, filed aslant
	var rows := []
	for i in 9:
		var y := lerpf(0.0635, 0.0935, i / 8.0); var q := 1.0 - 0.10 * i / 8.0; var z0: float = bz.call(0.0) - 0.0016 * q; var z1: float = bz.call(0.0) + w0 + 0.0014 * q
		rows.append([Vector3(0, y, (z0 + z1) * 0.5), X, Z, th * 0.5 + 0.0016 * q, (z1 - z0) * 0.5, 2.9])
	k.loft(rows, HABAKI if s.fit != SILVER else [Color8(170, 176, 190), 0.28, 0.7, 9.0], CORD, 36, {"bh": 0.0075, "fold": 2.0}); k.loft([[Vector3(0, 0.0915, rows[8][0].z), X, Z, rows[8][3] + 0.0007, rows[8][4] + 0.0007, 2.9], [Vector3(0, 0.0945, rows[8][0].z), X, Z, rows[8][3] + 0.0007, rows[8][4] + 0.0007, 2.9]], COPPER if s.fit != SILVER else GOLD, -1, 36)
	return {by = by, bz = bz, bw = bw, wt = wt, tk = tk, th = th, w0 = w0, rg = rg, thick = thick}

static func katana(id: String, s: Dictionary, bl: Dictionary) -> Mk:
	var ev := int(id.right(1)) if id.begins_with("evo") else 0; var tier := 0 if ev else int(id.substr(1)); var k := Mk.new()
	var hl := 0.44 if bl.get("longHilt", 0) else 0.29; var py := 0.06 - hl
	var E := edge(k, s, bl, tier, ev); grip(k, s, py, hl, 13 if hl > 0.4 else 8); fittings(k, s, py); guard(k, s, [0.0435 + 0.0011 * tier, 0.050, 0.047, 0.058, 0.056][ev])
	if ev == 3: storm(k, E)
	return k

## the Storm Cleaver: four wheels that turn in its flat, lightning down its edge
static func storm(k: Mk, E: Dictionary) -> void:
	for i in 4:
		var t := 0.10 + i * 0.125; var w: float = E.bw.call(t); var r := w * 0.2; var y: float = E.by.call(t); var z: float = E.bz.call(t) + w * 0.33
		for sx: float in [1.0, -1.0]:
			var n := X * sx; var o := Vector3(sx * (E.th * 0.5 - 0.0012), y, z)
			k.lathe(o, n, [[0.0, r * 1.16], [0.0016, r * 1.16], [0.0018, 0.0]], SOOT, -1, 32); k.tube(range(41).map(func(j: int) -> Vector3: return o + n * 0.0018 + (Y * cos(TAU * j / 40.0) + Z * sin(TAU * j / 40.0)) * r * 1.22), [0.0022], GOLD, ROPE, 8, {"loop": true, "up": n})
			for j in 6: var a := TAU * j / 6.0 + 0.5; k.ball(o + n * 0.0034 + (Y * cos(a) + Z * sin(a)) * r * 1.22, Vector3.ONE * 0.0019, BRIGHT, -1, {"n": 8})
			var b := k.V.size(); k.gear(o + n * 0.0034, n, r * 1.04, 0.0030, 14, [Color8(196, 202, 226), 0.2, 1.0, 16.0], 0); k.gear(o + n * 0.0042, n, r * 0.60, 0.0030, 10, [Color8(220, 160, 70), 0.2, 1.0, 16.0], 5)
			for j in 5: var a := TAU * (j + 0.5) / 5.0; k.ball(o + n * 0.0046 + (Y * cos(a) + Z * sin(a)) * r * 0.70, Vector3.ONE * r * 0.085, [Color8(150, 180, 255), 0.3, 0.0, 16.0], -1, {"n": 8, "glow": 1.6})
			for v in range(b, k.V.size()): k.Q[v * 4] = y; k.Q[v * 4 + 1] = z; k.Q[v * 4 + 2] = -1.0; k.Q[v * 4 + 3] = 2.4 if i % 2 else -2.4
			k.ball(o + n * 0.0060, Vector3.ONE * r * 0.16, [Color8(170, 196, 255), 0.3, 0.0, 6.0], -1, {"n": 12, "glow": 1.4})
	var lamp := [Color8(176, 200, 255), 0.4, 0.0, 6.0]; var J := []
	for i in 41: var t := 0.04 + i * 0.0222; J.append(Vector3(0.003 * sin(i * 2.1), E.by.call(t) + (i % 3 - 1) * 0.006, E.bz.call(t) + E.bw.call(t) + (0.013 if i % 2 else 0.003) + (0.008 if i % 5 == 2 else 0.0)))
	k.tube(J, range(41).map(func(i: int) -> float: return 0.0009 + 0.00045 * ((i * 7) % 3)), lamp, -1, 5, {"glow": 1.7})
	for i in range(4, 38, 5): k.tube([J[i], Vector3(0.005, J[i].y + 0.018, J[i].z + 0.012), Vector3(-0.004, J[i].y + 0.03, J[i].z + 0.024), Vector3(0.002, J[i].y + 0.05, J[i].z + 0.03)], [0.0014, 0.0011, 0.0008, 0.0003], lamp, -1, 5, {"glow": 1.7})

# ---- what he starts with
## the stick he cut himself: bark above, a bare carved grip wound with leather and hemp, a knot, a broken twig, one leaf that still holds on, a wooden charm
static func stick() -> Mk:
	var k := Mk.new(); var rng := RandomNumberGenerator.new(); rng.seed = 4
	var bark := [Color8(96, 72, 52), 0.85, 0.0, 12.0]; var bare := [Color8(138, 94, 52), 0.5, 0.0, 10.0]; var leather := [Color8(74, 40, 28), 0.7, 0.0, 12.0]
	var cx := func(y: float) -> Vector3: return Vector3(0.010 * sin(y * 5.2 + 0.4) * smoothstep(0.1, 0.5, y), y, 0.014 * sin(y * 4.1 + 2.2) * smoothstep(0.1, 0.5, y))
	var rad := func(y: float) -> float: return knots([[-0.26, 0.0205], [-0.05, 0.0195], [0.15, 0.0200], [0.30, 0.0230], [0.52, 0.0245], [0.70, 0.0265], [0.84, 0.0310], [0.90, 0.0300]], y)
	var tr := func(y0: float, y1: float, m: Array, band: int, reps: float, n: int) -> void:
		var P := []; var T := []
		for i in n + 1:
			var y := lerpf(y0, y1, float(i) / n); var A := []; var B := []
			for j in 25:
				var a := TAU * j / 24.0; var knot := 0.0
				for q in [[0.44, 1.1, 0.030, 0.008], [0.66, 4.0, 0.026, 0.007], [0.79, 2.4, 0.034, 0.009]]: knot += q[3] * exp(-(pow((y - q[0]) / q[2], 2.0) + pow(angle_difference(a, q[1]) / 0.6, 2.0)))
				var r: float = rad.call(y) * (1.0 + 0.045 * sin(a * 3.0 + y * 9.0) + 0.02 * sin(a * 7.0 - y * 21.0)) + knot; A.append(cx.call(y) + Vector3(cos(a), 0, sin(a)) * r); B.append(Vector2((y + 0.3) * reps, j / 24.0 * (1.0 if band == BARK else 2.0) + (0.0 if band != BARK else 0.0)))
			P.append(A); T.append(B)
		k.sheet(P, T, m, band, {"loop_j": true})
	tr.call(-0.26, 0.30, bare, WOOD, 1.1, 30); tr.call(0.296, 0.90, bark, BARK, 1.5, 48)
	for e in [[-0.26, -1.0, bare], [0.90, 1.0, bare]]:   # the ends: cut with a knife, pale, with the rings of its years
		var o: Vector3 = cx.call(e[0]); var r: float = rad.call(e[0]); k.lathe(o, Y * e[1], [[-0.001, r * 1.04], [0.0035, r * 0.90], [0.0035, r * 0.90], [0.0050, r * 0.5], [0.0052, 0.0]], e[2], WOOD, 24)
		for q in 3: k.tube(range(25).map(func(j: int) -> Vector3: return o + Y * e[1] * 0.0046 + Vector3(cos(TAU * j / 24.0), 0, sin(TAU * j / 24.0)) * r * (0.28 + 0.2 * q)), [0.0006], WALNUT, -1, 5, {"loop": true, "up": Y})
	k.tube(range(61).map(func(i: int) -> Vector3: var u := i / 60.0; var y := lerpf(0.300, 0.40, u); var a := u * TAU * 2.2; return cx.call(y) + Vector3(cos(a), 0, sin(a)) * (rad.call(y) * 1.05)), range(61).map(func(i: int) -> Array: return [0.0062 * (1.0 - i / 62.0), 0.0016]), bare, WOOD, 8)   # a curl where he peeled the bark
	# a broken twig, and a green one with its leaf
	var b: Vector3 = cx.call(0.66); k.tube([b + Vector3(-0.012, 0, -0.010), b + Vector3(-0.028, 0.010, -0.026), b + Vector3(-0.036, 0.021, -0.034)], [0.0092, 0.0066, 0.0056], bark, BARK, 10); k.lathe(b + Vector3(-0.036, 0.021, -0.034), Vector3(-0.4, 0.6, -0.5), [[-0.001, 0.0057], [0.001, 0.0045], [0.003, 0.0]], bare, WOOD, 10)
	var c: Vector3 = cx.call(0.79); var tw := bez(c + Vector3(-0.014, 0, 0.018), c + Vector3(-0.026, 0.02, 0.034), c + Vector3(-0.030, 0.045, 0.036), c + Vector3(-0.044, 0.060, 0.044), 10); k.tube(tw, [0.0040, 0.0036, 0.0030, 0.0027, 0.0024, 0.0022, 0.002, 0.0018, 0.0016, 0.0014, 0.0012], bark, BARK, 7)
	for q in [[10, Vector3(-0.5, 0.35, 0.4), 0.046], [7, Vector3(0.1, 0.7, 0.75), 0.034]]:
		var o: Vector3 = tw[q[0]]; var d: Vector3 = (q[1] as Vector3).normalized(); var s := d.cross(Y).normalized(); var n := s.cross(d); var P := []; var T := []
		for i in 13: var u := i / 12.0; var w: float = q[2] * 0.30 * pow(sin(PI * pow(u, 0.75)), 0.9) + 0.0002; P.append(range(-3, 4).map(func(j: int) -> Vector3: return o + d * q[2] * u - Y * 0.010 * u * u + s * w * j / 3.0 + n * absf(j / 3.0) * w * 0.35)); T.append(range(-3, 4).map(func(j: int) -> Vector2: return Vector2(u * 0.25, 0.5 + j * 0.12)))
		for f: float in [1.0, -1.0]: k.sheet(P.map(func(r: Array) -> Array: return r.map(func(p: Vector3) -> Vector3: return p + n * f * 0.0003)), T, [Color8(74, 118, 40), 0.6, 0.0, 12.0], FEATHER, {"face": n * f})
	# the grip: leather, hemp crossed over it, knots
	var G := []; var U := []
	for i in 21: var y := lerpf(-0.205, 0.100, i / 20.0); G.append(range(29).map(func(j: int) -> Vector3: var a := TAU * j / 28.0; return cx.call(y) + Vector3(cos(a), 0, sin(a)) * (rad.call(y) * 1.06 + 0.0024))); U.append(range(29).map(func(j: int) -> Vector2: return Vector2((y + 0.3) / 0.40, j / 28.0 * 2.0)))
	k.sheet(G, U, leather, HIDE, {"loop_j": true})
	for sg: float in [1.0, -1.0]: k.tube(range(181).map(func(i: int) -> Vector3: var u := i / 180.0; var y := lerpf(-0.190, 0.086, u); var a := sg * u * TAU * 4.5 + PI / 2; return cx.call(y) + Vector3(cos(a), 0, sin(a)) * (rad.call(y) * 1.06 + 0.0030 + (0.0016 if sg > 0 else 0.0))), [0.0024], HEMPC, ROPE, 8)
	for y: float in [-0.200, 0.096]: k.coil(cx.call(y - 0.008), cx.call(y + 0.008), rad.call(y) * 1.06 + 0.002, rad.call(y) * 1.06 + 0.002, 4.0, 0.0024, HEMPC)
	# a charm of wood on a red cord, his brother's gear burnt into it
	var h: Vector3 = cx.call(-0.204) + Vector3(0.024, 0, 0.004); k.tube(bez(h, h + Vector3(0.014, -0.018, 0.004), h + Vector3(0.006, -0.040, 0.008), h + Vector3(0.010, -0.058, 0.004), 12), [0.0015], CORD_RED, ROPE, 7)
	var t := Transform3D(Basis.from_euler(Vector3(0, 0.3, 0.1)), h + Vector3(0.010, -0.078, 0.004)); k.plate([Vector2(-0.010, -0.018), Vector2(0.010, -0.018), Vector2(0.0115, 0.010), Vector2(0.005, 0.020), Vector2(-0.005, 0.020), Vector2(-0.0115, 0.010)], t, 0.005, 0.0010, bare, WOOD, {"bh": 0.03}); for f: float in [1.0, -1.0]: k.gear(t * Vector3(0, -0.003, f * 0.0026), t.basis * Vector3(0, 0, f), 0.0068, 0.0012, 8, WALNUT, 4)
	return k

## the wooden sword: oak with its grain, the ridge cut true, a burnt seal, worn bruises, a leather guard, a grip wound with cord
static func wooden(bl: Dictionary) -> Mk:
	var k := Mk.new(); var L: float = bl.len; var oak := [Color8(150, 96, 50), 0.38, 0.0, 10.0]; var cv: float = bl.curve; var rows := []
	for i in 60:
		var y := lerpf(0.062, L + 0.066, i / 59.0); var t := (y - 0.066) / L; var q := clampf((t - 0.93) / 0.07, 0, 1); var h := lerpf(0.0205, 0.0160, t) * sqrt(maxf(0.0004, 1.0 - pow(q, 2.0)))
		rows.append([Vector3(0, y, -cv * pow(maxf(t, 0.0), 1.75) + 0.002 - (lerpf(0.0205, 0.0160, t) - h)), X, Z, lerpf(0.0105, 0.0085, t) * (1.0 - 0.5 * q * q), h])
	for sx: float in [1.0, -1.0]:   # back, flat, edge
		for part in [[[-1.0, 0.0], [-0.97, 0.45], [-0.88, 0.62]], [[-0.88, 0.62], [-0.55, 0.84], [-0.18, 1.0]], [[-0.18, 1.0], [0.25, 0.80], [0.7, 0.50], [0.94, 0.22], [1.0, 0.0]]]:
			var P := []; var T := []
			for r in rows: P.append(part.map(func(a: Array) -> Vector3: return r[0] + Z * r[4] * a[0] + X * sx * r[3] * a[1])); T.append(part.map(func(a: Array) -> Vector2: return Vector2((r[0] as Vector3).y / 0.55 + sx * 0.2, 0.5 + a[0] * 0.48)))
			k.sheet(P, T, oak, WOOD, {"face": X * sx, "seed": 0.4})
		k.tube(rows.slice(0, 56).map(func(r: Array) -> Vector3: return r[0] + Z * r[4] * -0.18 + X * sx * r[3]), [0.0007], [Color8(196, 140, 82), 0.34, 0.0, 10.0], -1, 5)
		for q in [[0.30, 0.004], [0.47, 0.007], [0.62, 0.002]]: var c := Vector3(sx * 0.0073, q[0], -cv * pow((q[0] - 0.066) / L, 1.75) + 0.012 + q[1]); k.tube([c + Vector3(0, -0.007, -0.003), c, c + Vector3(0, 0.006, 0.004)], [[0.0003, 0.0003], [0.0012, 0.0005], [0.0002, 0.0002]], WALNUT, -1, 5, {"up": X, "fixed_up": true, "shade": 0.6})
		var o := Vector3(sx * 0.0104, 0.165, -0.001); var n := X * sx; k.tube(range(25).map(func(j: int) -> Vector3: return o + (Y * cos(TAU * j / 24.0) + Z * sin(TAU * j / 24.0)) * 0.0110), [[0.0009, 0.0006]], EBONY, -1, 6, {"loop": true, "up": n}); commas(k, o - n * 0.0004, n, 0.0085, EBONY)
	# the grip: the same wood, oval, wound with dark cord, its foot rounded
	var g := []; for i in 15: var y := lerpf(-0.245, 0.064, i / 14.0); g.append([Vector3(0, y, 0), X, Z, 0.0150, 0.0205 + 0.0012 * cos(i / 14.0 * TAU), 2.3])
	k.loft([[Vector3(0, -0.250, 0), X, Z, 0.0120, 0.0170, 2.2]] + g, oak, WOOD, 28, {"bh": 0.05, "u0": 0.3})
	var s := {tie = silk(Color8(66, 30, 24)), under = oak, charm = "", fit = BRASS, kb = VINE}; var n2 := 7 * 28; var hl := 0.20; var py := -0.160
	for sg: float in [1.0, -1.0]: for ph in 2:
		var A := []; var N := []
		for i in n2 + 1: var u := float(i) / n2; var c := u * 5.0 + 0.5; var a := ph * PI + sg * u * 5.0 * PI + PI / 2; var ov := (int(roundf(c)) + (0 if sg > 0 else 1)) % 2 == 0; A.append(Vector3(cos(a) * 0.0154, lerpf(py, py + hl, u), sin(a) * 0.0210) + Vector3(cos(a), 0, sin(a)) * (0.0008 + (0.0022 * (1.0 - smoothstep(0.02, 0.3, absf(c - roundf(c)))) if ov else 0.0))); N.append(Vector3(cos(a) / 0.0154, 0, sin(a) / 0.021).normalized())
		ribbon(k, A, N, 0.0042, 0.0010, s.tie, HIDE)
	for y: float in [py - 0.003, py + hl + 0.003]: var b := k.V.size(); k.coil(Vector3(0, -0.005, 0), Vector3(0, 0.005, 0), 0.0212, 0.0212, 4.0, 0.0017, HEMPC); k.move(Transform3D(Basis.from_scale(Vector3(0.76, 1, 1)), Vector3(0, y, 0)), b)
	var b2 := k.V.size()   # a guard of stitched hide
	k.lathe(Vector3.ZERO, Y, [[-0.0042, 0.018], [-0.0044, 0.0360], [-0.0030, 0.0385], [0.0030, 0.0385], [0.0044, 0.0360], [0.0042, 0.018]], LEATHER, HIDE, 48); for i in 20: var a := TAU * i / 20.0; var d := Vector3(cos(a), 0, sin(a)); k.tube([d * 0.0325 + Y * 0.0042, d * 0.0375 + Y * 0.0052, d * 0.0395, d * 0.0375 - Y * 0.0052, d * 0.0325 - Y * 0.0042], [0.0011], HEMPC, ROPE, 6)
	k.move(Transform3D(Basis.from_scale(Vector3(0.9, 1, 1)), Vector3(0, GY, 0.001)), b2); return k

## the plain sword: straight, honest steel with a soldier's iron, a bone-white wrap, rings on its grip
static func plain(bl: Dictionary) -> Mk:
	var s := {body = Color8(122, 130, 144), flat = [Color8(140, 144, 154), 0.3, 0.95, 11.0], fb = DAMASK, tie = silk(Color8(168, 152, 122)), under = LEATHER, fit = [Color8(88, 80, 78), 0.42, 0.95, 11.0], kb = HAMMERED, guard = "iron", charm = "gear"}
	var k := Mk.new(); edge(k, s, bl, 1, 0); grip(k, s, -0.19, 0.25, 6); fittings(k, s, -0.19); guard(k, s, 0.040); return k
