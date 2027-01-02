extends "res://tools/models/weapon_kit.gd"
## The Clockwork Sniper (spear line, form 4: blued damask steel, walnut, brass clockwork), the Siegebreaker (form 5: night-black ceramic with light running
## in its cuts, coils of copper) with the harness that carries it, and the Fire-Pot Mortar (sling line, form 4: a bronze dragon that spits pots).
## Writes weapons/<part>.res and hangs them in weapons/r_spear_3, r_spear_4, r_sling_3, fpv/w_mortar, tpa/rail50, tpa/mortar.
##   godot --headless --path . --script tools/models/heavy_arms.gd
## Gun space: -z ahead, y up, the grip at the origin's back. Lengths, muzzles, the scope's line and the harness's joints stay V6.2's.

const Light := preload("res://tools/models/light_arms.gd")
const Mini := preload("res://tools/models/miniguns.gd")
const F := Vector3(0, 0, -1)
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const BLUE := [Color8(46, 52, 72), 0.26, 0.95, 13.0]
const DAMAST := [Color8(122, 126, 140), 0.26, 1.0, 11.0]
const GLASS := [Color8(40, 70, 120), 0.08, 0.3, 9.0]
const CERAM := [Color8(22, 24, 36), 0.30, 0.35, 14.0]
const SHELL := [Color8(196, 200, 210), 0.22, 0.9, 9.0]
const LIGHT := [Color8(70, 215, 255), 0.3, 0.0, 6.0]
const BRONZE := [Color8(150, 78, 40), 0.30, 1.0, 11.0]

## a rounded body along z: rows [z, centre y, half width, half height]
static func body(k: Mk, K: Array, m: Array, band: int, n: int, pw: float, o := {}) -> void:
	var R := []; var z0: float = K[0][0]; var z1: float = K[-1][0]; var q := []
	for c in [1, 2, 3]: q.append(K.map(func(a: Array) -> Array: return [a[0], a[c]]))
	for i in n + 1: var z := lerpf(z0, z1, i / float(n)); R.append([Vector3(0, knots(q[0], z), z), X, Y, knots(q[1], z), knots(q[2], z), pw])
	k.loft(R, m, band, 40, o)

static func collar(k: Mk, c: Vector3, ax: Vector3, r: float, w: float, h: float, m: Array, band := -1, n := 36) -> void:
	k.lathe(c, ax, [[-w * 0.5, r * 0.97], [-w * 0.5, r + h * 0.6], [-w * 0.36, r + h], [w * 0.36, r + h], [w * 0.5, r + h * 0.6], [w * 0.5, r * 0.97]], m, band, n)

static func guard(k: Mk, a: Vector3, b: Vector3, d: float, m: Array) -> void:   # a trigger guard from a back to b, and the trigger
	k.tube(bez(a, a + Vector3(0, -d * 1.1, 0.002), b + Vector3(0, -d * 1.3, -0.004), b, 20), [[0.0052, 0.0019]], m, -1, 10, {"up": X}); var c := a.lerp(b, 0.56)
	k.tube(bez(c, c + Vector3(0, -d * 0.35, 0.003), c + Vector3(0, -d * 0.55, 0.003), c + Vector3(0, -d * 0.78, -0.007), 10), [[0.0030, 0.0016]], BRIGHT, -1, 8)

static func sniper() -> Mk:
	var k := Mk.new(); var O := Vector3(0, 0.022, 0)
	# the barrel: folded steel, eight flats, a brake of rings at its mouth
	k.prism(O, F, Y, [[0.60, 0.0150], [0.80, 0.0135], [1.062, 0.0128]], 8, DAMAST, DAMASK, {"bh": 0.05}); k.lathe(O, F, [[1.058, 0.0120], [1.160, 0.0120], [1.164, 0.0100], [1.164, 0.0070], [1.150, 0.0060], [1.149, 0.0]], BLUE, -1, 28)
	for i in 4: collar(k, O + F * (1.072 + i * 0.0262), F, 0.0125, 0.0200, 0.0085, BRASS if i in [0, 3] else BLUE, FRET if i in [0, 3] else CLOUD, 40)
	for z: float in [0.66, 0.88]: collar(k, O + F * z, F, 0.0142, 0.014, 0.0040, BRASS, ROPE, 32)
	# the fore-end: walnut, slots that let the heat out, a silver dragon's line of clouds between brass caps
	body(k, [[-0.622, 0.019, 0.0190, 0.0215], [-0.605, 0.019, 0.0222, 0.0245], [-0.48, 0.018, 0.0228, 0.0265], [-0.32, 0.018, 0.0232, 0.0280], [-0.238, 0.016, 0.0232, 0.0285]], WALNUT, WOOD, 24, 3.2, {"bh": 0.07})
	for z: float in [-0.604, -0.262]: k.loft([[Vector3(0, 0.0185, z - 0.011), X, Y, 0.0222, 0.0250, 3.2], [Vector3(0, 0.0185, z - 0.009), X, Y, 0.0250, 0.0280, 3.2], [Vector3(0, 0.0185, z + 0.009), X, Y, 0.0255, 0.0285, 3.2], [Vector3(0, 0.0185, z + 0.011), X, Y, 0.0228, 0.0262, 3.2]], BRASS, FRET, 40, {"bh": 0.022})
	for sx: float in [1.0, -1.0]:
		for i in 4:
			var c := Vector3(sx * 0.0226, 0.019, -0.560 + i * 0.066); var P := []; for j in 28: var w := TAU * j / 28.0; P.append(Vector2(0.0225 * signf(cos(w)) * pow(absf(cos(w)), 0.7), 0.0058 * sin(w)))
			var t := Transform3D(Basis(Z, Y, X * sx), c); k.plate(P, t, 0.0016, 0.0004, SOOT, -1, {"shade": 0.25, "back": false}); k.tube((P + [P[0]]).map(func(q: Vector2) -> Vector3: return t * Vector3(q.x, q.y, 0.0006)), [0.0013], BRASS, -1, 6, {"loop": true, "up": X})
			if i < 3: k.blossom(c + Vector3(0, 0, 0.033), X * sx, 0.0078, BRASS, i)
	# two legs folded under it
	for sx: float in [1.0, -1.0]:
		k.tube([Vector3(sx * 0.016, -0.011, -0.345), Vector3(sx * 0.017, -0.012, -0.47), Vector3(sx * 0.016, -0.011, -0.590)], [0.0050, 0.0042, 0.0046], BLUE, -1, 12); k.ball(Vector3(sx * 0.016, -0.011, -0.345), Vector3.ONE * 0.0085, BRASS, SMALL, {"n": 14}); k.lathe(Vector3(sx * 0.016, -0.011, -0.590), F, [[-0.010, 0.0050], [-0.008, 0.0068], [0.004, 0.0072], [0.010, 0.0040], [0.011, 0.0]], BRASS, -1, 16); k.coil(Vector3(sx * 0.0165, -0.0115, -0.37), Vector3(sx * 0.017, -0.012, -0.44), 0.0050, 0.0048, 8.0, 0.0011, BRIGHT)
	# the receiver: blued steel laid with silver, its works in a window on the lock's side
	body(k, [[-0.252, 0.014, 0.0212, 0.0265], [-0.20, 0.008, 0.0235, 0.0360], [-0.06, 0.006, 0.0240, 0.0390], [0.02, 0.008, 0.0225, 0.0340], [0.062, 0.016, 0.0165, 0.0230]], BLUE, STORM, 26, 3.8, {"bh": 0.045, "fold": 2.0})
	for sx: float in [1.0, -1.0]:
		var P := []; for q in [[-0.222, 0.004], [-0.200, 0.022], [-0.170, 0.030], [-0.02, 0.031], [0.012, 0.026], [0.036, 0.014], [0.028, -0.002], [0.006, -0.014], [-0.03, -0.019], [-0.16, -0.019], [-0.196, -0.012]]: P.append(Vector2(q[0], q[1]))
		var S := []; for i in 66: var f := i / 6.0; var a: int = int(f); var u := f - a; var p0: Vector2 = P[(a + 10) % 11]; var p1: Vector2 = P[a % 11]; var p2: Vector2 = P[(a + 1) % 11]; var p3: Vector2 = P[(a + 2) % 11]; S.append(p1.cubic_interpolate(p2, p0, p3, u))
		var t := Transform3D(Basis(Z, Y, X * sx), Vector3(sx * 0.0236, 0, 0)); k.plate(S, t, 0.0034, 0.0009, RED, VINE, {"bh": 0.050, "y0": -0.019, "back": false}); k.tube((S + [S[0]]).map(func(q: Vector2) -> Vector3: return t * Vector3(q.x, q.y, 0.0012)), [0.0017], BRASS, ROPE, 7, {"loop": true, "up": X})
		for q in [[-0.205, 0.004], [0.022, 0.010]]: k.screw(t * Vector3(q[0], q[1], 0.0016), X * sx, 0.0036, BRIGHT, q[0] * 40.0)
	for q in [[0.004, -0.020, 0.0235, 22, BRASS, 6], [0.006, -0.0585, 0.0165, 16, COPPER, 5], [0.004, -0.0905, 0.0125, 12, BRIGHT, 4], [0.019, -0.1105, 0.0090, 9, BRASS, 0]]: k.gear(Vector3(0.0275, q[0], q[1]), X, q[2], 0.0034, q[3], q[4], q[5], q[1] * 9.0); k.ball(Vector3(0.0295, q[0], q[1]), Vector3(0.0024, 0.0030, 0.0030), CORD_RED, -1, {"n": 10})
	k.tube(range(45).map(func(i: int) -> Vector3: var u := i / 44.0; var w := u * TAU * 3.0; return Vector3(-0.0262, 0.005 + sin(w) * (0.003 + 0.0125 * u), -0.045 + cos(w) * (0.003 + 0.0125 * u))), [[0.0011, 0.0009]], BRIGHT, -1, 6, {"up": X, "fixed_up": true}); k.blossom(Vector3(-0.0256, 0.007, -0.115), -X, 0.0165, GOLD)   # a mainspring, a blossom on the other side
	# the bolt: knurled rod, bent handle, a ball of horn
	k.lathe(Vector3(0, 0.0225, 0.056), Z, [[0.0, 0.0140], [0.004, 0.0152], [0.030, 0.0150], [0.036, 0.0120], [0.052, 0.0090], [0.056, 0.0]], BRIGHT, FRET, 30); k.tube(bez(Vector3(0.016, 0.024, 0.026), Vector3(0.034, 0.026, 0.026), Vector3(0.046, 0.022, 0.026), Vector3(0.058, 0.014, 0.027), 12), [0.0044, 0.0036], BRIGHT, -1, 10); k.ball(Vector3(0.060, 0.013, 0.027), Vector3.ONE * 0.0088, BRASS, SMALL, {"n": 18})
	# the magazine, curved and ribbed; the guard
	var M := bez(Vector3(0, -0.026, -0.100), Vector3(0, -0.045, -0.101), Vector3(0, -0.065, -0.105), Vector3(0, -0.084, -0.114), 10); k.loft(range(11).map(func(i: int) -> Array: var d: Vector3 = (M[mini(i + 1, 10)] - M[maxi(i - 1, 0)]).normalized(); return [M[i], X, d.cross(X), 0.0140, 0.0300, 4.0]), BLUE, CLOUD, 30, {"bh": 0.05})
	for i in [3, 6, 9]: var d: Vector3 = (M[mini(i + 1, 10)] - M[i - 1]).normalized(); k.loft([[M[i] - d * 0.0022, X, d.cross(X), 0.0140, 0.0300, 4.0], [M[i] - d * 0.0016, X, d.cross(X), 0.0156, 0.0316, 4.0], [M[i] + d * 0.0016, X, d.cross(X), 0.0156, 0.0316, 4.0], [M[i] + d * 0.0022, X, d.cross(X), 0.0140, 0.0300, 4.0]], BRASS, ROPE, 30, {"bh": 0.005})
	guard(k, Vector3(0, -0.030, -0.070), Vector3(0, -0.034, 0.002), 0.036, BRASS)
	# the grip, carved and wound
	var G := bez(Vector3(0, -0.024, 0.010), Vector3(0, -0.055, 0.016), Vector3(0, -0.080, 0.024), Vector3(0, -0.113, 0.042), 14); var gd := func(i: int) -> Vector3: return (G[mini(i + 1, 14)] - G[maxi(i - 1, 0)]).normalized()
	k.loft(range(15).map(func(i: int) -> Array: var u := i / 14.0; return [G[i], X, gd.call(i).cross(X), 0.0140 + 0.0016 * sin(PI * u), 0.0215 - 0.0035 * sin(PI * u * 0.9) + 0.0015 * u, 2.6]), WALNUT, WOOD, 32, {"bh": 0.05})
	for h: float in [1.0, -1.0]: k.coil(G[3], G[11], [0.0146, 0.0196], [0.0146, 0.0196], 4.0, 0.0012, CORD_RED, {"up": Z, "hand": h})
	k.loft([[G[13], X, gd.call(13).cross(X), 0.0146, 0.0220, 2.8], [G[13] + gd.call(13) * 0.001, X, gd.call(13).cross(X), 0.0166, 0.0240, 2.8], [G[14] + gd.call(13) * 0.006, X, gd.call(13).cross(X), 0.0164, 0.0236, 2.8], [G[14] + gd.call(13) * 0.010, X, gd.call(13).cross(X), 0.0120, 0.0190, 2.6]], BRASS, WAVES, 32, {"bh": 0.016})
	# the stock: two blued spars that swell like bones, a walnut cheek, a brass butt
	for q in [[bez(Vector3(0, 0.022, 0.060), Vector3(0, 0.020, 0.14), Vector3(0, 0.016, 0.24), Vector3(0, 0.018, 0.352), 20), 0.0110], [bez(Vector3(0, -0.018, 0.052), Vector3(0, -0.040, 0.15), Vector3(0, -0.098, 0.22), Vector3(0, -0.096, 0.352), 20), 0.0095]]:
		k.tube(q[0], range(21).map(func(i: int) -> Array: var u := i / 20.0; var g := 1.0 + 0.30 * pow(cos(PI * u), 2.0); return [q[1] * g, q[1] * g * 1.15]), BLUE, CLOUD, 20, {"up": X})
		for i in [3, 17]: var d: Vector3 = (q[0][i + 1] - q[0][i - 1]).normalized(); collar(k, q[0][i], d, q[1] * 1.22, 0.010, 0.0030, BRASS, ROPE, 28)
	k.tube([Vector3(0, 0.014, 0.235), Vector3(0, -0.045, 0.255), Vector3(0, -0.086, 0.285)], [0.0052, 0.0042, 0.0052], BRASS, ROPE, 12, {"up": X})
	body(k, [[0.122, 0.034, 0.0120, 0.0120], [0.140, 0.037, 0.0172, 0.0170], [0.22, 0.037, 0.0185, 0.0185], [0.298, 0.037, 0.0172, 0.0170], [0.314, 0.034, 0.0120, 0.0120]], WALNUT, WOOD, 16, 2.6, {"bh": 0.05})
	for z: float in [0.152, 0.285]: k.loft([[Vector3(0, 0.036, z - 0.005), X, Y, 0.0180, 0.0180, 2.6], [Vector3(0, 0.036, z - 0.004), X, Y, 0.0202, 0.0202, 2.6], [Vector3(0, 0.036, z + 0.004), X, Y, 0.0202, 0.0202, 2.6], [Vector3(0, 0.036, z + 0.005), X, Y, 0.0180, 0.0180, 2.6]], BRASS, ROPE, 32, {"bh": 0.01})
	k.loft([[Vector3(0, -0.041, 0.342), X, Y, 0.0150, 0.0730, 3.0], [Vector3(0, -0.041, 0.345), X, Y, 0.0185, 0.0770, 3.0], [Vector3(0, -0.042, 0.364), X, Y, 0.0195, 0.0780, 3.0], [Vector3(0, -0.042, 0.375), X, Y, 0.0160, 0.0740, 3.0]], BRASS, FRET, 48, {"bh": 0.034}); for y: float in [0.006, -0.090]: k.screw(Vector3(0, y, 0.3745), Z, 0.0050, BRIGHT, 0.5)
	# the telescope: stepped brass and blued steel, its drums knurled, glass at both ends
	var S := Vector3(0, 0.088, 0); k.lathe(S, F, [[-0.066, 0.0], [-0.064, 0.0200]], GLASS, -1, 32); k.lathe(S, F, [[-0.064, 0.0198], [-0.067, 0.0215], [-0.066, 0.0245], [-0.062, 0.0255], [-0.020, 0.0250]], BRASS, FRET, 44); k.lathe(S, F, [[-0.020, 0.0250], [-0.012, 0.0205], [0.000, 0.0160], [0.170, 0.0155], [0.186, 0.0180], [0.225, 0.0255], [0.240, 0.0268]], BLUE, CLOUD, 44)
	k.lathe(S, F, [[0.240, 0.0268], [0.246, 0.0285], [0.300, 0.0288], [0.308, 0.0300], [0.312, 0.0290], [0.312, 0.0262], [0.302, 0.0255]], BRASS, WAVES, 48); k.lathe(S, F, [[0.302, 0.0256], [0.306, 0.0150], [0.3075, 0.0]], GLASS, -1, 36)
	for z: float in [0.020, 0.170]:
		var c := S + F * z; collar(k, c, F, 0.0158, 0.017, 0.0050, BRASS, STUD, 36); k.loft([[c + Vector3(0, -0.018, 0), X, Z, 0.0085, 0.0080, 3.0], [c + Vector3(0, -0.032, 0), X, Z, 0.0060, 0.0062, 3.0], [c + Vector3(0, -0.046, 0), X, Z, 0.0130, 0.0092, 3.0]], BRASS, -1, 24)
	for d: Vector3 in [Y, X]: var c := S + F * 0.092; k.lathe(c, d, [[0.012, 0.0115], [0.018, 0.0120], [0.019, 0.0100]], BLUE, -1, 24); k.gear(c + d * 0.0235, d, 0.0118, 0.009, 24, BRASS, 0); k.lathe(c, d, [[0.027, 0.0098], [0.0295, 0.0085], [0.030, 0.0]], BRASS, ROPE, 24)
	return k

# ------------------------------------------------------------------ the Siegebreaker
## a groove of light: a thin bright line along P
static func line(k: Mk, P: Array, n: Vector3, w := 0.0020, g := 2.2) -> void: k.tube(P, [[w, w * 0.5]], LIGHT, -1, 6, {"up": n, "fixed_up": true, "glow": g})

static func rail() -> Mk:
	var k := Mk.new(); var A := Vector3(0, 0.030, 0)
	# the receiver: a hull of dark ceramic, light running in its cuts
	body(k, [[-0.476, 0.030, 0.0300, 0.0440], [-0.40, 0.022, 0.0355, 0.0560], [-0.24, 0.010, 0.0385, 0.0640], [-0.05, 0.010, 0.0380, 0.0630], [0.05, 0.018, 0.0310, 0.0500], [0.098, 0.030, 0.0190, 0.0320]], CERAM, CIRCUIT, 32, 3.6, {"bh": 0.062, "fold": 2.0, "glow": 0.8})
	for sx: float in [1.0, -1.0]:   # plates of bright armour over it, edged with light
		for q in [[[[-0.335, 0.046], [-0.05, 0.050], [-0.012, 0.034], [0.018, 0.030], [0.012, 0.018], [-0.06, 0.022], [-0.30, 0.020], [-0.350, 0.032]], 0.0], [[[-0.330, -0.006], [-0.20, -0.004], [-0.165, -0.022], [-0.055, -0.024], [-0.030, -0.040], [-0.19, -0.044], [-0.300, -0.036]], 0.3]]:
			var P := []; var C := []; for p in q[0]: C.append(Vector2(p[0], p[1]))
			var n := C.size(); for i in n * 5: var f := i / 5.0; var a := int(f); P.append((C[a] as Vector2).cubic_interpolate(C[(a + 1) % n], C[(a + n - 1) % n], C[(a + 2) % n], f - a))
			var t := Transform3D(Basis(Z, Y, X * sx), Vector3(sx * 0.0392, 0, 0)); k.plate(P, t, 0.0050, 0.0014, MOON, STORM, {"bh": 0.040, "x0": q[1], "back": false}); line(k, (P + [P[0]]).map(func(p: Vector2) -> Vector3: return t * Vector3(p.x, p.y, 0.0005)), X, 0.0014, 1.8)
		for p in [[-0.322, 0.034], [-0.03, 0.036], [-0.29, -0.020], [-0.06, -0.032]]: k.screw(Vector3(sx * 0.0418, p[1], p[0]), X * sx, 0.0036, SHELL, p[0] * 40.0)
		for i in 5: k.tube([Vector3(sx * 0.0350, 0.052 - i * 0.006, -0.452 + i * 0.006), Vector3(sx * 0.0385, 0.034 - i * 0.006, -0.388 + i * 0.006)], [[0.0016, 0.0016]], SHELL, -1, 6)
	# a screen on his side: numbers of light in a silver frame
	var sc := Transform3D(Basis(Z, Y, -X), Vector3(-0.0425, 0.001, -0.105)); var fr := []; for i in 32: var w := TAU * i / 32.0; fr.append(Vector2(0.040 * signf(cos(w)) * pow(absf(cos(w)), 0.35), 0.0185 * signf(sin(w)) * pow(absf(sin(w)), 0.35)))
	k.plate(fr, sc, 0.0060, 0.0012, [Color8(8, 20, 34), 0.15, 0.2, 9.0], -1, {"back": false}); k.tube((fr + [fr[0]]).map(func(q: Vector2) -> Vector3: return sc * Vector3(q.x, q.y, 0.0032)), [0.0022], SHELL, ROPE, 7, {"loop": true, "up": X})
	for i in 4: line(k, [sc * Vector3(-0.030, 0.011 - i * 0.0072, 0.0034), sc * Vector3([0.024, 0.006, 0.016, -0.008][i], 0.011 - i * 0.0072, 0.0034)], X, 0.0015, 1.6)
	k.ball(sc * Vector3(0.028, -0.009, 0.0034), Vector3(0.0016, 0.0042, 0.0042), [Color8(255, 90, 170), 0.3, 0.0, 6.0], -1, {"n": 10, "glow": 1.6})
	# the barrel between two rails that carry light
	k.prism(A, F, Y, [[0.470, 0.0190], [1.185, 0.0175]], 12, SHELL, WAVES, {"bh": 0.05})
	for sy: float in [1.0, -1.0]:
		var y := 0.030 + sy * 0.042; body(k, [[-1.135, y, 0.0120, 0.0075], [-1.10, y, 0.0165, 0.0100], [-0.50, y, 0.0170, 0.0100], [-0.468, y, 0.0170, 0.0100]], CERAM, CIRCUIT, 20, 3.4, {"bh": 0.022, "fold": 1.0, "glow": 0.8}); line(k, [Vector3(0, y - sy * 0.0105, -1.11), Vector3(0, y - sy * 0.0105, -0.49)], Y, 0.0050, 1.7)
	for i in 15: k.loft([[Vector3(0, 0.082, -0.580 - 0.1 * (i / 3) - 0.018 * (i % 3)) - Z * 0.0025, X, Y, 0.0130, 0.0080, 3.0], [Vector3(0, 0.082, -0.580 - 0.1 * (i / 3) - 0.018 * (i % 3)) + Z * 0.0025, X, Y, 0.0130, 0.0080, 3.0]], SHELL, -1, 14)
	# the collar where it leaves the hull
	k.lathe(A, F, [[0.462, 0.0400], [0.464, 0.0570], [0.468, 0.0600], [0.480, 0.0600], [0.485, 0.0560], [0.488, 0.0400]], SHELL, FRET, 56); for i in 10: var w := TAU * i / 10.0; k.screw(A + F * 0.4845 + Vector3(cos(w), sin(w), 0) * 0.0500, F, 0.0040, BRASS, w)
	# six coils: a shell of steel, copper wound round it, a ring of light within, each held by four claws
	for i in 6:
		var c := A + F * (0.530 + 0.1 * i); k.lathe(c, F, [[-0.018, 0.0600], [-0.018, 0.0680], [-0.014, 0.0720], [-0.010, 0.0715], [-0.009, 0.0660], [0.009, 0.0660], [0.010, 0.0715], [0.014, 0.0720], [0.018, 0.0680], [0.018, 0.0600], [0.014, 0.0565], [-0.014, 0.0565], [-0.018, 0.0600]], CERAM if i % 2 else MOON, CLOUD, 56, {"glow": 0.8})
		for z: float in [-0.0066, -0.0022, 0.0022, 0.0066]: Mini.hoop(k, c + F * z, F, 0.0745 if absf(z) < 0.003 else 0.0725, 0.0027, COPPER, ROPE, 40)
		k.lathe(c, F, [[0.0155, 0.0630], [0.0190, 0.0625], [0.0195, 0.0600], [0.0165, 0.0590]], LIGHT, -1, 48, {"glow": 1.8})
		for j in 4:
			var w := TAU * j / 4.0 + PI / 4; var d := Vector3(cos(w), sin(w), 0); k.tube([c + d * 0.0180, c + d * 0.040, c + d * 0.0600], [[0.0080, 0.0040], [0.0045, 0.0030], [0.0075, 0.0040]], SHELL, -1, 8, {"up": F, "fixed_up": true}); k.ball(c + d * 0.0735, Vector3.ONE * 0.0056, BRASS, SMALL, {"n": 10})
	# its mouth: a beast's jaw of four long claws round a throat of light
	k.lathe(A, F, [[1.116, 0.0300], [1.118, 0.0460], [1.124, 0.0490], [1.158, 0.0480], [1.170, 0.0420], [1.176, 0.0300]], MOON, STORM, 52); Mini.hoop(k, A + F * 1.124, F, 0.0490, 0.0026, BRASS); Mini.hoop(k, A + F * 1.160, F, 0.0475, 0.0026, BRASS)
	k.lathe(A, F, [[1.170, 0.0190], [1.300, 0.0160], [1.318, 0.0175], [1.322, 0.0140], [1.322, 0.0125], [1.300, 0.0110]], SHELL, WAVES, 36); k.lathe(A, F, [[1.300, 0.0112], [1.302, 0.0]], LIGHT, -1, 20, {"glow": 2.4}); for z: float in [1.20, 1.235, 1.27]: k.lathe(A, F, [[z - 0.006, 0.0180], [z - 0.003, 0.0215], [z + 0.003, 0.0215], [z + 0.006, 0.0180]], LIGHT, -1, 30, {"glow": 0.8})
	for j in 4:
		var w := TAU * j / 4.0 + PI / 4; var d := Vector3(cos(w), sin(w), 0); var P := bez(A + d * 0.042 + F * 1.150, A + d * 0.056 + F * 1.210, A + d * 0.056 + F * 1.280, A + d * 0.030 + F * 1.345, 20)
		k.tube(P, range(21).map(func(i: int) -> Array: var u := i / 20.0; return [0.0150 * pow(1.0 - u, 0.65) + 0.0006, 0.0070 * pow(1.0 - u, 0.5) + 0.0006]), MOON, CLOUD, 16, {"up": d, "fixed_up": true}); line(k, range(1, 18).map(func(i: int) -> Vector3: return P[i] - d * 0.0068 * pow(1.0 - i / 20.0, 0.5)), d, 0.0030, 1.8); k.screw(P[2] + d * 0.0062, d, 0.0052, BRASS, w)
	# the cell, its charge seen through slits
	var ma := Vector3(0, -0.050, -0.116); var mb := Vector3(0, -0.160, -0.130); var md := (mb - ma).normalized(); var mu := md.cross(X)
	k.loft(range(9).map(func(i: int) -> Array: return [ma.lerp(mb, i / 8.0), X, mu, 0.0225, 0.0440, 4.0]), CERAM, CIRCUIT, 36, {"bh": 0.05, "glow": 0.8})
	for u: float in [0.20, 0.38, 0.56, 0.74]:
		for sx: float in [1.0, -1.0]: var c := ma.lerp(mb, u) + X * sx * 0.0222; k.tube([c - mu * 0.026, c + mu * 0.026], [[0.0058, 0.0020]], LIGHT, -1, 10, {"up": X, "fixed_up": true, "glow": 1.9}); k.tube([c - mu * 0.032 - md * 0.0095, c + mu * 0.032 - md * 0.0095], [0.0014], SHELL, -1, 6)
	k.loft([[mb - md * 0.008, X, mu, 0.0228, 0.0445, 4.0], [mb - md * 0.006, X, mu, 0.0262, 0.0490, 4.0], [mb + md * 0.006, X, mu, 0.0262, 0.0490, 4.0], [mb + md * 0.011, X, mu, 0.0210, 0.0430, 4.0]], SHELL, FRET, 36, {"bh": 0.016})
	guard(k, Vector3(0, -0.050, -0.064), Vector3(0, -0.044, 0.006), 0.036, SHELL)
	var G := bez(Vector3(0, -0.036, 0.018), Vector3(0, -0.065, 0.022), Vector3(0, -0.095, 0.028), Vector3(0, -0.126, 0.042), 14); var gd := func(i: int) -> Vector3: return (G[mini(i + 1, 14)] - G[maxi(i - 1, 0)]).normalized()
	k.loft(range(15).map(func(i: int) -> Array: var u := i / 14.0; return [G[i], X, gd.call(i).cross(X), 0.0155 + 0.0015 * sin(PI * u), 0.0235 - 0.0035 * sin(PI * u * 0.9), 2.7]), [Color8(34, 34, 46), 0.6, 0.0, 12.0], HIDE, 32, {"bh": 0.05}); for i in range(2, 13, 2): k.tube(range(25).map(func(j: int) -> Vector3: var w := TAU * j / 24.0; return G[i] + X * sin(w) * 0.0168 + gd.call(i).cross(X) * cos(w) * 0.0216), [0.0015], SHELL, -1, 6, {"loop": true, "up": Y})
	k.lathe(G[14], gd.call(14), [[-0.004, 0.0160], [0.0, 0.0195], [0.006, 0.0190], [0.010, 0.0130], [0.0105, 0.0]], SHELL, ROPE, 28)
	# the stock: two spars of ceramic, a padded cheek, a butt with a cushion
	for q in [[Vector3(0, 0.038, 0.085), Vector3(0, 0.036, 0.200), Vector3(0, 0.036, 0.300), Vector3(0, 0.036, 0.400), 0.0150, 0.0220], [Vector3(0, -0.012, 0.070), Vector3(0, -0.035, 0.170), Vector3(0, -0.112, 0.270), Vector3(0, -0.108, 0.400), 0.0115, 0.0135]]:
		var P := bez(q[0], q[1], q[2], q[3], 22); k.loft(range(23).map(func(i: int) -> Array: var d: Vector3 = (P[mini(i + 1, 22)] - P[maxi(i - 1, 0)]).normalized(); var g := 1.0 + 0.16 * pow(cos(PI * i / 22.0), 2.0); return [P[i], X, d.cross(X) * -1.0, q[4] * g, q[5] * g, 3.0]), CERAM, CIRCUIT, 30, {"bh": 0.036, "glow": 0.8})
		for i in [3, 18]: var d: Vector3 = (P[i + 1] - P[i - 1]).normalized(); k.loft([[P[i] - d * 0.006, X, d.cross(X), q[4] * 1.08, q[5] * 1.08, 3.0], [P[i] - d * 0.005, X, d.cross(X), q[4] * 1.08 + 0.003, q[5] * 1.08 + 0.003, 3.0], [P[i] + d * 0.005, X, d.cross(X), q[4] * 1.08 + 0.003, q[5] * 1.08 + 0.003, 3.0], [P[i] + d * 0.006, X, d.cross(X), q[4] * 1.08, q[5] * 1.08, 3.0]], SHELL, FRET, 30, {"bh": 0.012})
	k.lathe(Vector3(0, -0.0145, 0.097), Z, [[0.0, 0.0], [0.002, 0.0100], [0.012, 0.0125], [0.120, 0.0125], [0.124, 0.0095], [0.246, 0.0080], [0.248, 0.0]], SHELL, WAVES, 26); k.coil(Vector3(0, -0.0145, 0.225), Vector3(0, -0.0145, 0.335), 0.0090, 0.0090, 9.0, 0.0022, COPPER)
	body(k, [[0.115, 0.066, 0.0120, 0.0090], [0.135, 0.070, 0.0180, 0.0130], [0.22, 0.071, 0.0190, 0.0140], [0.305, 0.070, 0.0180, 0.0130], [0.325, 0.066, 0.0120, 0.0090]], [Color8(40, 38, 52), 0.6, 0.0, 12.0], HIDE, 14, 2.8, {"bh": 0.045})
	k.loft([[Vector3(0, -0.036, 0.388), X, Y, 0.0190, 0.1000, 3.4], [Vector3(0, -0.036, 0.392), X, Y, 0.0225, 0.1045, 3.4], [Vector3(0, -0.036, 0.406), X, Y, 0.0230, 0.1055, 3.4], [Vector3(0, -0.036, 0.409), X, Y, 0.0215, 0.1035, 3.4]], SHELL, CLOUD, 48, {"bh": 0.05}); k.loft([[Vector3(0, -0.036, 0.409), X, Y, 0.0215, 0.1030, 3.4], [Vector3(0, -0.037, 0.418), X, Y, 0.0215, 0.1030, 3.4], [Vector3(0, -0.037, 0.427), X, Y, 0.0150, 0.0960, 3.0]], [Color8(40, 38, 52), 0.6, 0.0, 12.0], HIDE, 44, {"bh": 0.07})
	# the sight: an eye in a dark shell on a toothed rail
	body(k, [[-0.362, 0.079, 0.0140, 0.0055], [0.062, 0.079, 0.0140, 0.0055]], SHELL, -1, 2, 4.0); for i in 24: k.tube([Vector3(-0.0135, 0.0855, -0.352 + i * 0.0174), Vector3(0.0135, 0.0855, -0.352 + i * 0.0174)], [[0.0028, 0.0024]], SHELL, -1, 6, {"up": Y})
	for z: float in [-0.185, -0.055]: k.loft([[Vector3(0, 0.084, z), X, Z, 0.0165, 0.0170, 3.4], [Vector3(0, 0.097, z), X, Z, 0.0110, 0.0120, 3.0], [Vector3(0, 0.110, z), X, Z, 0.0165, 0.0170, 3.4]], SHELL, -1, 24); k.screw(Vector3(0.0155, 0.090, z), X, 0.0045, BRASS)
	body(k, [[-0.268, 0.142, 0.0245, 0.0365], [-0.240, 0.142, 0.0255, 0.0375], [-0.13, 0.142, 0.0225, 0.0325], [0.010, 0.142, 0.0230, 0.0325], [0.026, 0.142, 0.0215, 0.0305]], CERAM, CIRCUIT, 18, 3.2, {"bh": 0.045, "fold": 2.0, "glow": 0.8})
	for q in [[-0.268, -1.0, 0.0250], [0.026, 1.0, 0.0205]]:
		var c := Vector3(0, 0.142, q[0]); var d := Z * (q[1] as float); var r: float = q[2]; k.lathe(c, d, [[-0.006, r], [0.0, r + 0.0045], [0.006, r + 0.0040], [0.007, r - 0.001], [0.003, r - 0.003]], SHELL, FRET, 40); k.lathe(c, d, [[0.003, r - 0.002], [0.0045, r * 0.5], [0.005, 0.0]], GLASS, -1, 32, {"glow": 0.5}); Mini.hoop(k, c + d * 0.0045, d, r * 0.72, 0.0012, LIGHT, -1, 32)
	k.lathe(Vector3(0.037, 0.140, 0), F, [[0.034, 0.0], [0.035, 0.0080], [0.040, 0.0105], [0.190, 0.0105], [0.196, 0.0125], [0.206, 0.0120], [0.207, 0.0070]], MOON, CLOUD, 26); k.ball(Vector3(0.037, 0.140, -0.207), Vector3(0.0068, 0.0068, 0.0040), [Color8(255, 90, 170), 0.3, 0.0, 6.0], -1, {"n": 14, "glow": 1.6})
	for z: float in [-0.165, -0.075]: k.tube([Vector3(0.020, 0.140, z), Vector3(0.030, 0.140, z)], [0.0055], SHELL, -1, 10); collar(k, Vector3(0.037, 0.140, z), F, 0.0105, 0.010, 0.0025, SHELL, ROPE, 24)
	# the cable, and the ball it hangs from on the harness
	k.tube(bez(Vector3(0.036, -0.020, -0.330), Vector3(0.062, -0.040, -0.400), Vector3(0.070, -0.036, -0.470), Vector3(0.052, -0.004, -0.515), 24), [0.0062], [Color8(30, 28, 38), 0.6, 0.0, 12.0], ROPE, 12); for p in [[Vector3(0.036, -0.020, -0.330), Vector3(0.6, -0.5, -0.6)], [Vector3(0.052, -0.004, -0.515), Vector3(-0.3, 0.5, -0.8)]]: k.lathe(p[0], p[1], [[-0.008, 0.0080], [-0.006, 0.0105], [0.006, 0.0105], [0.010, 0.0075]], BRASS, ROPE, 20)
	var B := Vector3(0, -0.100, -0.290); k.lathe(B, Y, [[0.012, 0.0100], [0.016, 0.0230], [0.022, 0.0275], [0.034, 0.0275], [0.040, 0.0220], [0.050, 0.0200]], SHELL, FRET, 40); k.ball(B, Vector3.ONE * 0.0210, BRIGHT, WAVES, {"n": 28}); return k

static func hose(k: Mk, P: Array, r: float, m: Array, rim: Array) -> void:
	k.tube(P, [r], m, -1, 12)
	for i in range(1, P.size() - 1): Mini.hoop(k, P[i], (P[i + 1] - P[i - 1]).normalized(), r * 1.02, r * 0.24, rim, -1, 14)

static func link(L: float, w: float) -> Mk:   # a link of the harness's arm along +y
	var k := Mk.new(); k.loft(range(13).map(func(i: int) -> Array: var u := i / 12.0; var g := 0.66 + 0.34 * pow(absf(2.0 * u - 1.0), 2.2); return [Y * L * u, X, Z, w * g, w * g * 0.95, 3.0]), CERAM, CIRCUIT, 28, {"bh": 0.05, "glow": 0.8})
	for s: float in [1.0, -1.0]: line(k, [Vector3(0, L * 0.25, s * w * 0.68), Vector3(0, L * 0.75, s * w * 0.68)], Z, w * 0.09, 1.9); k.tube([Vector3(s * w * 0.84, L * 0.10, 0), Vector3(s * w * 0.84, L * 0.90, 0)], [w * 0.15], BRIGHT, -1, 10); k.lathe(Vector3(s * w * 0.84, L * 0.10, 0), Y, [[0.0, w * 0.16], [0.003, w * 0.25], [L * 0.38, w * 0.25], [L * 0.385, w * 0.16]], MOON, CLOUD, 18)
	for y: float in [0.06, 0.94]: k.lathe(Y * L * y, Y, [[-0.008, w * 0.90], [-0.006, w * 1.06], [0.006, w * 1.06], [0.008, w * 0.90]], SHELL, FRET, 34)
	k.lathe(-X * w, X, [[0.0, 0.0], [0.001, w * 0.62], [0.004, w * 0.72], [w * 2.0 - 0.004, w * 0.72], [w * 2.0 - 0.001, w * 0.62], [w * 2.0, 0.0]], SHELL, WAVES, 32); return k

static func elbow() -> Mk:
	var k := Mk.new(); k.lathe(-X * 0.036, X, [[0.0, 0.0], [0.0005, 0.0300], [0.004, 0.0375], [0.018, 0.0385], [0.054, 0.0385], [0.068, 0.0375], [0.0715, 0.0300], [0.072, 0.0]], MOON, STORM, 44)
	for s: float in [1.0, -1.0]: Mini.hoop(k, X * s * 0.033, X, 0.0345, 0.0026, BRASS, ROPE, 36); k.lathe(X * s * 0.0355, X * s, [[0.0, 0.0200], [0.002, 0.0190], [0.0025, 0.0130]], LIGHT, -1, 32, {"glow": 1.7}); k.screw(X * s * 0.0355, X * s, 0.0100, BRIGHT)
	return k

static func rail_pack() -> Mk:   # along his spine: vertebrae of steel, a cell that hums, hooks over his shoulders
	var k := Mk.new(); k.loft(range(13).map(func(i: int) -> Array: var u := i / 12.0; return [Vector3(0, lerpf(-0.160, 0.200, u), -0.036), X, Z, 0.0235, 0.0140, 3.2]), CERAM, CIRCUIT, 30, {"bh": 0.05, "glow": 0.8})
	for i in 6:
		var y := -0.130 + i * 0.055; var w := 0.040 + 0.006 * sin(PI * i / 5.0); k.loft([[Vector3(0, y - 0.014, -0.050), X, Z, w * 0.80, 0.0120, 2.8], [Vector3(0, y - 0.010, -0.050), X, Z, w, 0.0160, 2.8], [Vector3(0, y + 0.008, -0.050), X, Z, w, 0.0165, 2.8], [Vector3(0, y + 0.014, -0.050), X, Z, w * 0.74, 0.0120, 2.8]], MOON, STORM, 36, {"bh": 0.028})
		k.tube(bez(Vector3(0, y - 0.002, -0.062), Vector3(0, y + 0.004, -0.076), Vector3(0, y - 0.004, -0.086), Vector3(0, y - 0.020, -0.090), 10), range(11).map(func(j: int) -> Array: return [0.0065 * (1.0 - j / 11.0) + 0.0004, 0.0100 * (1.0 - j / 11.0) + 0.0004]), SHELL, -1, 12, {"up": X}); for s: float in [1.0, -1.0]: k.ball(Vector3(s * w * 0.72, y, -0.064), Vector3.ONE * 0.0045, LIGHT, -1, {"n": 10, "glow": 1.6})
	for s: float in [1.0, -1.0]:   # two drums of charge at the small of his back
		var c := Vector3(s * 0.056, -0.060, -0.090); k.lathe(c, Y, [[-0.066, 0.0], [-0.065, 0.0200], [-0.058, 0.0275], [-0.050, 0.0290], [-0.050, 0.0290], [-0.030, 0.0290]], SHELL, FRET, 36); k.lathe(c, Y, [[-0.030, 0.0262], [0.030, 0.0262]], LIGHT, CIRCUIT, 36, {"glow": 1.0}); k.lathe(c, Y, [[0.030, 0.0290], [0.050, 0.0290], [0.050, 0.0290], [0.058, 0.0275], [0.065, 0.0200], [0.066, 0.0]], SHELL, FRET, 36)
		for j in 6: var w := TAU * j / 6.0; k.tube([c + Vector3(cos(w) * 0.0275, -0.034, sin(w) * 0.0275), c + Vector3(cos(w) * 0.0275, 0.034, sin(w) * 0.0275)], [0.0028], MOON, -1, 8)
		var H := bez(Vector3(0, 0.185, -0.040), Vector3(s * 0.070, 0.240, -0.040), Vector3(s * 0.128, 0.235, 0.010), Vector3(s * 0.133, 0.165, 0.086), 26); k.loft(range(27).map(func(i: int) -> Array: var d: Vector3 = (H[mini(i + 1, 26)] - H[maxi(i - 1, 0)]).normalized(); var up := d.cross(Vector3(s, 0.25, 0).normalized()).normalized(); return [H[i], up.cross(d), up, 0.0150 - 0.005 * i / 26.0, 0.0078, 3.0]), MOON, CLOUD, 22, {"bh": 0.03})
		for i in [5, 20]: collar(k, H[i], (H[i + 1] - H[i - 1]).normalized(), 0.0140, 0.010, 0.0022, SHELL, ROPE, 24)
		k.ball(H[26], Vector3.ONE * 0.0110, SHELL, SMALL, {"n": 16})
	hose(k, bez(Vector3(-0.058, -0.125, -0.088), Vector3(-0.066, -0.165, -0.096), Vector3(-0.120, -0.200, -0.070), Vector3(-0.172, -0.196, -0.002), 20), 0.0075, [Color8(30, 28, 38), 0.6, 0.0, 12.0], BRASS); return k

static func rail_hip() -> Mk:   # where the arm turns at his hip
	var k := Mk.new(); k.lathe(-X * 0.016, X, [[0.0, 0.0], [0.0005, 0.0540], [0.005, 0.0630], [0.022, 0.0630], [0.030, 0.0560]], MOON, STORM, 52); Mini.hoop(k, -X * 0.012, X, 0.0610, 0.0030, BRASS); k.lathe(-X * 0.0165, -X, [[0.0, 0.0420], [0.002, 0.0410], [0.0025, 0.0350]], LIGHT, -1, 40, {"glow": 0.8})
	for i in 8: var w := TAU * i / 8.0; k.screw(Vector3(-0.0165, cos(w) * 0.0500, sin(w) * 0.0500), -X, 0.0046, SHELL, w)
	k.loft([[Vector3(-0.010, 0.014, 0), X, Z, 0.0160, 0.0300, 3.0], [Vector3(-0.030, 0.034, 0), X, Z, 0.0260, 0.0320, 3.0], [Vector3(-0.035, 0.046, 0), X, Z, 0.0380, 0.0360, 3.4], [Vector3(-0.035, 0.056, 0), X, Z, 0.0420, 0.0400, 3.4], [Vector3(-0.035, 0.062, 0), X, Z, 0.0360, 0.0340, 3.4]], SHELL, CLOUD, 40, {"bh": 0.03}); k.lathe(Vector3(-0.035, 0.060, 0), Y, [[0.0, 0.0300], [0.004, 0.0290], [0.010, 0.0240], [0.017, 0.0200], [0.0175, 0.0]], MOON, FRET, 36)
	for s: float in [1.0, -1.0]: k.loft([[Vector3(-0.002, 0, s * 0.070), Y, Z, 0.0150, 0.0070, 3.0], [Vector3(0.062, 0, s * 0.074), Y, Z, 0.0130, 0.0055, 3.0]], LEATHER, HIDE, 20, {"bh": 0.03}); k.screw(Vector3(0.010, 0, s * 0.0785), Z * s, 0.0060, BRASS)
	return k

# ------------------------------------------------------------------ the mortar
static func mortar() -> Mk:
	var k := Mk.new(); var O := Vector3.ZERO
	# the barrel, cast in bronze: a bell at the back, a waist of lotus petals, the dragon's neck and mouth
	k.lathe(O, F, [[-0.030, 0.0260], [-0.028, 0.0372], [-0.0262, 0.0420]], BRASS, ROPE, 64); k.lathe(O, F, [[-0.0262, 0.0420], [-0.014, 0.0540], [-0.002, 0.0582]], [Color8(118, 14, 12), 0.22, 0.0, 3.0], CLOUD, 72); k.lathe(O, F, [[0.002, 0.0585], [0.020, 0.0590], [0.038, 0.0530]], [Color8(118, 14, 12), 0.22, 0.0, 3.0], VINE, 72); k.lathe(O, F, [[0.038, 0.0530], [0.050, 0.0505], [0.062, 0.0520]], BRONZE, FRET, 64); k.lathe(O, F, [[0.062, 0.0520], [0.066, 0.0530], [0.156, 0.0560]], [Color8(96, 22, 18), 0.25, 0.3, 3.0], CLOUD, 64)
	k.lathe(O, F, [[0.156, 0.0560], [0.180, 0.0575], [0.215, 0.0640], [0.250, 0.0720], [0.270, 0.0765]], BRONZE, WAVES, 64)
	for q in [[0.000, 0.0590, 0.0045], [0.041, 0.0535, 0.0034], [0.062, 0.0530, 0.0034], [0.160, 0.0575, 0.0042]]: Mini.hoop(k, F * (q[0] as float), F, q[1], q[2], BRASS, ROPE, 60)
	for i in 12:   # petals, one row over the other
		for g in 2:
			var w := TAU * (i + 0.5 * g) / 12.0; var d := Vector3(cos(w), sin(w), 0); var s := F.cross(d); var P := []; var T := []
			for a in 9:
				var u := a / 8.0; var hw := 0.0138 * pow(sin(PI * clampf(u * 0.84 + 0.13, 0, 1)), 0.7) * (1.0 if u < 0.99 else 0.15); var A := []; var B := []
				for b in 7: var c := lerpf(-1, 1, b / 6.0); A.append(d * (0.0550 + 0.0058 * (1.0 - c * c * 0.8) * sin(PI * minf(u + 0.12, 1.0)) + 0.0020 * (1 - g)) + s * hw * c + F * (0.070 + g * 0.030 + 0.050 * u - 0.006 * absf(c) * u)); B.append(Vector2(u * 0.1, 0.5 + c * 0.4))
				P.append(A); T.append(B)
			k.sheet(P, T, BRASS if g == 0 else COPPER, -1, {"face": d, "shade": [0.45, 0.7, 0.9, 1, 1, 1, 1, 1, 1]})
	# the lip: a rolled edge with teeth, black inside
	k.lathe(O, F, [[0.266, 0.0755], [0.270, 0.0800], [0.277, 0.0810], [0.283, 0.0780], [0.284, 0.0720], [0.280, 0.0670], [0.270, 0.0650]], BRASS, WAVES, 72); k.lathe(O, F, [[0.276, 0.0655], [0.200, 0.0480], [0.120, 0.0440]], SOOT, -1, 48, {"shade": 0.35}); k.lathe(O, F, [[0.125, 0.0445], [0.1255, 0.0]], FIRE, -1, 24, {"glow": 0.35, "shade": 0.5})
	for i in 14:
		var w := TAU * (i + 0.5) / 14.0; if absf(sin(w)) < 0.22: continue
		var d := Vector3(cos(w), sin(w), 0); var h := 0.030 if i in [2, 4, 9, 11] else 0.019; var b := d * 0.0715 + F * 0.280; k.tube(bez(b, b + F * h * 0.35 + d * 0.003, b + F * h * 0.7 - d * 0.001, b + F * h - d * 0.009, 9), range(10).map(func(j: int) -> float: return 0.0056 * pow(1.0 - j / 9.0, 0.75) + 0.0002), HORN, -1, 10)
	# its face lies along the top: brows, eyes that glow, nostrils, horns, whiskers, a mane of flames
	for sx: float in [1.0, -1.0]:
		var e := Vector3(sx * 0.036, 0.062, -0.232); var n := Vector3(sx * 0.62, 0.74, -0.25).normalized(); k.ball(e, Vector3(0.0120, 0.0110, 0.0125), EYE, -2, {"slit": Vector3(0.9, -0.2 * sx, 0.3).normalized(), "glow": 1.5, "n": 20}); k.tube(range(21).map(func(j: int) -> Vector3: var w := TAU * j / 20.0; var a := n.cross(F).normalized(); var b := n.cross(a); return e + n * 0.0040 + a * cos(w) * 0.0125 + b * sin(w) * 0.0125), [0.0024], BRASS, -1, 8, {"loop": true, "up": n})
		k.tube(bez(Vector3(sx * 0.010, 0.072, -0.262), Vector3(sx * 0.020, 0.086, -0.246), Vector3(sx * 0.046, 0.082, -0.226), Vector3(sx * 0.064, 0.060, -0.180), 16), range(17).map(func(j: int) -> float: return 0.0090 * sin(PI * (j / 16.0 * 0.86 + 0.10)) + 0.0006), BRASS, FRET, 14)   # brow
		k.ball(Vector3(sx * 0.014, 0.0800, -0.272), Vector3(0.0105, 0.0085, 0.0100), BRASS, -1, {"n": 18}); k.ball(Vector3(sx * 0.016, 0.0822, -0.280), Vector3(0.0045, 0.0040, 0.0035), SOOT, -1, {"n": 10})   # nostrils
		var H := bez(Vector3(sx * 0.034, 0.068, -0.205), Vector3(sx * 0.040, 0.098, -0.180), Vector3(sx * 0.066, 0.088, -0.110), Vector3(sx * 0.050, 0.120, -0.045), 28); k.tube(H, range(29).map(func(j: int) -> float: var u := j / 28.0; return 0.0098 * pow(1.0 - u, 0.65) * (1.0 + 0.07 * sin(u * 70.0)) + 0.0003), HORN, -1, 14); collar(k, H[1], (H[2] - H[0]).normalized(), 0.0095, 0.008, 0.0024, GOLD, ROPE, 20)
		k.tube(bez(H[11], H[11] + Vector3(sx * 0.010, 0.006, 0.008), H[11] + Vector3(sx * 0.016, 0.014, 0.020), H[11] + Vector3(sx * 0.012, 0.026, 0.034), 10), range(11).map(func(j: int) -> float: return 0.0050 * pow(1.0 - j / 10.0, 0.7) + 0.0002), HORN, -1, 10)
		for g in 2: k.tube(bez(Vector3(sx * 0.066, 0.034 - g * 0.030, -0.262), Vector3(sx * 0.100, 0.050 - g * 0.05, -0.276), Vector3(sx * 0.112, 0.006 - g * 0.02, -0.190), Vector3(sx * (0.088 - g * 0.014), 0.036 - g * 0.060, -0.100 - g * 0.03), 26), range(27).map(func(j: int) -> float: return 0.0044 * (1.0 - j / 26.0) + 0.0003), GOLD, -1, 9)   # whiskers
		for g in 5:   # mane
			var w := 0.62 - g * 0.36; var d := Vector3(sx * cos(w), sin(w), 0); var b := d * 0.0600 + F * 0.198; var t := d.cross(F) * sx; k.tube(bez(b, b + d * 0.016 + Z * 0.010, b + d * 0.006 + Z * 0.040 + t * 0.006, b + d * 0.020 + Z * (0.060 + 0.010 * (g % 2)) - t * 0.008, 14), range(15).map(func(j: int) -> Array: var u := j / 14.0; var q := sin(PI * (u * 0.88 + 0.12)); return [0.0085 * q + 0.0002, 0.0036 * q + 0.0002]), GOLD if g % 2 else COPPER, -1, 10, {"up": d, "fixed_up": true})
	for i in 5: var z := 0.030 + i * 0.038; var r: float = [0.0590, 0.0540, 0.0550, 0.0560, 0.0600][i]; k.tube(bez(Vector3(0, r - 0.002, -z), Vector3(0, r + 0.010, -z + 0.002), Vector3(0, r + 0.014, -z + 0.012), Vector3(0, r + 0.020, -z + 0.024), 10), range(11).map(func(j: int) -> Array: var u := 1.0 - j / 10.0; return [0.0040 * u + 0.0002, 0.0105 * u + 0.0002]), GOLD, -1, 10, {"up": Z, "fixed_up": true})   # spines
	# the touch-hole with a burning match
	k.lathe(Vector3(0, 0.054, 0.004), Y, [[0.0, 0.0120], [0.006, 0.0115], [0.010, 0.0090], [0.016, 0.0100], [0.018, 0.0080], [0.014, 0.0060]], BRASS, ROPE, 24); k.tube(bez(Vector3(0, 0.066, 0.004), Vector3(0, 0.080, 0.002), Vector3(0.004, 0.084, 0.012), Vector3(0.002, 0.090, 0.018), 10), [0.0030], [Color8(150, 128, 90), 0.8, 0.0, 12.0], ROPE, 8); k.ball(Vector3(0.002, 0.0905, 0.0185), Vector3.ONE * 0.0042, FIRE, -1, {"n": 10, "glow": 2.2})
	# the stock: walnut, a vine of gold laid in it, brass at both ends
	body(k, [[0.030, -0.012, 0.0215, 0.0225], [0.08, -0.012, 0.0205, 0.0215], [0.18, -0.012, 0.0200, 0.0210], [0.250, -0.012, 0.0215, 0.0225], [0.272, -0.012, 0.0225, 0.0235]], WALNUT, WOOD, 20, 2.3, {"bh": 0.06}); k.lathe(Vector3(0, -0.012, 0.026), Z, [[0.0, 0.0260], [0.003, 0.0290], [0.020, 0.0280], [0.026, 0.0235], [0.028, 0.0205]], BRASS, FRET, 44)
	k.lathe(Vector3(0, -0.012, 0.256), Z, [[0.0, 0.0220], [0.002, 0.0250], [0.012, 0.0262], [0.024, 0.0245], [0.033, 0.0170], [0.036, 0.0]], BRASS, CLOUD, 44); k.blossom(Vector3(0, -0.012, 0.2905), Z, 0.0125, GOLD)
	for sx: float in [1.0, -1.0]:
		var A := range(41).map(func(j: int) -> Vector3: var u := j / 40.0; var y := 0.0075 * sin(u * 14.0); return Vector3(sx * 0.0207 * sqrt(1.0 - pow(y / 0.0215, 2.0)), -0.012 + y, lerpf(0.066, 0.244, u))); k.tube(A, [[0.0015, 0.0010]], GOLD, -1, 6, {"up": X, "fixed_up": true}); for j in [6, 15, 24, 33]: var p: Vector3 = A[j]; k.blossom(p + Vector3(0, -signf(p.y + 0.012) * 0.0095, 0.003), X * sx, 0.0062, GOLD, j)
	guard(k, Vector3(0, -0.032, 0.094), Vector3(0, -0.030, 0.154), 0.040, BRASS)
	var G := bez(Vector3(0, -0.024, 0.148), Vector3(0, -0.060, 0.154), Vector3(0, -0.085, 0.166), Vector3(0, -0.113, 0.186), 14); var gd := func(i: int) -> Vector3: return (G[mini(i + 1, 14)] - G[maxi(i - 1, 0)]).normalized()
	k.loft(range(15).map(func(i: int) -> Array: var u := i / 14.0; return [G[i], X, gd.call(i).cross(X), 0.0140 + 0.0014 * sin(PI * u), 0.0215 - 0.0035 * sin(PI * u * 0.9), 2.5]), LEATHER, HIDE, 30, {"bh": 0.05}); for h: float in [1.0, -1.0]: k.coil(G[2], G[12], [0.0146, 0.0196], [0.0146, 0.0196], 4.0, 0.0013, CORD_RED, {"up": Z, "hand": h})
	k.lathe(G[14], gd.call(14), [[-0.006, 0.0170], [-0.003, 0.0205], [0.004, 0.0200], [0.009, 0.0130], [0.0095, 0.0]], BRASS, WAVES, 30); return k

static func pot() -> Mk:   # a fire pot: fired clay in a net of cord, sealed with cloth and wax, its fuse lit
	var k := Mk.new(); k.lathe(Vector3.ZERO, Y, [[-0.0400, 0.0], [-0.0398, 0.0170], [-0.0360, 0.0235], [-0.0220, 0.0365], [-0.0020, 0.0415], [0.0170, 0.0365], [0.0300, 0.0245], [0.0340, 0.0190]], [Color8(132, 62, 34), 0.5, 0.0, 12.0], HAMMERED, 44)
	k.lathe(Vector3.ZERO, Y, [[-0.0070, 0.0412], [-0.0060, 0.0424], [0.0040, 0.0424], [0.0050, 0.0412]], SOOT, WAVES, 44); k.lathe(Vector3.ZERO, Y, [[0.0320, 0.0205], [0.0345, 0.0235], [0.0400, 0.0235], [0.0420, 0.0200]], [Color8(120, 30, 22), 0.5, 0.0, 12.0], CORD, 30); Mini.hoop(k, Y * 0.0375, Y, 0.0238, 0.0022, [Color8(160, 138, 98), 0.8, 0.0, 12.0], ROPE, 32)
	k.ball(Y * 0.0410, Vector3(0.0200, 0.0100, 0.0200), [Color8(120, 30, 22), 0.5, 0.0, 12.0], HIDE, {"n": 24})
	for h: float in [1.0, -1.0]:
		for i in 6: k.tube(range(17).map(func(j: int) -> Vector3: var u := j / 16.0; var y := lerpf(-0.0385, 0.0330, u); var r := knots([[-0.0385, 0.0190], [-0.0220, 0.0372], [-0.0020, 0.0425], [0.0170, 0.0373], [0.0330, 0.0212]], y); var w := TAU * i / 6.0 + h * u * 1.05; return Vector3(cos(w) * r, y, sin(w) * r)), [0.0013], [Color8(160, 138, 98), 0.8, 0.0, 12.0], ROPE, 5)
	k.tube(bez(Y * 0.0490, Vector3(0.001, 0.060, 0), Vector3(-0.004, 0.066, 0.002), Vector3(0.001, 0.0745, 0.001), 10), [0.0024], [Color8(150, 128, 90), 0.8, 0.0, 12.0], ROPE, 7); k.ball(Vector3(0.001, 0.0760, 0.001), Vector3.ONE * 0.0045, FIRE, -1, {"n": 10, "glow": 2.4}); return k

func _init() -> void:
	save("sniper", sniper()); put("weapons/r_spear_3", {"Mesh": "sniper"})
	save("rail", rail()); put("weapons/r_spear_4", {"Mesh": "rail"}); save("rail_pack", rail_pack()); save("rail_hip", rail_hip()); save("rail_arm1", link(0.37, 0.031)); save("rail_arm2", link(0.20, 0.034)); save("rail_elbow", elbow())
	var rod := Mk.new(); rod.lathe(Vector3.ZERO, Y, [[0.0, 0.0140], [0.5, 0.0140], [1.0, 0.0140]], BRIGHT, -1, 20); save("rail_rod", rod)
	put("tpa/rail50", {"arm1": "rail_arm1", "arm2": "rail_arm2", "armR": "rail_rod", "elbow": "rail_elbow", "Mesh": "rail_hip", "Mesh2": "rail_pack"})
	save("mortar", mortar()); save("fire_pot", pot()); var big := pot(); big.move(Transform3D(Basis.from_scale(Vector3(1.62, 1.42, 1.62)), Vector3.ZERO)); save("fire_pot3", big)
	var b: Mk = Light.sack(); for i in 3: Light.add(b, pot(), Transform3D(Basis(Vector3(0.3, 0.2, 1).normalized(), 0.3 * (i - 1)).scaled(Vector3.ONE * 0.62), Vector3(0.024 * cos(i * 2.1 + 0.5), 0.066 + i * 0.005, 0.020 * sin(i * 2.1 + 0.5))))
	save("pot_bag", b); put("weapons/r_sling_3", {"Mesh": "mortar"}); put("fpv/w_mortar", {"Mesh": "mortar", "pot": "fire_pot"}); put("tpa/mortar", {"pot": "fire_pot3", "Mesh": "pot_bag"})
	quit()
