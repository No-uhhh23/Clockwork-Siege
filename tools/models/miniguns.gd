extends "res://tools/models/weapon_kit.gd"
## His miniguns, sculpted and engraved. Three looks of one clockwork: the Clockwork Minigun (bow line, form 3: hammered iron and brass, its gears
## behind a window), the Twin Miniguns (form 4: red lacquer, gold clouds, blossoms) and the Four Storms (form 5: blued steel laid with silver clouds
## and lightning, the thunder god's drums on his back). Writes weapons/<look>_{gun,gun_l,bar,link,pack}.res, the steel arms over his shoulders
## (quad_arm_l, quad_arm_r, quad_ring) and hangs them in fpv/w_*.scn, weapons/r_bow_2..4.scn, tpa/*.scn.
##   godot --headless --path . --script tools/models/miniguns.gd
## Gun space: -z ahead, y up, the carry handle at the origin, the barrels' axis at y = AY, the belt comes in on x > 0. Muzzles, grips and feeds stay V6.2's.

const F := Vector3(0, 0, -1)
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const AY := -0.118
const AX := Vector3(0, AY, 0)
const PIVOT := Vector3(0.405, 0.6, -0.03)   # spine space: where the shoulder guns turn (scripts/captain/cap_quad.gd)
const SILVER := [Color8(176, 184, 200), 0.2, 1.0, 2.0]
const IVORY := [Color8(206, 190, 156), 0.4, 0.0, 12.0]

const LOOKS := {
	mini1 = {body = [Color8(62, 56, 58), 0.5, 0.9, 11.0], bb = HAMMERED, plate = COPPER, pb = VINE, trim = BRASS, dome = COPPER, db = HAMMERED, bar = [Color8(74, 72, 82), 0.34, 0.95, 11.0], barb = FRET, cord = LEATHER, fine = BRIGHT, rod = BRASS},
	mini = {body = RED, bb = CLOUD, plate = BLACK, pb = CLOUD, trim = GOLD, dome = RED, db = WAVES, bar = [Color8(60, 54, 62), 0.28, 0.95, 4.0], barb = VINE, cord = CORD_RED, fine = BRIGHT, rod = GOLD},
	quad = {body = MOON, bb = STORM, plate = MOON, pb = CLOUD, trim = SILVER, dome = NIGHT, db = STORM, bar = [Color8(44, 50, 70), 0.26, 0.95, 13.0], barb = STORM, cord = [Color8(28, 40, 84), 0.7, 0.0, 12.0], fine = GOLD, rod = SILVER}}

static func hoop(k: Mk, o: Vector3, n: Vector3, r: float, th: float, m: Array, band := ROPE, seg := 40) -> void:
	var a := n.cross(Y if absf(n.y) < 0.9 else X).normalized(); var b := n.cross(a)
	k.tube(range(seg + 1).map(func(j: int) -> Vector3: var w := TAU * j / seg; return o + (a * cos(w) + b * sin(w)) * r), [th], m, band, 7, {"loop": true, "up": n})

## three commas chasing each other, the thunder god's mark
static func commas(k: Mk, o: Vector3, n: Vector3, r: float, m: Array) -> void:
	var a := n.cross(Y if absf(n.y) < 0.9 else X).normalized(); var b := n.cross(a)
	for i in 3:
		var A := []; var R := []
		for j in 15: var u := j / 14.0; var w := TAU * i / 3.0 + u * 2.5; A.append(o + (a * cos(w) + b * sin(w)) * r * lerpf(0.46, 0.92, pow(u, 0.7))); R.append([r * 0.25 * pow(1.0 - u, 0.75) + 0.0001, r * 0.10 * pow(1.0 - u, 0.75) + 0.0001])
		k.tube(A, R, m, -1, 10, {"up": n, "fixed_up": true}); k.ball(A[0], Vector3.ONE * r * 0.24 - n.abs() * r * 0.14, m, -1, {"n": 14})

static func bolt(k: Mk, P: Array, n: Vector3, w: float, m: Array) -> void:   # forked lightning laid on a surface
	k.tube(P, range(P.size()).map(func(i: int) -> Array: return [w * (1.0 - i / float(P.size() - 1)) + 0.0002, w * 0.5 * (1.0 - i / float(P.size() - 1)) + 0.0002]), m, -1, 6, {"up": n, "fixed_up": true})

static func rec_row(z: float) -> Array:   # the receiver: half width, half height
	return [knots([[-0.160, 0.0520], [-0.120, 0.0590], [-0.05, 0.0575], [0.10, 0.0560], [0.175, 0.0520], [0.222, 0.0430]], z), knots([[-0.160, 0.0520], [-0.120, 0.0590], [-0.05, 0.0580], [0.10, 0.0580], [0.175, 0.0540], [0.222, 0.0440]], z)]

static func gun(id: String) -> Mk:
	var s: Dictionary = LOOKS[id]; var k := Mk.new(); var R := []
	for i in 27: var z := lerpf(-0.158, 0.222, i / 26.0); var r := rec_row(z); R.append([Vector3(0, AY, z), X, Y, r[0], r[1], 4.2])
	k.loft(R, s.body, s.bb, 48, {"bh": 0.066, "fold": 3.0} if id != "mini1" else {"bh": 0.17})
	# edges of metal along the four corners, rope round both ends
	for sx: float in [1.0, -1.0]:
		for sy: float in [1.0, -1.0]: k.tube(range(21).map(func(i: int) -> Vector3: var z := lerpf(-0.135, 0.205, i / 20.0); var r := rec_row(z); return Vector3(sx * r[0] * 0.852, AY + sy * r[1] * 0.852, z)), [[0.0034, 0.0034]], s.trim, -1, 8)
	for z: float in [-0.132, 0.196]: var r := rec_row(z); k.tube(range(41).map(func(j: int) -> Vector3: var f := TAU * j / 40.0; return Vector3(signf(sin(f)) * pow(absf(sin(f)), 0.48) * r[0], AY + signf(cos(f)) * pow(absf(cos(f)), 0.48) * r[1], z)), [0.0038], s.trim, ROPE, 8, {"loop": true, "up": Z})
	_sides(k, s, id)
	# cooling ribs over the back, a name plate between them
	for i in 7: var z := 0.030 + i * 0.0145; var r := rec_row(z); k.tube(range(11).map(func(j: int) -> Vector3: var f := lerpf(-0.80, 0.80, j / 10.0); return Vector3(f * r[0], AY + r[1] * (1.004 - 0.18 * pow(absf(f), 5.0)), z)), [[0.0036, 0.0060]], s.trim if i in [0, 6] else s.rod if i % 2 else s.bar, -1, 8, {"up": Y, "fixed_up": true})
	# the carry handle: two swan necks, a bar wound with cord
	for sx: float in [1.0, -1.0]:
		var a := Vector3(sx * 0.050, AY + 0.050, -0.066); var b := Vector3(sx * 0.066, 0.001, 0.0); var P := bez(a, a + Vector3(sx * 0.016, 0.030, -0.012), b + Vector3(0, -0.012, -0.040), b, 16)
		k.tube(P, range(17).map(func(i: int) -> Array: var u := i / 16.0; return [0.0070 * (1.0 - 0.15 * sin(PI * u)), 0.0115 - 0.0035 * sin(PI * u)]), s.body, -1, 14, {"up": Z}); k.tube(range(17).map(func(i: int) -> Vector3: return P[i] + X * sx * 0.0066), [[0.0022, 0.0013]], s.trim, -1, 6, {"up": X, "fixed_up": true})
		k.lathe(a - Y * 0.004, Y, [[0.0, 0.0165], [0.004, 0.0165], [0.007, 0.0135], [0.010, 0.0110]], s.trim, ROPE, 24); k.lathe(b - X * sx * 0.009, X * sx, [[0.0, 0.0150], [0.002, 0.0172], [0.013, 0.0172], [0.016, 0.0140], [0.018, 0.0080], [0.019, 0.0]], s.trim, FRET, 28); k.blossom(b + X * sx * 0.0100, X * sx, 0.0115, s.fine)
	k.lathe(Vector3(-0.060, 0.001, 0), X, [[0.0, 0.0118], [0.02, 0.0134], [0.060, 0.0142], [0.100, 0.0134], [0.120, 0.0118]], s.cord, HIDE if id == "mini1" else CORD, 26)
	for h: float in [1.0, -1.0]: k.coil(Vector3(-0.052, 0.001, 0), Vector3(0.052, 0.001, 0), 0.0135, 0.0135, 3.5, 0.0013, s.trim, {"hand": h})
	# the front bearing: a stepped collar with its ring of teeth
	k.lathe(AX, F, [[0.148, 0.0500], [0.150, 0.0690], [0.153, 0.0715], [0.153, 0.0715], [0.172, 0.0715], [0.172, 0.0715], [0.176, 0.0690], [0.181, 0.0690], [0.184, 0.0660], [0.196, 0.0620], [0.198, 0.0560], [0.199, 0.0]], s.trim, FRET, 56)
	k.gear(AX + F * 0.1405, F, 0.0760, 0.014, 30, s.rod, 0, 0.1)
	for i in 8: var w := TAU * i / 8.0 + 0.2; k.screw(AX + F * 0.1835 + Vector3(cos(w), sin(w), 0) * 0.0655, F, 0.0036, s.fine, w)
	# the ring round the barrels, held by three ribs that grow out of the collar like roots
	k.lathe(AX, F, [[0.470, 0.0800], [0.471, 0.0860], [0.475, 0.0900], [0.475, 0.0900], [0.503, 0.0900], [0.503, 0.0900], [0.507, 0.0860], [0.508, 0.0800], [0.508, 0.0800], [0.500, 0.0780], [0.478, 0.0780], [0.470, 0.0800]], s.body, CLOUD if id != "quad" else STORM, 64)
	for z: float in [0.4745, 0.5035]: hoop(k, AX + F * z, F, 0.0895, 0.0030, s.trim)
	for i in 3:
		var w := TAU * i / 3.0 - PI / 2; var d := Vector3(cos(w), sin(w), 0); var P := bez(AX + d * 0.066 + F * 0.170, AX + d * 0.090 + F * 0.240, AX + d * 0.073 + F * 0.40, AX + d * 0.0845 + F * 0.482, 24)
		k.tube(P, range(25).map(func(j: int) -> Array: var u := j / 24.0; return [lerpf(0.0125, 0.0055, sin(PI * minf(1.0, u * 1.1) * 0.5)) + 0.004 * smoothstep(0.85, 1.0, u), 0.0062]), s.body, -1, 12, {"up": d, "fixed_up": true}); k.tube(range(25).map(func(j: int) -> Vector3: return P[j] + d * 0.0058), range(25).map(func(j: int) -> Array: return [0.0030 - 0.0012 * j / 24.0, 0.0016]), s.trim, -1, 6, {"up": d, "fixed_up": true})
		k.blossom(P[3] + d * 0.0068, d, 0.0100, s.trim)
		for e: float in [1.0, -1.0]:   # a tendril curls off each rib
			var t := d.cross(F) * e; k.tube(range(15).map(func(j: int) -> Vector3: var u := j / 14.0; var q := u * 5.0; return (P[7] as Vector3) + d * 0.002 + F * (0.010 + 0.020 * u + 0.008 * u * sin(q)) + t * (0.004 + 0.016 * sin(u * 2.4) * (1.0 - 0.45 * u))), range(15).map(func(j: int) -> Array: return [0.0021 * (1.0 - j / 15.0) + 0.0003, 0.0015]), s.trim, -1, 6, {"up": d})
	# the motor at the back: a turned drum, a dome, its winding gear
	k.lathe(AX, Z, [[0.205, 0.0480], [0.214, 0.0560], [0.216, 0.0590], [0.216, 0.0590], [0.262, 0.0590]], s.dome, s.db, 56)
	for z: float in [0.218, 0.262]:
		k.lathe(AX, Z, [[z - 0.005, 0.0585], [z - 0.004, 0.0620], [z + 0.004, 0.0620], [z + 0.005, 0.0585]], s.trim, -1, 56)
		for i in 16: var w := TAU * i / 16.0; k.ball(AX + Vector3(cos(w) * 0.0622, sin(w) * 0.0622, z), Vector3.ONE * 0.0026, s.fine, -1, {"n": 6})
	k.lathe(AX, Z, range(13).map(func(i: int) -> Array: var w := i / 12.0 * PI * 0.40; return [0.266 + 0.052 * sin(w), 0.058 * cos(w) * 0.999]), s.dome, s.db if id != "mini" else CLOUD, 56)
	k.gear(AX + Z * 0.3180, Z, 0.0330, 0.009, 14, s.trim, 0, 0.0); k.lathe(AX, Z, [[0.318, 0.0240], [0.325, 0.0235], [0.328, 0.0205], [0.328, 0.0205], [0.3285, 0.0]], s.body, -1, 36); hoop(k, AX + Z * 0.3275, Z, 0.0212, 0.0017, s.trim)
	if id == "mini1": k.gear(AX + Z * 0.3310, Z, 0.0160, 0.005, 12, s.fine, 5); k.ball(AX + Z * 0.335, Vector3(0.006, 0.006, 0.008), s.trim, -1, {"n": 14})
	elif id == "mini": k.blossom(AX + Z * 0.3285, Z, 0.0185, GOLD, PI / 2)
	else: commas(k, AX + Z * 0.3290, Z, 0.0165, SILVER)
	# oil pipes from the motor into the works
	for q in [[-0.030, 0.0056, 0.118], [-0.014, 0.0040, 0.140]]:
		var P := bez(Vector3(q[0] * 1.15, AY + 0.050, 0.244), Vector3(q[0] * 1.25, AY + 0.098, 0.232), Vector3(q[0], AY + 0.094, q[2] + 0.030), Vector3(q[0], AY + 0.050, q[2]), 20); k.tube(P, [q[1]], COPPER if id == "mini1" else s.rod, -1, 12)
		for i in [1, 5, 15, 18]: var d: Vector3 = (P[i + 1] - P[i - 1]).normalized(); k.lathe(P[i], d, [[-0.0035, q[1]], [-0.0030, q[1] * 1.42], [0.0030, q[1] * 1.42], [0.0035, q[1]]], s.trim, -1, 14)
	# a pressure dial he can read, canted towards him
	var n := Vector3(-0.12, 0.72, 0.68).normalized(); var c := Vector3(0.021, AY + 0.063, 0.158); var u_ := (Y - n * n.y).normalized(); var v_ := u_.cross(n)
	k.lathe(c - n * 0.014, n, [[0.0, 0.0130], [0.010, 0.0150], [0.012, 0.0190], [0.018, 0.0200], [0.022, 0.0188], [0.0225, 0.0165], [0.0180, 0.0160]], s.trim, ROPE, 36); k.lathe(c + n * 0.0042, n, [[0.0, 0.0162], [0.0002, 0.0]], IVORY if id != "quad" else [Color8(16, 22, 40), 0.3, 0.0, 12.0], -1, 24)
	for i in 9: var w := lerpf(-2.2, 2.2, i / 8.0); var d := u_ * cos(w) + v_ * sin(w); k.tube([c + n * 0.0047 + d * (0.0105 if i % 4 == 0 else 0.0122), c + n * 0.0047 + d * 0.0146], [[0.0007, 0.0003]], SOOT if id != "quad" else SILVER, -1, 5, {"up": n, "fixed_up": true})
	var nd := u_ * cos(0.9) + v_ * sin(0.9); k.tube([c + n * 0.0056 - nd * 0.004, c + n * 0.0056, c + n * 0.0056 + nd * 0.0125], [[0.0013, 0.0004], [0.0013, 0.0004], [0.0002, 0.0002]], CORD_RED if id != "quad" else GOLD, -1, 6, {"up": n, "fixed_up": true}); k.ball(c + n * 0.0060, Vector3.ONE * 0.0021, s.trim, -1, {"n": 8})
	return k

static func _sides(k: Mk, s: Dictionary, id: String) -> void:
	for sx: float in [1.0, -1.0]:
		var t := Transform3D(Basis(Z, Y, X * sx) if sx > 0.0 else Basis(Z, Y, -X), Vector3(sx * 0.0580, AY, 0)); var P := []; var n := 56
		for i in n: var w := TAU * i / n; P.append(Vector2(0.030 + 0.126 * signf(cos(w)) * pow(absf(cos(w)), 0.45), 0.0385 * signf(sin(w)) * pow(absf(sin(w)), 0.62)))
		k.plate(P, t, 0.0060, 0.0012, s.plate, s.pb, {"bh": 0.077, "x0": 0.10 if sx > 0.0 else 0.36, "back": false}); k.tube((P + [P[0]]).map(func(q: Vector2) -> Vector3: return t * Vector3(q.x, q.y, 0.0028)), [0.0025], s.trim, ROPE, 7, {"loop": true, "up": X})
		for q in [[-0.078, 0.024], [-0.078, -0.024], [0.138, 0.024], [0.138, -0.024]]: k.screw(t * Vector3(q[0], q[1], 0.0030), X * sx, 0.0042, s.fine, q[0] * 30.0 + q[1] * 50.0)
	# the belt's side: a mouth of metal with a lip, a pawl over it
	var R := []
	for q in [[0.055, 0.046, 0.034], [0.066, 0.046, 0.034], [0.070, 0.041, 0.029], [0.080, 0.040, 0.028], [0.083, 0.044, 0.032], [0.087, 0.045, 0.033], [0.089, 0.042, 0.030], [0.088, 0.036, 0.024], [0.074, 0.035, 0.023]]: R.append([Vector3(q[0], AY + 0.012, 0.030), Z, Y, q[1], q[2], 4.0])
	k.loft(R, s.trim, FRET, 44, {"bh": 0.09}); k.loft([[Vector3(0.0735, AY + 0.012, 0.030), Z, Y, 0.0352, 0.0232, 4.0], [Vector3(0.0745, AY + 0.012, 0.030), Z, Y, 0.0352, 0.0232, 4.0]], SOOT, -1, 24, {"shade": 0.2})
	k.gear(Vector3(0.074, AY + 0.049, 0.030), X, 0.0190, 0.009, 9, s.rod, 4, 0.2); k.screw(Vector3(0.0800, AY + 0.049, 0.030), X, 0.0046, s.fine)
	# the other side, the one he sees
	var o := Vector3(-0.0612, AY, 0.0)
	if id == "mini1":   # two windows on the works
		for q in [[0.088, 0.0345], [0.020, 0.0300], [-0.040, 0.0245]]:
			var c := o + Z * (q[0] as float); k.lathe(c, -X, [[-0.001, q[1] + 0.002], [0.0035, q[1] + 0.001], [0.0050, q[1] - 0.001], [0.0050, q[1] - 0.003], [0.0012, q[1] - 0.004], [0.0010, 0.0]], s.trim, -1, 44); k.lathe(c - X * 0.0011, -X, [[0.0, q[1] - 0.004], [0.0003, 0.0]], SOOT, -1, 30, {"shade": 0.25})
		for q in [[0.088, 0.0, 0.0290, 18, BRASS, 5, 0.0], [0.020, 0.0, 0.0245, 15, COPPER, 4, 0.1], [-0.040, 0.0, 0.0190, 12, BRASS, 5, 0.1], [0.098, 0.010, 0.0120, 9, BRIGHT, 0, 0.0], [0.013, -0.008, 0.0105, 8, BRIGHT, 0, 0.2]]: k.gear(o + Vector3(-0.0045 - (0.0035 if q[3] < 10 else 0.0), q[1], q[0]), X, q[2], 0.0040, q[3], q[4], q[5], q[6])
		for z: float in [0.088, 0.020, -0.040]: k.ball(o + Vector3(-0.0085, 0, z), Vector3(0.0030, 0.0042, 0.0042), CORD_RED if z > 0.05 else BRIGHT, -1, {"n": 12})
	elif id == "mini":   # a branch of plum in blossom, a small window on the escapement
		var A := range(41).map(func(i: int) -> Vector3: var u := i / 40.0; return o + Vector3(-0.0012, -0.020 + 0.040 * u + 0.007 * sin(u * 11.0), lerpf(0.125, -0.070, u))); k.tube(A, range(41).map(func(i: int) -> Array: return [0.0036 - 0.0024 * i / 40.0, 0.0024]), GOLD, -1, 8, {"up": X, "fixed_up": true})
		for q in [[6, 0.014, 0.9], [14, -0.016, 1.0], [20, 0.013, 1.25], [27, -0.015, 1.0], [33, 0.010, 0.8], [39, 0.000, 1.1]]:
			var a: Vector3 = A[q[0]]; var b := a + Vector3(0, q[1], -0.008); k.tube([a, a.lerp(b, 0.5) + Z * 0.002, b], [[0.0018, 0.0014], [0.0012, 0.0010]], GOLD, -1, 6, {"up": X, "fixed_up": true}); k.blossom(b - X * 0.0010, -X, 0.0115 * q[2], SILVER if q[0] in [14, 33] else GOLD, q[0]); 
		for i in range(3, 40, 4): var a: Vector3 = A[i]; k.ball(a + Vector3(-0.001, 0.007 if i % 8 == 3 else -0.007, 0.003), Vector3(0.0018, 0.0028, 0.0028), GOLD, -1, {"n": 8})
	else:   # the thunder god's mark between forks of lightning
		k.lathe(o + Z * 0.030, -X, [[-0.001, 0.0330], [0.0030, 0.0325], [0.0045, 0.0300], [0.0030, 0.0275], [0.0012, 0.0270], [0.0010, 0.0]], SILVER, ROPE, 48); commas(k, o + Vector3(-0.0030, 0, 0.030), -X, 0.0240, GOLD)
		for e: float in [1.0, -1.0]:
			var z0 := 0.030 + e * 0.034; var B := [[0.0, 0.010], [0.018, -0.006], [0.022, 0.006], [0.042, -0.012], [0.046, 0.002], [0.066, -0.016]]; bolt(k, B.map(func(q: Array) -> Vector3: return o + Vector3(-0.0010, q[1], z0 + e * q[0])), X, 0.0042, GOLD)
			bolt(k, [[0.022, 0.006], [0.036, 0.018], [0.040, 0.012], [0.058, 0.023]].map(func(q: Array) -> Vector3: return o + Vector3(-0.0010, q[1], z0 + e * q[0])), X, 0.0026, SILVER); bolt(k, [[0.018, -0.006], [0.026, -0.018], [0.030, -0.014], [0.040, -0.025]].map(func(q: Array) -> Vector3: return o + Vector3(-0.0010, q[1], z0 + e * q[0])), X, 0.0022, SILVER)

static func bar(id: String) -> Mk:   # the six barrels, their axis at the origin
	var s: Dictionary = LOOKS[id]; var k := Mk.new()
	for i in 6:
		var w := TAU * i / 6.0; var c := Vector3(cos(w), sin(w), 0) * 0.0455
		k.lathe(c, F, [[0.111, 0.0], [0.112, 0.0150], [0.262, 0.0150]], s.bar, s.barb, 18, {"caps": false}); k.lathe(c, F, [[0.262, 0.0150], [0.270, 0.0118], [0.300, 0.0112], [0.690, 0.0102], [0.700, 0.0128]], s.bar, -1, 16)
		k.lathe(c, F, [[0.262, 0.0148], [0.264, 0.0168], [0.272, 0.0168], [0.275, 0.0120]], s.trim, -1, 18); k.lathe(c, F, [[0.692, 0.0110], [0.697, 0.0142], [0.706, 0.0146], [0.708, 0.0128], [0.728, 0.0128], [0.731, 0.0148], [0.744, 0.0144], [0.747, 0.0124], [0.747, 0.0124], [0.746, 0.0082], [0.738, 0.0076]], s.trim, -1, 18); k.lathe(c, F, [[0.738, 0.0078], [0.7385, 0.0]], SOOT, -1, 10, {"shade": 0.1})
		for z: float in [0.330, 0.560]: k.lathe(c, F, [[z - 0.004, 0.0108], [z - 0.0035, 0.0124], [z + 0.0035, 0.0124], [z + 0.004, 0.0108]], s.rod, -1, 14)
	k.lathe(Vector3.ZERO, F, [[0.112, 0.0200], [0.650, 0.0200], [0.690, 0.0160], [0.700, 0.0130], [0.716, 0.0115], [0.724, 0.0]], s.body, s.bb if id != "mini1" else WAVES, 24)
	# the clamps: a scalloped plate round all six, edged with rope
	for q in [[0.385, 0.010, 0.0145], [0.655, 0.014, 0.0155], [0.212, 0.012, 0.0185]]:
		var P := []; var n := 72
		for i in n: var w := TAU * i / n; var near := fposmod(w + PI / 6.0, PI / 3.0) - PI / 6.0; var r := 0.0455 * cos(near) + sqrt(maxf(0.0, q[2] * q[2] - pow(0.0455 * sin(near), 2.0))); P.append(Vector2(cos(w), sin(w)) * r)
		k.plate(P, Transform3D(Basis(), F * (q[0] as float)), q[1], 0.0016, s.trim, -1)
		for e: float in [1.0, -1.0]:
			k.lathe(F * (q[0] + e * q[1] * 0.5), F * e, [[-0.001, 0.0285], [0.0016, 0.0280], [0.0022, 0.0250], [0.0022, 0.0200]], s.body, -1, 30)
			for i in 6: var w := TAU * (i + 0.5) / 6.0; k.screw(F * (q[0] + e * q[1] * 0.5) + Vector3(cos(w), sin(w), 0) * 0.0375, F * e, 0.0036, s.fine, w)
	return k

static func link(id: String) -> Mk:   # one cartridge of the belt with its clip; drawn many times over, so few triangles
	var s: Dictionary = LOOKS[id]; var k := Mk.new()
	k.lathe(Vector3.ZERO, F, [[-0.046, 0.0], [-0.0455, 0.0098], [-0.042, 0.0098], [-0.040, 0.0080], [-0.037, 0.0098], [0.010, 0.0094], [0.016, 0.0068]], BRASS if id != "quad" else SILVER, -1, 12); k.lathe(Vector3.ZERO, F, [[0.014, 0.0066], [0.030, 0.0060], [0.041, 0.0034], [0.048, 0.0]], COPPER if id != "quad" else GOLD, -1, 12)
	k.tube(range(9).map(func(i: int) -> Vector3: var w := lerpf(-0.5, PI + 0.5, i / 8.0); return Vector3(cos(w) * 0.0108, sin(w) * 0.0108, 0.006)), [[0.0070, 0.0014]], s.bar, -1, 6); k.ball(Vector3(0, 0.018, 0.006), Vector3(0.0045, 0.0065, 0.0090), s.trim, -1, {"n": 8}); return k

static func pack(id: String) -> Mk:   # the drums on his back; x > 0 his left, -z away from him
	var s: Dictionary = LOOKS[id]; var k := Mk.new(); var P := []; var n := 64
	for i in n: var w := TAU * i / n; var y := sin(w); var wd := lerpf(0.138, 0.098, smoothstep(0.1, -1.0, y)); P.append(Vector2(wd * signf(cos(w)) * pow(absf(cos(w)), 0.50), -0.005 + 0.195 * signf(y) * pow(absf(y), 0.72)))
	var t := Transform3D(Basis(-X, Y, -Z), Vector3(0, 0, -0.035)); k.plate(P, t, 0.050, 0.006, WALNUT if id == "mini1" else s.body, WOOD if id == "mini1" else s.bb, {"bh": 0.13, "fold": 3}); k.tube((P + [P[0]]).map(func(q: Vector2) -> Vector3: return t * Vector3(q.x, q.y, 0.021)), [0.0052], s.trim, ROPE, 8, {"loop": true, "up": Z})
	for sx: float in [1.0, -1.0]:
		var c := Vector3(sx * 0.1255, -0.005, 0); var B := -Z
		k.lathe(c, B, [[0.064, 0.0], [0.065, 0.1180], [0.068, 0.1210], [0.068, 0.1210], [0.196, 0.1210]], s.body, s.bb, 72)
		for z: float in [0.071, 0.132, 0.196]: k.lathe(c, B, [[z - 0.0070, 0.1205], [z - 0.0060, 0.1255], [z - 0.0040, 0.1268], [z + 0.0040, 0.1268], [z + 0.0060, 0.1255], [z + 0.0070, 0.1205]], s.trim, FRET, 72)
		for i in 24: var w := TAU * i / 24.0; for z: float in [0.082, 0.184]: k.ball(c + B * z + Vector3(cos(w), sin(w), 0) * 0.1215, Vector3.ONE * 0.0042, s.fine, -1, {"n": 6})
		# the drum's face: a dish with an engraved ring, its crest in the middle
		k.lathe(c, B, [[0.202, 0.1215], [0.207, 0.1180], [0.208, 0.1120], [0.204, 0.1080]], s.trim, -1, 72); k.lathe(c, B, [[0.203, 0.1100], [0.207, 0.0900], [0.209, 0.0660]], s.plate, s.pb if id != "mini1" else GEARS, 72); hoop(k, c + B * 0.2085, B, 0.0660, 0.0036, s.trim, ROPE, 48)
		k.lathe(c, B, [[0.208, 0.0650], [0.210, 0.0400], [0.2105, 0.0]], s.dome if id != "quad" else NIGHT, -1, 48)
		if id == "mini1":
			k.gear(c + B * 0.214, B, 0.0560, 0.007, 22, BRASS, 6); k.gear(c + B * 0.220, B, 0.0270, 0.006, 12, COPPER, 5, 0.2); k.ball(c + B * 0.226, Vector3(0.0085, 0.0085, 0.006), BRIGHT)
		elif id == "mini": k.blossom(c + B * 0.2105, B, 0.0520, GOLD, PI / 2); k.lathe(c, B, [[0.212, 0.0140], [0.221, 0.0110], [0.225, 0.0]], GOLD, SMALL, 24)
		else: commas(k, c + B * 0.2110, B, 0.0540, GOLD)
		for i in 6: var w := TAU * i / 6.0 + 0.26; k.screw(c + B * 0.2066 + Vector3(cos(w), sin(w), 0) * 0.1135, B, 0.0060, s.fine, w)
		# a round glass at the side that shows how full it is
		var d := X * sx; var q := c + d * 0.120 + B * 0.133; k.lathe(q, d, [[0.0, 0.0300], [0.006, 0.0300], [0.010, 0.0270], [0.010, 0.0230], [0.006, 0.0225]], s.trim, ROPE, 32); k.lathe(q, d, [[0.006, 0.0230], [0.009, 0.0150], [0.010, 0.0]], [Color8(24, 30, 44), 0.08, 0.2, 9.0], -1, 24)
		# the chute the belt climbs out of, in rings like a hose
		var H := bez(Vector3(sx * 0.030, 0.100, -0.142), Vector3(sx * 0.034, 0.180, -0.150), Vector3(sx * 0.046, 0.240, -0.120), Vector3(sx * 0.043, 0.306, -0.092), 24); k.tube(H, [[0.0150, 0.0125]], s.plate if id != "mini1" else LEATHER, HIDE if id == "mini1" else -1, 16)
		for i in range(1, 24, 2): var a: Vector3 = (H[i + 1] - H[i - 1]).normalized(); hoop(k, H[i], a, 0.0155, 0.0030, s.trim if i % 6 == 1 else s.bar, -1, 16)
		var a1: Vector3 = (H[24] - H[22]).normalized(); k.lathe(H[24], a1, [[-0.010, 0.0160], [-0.006, 0.0210], [0.004, 0.0215], [0.009, 0.0190], [0.009, 0.0190], [0.006, 0.0140]], s.trim, FRET, 28)
		# the straps over his shoulders
		var S := bez(Vector3(sx * 0.110, 0.170, -0.020), Vector3(sx * 0.112, 0.300, 0.030), Vector3(sx * 0.110, 0.250, 0.190), Vector3(sx * 0.110, 0.085, 0.236), 24); k.loft(range(25).map(func(i: int) -> Array: var a: Vector3 = (S[mini(i + 1, 24)] - S[maxi(i - 1, 0)]).normalized(); return [S[i], X, a.cross(X).normalized(), 0.0205, 0.0050, 3.6]), LEATHER if id != "quad" else [Color8(34, 32, 48), 0.6, 0.0, 12.0], HIDE, 24, {"bh": 0.05})
		for i in [7, 19]: var a: Vector3 = (S[i + 1] - S[i - 1]).normalized(); var nn: Vector3 = X.cross(a).normalized() * (1.0 if X.cross(a).dot(S[i] - Vector3(sx * 0.11, 0.08, 0.1)) > 0.0 else -1.0); k.loft([[S[i] - a * 0.009, X, nn, 0.0225, 0.0066, 3.6], [S[i] - a * 0.007, X, nn, 0.0240, 0.0080, 3.6], [S[i] + a * 0.007, X, nn, 0.0240, 0.0080, 3.6], [S[i] + a * 0.009, X, nn, 0.0225, 0.0066, 3.6]], s.trim, FRET, 24, {"bh": 0.03})
	# the crest between the drums
	var o := Vector3(0, 0.140, -0.062); k.lathe(o, -Z, [[-0.004, 0.0480], [0.006, 0.0480], [0.010, 0.0450], [0.010, 0.0370], [0.006, 0.0360]], s.trim, ROPE, 48); k.lathe(o, -Z, [[0.006, 0.0365], [0.008, 0.0]], s.dome, -1, 32)
	if id == "quad": commas(k, o - Z * 0.0090, -Z, 0.0320, SILVER)
	elif id == "mini": k.blossom(o - Z * 0.0080, -Z, 0.0330, GOLD, PI / 2)
	else: k.gear(o - Z * 0.0110, Z, 0.0330, 0.007, 16, BRASS, 5)
	return k

# ------------------------------------------------------------------ the arms over his shoulders (spine space)
static func arm() -> Mk:   # his left side's
	var k := Mk.new(); var s: Dictionary = LOOKS.quad; var root := Vector3(0.095, 0.5, -0.215); var foot := PIVOT + Vector3(0, -0.128, 0)
	var out := Vector3(0.75, 0.45, -0.35).normalized(); k.lathe(root - out * 0.03, out, [[0.0, 0.0500], [0.003, 0.0530], [0.028, 0.0530], [0.031, 0.0500], [0.036, 0.0440]], s.trim, STORM, 44); k.lathe(root - out * 0.03, out, [[0.035, 0.0440], [0.050, 0.0430], [0.056, 0.0360], [0.0565, 0.0]], s.body, -1, 36); hoop(k, root + out * 0.0055, out, 0.0455, 0.0030, GOLD)
	var P := bez(root, root + Vector3(0.07, 0.17, -0.09), foot + Vector3(-0.05, 0.03, -0.24), foot + Vector3(0, -0.012, 0), 40); var R := []
	for i in 41: R.append(lerpf(0.0265, 0.0185, i / 40.0) * (1.0 + 0.10 * pow(cos(i / 40.0 * PI * 3.0), 2.0)))
	k.tube(P, R, MOON, STORM, 28)
	for i in range(3, 39, 2):   # a spine of plates along its back, like a dragon's
		var a: Vector3 = (P[i + 1] - P[i - 1]).normalized(); var up: Vector3 = (Y * 0.9 - Z * 0.5); up = (up - a * up.dot(a)).normalized(); var h := 0.016 * sin(PI * (i / 40.0) * 0.9 + 0.25); var b: Vector3 = P[i] + up * R[i] * 0.9
		k.tube(bez(b - a * 0.006, b + up * h * 0.6 - a * 0.004, b + up * h + a * 0.006, b + up * h * 1.15 + a * 0.016, 7), range(8).map(func(j: int) -> Array: return [0.0036 * (1.0 - j / 7.0) + 0.0002, 0.0090 * (1.0 - j / 7.0) + 0.0002]), SILVER, -1, 8, {"up": a, "fixed_up": true})
	for i in [4, 20, 35]: var a: Vector3 = (P[i + 1] - P[i - 1]).normalized(); var r: float = R[i]; k.lathe(P[i], a, [[-0.012, r], [-0.011, r + 0.006], [-0.008, r + 0.009], [0.008, r + 0.009], [0.011, r + 0.006], [0.012, r]], SILVER, CLOUD, 32); hoop(k, P[i], a, r + 0.0092, 0.0022, GOLD, ROPE, 28)
	# the recoil strut: a blue cylinder, a bright rod, a spring round it
	var s0 := root + Vector3(0.045, -0.02, 0.015); var s1: Vector3 = P[28]; var sd := (s1 - s0).normalized(); var sl := s0.distance_to(s1)
	k.ball(s0, Vector3.ONE * 0.0175, SILVER, SMALL); k.ball(s1, Vector3.ONE * 0.0250, SILVER, SMALL, {"n": 20}); k.lathe(s0, sd, [[0.0, 0.004], [0.012, 0.015], [0.016, 0.0165], [sl * 0.52, 0.0165]], NIGHT, STORM, 28)
	for u: float in [0.022, sl * 0.52]: k.lathe(s0, sd, [[u - 0.005, 0.0160], [u - 0.004, 0.0196], [u + 0.004, 0.0196], [u + 0.005, 0.0070]], GOLD, FRET, 24)
	k.tube([s0 + sd * sl * 0.5, s1], [0.0070], BRIGHT, -1, 12); k.coil(s0 + sd * sl * 0.54, s1 - sd * 0.020, 0.0100, 0.0100, 6.0, 0.0020, SILVER)
	# the fork
	k.lathe(foot - Y * 0.030, Y, [[0.0, 0.0], [0.0005, 0.0200], [0.006, 0.0300], [0.030, 0.0330], [0.036, 0.0270], [0.046, 0.0220], [0.050, 0.0]], SILVER, WAVES, 40); hoop(k, foot + Y * 0.001, Y, 0.0325, 0.0026, GOLD)
	for g: float in [-1.0, 1.0]:
		var tr := PIVOT + X * g * 0.118; var Q := bez(foot + Vector3(g * 0.01, 0.004, 0), foot + Vector3(g * 0.075, 0, 0), tr + Vector3(g * 0.012, -0.08, 0), tr, 20); k.tube(Q, range(21).map(func(i: int) -> Array: var u := i / 20.0; return [lerpf(0.0200, 0.0140, u), lerpf(0.0165, 0.0120, u)]), MOON, CLOUD, 20, {"up": X})
		k.lathe(tr - X * g * 0.014, X * g, [[0.0, 0.0], [0.0005, 0.0210], [0.004, 0.0255], [0.022, 0.0255], [0.027, 0.0200]], SILVER, FRET, 32); k.lathe(tr - X * g * 0.014, X * g, [[0.0265, 0.0205], [0.0285, 0.0]], NIGHT, -1, 24); commas(k, tr + X * g * 0.0142, X * g, 0.0155, GOLD)
	return k

static func ring() -> Mk:   # the band round a shoulder gun: y along the barrels, their axis at the origin
	var k := Mk.new(); k.lathe(Vector3.ZERO, Y, [[-0.020, 0.0920], [-0.020, 0.1000], [-0.016, 0.1050], [0.016, 0.1050], [0.020, 0.1000], [0.020, 0.0920], [-0.020, 0.0920]], MOON, CLOUD, 64)
	for y: float in [-0.016, 0.016]: hoop(k, Y * y, Y, 0.1052, 0.0034, SILVER, ROPE, 56)
	for g: float in [1.0, -1.0]: k.lathe(X * g * 0.100, X * g, [[0.0, 0.0240], [0.006, 0.0220], [0.012, 0.0160]], SILVER, WAVES, 32)
	return k

func _init() -> void:
	for q in [["res://assets/models/fpv/w_", "json"], ["res://assets/models/tpa/", "json"]]:   # the Four Storms have their own pictures of the pair's parts
		if not FileAccess.file_exists(q[0] + "quad.json"): DirAccess.copy_absolute(ProjectSettings.globalize_path(q[0] + "mini.json"), ProjectSettings.globalize_path(q[0] + "quad.json"))
		if not ResourceLoader.exists(q[0] + "quad.scn"): ResourceSaver.save(load(q[0] + "mini.scn").duplicate(true), q[0] + "quad.scn", ResourceSaver.FLAG_COMPRESS)
	for id: String in LOOKS:
		save(id + "_gun", gun(id)); save(id + "_bar", bar(id)); save(id + "_link", link(id)); save(id + "_pack", pack(id))
		if id != "mini1": var l := gun(id); l.move(Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)); save(id + "_gun_l", l)
	put("fpv/w_mini1", {"Mesh": "mini1_gun", "Mesh2": "mini1_bar", "Mesh3": "mini1_link"}); put("weapons/r_bow_2", {"Mesh": "mini1_gun", "Mesh2": "mini1_bar"}); put("tpa/mini1", {"Mesh": "mini1_link", "Mesh2": "mini1_pack"})
	for q in [["mini", "r_bow_3"], ["quad", "r_bow_4"]]:
		var i: String = q[0]; put("fpv/w_" + i, {"Mesh": i + "_gun", "Mesh2": i + "_bar", "Mesh3": i + "_gun_l", "Mesh4": i + "_bar", "Mesh5": i + "_link", "Mesh6": i + "_link"})
		put("weapons/" + q[1], {"Mesh": i + "_gun", "Mesh2": i + "_bar", "Mesh3": i + "_gun_l", "Mesh4": i + "_bar"}); put("tpa/" + i, {"Mesh": i + "_link", "Mesh2": i + "_link", "Mesh3": i + "_pack"})
	var r := arm(); r.move(Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)); save("quad_arm_l", arm()); save("quad_arm_r", r); save("quad_ring", ring()); put("weapons/r_bow_4", {"armL": "quad_arm_l", "armR": "quad_arm_r", "ring": "quad_ring"})
	quit()
