extends "res://tools/models/weapon_kit.gd"
## His three long guns, sculpted and engraved: the Matchlock Musket (bow line, form 2: walnut, hammered iron, brass blossoms), the Bayonet Arquebus
## (spear line, form 2: black lacquer with gold, a blued barrel laid with silver waves) and the Rifled Long Gun (form 3: red lacquer, a barrel of
## folded steel in gold, a ring sight). Writes weapons/<id>_{stock,bar,rod,serp}.res and hangs them in fpv/w_*.scn, weapons/r_*.scn, tpa/*.scn.
##   godot --headless --path . --script tools/models/long_guns.gd
## Gun space: -z ahead, y up, the lock on x > 0. Lengths, grips, muzzles and nodes stay V6.2's (the barrel's node stands at y = 0.032).

const F := Vector3(0, 0, -1)
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)

class Style:
	var id := ""; var bl := 0.82; var wood := OAK; var band := WOOD; var trim := BRASS; var barrel := IRON; var bband := HAMMERED; var plate := BRASS; var pband := VINE
	var blade := 0.0; var long := false; var cord := CORD_RED; var fore := -0.646

static func stock_row(z: float) -> Array:   # how the wood runs: centre y, half width, half height
	var K := [[-1.0, 0.010, 0.0190, 0.0165], [-0.62, 0.010, 0.0190, 0.0165], [-0.30, 0.007, 0.0205, 0.0205], [-0.10, 0.001, 0.0235, 0.0285], [0.00, -0.001, 0.0235, 0.0295], [0.055, -0.006, 0.0190, 0.0240], [0.11, -0.017, 0.0165, 0.0215], [0.17, -0.034, 0.0172, 0.0275], [0.25, -0.055, 0.0190, 0.0385], [0.335, -0.073, 0.0200, 0.0485]]
	var q := []
	for c in [1, 2, 3]: q.append(knots(K.map(func(a: Array) -> Array: return [a[0], a[c]]), z))
	return q

static func side(z: float, t: float, sx: float, lift := 0.0) -> Vector3:   # a point on the stock's side: t = -1 bottom .. 1 top
	var r := stock_row(z); var x := pow(1.0 - pow(absf(t), 3.0), 1.0 / 3.0); return Vector3(sx * (r[1] * x + lift), r[0] + r[2] * t, z)

static func stock(s: Style) -> Mk:
	var k := Mk.new(); var rows := []; var z := s.fore
	while z < 0.3351: var r := stock_row(z); var e := 1.0; rows.append([Vector3(0, r[0], z), X, Y, r[1] * e, r[2] * e, 3.0]); z += 0.0155
	k.loft(rows, s.wood, s.band, 44, {"bh": 0.07})
	# nose cap of the fore-end
	var nz := s.fore; k.loft([[Vector3(0, 0.010, nz + 0.030), X, Y, 0.0202, 0.0178, 3.0], [Vector3(0, 0.010, nz + 0.028), X, Y, 0.0212, 0.0188, 3.0], [Vector3(0, 0.010, nz + 0.004), X, Y, 0.0210, 0.0186, 3.0], [Vector3(0, 0.010, nz - 0.010), X, Y, 0.0185, 0.0160, 2.6], [Vector3(0, 0.011, nz - 0.018), X, Y, 0.0125, 0.0105, 2.2]], s.trim, s.pband, 40, {"bh": 0.03})
	# butt plate: a shell of metal round the end, a rope along its rim
	var b := stock_row(0.335); var rim := []
	k.loft([[Vector3(0, b[0], 0.322), X, Y, b[1] * 1.03, b[2] * 1.0, 3.0], [Vector3(0, b[0], 0.3235), X, Y, b[1] * 1.10, b[2] * 1.05, 3.0], [Vector3(0, b[0] - 0.001, 0.342), X, Y, b[1] * 1.10, b[2] * 1.05, 3.0], [Vector3(0, b[0] - 0.001, 0.349), X, Y, b[1] * 0.86, b[2] * 0.96, 3.0]], s.trim, s.pband, 44, {"bh": 0.05})
	for i in 41: var f := TAU * i / 40.0; rim.append(Vector3(signf(sin(f)) * pow(absf(sin(f)), 0.667) * b[1] * 1.11, b[0] + signf(cos(f)) * pow(absf(cos(f)), 0.667) * b[2] * 1.06, 0.3225))
	k.tube(rim, [0.0016], s.trim, ROPE, 6, {"loop": true, "up": Vector3(0, 0, 1)})
	for sx: float in [1.0, -1.0]:
		# the crest on the butt: a ring, three commas
		var c := Vector3(sx * 0.0178, -0.058, 0.262); var ax := Vector3(sx, -0.0, -0.05).normalized()
		k.lathe(c, ax, [[-0.002, 0.0215], [0.0012, 0.0215], [0.0024, 0.0205], [0.0024, 0.0165], [0.0012, 0.0158], [0.0002, 0.0158]], s.trim, ROPE, 48)
		for i in 3:
			var A := []; var r := []
			for j in 12: var u := j / 11.0; var w := TAU * i / 3.0 + sx * u * 2.3; A.append(c + ax * 0.0010 + Vector3(0, cos(w), sin(w)) * lerpf(0.0062, 0.0122, pow(u, 0.7))); r.append([0.0040 * pow(1.0 - u, 0.7) + 0.0001, 0.0020 * pow(1.0 - u, 0.7) + 0.0001])
			k.tube(A, r, s.trim, -1, 8, {"up": ax, "fixed_up": true}); k.ball(A[0], Vector3(0.0020, 0.0040, 0.0040), s.trim, -1, {"n": 10})
		# a branch in blossom laid in the fore-end
		var A := []; var z0 := -0.135; var z1 := s.fore + 0.075; var n := 46
		for i in n + 1: var u := i / float(n); A.append(side(lerpf(z0, z1, u), 0.05 + 0.34 * sin(u * 15.0) * (0.55 + 0.45 * u), sx, 0.0002))
		k.tube(A, range(n + 1).map(func(i: int) -> Array: return [lerpf(0.0016, 0.0006, i / float(n)), 0.0009]), s.trim, -1, 6, {"up": X * sx, "fixed_up": true})
		for i in range(3, n, 6):
			var p: Vector3 = A[i]; var g := i / 6; k.blossom(side(p.z, clampf((p.y - 0.008) / 0.0165 + (0.42 if g % 2 else -0.42), -0.62, 0.62), sx, 0.0004), X * sx, 0.0062 if g % 3 else 0.0078, s.trim, g * 1.3)
			for e: float in [-1.0, 1.0]:   # leaves
				var q := side(p.z - 0.010 * e, clampf((p.y - 0.008) / 0.0165 - (0.30 if g % 2 else -0.30) * e, -0.66, 0.66), sx, 0.0003); var d := (q - p).normalized(); k.tube([p, p.lerp(q, 0.5), q, q + d * 0.003], [[0.0004, 0.0005], [0.0016, 0.0009], [0.0011, 0.0007], [0.0001, 0.0001]], s.trim, -1, 6, {"up": X * sx, "fixed_up": true})
		k.tube(range(15).map(func(i: int) -> Vector3: return side(lerpf(0.145, 0.318, i / 14.0), 0.74, sx, 0.0002)), [[0.0008, 0.0007]], s.trim, -1, 6, {"up": X * sx, "fixed_up": true})   # a line that follows the butt
	# the wrist: wound cord, with a tassel on the lock's side
	var w0 := stock_row(0.088); var w1 := stock_row(0.126)
	k.loft(range(7).map(func(i: int) -> Array: var zz := lerpf(0.084, 0.128, i / 6.0); var r := stock_row(zz); return [Vector3(0, r[0], zz), X, Y, r[1] + 0.0022, r[2] + 0.0022, 2.7]), s.cord, CORD, 36, {"bh": 0.022})
	for q in [[0.083, w0], [0.129, w1]]: var r := stock_row(q[0]); k.tube(range(33).map(func(j: int) -> Vector3: var f := TAU * j / 32.0; return Vector3(sin(f) * (r[1] + 0.002), r[0] + cos(f) * (r[2] + 0.002), q[0])), [0.0022], s.trim, ROPE, 7, {"loop": true, "up": Vector3(0, 0, 1)})
	for g in 2:
		var p := Vector3(0.019, -0.020, 0.102 + g * 0.008); var e := p + Vector3(0.006 + g * 0.003, -0.050 - g * 0.010, 0.006 + g * 0.012); var A := bez(p, p + Vector3(0.010, -0.004, 0), e + Vector3(0.001, 0.024, 0), e, 12)
		k.tube(A, [0.0014], s.cord, ROPE, 6); k.ball(e, Vector3.ONE * 0.0036, s.trim, -1, {"n": 10}); k.lathe(e, Vector3(0.05, -1, 0.05), [[0.000, 0.0028], [0.004, 0.0040], [0.014, 0.0050], [0.026, 0.0056], [0.0265, 0.0]], s.cord, CORD, 16)
	_lock(k, s); _bands(k, s)
	# trigger guard with a curl at each end, and the trigger
	k.tube(bez(Vector3(0, -0.027, -0.060), Vector3(0, -0.034, -0.040), Vector3(0, -0.080, -0.030), Vector3(0, -0.066, 0.022), 16) + bez(Vector3(0, -0.066, 0.022), Vector3(0, -0.060, 0.044), Vector3(0, -0.046, 0.052), Vector3(0, -0.029, 0.062), 10).slice(1), [[0.0042, 0.0016]], s.trim, VINE, 10, {"up": Vector3(0, 1, 0.1), "reps": 0.35})
	k.ball(Vector3(0, -0.028, -0.063), Vector3(0.0055, 0.0040, 0.0070), s.trim); k.ball(Vector3(0, -0.030, 0.064), Vector3(0.0050, 0.0040, 0.0065), s.trim)
	k.tube(bez(Vector3(0, -0.026, 0.004), Vector3(0, -0.040, 0.000), Vector3(0, -0.048, 0.004), Vector3(0, -0.056, -0.006), 10), [[0.0032, 0.0016]], BRIGHT, -1, 8); k.ball(Vector3(0, -0.0565, -0.0065), Vector3.ONE * 0.0034, s.trim, -1, {"n": 10})
	return k

static func _bands(k: Mk, s: Style) -> void:   # the rings that hold barrel and wood together
	var at := [-0.215, -0.395, -0.575] if not s.long else [-0.215, -0.395, -0.575, -0.755]
	for z: float in at:
		var fr := func(dz: float, g: float) -> Array: return range(49).map(func(i: int) -> Vector3: var f := TAU * i / 48.0; var c := cos(f); var w := 0.0212 if c < 0.0 else 0.0212 - 0.0012 * c; var r := stock_row(z); var lo: float = r[0] - r[2]; var mid := (lo + 0.0545) * 0.5; return Vector3(signf(sin(f)) * pow(absf(sin(f)), 0.72) * (w + g), mid + signf(c) * pow(absf(c), 0.72) * ((0.0545 - lo) * 0.5 + g), z + dz))
		k.sheet([fr.call(-0.0085, -0.002), fr.call(-0.0085, 0.0012), fr.call(-0.0070, 0.0022), fr.call(0.0070, 0.0022), fr.call(0.0085, 0.0012), fr.call(0.0085, -0.002)], range(6).map(func(i: int) -> Array: return range(49).map(func(j: int) -> Vector2: return Vector2(j / 48.0, [0.0, 0.02, 0.06, 0.94, 0.98, 1.0][i]))), s.trim, STUD, {"loop_j": true})
		for e: float in [-0.0092, 0.0092]: k.tube(fr.call(e, 0.0006), [0.0013], s.trim, ROPE, 6, {"loop": true, "up": F})
		k.screw(Vector3(0.0238, 0.018, z), X, 0.0030, BRIGHT, z * 9.0); k.screw(Vector3(-0.0238, 0.018, z), -X, 0.0030, BRIGHT, z * 5.0)

static func _lock(k: Mk, s: Style) -> void:
	# the lock plate: an outline that ends in a leaf at the tail
	var P := [Vector2(-0.088, 0.000), Vector2(-0.082, 0.009), Vector2(-0.066, 0.013), Vector2(0.000, 0.014), Vector2(0.030, 0.012), Vector2(0.046, 0.005), Vector2(0.056, 0.005), Vector2(0.064, 0.001), Vector2(0.072, -0.005), Vector2(0.062, -0.006), Vector2(0.054, -0.008), Vector2(0.044, -0.010), Vector2(0.028, -0.014), Vector2(-0.060, -0.014), Vector2(-0.078, -0.010)]
	for sx: float in [1.0, -1.0]:
		var t := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(sx, 0, 0)), Vector3(sx * 0.0236, 0.000, -0.010)); k.plate(P, t, 0.0046, 0.0009, s.plate, s.pband if sx > 0.0 else GEARS, {"bh": 0.029, "y0": -0.0145, "x0": 0.02 if sx > 0.0 else 0.11})
		for q in [[-0.084, -0.002], [0.045, -0.003]]: k.screw(Vector3(sx * 0.0262, q[1], q[0]), X * sx, 0.0036, BRIGHT, q[0] * 30.0)
	# its spring outside, as on the old guns; the pivot; the pan with its lid; the vent's shield
	k.tube(bez(Vector3(0.0278, -0.010, -0.082), Vector3(0.0285, -0.016, -0.040), Vector3(0.0285, -0.010, -0.020), Vector3(0.0282, -0.004, 0.000), 14), [[0.0024, 0.0011]], BRIGHT, -1, 8, {"up": X, "fixed_up": false})
	k.lathe(Vector3(0.0255, 0.002, 0.005), X, [[0.0, 0.0085], [0.0022, 0.0085], [0.0032, 0.0076], [0.0032, 0.0]], s.trim, STUD, 28)
	k.lathe(Vector3(0.0290, 0.022, -0.030), Y, [[-0.008, 0.0010], [-0.006, 0.0050], [0.000, 0.0085], [0.0035, 0.0095], [0.0050, 0.0095], [0.0050, 0.0095], [0.0050, 0.0078], [0.0010, 0.0060], [0.0000, 0.0]], s.trim, SMALL, 28)
	k.ball(Vector3(0.0290, 0.0235, -0.030), Vector3(0.0062, 0.0022, 0.0062), SOOT, -1, {"n": 10})
	k.plate(range(13).map(func(i: int) -> Vector2: var a := TAU * i / 13.0; return Vector2(cos(a) * 0.0098, sin(a) * 0.0098)), Transform3D(Basis(X, Vector3(0, 0, -1), Y).rotated(Y, 0.5), Vector3(0.0400, 0.0290, -0.040)), 0.0022, 0.0007, s.trim, SMALL, {"bh": 0.02, "y0": -0.01})   # the lid, swung open
	k.screw(Vector3(0.0335, 0.0300, -0.0385), Y, 0.0022, BRIGHT)
	# wheels of the lock, seen through the left plate
	k.gear(Vector3(-0.0272, 0.002, -0.030), -X, 0.0105, 0.0024, 16, BRIGHT, 5, 0.2); k.gear(Vector3(-0.0272, -0.003, -0.0105), -X, 0.0075, 0.0024, 11, COPPER, 4, 0.1); k.screw(Vector3(-0.0285, 0.002, -0.030), -X, 0.0022); k.screw(Vector3(-0.0285, -0.003, -0.0105), -X, 0.0018)

static func bar(s: Style) -> Mk:
	var k := Mk.new(); var O := Vector3.ZERO; var e := s.bl + 0.012
	# eight flats, slimmer ahead; the upper three carry the inlay, the rest the steel's own face
	var out := []; for i in 13: var u := i / 12.0; out.append([lerpf(-0.012, e - 0.050, u), lerpf(0.0195, 0.0152, smoothstep(0.0, 0.85, u))])
	k.prism(O, F, Y, out, 8, s.barrel, s.bband, {"bh": 0.034 if s.bband == WAVES else 0.045})
	var top := func(u: float) -> float: return lerpf(0.0195, 0.0152, smoothstep(0.0, 0.85, (u + 0.012) / (e - 0.038)))
	if s.long: _dragon(k, top)
	else:   # a branch in blossom (or clouds) along the top, from the breech to the first ring and on
		for q in [[0.020, 0.100], [0.145, 0.200], [0.232, 0.380]]:
			var A := []; var n := 30
			for i in n + 1: var u := lerpf(q[0], q[1], i / float(n)); A.append(Vector3(0.0030 * sin(u * 95.0), top.call(u) + 0.0002, -u))
			k.tube(A, range(n + 1).map(func(i: int) -> Array: return [0.0010 * (1.0 - 0.6 * i / n), 0.0006]), s.trim, -1, 6, {"up": Y, "fixed_up": true})
			var g := 0; var u: float = q[0] + 0.008
			while u < q[1] - 0.004:
				k.blossom(Vector3(0.0036 * (1.0 if g % 2 else -1.0), top.call(u) + 0.0003, -u), Y, 0.0044 if g % 3 else 0.0054, s.trim, g * 1.7)
				if g % 2: k.tube([Vector3(0.0028 * sin((u + 0.008) * 95.0), top.call(u) + 0.0003, -u - 0.008), Vector3(-0.0035, top.call(u) + 0.0004, -u - 0.0105), Vector3(-0.0058, top.call(u) + 0.0002, -u - 0.0125)], [[0.0003, 0.0004], [0.0013, 0.0007], [0.0001, 0.0001]], s.trim, -1, 6, {"up": Y, "fixed_up": true})
				u += 0.0135; g += 1
	# breech: a stepped plug, the tang over the wrist
	k.lathe(O, -F, [[0.010, 0.0212], [0.012, 0.0225], [0.018, 0.0225], [0.020, 0.0212], [0.020, 0.0212], [0.024, 0.0195], [0.029, 0.0130], [0.030, 0.0]], s.trim, STUD, 48)
	k.lathe(O, F, [[-0.008, 0.0205], [-0.007, 0.0226], [0.018, 0.0222], [0.019, 0.0200]], BLACK, VINE, 64)   # a sleeve of black lacquer, a gold vine on it, between two strings of beads
	for q in [[-0.0075, 0.0226], [0.0180, 0.0221]]:
		k.lathe(O, F, [[q[0] - 0.0022, q[1] - 0.0010], [q[0] - 0.0016, q[1] + 0.0008], [q[0] + 0.0016, q[1] + 0.0008], [q[0] + 0.0022, q[1] - 0.0010]], s.trim, ROPE, 48)
		for i in 30: var w := TAU * i / 30.0; k.ball(Vector3(cos(w), sin(w), 0) * (q[1] + 0.0012) + F * (q[0] as float), Vector3.ONE * 0.0013, s.trim, -1, {"n": 8})
	for i in 10:   # a lotus closes over the plug behind
		var w := TAU * (i + 0.5) / 10.0; var d := Vector3(cos(w), sin(w), 0); var A := []; var q := []
		for j in 9: var u := j / 8.0; A.append(d * lerpf(0.0222, 0.0150, pow(u, 2.2)) - F * (0.0085 + 0.0185 * u)); q.append([0.0068 * sin(PI * pow(u * 0.9 + 0.08, 0.7)) + 0.0001, 0.0012])
		k.tube(A, q, s.trim, -1, 8, {"up": d, "fixed_up": true})
	k.screw(Vector3(0, 0.0, 0.030), -F, 0.0052, BRIGHT, 0.8)
	# the muzzle: a lotus that opens, petals in two rows
	k.lathe(O, F, [[e - 0.058, 0.0150], [e - 0.056, 0.0182], [e - 0.050, 0.0190], [e - 0.046, 0.0182], [e - 0.044, 0.0152]], s.trim, ROPE, 40)
	k.lathe(O, F, [[e - 0.046, 0.0150], [e - 0.030, 0.0152], [e - 0.012, 0.0172], [e - 0.003, 0.0196], [e, 0.0192], [e, 0.0192], [e - 0.0002, 0.0120], [e - 0.0010, 0.0100]], s.trim, SMALL, 48)
	for r in 2:
		for i in 8:
			var w := TAU * (i + 0.5 * r) / 8.0; var d := Vector3(cos(w), sin(w), 0); var A := []; var q := []
			for j in 9: var u := j / 8.0; A.append(d * (0.0155 + 0.0048 * u * u - r * 0.0006) + F * (e - 0.040 + 0.040 * u - r * 0.004)); q.append([0.0062 * sin(PI * pow(u * 0.9 + 0.08, 0.7)) + 0.0001, 0.0011])
			k.tube(A, q, s.trim, -1, 8, {"up": d, "fixed_up": true})
	k.lathe(O, F, [[e - 0.0006, 0.0101], [e - 0.030, 0.0092], [e - 0.060, 0.0090]], STEEL, -1, 24, {"inside": true, "shade": [0.7, 0.25, 0.08]}); k.lathe(O, F, [[e - 0.058, 0.0092], [e - 0.058, 0.0]], SOOT, -1, 16, {"shade": 0.05})
	# sights: a split block behind, a bead on a leaf ahead
	if not s.long:
		for sx: float in [1.0, -1.0]: k.plate([Vector2(-0.010, 0), Vector2(0.010, 0), Vector2(0.007, 0.0095), Vector2(-0.005, 0.0110)], Transform3D(Basis(Vector3(0, 0, 1), Y, X), Vector3(sx * 0.0052, 0.0180, -0.120)), 0.0048, 0.0008, s.trim, -1)
		k.loft([[Vector3(0, 0.0195, -0.108), X, Y, 0.0095, 0.0018, 4.0], [Vector3(0, 0.0195, -0.132), X, Y, 0.0095, 0.0018, 4.0]], s.trim, -1, 20)
	else: _ring_sight(k, s)
	k.plate([Vector2(-0.013, 0), Vector2(0.011, 0), Vector2(0.004, 0.0075), Vector2(-0.002, 0.0085)], Transform3D(Basis(Vector3(0, 0, 1), Y, X), Vector3(0, 0.0165, -e + 0.075)), 0.0020, 0.0006, s.trim, -1); k.ball(Vector3(0, 0.0255, -e + 0.076), Vector3.ONE * 0.0022, EYE, -1, {"glow": 0.8, "n": 10})
	# thimbles for the ramrod
	for u: float in [0.22, 0.50, 0.74]: k.lathe(Vector3(0, -0.0165, -u * e), F, [[-0.006, 0.0062], [-0.005, 0.0078], [0.005, 0.0078], [0.006, 0.0062]], s.trim, ROPE, 20)
	if s.blade > 0.0: _bayonet(k, s, e)
	return k

## a slender dragon laid along the top of the barrel, its head towards the muzzle
static func _dragon(k: Mk, top: Callable) -> void:
	for seg in [[0.030, 0.096], [0.150, 0.203], [0.228, 0.383]]:   # it goes under the sight and the ring and comes out again
		var A := []; var R := []; var n := 64
		for i in n + 1:
			var u := lerpf(seg[0], seg[1], i / float(n)); var q := clampf((u - 0.03) / 0.353, 0, 1); var w := 0.0034 * smoothstep(0.0, 0.25, q) * (1.0 - 0.7 * smoothstep(0.93, 1.0, q)) + 0.0006
			A.append(Vector3(0.0040 * sin(u * 118.0) * (1.0 - smoothstep(0.90, 1.0, q)), top.call(u) + 0.0004, -u)); R.append([w, w * 0.62])
		k.tube(A, R, GOLD, SMALL, 10, {"up": Y, "fixed_up": true, "reps": (seg[1] - seg[0]) / 0.055})
		for i in range(2, n - 1, 3):   # fins down its back
			var p: Vector3 = A[i]; var h: float = R[i][1]; k.tube([p + Y * h * 0.8 + Vector3(0, 0, -0.0012), p + Y * (h + 0.0011) + Vector3(0, 0, 0.0004), p + Y * (h + 0.0019) + Vector3(0, 0, 0.0020)], [[0.0003, 0.0009], [0.0003, 0.0007], [0.0001, 0.0001]], GOLD, -1, 5)
		for g: float in [0.3, 0.78]:   # legs, three claws each
			var i := int(g * n); var p: Vector3 = A[i]; var sx := -1.0 if p.x > 0.0 else 1.0
			if g > 0.5: sx = -sx
			var f := p + Vector3(sx * 0.0068, -0.0010, -0.0030); k.tube([p, p + Vector3(sx * 0.0046, 0.0006, 0.0026), f], [0.0014, 0.0012, 0.0008], GOLD, -1, 6)
			for c in 3: k.tube([f, f + Vector3(sx * (0.0012 - c * 0.0006), 0.0005, -0.0012 - c * 0.0010), f + Vector3(sx * (0.0022 - c * 0.0012), -0.0006, -0.0020 - c * 0.0014)], [0.0005, 0.0004, 0.0001], GOLD, -1, 5)
	var h := Vector3(0, top.call(0.392) + 0.0016, -0.392)
	k.loft([[h + Vector3(0, 0, 0.010), X, Y, 0.0020, 0.0016, 2.2], [h + Vector3(0, 0.0004, 0.005), X, Y, 0.0040, 0.0028, 2.2], [h + Vector3(0, 0.0005, 0.000), X, Y, 0.0044, 0.0030, 2.4], [h + Vector3(0, 0, -0.006), X, Y, 0.0028, 0.0020, 2.4], [h + Vector3(0, 0, -0.012), X, Y, 0.0029, 0.0019, 2.4], [h + Vector3(0, -0.0002, -0.0145), X, Y, 0.0018, 0.0012, 2.2]], GOLD, SMALL, 20, {"bh": 0.02})
	for sx: float in [1.0, -1.0]:
		k.tube(bez(h + Vector3(sx * 0.0022, 0.0024, 0.003), h + Vector3(sx * 0.0036, 0.0052, 0.007), h + Vector3(sx * 0.0054, 0.0050, 0.012), h + Vector3(sx * 0.0044, 0.0062, 0.019), 10), range(11).map(func(i: int) -> float: return 0.0009 * (1.0 - i / 10.0) + 0.0001), HORN, -1, 6)
		k.ball(h + Vector3(sx * 0.0031, 0.0021, -0.0022), Vector3.ONE * 0.0009, EYE, -1, {"glow": 1.6, "n": 8})
		k.tube(bez(h + Vector3(sx * 0.0022, 0.0002, -0.011), h + Vector3(sx * 0.0060, 0.0016, -0.012), h + Vector3(sx * 0.0075, 0.0022, -0.004), h + Vector3(sx * 0.0068, 0.0018, 0.004), 12), [0.0004], GOLD, -1, 5)
		for g in 3: k.tube([h + Vector3(sx * 0.0030, 0.0010 - g * 0.0008, 0.003), h + Vector3(sx * (0.0062 - g * 0.0006), 0.0012 - g * 0.0008, 0.008 + g * 0.001), h + Vector3(sx * (0.0060 + g * 0.0006), 0.0014 - g * 0.0006, 0.014 - g * 0.001)], [[0.0004, 0.0012], [0.0004, 0.0009], [0.0001, 0.0001]], RED, -1, 6)

static func _ring_sight(k: Mk, s: Style) -> void:   # a folding ladder with a ring to look through, standing low
	var z := -0.118; k.loft([[Vector3(0, 0.0200, z + 0.020), X, Y, 0.0100, 0.0022, 4.0], [Vector3(0, 0.0200, z - 0.026), X, Y, 0.0100, 0.0022, 4.0]], s.trim, VINE, 20, {"bh": 0.02})
	for sx: float in [1.0, -1.0]:
		k.tube([Vector3(sx * 0.0078, 0.020, z), Vector3(sx * 0.0080, 0.030, z), Vector3(sx * 0.0072, 0.036, z)], [[0.0015, 0.0022]], s.trim, -1, 8); k.screw(Vector3(sx * 0.0095, 0.0225, z), X * sx, 0.0022, BRIGHT)
		for i in 4: k.tube([Vector3(sx * 0.0088, 0.0240 + i * 0.0028, z - 0.002), Vector3(sx * 0.0088, 0.0240 + i * 0.0028, z + 0.002)], [0.0005], SOOT, -1, 5)
	k.tube(range(33).map(func(j: int) -> Vector3: var w := TAU * j / 32.0; return Vector3(cos(w) * 0.0078, 0.0400 + sin(w) * 0.0078, z)), [[0.0013, 0.0018]], s.trim, ROPE, 8, {"loop": true, "up": Vector3(0, 0, 1)})
	for i in 4: var w := PI / 2 * i; var d := Vector3(cos(w), sin(w), 0); k.tube([Vector3(0, 0.0400, z) + d * 0.0074, Vector3(0, 0.0400, z) + d * 0.0026], [0.0006, 0.0003], s.trim, -1, 6)

static func _bayonet(k: Mk, s: Style, e: float) -> void:
	# a collar behind the muzzle, an arm that drops, a guard of waves, then the blade
	k.lathe(Vector3.ZERO, F, [[e - 0.112, 0.0160], [e - 0.110, 0.0205], [e - 0.104, 0.0215], [e - 0.076, 0.0215], [e - 0.070, 0.0205], [e - 0.068, 0.0160]], MOON, WAVES, 48)
	for u: float in [0.109, 0.071]: k.lathe(Vector3.ZERO, F, [[e - u - 0.0026, 0.0200], [e - u, 0.0236], [e - u + 0.0026, 0.0200]], s.trim, ROPE, 40)
	var c := Vector3(0, -0.040, -e + 0.030)
	k.tube(bez(Vector3(0, -0.018, -e + 0.092), Vector3(0, -0.036, -e + 0.090), Vector3(0, -0.040, -e + 0.070), c, 16), [[0.0095, 0.0075], [0.0080, 0.0070], [0.0070, 0.0066]], MOON, WAVES, 16, {"reps": 0.4})
	k.lathe(c, F, [[-0.004, 0.0085], [-0.002, 0.0135], [0.002, 0.0145], [0.006, 0.0135], [0.008, 0.0085]], s.trim, STUD, 32)
	for sx: float in [1.0, -1.0]: k.tube(bez(c + X * sx * 0.010, c + Vector3(sx * 0.024, -0.002, -0.004), c + Vector3(sx * 0.026, 0.004, -0.024), c + Vector3(sx * 0.019, 0.006, -0.022), 14), range(15).map(func(i: int) -> float: return 0.0042 * (1.0 - 0.75 * i / 14.0)), s.trim, VINE, 10, {"reps": 0.1})
	k.loft([[c + F * 0.006, X, Y, 0.0062, 0.0130, 2.6], [c + F * 0.026, X, Y, 0.0056, 0.0135, 2.6]], s.trim, HEMP, 28, {"bh": 0.026})   # the collar of the blade
	var L := s.blade; var A := []
	for i in 29: var u := i / 28.0; var w := 1.0 - pow(maxf(0.0, (u - 0.80) / 0.20), 1.7); A.append([c + F * (0.022 + L * u) + Y * (0.0118 - 0.012 * u * u + (1.0 - w) * -0.004), Vector3(0, -1, 0), 0.0232 * (1.0 - 0.22 * u) * maxf(w, 0.01), 0.0036 * (1.0 - 0.45 * u) * maxf(pow(w, 0.6), 0.03)])
	k.blade(A, BLADE, DAMASK, 0.46, {"edge": [Color8(226, 230, 238), 0.12, 1.0, 11.0]})
	for sx: float in [1.0, -1.0]: k.tube(range(15).map(func(i: int) -> Vector3: var f: Array = A[1 + i]; return f[0] - Y * f[2] * 0.26 + X * sx * f[3] * 0.86), range(15).map(func(i: int) -> Array: return [0.0016 * (1.0 - pow(i / 14.0, 4.0)) + 0.0001, 0.0005]), s.trim, -1, 6, {"up": X * sx, "fixed_up": true})   # a line of gold in its groove

static func rod(s: Style) -> Mk:   # the ramrod in its thimbles
	var k := Mk.new(); var e := s.bl - 0.006; var c := Vector3(0, -0.0165, 0); k.lathe(c, F, [[0.10, 0.0036], [e - 0.040, 0.0036], [e - 0.040, 0.0036]], s.wood if s.wood[3] == 10.0 else EBONY, WOOD, 12)
	k.lathe(c, F, [[e - 0.042, 0.0036], [e - 0.040, 0.0050], [e - 0.014, 0.0054], [e - 0.004, 0.0062], [e, 0.0056], [e, 0.0]], s.trim, ROPE, 16); return k

static func free_rod(s: Style) -> Mk:   # the one in his hand: a metre long along y, the game stretches it
	var k := Mk.new(); k.lathe(Vector3.ZERO, Y, [[0.0, 0.0], [0.0, 0.0034], [0.93, 0.0034], [0.93, 0.0034]], s.wood if s.wood[3] == 10.0 else EBONY, WOOD, 12); k.lathe(Vector3.ZERO, Y, [[0.925, 0.0036], [0.93, 0.0050], [0.99, 0.0058], [1.0, 0.0050], [1.0, 0.0]], s.trim, ROPE, 14); return k

static func serp(s: Style) -> Mk:   # the serpent that carries the match, its pivot at the origin
	var k := Mk.new(); var A := bez(Vector3(0.0045, 0, 0), Vector3(0.0055, 0.026, 0.016), Vector3(0.0050, 0.046, 0.004), Vector3(0.0045, 0.041, -0.017), 20)
	k.lathe(Vector3(0.002, 0, 0), X, [[0.0, 0.0075], [0.004, 0.0075], [0.005, 0.0066], [0.005, 0.0]], s.trim, STUD, 24); k.screw(Vector3(0.0070, 0, 0), X, 0.0034, BRIGHT)
	k.tube(A, range(21).map(func(i: int) -> Array: return [lerpf(0.0050, 0.0030, i / 20.0), 0.0022]), s.trim, VINE, 12, {"up": X, "fixed_up": true, "reps": 0.25})
	for g: float in [1.0, -1.0]: k.tube(bez(A[-1], A[-1] + Vector3(g * 0.004, 0.003, -0.006), A[-1] + Vector3(g * 0.005, 0.001, -0.014), A[-1] + Vector3(g * 0.0028, -0.003, -0.020), 10), [[0.0030, 0.0016], [0.0034, 0.0017], [0.0030, 0.0015], [0.0016, 0.0010]], s.trim, -1, 8)   # its jaws
	k.screw(A[-1] + Vector3(0.0062, 0.0, -0.009), X, 0.0022, BRIGHT)
	var m: Vector3 = A[-1] + Vector3(0, -0.001, -0.016); var M := [m + Vector3(0, -0.003, -0.012), m, m + Vector3(0, 0.006, 0.012)]; M.append_array(bez(m + Vector3(0.001, 0.010, 0.022), m + Vector3(0.006, 0.018, 0.045), Vector3(0.012, 0.006, 0.052), Vector3(0.010, -0.020, 0.066), 18)); M.append(Vector3(0.0085, -0.038, 0.071))
	k.tube(M, [0.0024], HEMPC, ROPE, 8, {"reps": 1.2}); var g0: Vector3 = M[0]; k.lathe(g0 + Vector3(0, 0.001, 0.003), (g0 - m).normalized(), [[0.0, 0.0025], [0.003, 0.0026], [0.006, 0.0018], [0.0075, 0.0]], FIRE, -1, 10, {"glow": 2.6})
	return k

func _init() -> void:
	var A := Style.new(); A.id = "musket"; A.wood = WALNUT
	var B := Style.new(); B.id = "arquebus"; B.wood = BLACK; B.band = CLOUD; B.trim = GOLD; B.barrel = MOON; B.bband = WAVES; B.plate = GOLD; B.blade = 0.365
	var D := Style.new(); D.id = "longgun"; D.wood = RED; D.band = CLOUD; D.trim = GOLD; D.barrel = [Color8(128, 130, 142), 0.24, 1.0, 11.0]; D.bband = DAMASK; D.bl = 1.02; D.long = true; D.fore = -0.826; D.blade = 0.365; D.pband = HEMP; D.cord = [Color8(26, 30, 60), 0.7, 0.0, 12.0]
	for s: Style in [A, B, D]:
		for q in [["stock", stock], ["bar", bar], ["rod", rod], ["serp", serp], ["ram", free_rod]]: save("%s_%s" % [s.id, q[0]], q[1].call(s))
		var P := func(n: String) -> String: return "%s_%s" % [s.id, n]
		put("fpv/w_" + s.id, {"Mesh": P.call("stock"), "Mesh2": P.call("bar"), "rodStow": P.call("rod"), "Mesh3": P.call("serp"), "ramrod": P.call("ram")})
		put("weapons/" + {"musket": "r_bow_1", "arquebus": "r_spear_1", "longgun": "r_spear_2"}[s.id], {"Mesh": P.call("stock"), "Mesh2": P.call("bar"), "Mesh3": P.call("rod"), "Mesh4": P.call("serp")})
		put("tpa/" + s.id, {"rod": P.call("ram")})
	quit()
