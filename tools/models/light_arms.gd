extends "res://tools/models/weapon_kit.gd"
## The first forms of his ranged lines and the two sling forms after: Hankyu Bow, Barbed Javelins, Rock Sling, Slingshot, Chistera, with what he
## wears for them (quiver, javelin case, bag of stones). Humble stuff, lovingly made: bamboo, rattan, hide, hemp, a little brass.
## Writes weapons/<part>.res and hangs them in fpv/, weapons/, tpa/; joints, string points and grips stay V6.2's.
##   godot --headless --path . --script tools/models/light_arms.gd

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const LINEN := [Color8(160, 138, 98), 0.8, 0.0, 12.0]
const RATTAN := [Color8(150, 104, 50), 0.55, 0.0, 12.0]
const INK := [Color8(30, 24, 24), 0.6, 0.0, 12.0]

# ------------------------------------------------------------------ the bow
## one limb from its joint at the origin to the string's point `tip`; g = how stout (1 in first person)
static func limb(tip: Vector3, sg: float, g: float) -> Mk:
	var k := Mk.new(); var t := Vector3(tip.x, absf(tip.y), tip.z); var C := bez(Vector3.ZERO, Vector3(0, t.y * 0.38, -0.050 * g - t.z * 0.10), Vector3(0, t.y * 0.72, -0.030 * g + t.z * 0.20), t, 40); var n := C.size()
	var at := func(u: float) -> Array:   # [point, towards the string, half width, half thickness]
		var f := clampf(u, 0, 1) * (n - 1); var i := mini(int(f), n - 2); var p: Vector3 = (C[i] as Vector3).lerp(C[i + 1], f - i); var d: Vector3 = ((C[mini(i + 2, n - 1)] as Vector3) - C[maxi(i - 1, 0)]).normalized(); return [p, d.cross(X).normalized() * (1.0 if d.cross(X).z > 0.0 else -1.0), g * lerpf(0.0158, 0.0070, pow(u, 1.1)), g * lerpf(0.0098, 0.0056, u)]
	# three strips glued: bamboo on the belly, dark wood in the middle, lacquer with gold clouds on the back
	for q in [[0.50, 0.50, BAMBOO, WOOD, 1.0], [-0.08, 0.26, EBONY, WOOD, 1.035], [-0.55, 0.42, [Color8(132, 20, 20), 0.24, 0.0, 3.0], CLOUD, 1.0]]:
		var R := []
		for i in 41: var a: Array = at.call(i / 40.0); R.append([a[0] + a[1] * a[3] * q[0], X, a[1], a[2] * q[4], a[3] * q[1], 3.4])
		k.loft(R, q[2], q[3], 24, {"bh": 0.034 * g})
	# wound with rattan: broad windings near the grip, closer and thinner towards the tip, each between two red threads
	var u := 0.055; var kk := 0
	for w: float in [0.050, 0.026, 0.022, 0.016, 0.022, 0.014, 0.012, 0.012, 0.010]:
		var R := []; var h := w * 0.44 / t.y
		for i in 5: var a: Array = at.call(u + h * i / 4.0); R.append([a[0], X, a[1], a[2] + 0.0011 * g, a[3] + 0.0013 * g, 3.0])
		k.loft(R, RATTAN if kk % 2 else [Color8(18, 14, 16), 0.25, 0.0, 3.0], CORD if kk % 2 else VINE, 22, {"bh": (0.011 if kk % 2 else w * 0.5) * g}); kk += 1
		for e: float in [-0.0022 / t.y, h + 0.0022 / t.y]: var a: Array = at.call(u + e); k.tube(range(21).map(func(j: int) -> Vector3: var f := TAU * j / 20.0; return a[0] + X * sin(f) * (a[2] + 0.0009 * g) + a[1] * cos(f) * (a[3] + 0.0011 * g)), [0.0011 * g], CORD_RED, ROPE, 5, {"loop": true, "up": Y})
		u += h + lerpf(0.060, 0.094, u)
	# the ear of horn that holds the string, swept forward
	var e: Array = at.call(0.965); var d: Vector3 = (t - e[0]).normalized()
	k.tube(bez(e[0], t + d * 0.006 * g, t + d * 0.020 * g - Z * 0.004 * g, t + d * 0.026 * g - Z * 0.020 * g, 14), range(15).map(func(i: int) -> Array: var q := i / 14.0; return [g * 0.0082 * (1.0 - 0.72 * pow(q, 1.6)), g * 0.0076 * (1.0 - 0.70 * pow(q, 1.6))]), BONE, WOOD, 14, {"up": Z})
	k.coil(t - d * 0.004 * g, t + d * 0.005 * g, 0.0074 * g, 0.0070 * g, 3.5, 0.0013 * g, LINEN, {"up": X}); k.lathe(e[0] - d * 0.004 * g, d, [[0.0, 0.0078 * g], [0.0012 * g, 0.0096 * g], [0.0046 * g, 0.0096 * g], [0.0058 * g, 0.0078 * g]], BRASS, STUD, 24)
	if sg < 0.0: k.move(Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO))
	return k

static func bow_grip(h: float, rx: float, rz: float) -> Mk:
	var k := Mk.new(); var g := rx / 0.0172; var R := []
	for i in 21: var t := lerpf(-1.0, 1.0, i / 20.0); var w := 0.80 + 0.20 * cos(t * 2.0) * (1.0 - 0.1 * t); R.append([Vector3(0, t * h * 0.80, 0.0012 * cos(t * 3.0)), X, Z, rx * w, rz * w, 2.4])
	k.loft(R, LEATHER, HIDE, 30, {"bh": 0.050 * g})
	for hand: float in [1.0, -1.0]: k.coil(Vector3(0, -h * 0.60, 0), Vector3(0, h * 0.60, 0), [rx * 0.96, rz * 0.96], [rx * 0.96, rz * 0.96], 3.0, 0.0014 * g, LINEN, {"up": Z, "hand": hand})
	for sy: float in [1.0, -1.0]:
		k.loft(range(5).map(func(i: int) -> Array: return [Vector3(0, sy * h * lerpf(0.64, 0.80, i / 4.0), 0), X, Z, rx * 0.93, rz * 0.93, 2.6]), CORD_RED, CORD, 26, {"bh": 0.014 * g})
		k.loft([[Vector3(0, sy * h * 0.80, 0), X, Z, rx * 0.95, rz * 0.90, 2.8], [Vector3(0, sy * h * 0.82, 0), X, Z, rx * 1.03, rz * 0.98, 2.8], [Vector3(0, sy * h * 0.97, 0), X, Z, rx * 1.00, rz * 0.86, 3.0], [Vector3(0, sy * h, 0), X, Z, rx * 0.95, rz * 0.66, 3.2]], BRASS, WAVES, 30, {"bh": h * 0.18})
		for q: float in [0.635, 0.985]: k.tube(range(25).map(func(j: int) -> Vector3: var f := TAU * j / 24.0; return Vector3(sin(f) * rx * 0.99, sy * h * q, cos(f) * rz * (0.95 if q < 0.9 else 0.74))), [0.0013 * g], BRASS, ROPE, 6, {"loop": true, "up": Y})
	k.blossom(Vector3(0, 0, -rz * 1.02), -Z, 0.0085 * g, BRASS)
	k.tube(bez(Vector3(-rx * 0.8, h * 0.28, -rz * 0.3), Vector3(-rx * 1.1, h * 0.29, -rz * 0.3), Vector3(-rx * 1.25, h * 0.30, -rz * 0.4), Vector3(-rx * 1.3, h * 0.36, -rz * 0.5), 8), [0.0022 * g, 0.0024 * g, 0.0020 * g], BONE, -1, 8)   # where the arrow lies
	return k

## an arrow from its nock at the origin to -z; g = its stoutness
static func arrow(L: float, g: float) -> Mk:
	var k := Mk.new(); var F := -Z; var o := Vector3.ZERO; var P := []; var m := L * 1.0
	for i in 41:
		var t := i / 40.0; var nd := 0.0
		for q: float in [0.27, 0.52, 0.77]: nd += exp(-pow((t - q) / 0.008, 2.0))
		P.append([0.004 + (m - 0.004) * t, (0.0033 + 0.0005 * sin(PI * t) + 0.0006 * nd) * g])
	k.lathe(o, F, P, BAMBOO, WOOD, 12)
	k.lathe(o, F, [[-0.006, 0.0026 * g], [-0.005, 0.0040 * g], [0.003, 0.0044 * g], [0.009, 0.0034 * g]], BONE, -1, 12); k.tube([Vector3(0, 0.004 * g, 0.006), Vector3(0, 0, 0.0035), Vector3(0, -0.004 * g, 0.006)], [0.0011 * g], SOOT, -1, 6, {"shade": 0.3})
	for i in 3:
		var w := TAU * i / 3.0 + 0.5; var d := Vector3(cos(w), sin(w), 0); k.vane(Vector3(0, 0, -0.016) + d * 0.0030 * g, Vector3(0, 0, -0.112) + d * 0.0030 * g, d, 0.0155 * g, PLUME if i else [Color8(140, 26, 20), 0.8, 0.0, 12.0], 0.55)
	for q in [[0.011, 0.017, CORD_RED], [0.111, 0.121, CORD_RED], [0.126, 0.129, INK], [0.133, 0.140, BRASS], [m - 0.020, m + 0.004, LINEN]]: k.lathe(o, F, [[q[0], 0.0034 * g], [q[0] + 0.0006, 0.0042 * g], [q[1] - 0.0006, 0.0042 * g], [q[1], 0.0034 * g]], q[2], CORD if q[2][1] > 0.5 else FRET, 14)
	# a willow-leaf head on a turned neck
	k.lathe(o, F, [[m + 0.002, 0.0040 * g], [m + 0.004, 0.0046 * g], [m + 0.008, 0.0034 * g], [m + 0.014, 0.0026 * g]], BRIGHT, -1, 14); var H := []
	for i in 17: var t := i / 16.0; H.append([Vector3(0, 0, -m - 0.010 - 0.052 * t), Y, X, g * maxf(0.00015, 0.0088 * pow(sin(PI * pow(t * 0.93 + 0.07, 0.62)), 0.9)), g * maxf(0.0001, 0.0023 * (1.0 - t * 0.8))])
	k.facets(H, BLADE); return k

static func string(r: float) -> Mk:   # a metre of twisted cord along y; the game stretches it
	var k := Mk.new(); k.tube(range(9).map(func(i: int) -> Vector3: return Vector3(0, i / 8.0, 0)), [r], LINEN, ROPE, 8, {"reps": 0.5 / (8.0 * TAU * r)}); return k

static func cord(r: float, m: Array) -> Mk:
	var k := Mk.new(); k.tube(range(9).map(func(i: int) -> Vector3: return Vector3(0, i / 8.0, 0)), [r], m, ROPE, 8, {"reps": 0.4 / (8.0 * TAU * r)}); return k

static func quiver() -> Mk:
	var k := Mk.new(); var o := Vector3(0, -0.25, 0)
	k.lathe(o, Y, [[0.0, 0.0], [0.002, 0.030], [0.008, 0.042]], BRASS, SMALL, 32); k.lathe(o, Y, [[0.008, 0.042], [0.012, 0.0455], [0.050, 0.0470], [0.054, 0.0445]], BRASS, WAVES, 44)
	k.lathe(o, Y, [[0.052, 0.0440], [0.20, 0.0470], [0.36, 0.0510]], LEATHER, HIDE, 44); k.lathe(o, Y, [[0.352, 0.0505], [0.355, 0.0560], [0.364, 0.0590], [0.392, 0.0605], [0.398, 0.0585], [0.398, 0.0585], [0.396, 0.0540], [0.380, 0.0520]], BLACK, CLOUD, 48)
	for q in [[0.056, 0.0465], [0.352, 0.0540], [0.398, 0.0585]]: k.tube(range(41).map(func(j: int) -> Vector3: var w := TAU * j / 40.0; return o + Vector3(cos(w) * q[1], q[0], sin(w) * q[1])), [0.0028], BRASS, ROPE, 7, {"loop": true, "up": Y})
	k.lathe(o, Y, [[0.382, 0.0525], [0.381, 0.0]], SOOT, -1, 24, {"shade": 0.15})
	for hand: float in [1.0, -1.0]: k.coil(o + Y * 0.066, o + Y * 0.342, 0.0455, 0.0510, 2.5, 0.0019, CORD_RED, {"hand": hand})
	k.blossom(o + Vector3(-0.0505, 0.20, 0), -X, 0.024, BRASS)
	for i in 7:   # the arrows in it, feathers up
		var w := TAU * i / 6.0; var r := 0.0 if i == 6 else 0.030; var b := o + Vector3(cos(w) * r, 0.36, sin(w) * r); var d := Vector3(cos(w) * r * 0.9 + 0.006 * sin(i * 2.3), 1.0, sin(w) * r * 0.9).normalized(); var L := 0.245 + 0.030 * sin(i * 4.1)
		k.lathe(b, d, [[0.0, 0.0042], [L, 0.0042]], BAMBOO, WOOD, 8); k.lathe(b, d, [[L - 0.004, 0.0044], [L + 0.004, 0.0054], [L + 0.012, 0.0040], [L + 0.013, 0.0]], BONE, -1, 10); k.lathe(b, d, [[L - 0.128, 0.0044], [L - 0.127, 0.0053], [L - 0.116, 0.0053], [L - 0.115, 0.0044]], CORD_RED, CORD, 10)
		for j in 3: var s := TAU * j / 3.0 + i; var e := d.cross(Vector3(cos(s), 0.1, sin(s))).normalized(); k.vane(b + d * (L - 0.010) + e * 0.003, b + d * (L - 0.112) + e * 0.003, e, 0.019, PLUME if j else [Color8(140, 26, 20), 0.8, 0.0, 12.0], 0.55)
	return k

# ------------------------------------------------------------------ the javelins
## a barbed head: from the socket at o along f; w = across the blade
static func barbed(k: Mk, o: Vector3, f: Vector3, w: Vector3, s: float) -> void:
	var t := f.cross(w).normalized()
	k.lathe(o, f, [[-0.050, 0.0112 * s], [-0.048, 0.0142 * s], [-0.010, 0.0118 * s], [0.018, 0.0088 * s], [0.030, 0.0060 * s]], IRON, HAMMERED, 24)
	for q: float in [-0.047, -0.012]: k.lathe(o, f, [[q - 0.0030, 0.0118 * s], [q, 0.0158 * s], [q + 0.0030, 0.0118 * s]], BRASS, ROPE, 24)
	var H := []
	for i in 25: var u := i / 24.0; H.append([o + f * (0.020 + 0.175 * u), w, t, s * maxf(0.0002, 0.0230 * pow(sin(PI * pow(u * 0.95 + 0.05, 0.55)), 0.8) * (1.0 - 0.15 * u)), s * maxf(0.0002, 0.0060 * (1.0 - u * 0.85))])
	k.facets(H, BLADE)
	for sx: float in [1.0, -1.0]:
		for g in 2:   # barbs that sweep back
			var b := o + f * (0.064 - g * 0.046) + w * sx * 0.008 * s; var B := bez(b, b + w * sx * 0.014 * s + f * 0.010, b + w * sx * 0.026 * s - f * 0.004, b + w * sx * (0.036 - g * 0.006) * s - f * 0.038, 12)
			k.tube(B, range(13).map(func(i: int) -> Array: var q := i / 12.0; return [0.0070 * s * pow(1.0 - q, 0.7) + 0.0001, 0.0032 * s * pow(1.0 - q, 0.7) + 0.0001]), BLADE, DAMASK, 8, {"up": t, "fixed_up": true})
		k.tube(range(13).map(func(i: int) -> Vector3: var u := 0.10 + 0.55 * i / 12.0; return o + f * (0.020 + 0.175 * u) + t * sx * 0.0060 * s * (1.0 - u * 0.85)), range(13).map(func(i: int) -> Array: return [0.0011 * (1.0 - i / 13.0) + 0.0002, 0.0007]), BRASS, -1, 6, {"up": t, "fixed_up": true})
	k.coil(o - f * 0.100, o - f * 0.050, 0.0108 * s, 0.0112 * s, 9.0, 0.0026, LINEN, {"up": w})

static func javelin(s: float) -> Mk:
	var k := Mk.new(); var F := -Z; var P := []
	for i in 61:
		var t := i / 60.0; var nd := 0.0
		for q: float in [0.10, 0.25, 0.62, 0.80]: nd += exp(-pow((t - q) / 0.006, 2.0))
		P.append([lerpf(-0.415, 0.840, t), 0.0100 + 0.0014 * sin(PI * t) + 0.0012 * nd])
	k.lathe(Vector3.ZERO, F, P, BAMBOO, WOOD, 24)
	barbed(k, Vector3(0, 0, -0.865), F, Y, s)
	# the grip: hide, laced crosswise, cord and a brass ring at each end
	k.lathe(Vector3.ZERO, F, [[-0.096, 0.0120], [-0.094, 0.0138], [0.094, 0.0138], [0.096, 0.0120]], LEATHER, HIDE, 28)
	for h: float in [1.0, -1.0]: k.coil(Z * 0.090, -Z * 0.090, 0.0134, 0.0134, 4.0, 0.0015, CORD_RED, {"hand": h})
	for e: float in [-0.102, 0.102]:
		k.lathe(Vector3.ZERO, F, [[e - 0.0065, 0.0112], [e - 0.005, 0.0142], [e + 0.005, 0.0142], [e + 0.0065, 0.0112]], BRASS, FRET, 28)
		var e2 := e * 1.22; k.coil(Vector3(0, 0, e2 - 0.012), Vector3(0, 0, e2 + 0.012), 0.0110, 0.0110, 5.0, 0.0021, LINEN)
	# painted rings, hunting charms (two teeth and a feather on a cord) where the shaft meets the head
	for q in [[0.560, 0.566, CORD_RED], [0.572, 0.592, INK], [0.598, 0.604, CORD_RED], [0.30, 0.306, CORD_RED], [0.312, 0.318, INK]]: k.lathe(Vector3.ZERO, F, [[q[0], 0.0105], [q[0] + 0.0005, 0.0124], [q[1] - 0.0005, 0.0124], [q[1], 0.0105]], q[2], -1, 22)
	for i in 2:
		var b := Vector3(0.011 * (1.0 if i else -1.0), -0.004, -0.770 + i * 0.010); var e := b + Vector3(0.006 * (1.0 if i else -1.0), -0.030 - i * 0.006, 0.006); k.tube(bez(b, b + Vector3(0, -0.010, 0), e + Y * 0.010, e, 8), [0.0009], LINEN, -1, 5)
		k.tube(bez(e, e + Vector3(0, -0.008, 0), e + Vector3(0, -0.014, -0.003), e + Vector3(0, -0.018, -0.009), 8), [0.0032, 0.0034, 0.0031, 0.0027, 0.0022, 0.0017, 0.0011, 0.0006, 0.0001], BONE, -1, 8)
	# three feathers and a turned butt
	for i in 3: var w := TAU * i / 3.0 + PI / 2; var d := Vector3(cos(w), sin(w), 0); k.vane(Vector3(0, 0, 0.400) + d * 0.0095, Vector3(0, 0, 0.262) + d * 0.0100, d, 0.034 * s, [Color8(140, 26, 20), 0.8, 0.0, 12.0] if i == 1 else PLUME, 0.6)
	for q in [[0.254, 0.264], [0.400, 0.412]]: k.coil(Z * (q[0] as float), Z * (q[1] as float), 0.0104, 0.0104, 3.0, 0.0020, CORD_RED)
	k.lathe(Vector3.ZERO, Z, [[0.412, 0.0105], [0.414, 0.0138], [0.420, 0.0142], [0.426, 0.0115], [0.440, 0.0125], [0.452, 0.0095], [0.468, 0.0025], [0.470, 0.0]], BRASS, SMALL, 28)
	return k

static func javelin_case() -> Mk:   # on his back: a hide tube, spare javelins with their heads up
	var k := Mk.new(); var o := Vector3(0, -0.16, 0)
	k.lathe(o, Y, [[0.0, 0.0], [0.003, 0.026], [0.012, 0.040], [0.040, 0.0435], [0.044, 0.0410]], BRASS, WAVES, 40); k.lathe(o, Y, [[0.042, 0.0410], [0.20, 0.0435], [0.335, 0.0470]], LEATHER, HIDE, 40)
	k.lathe(o, Y, [[0.330, 0.0465], [0.333, 0.0530], [0.340, 0.0560], [0.364, 0.0565], [0.370, 0.0540], [0.368, 0.0490], [0.350, 0.0480]], BRASS, HEMP, 44); k.lathe(o, Y, [[0.352, 0.0485], [0.351, 0.0]], SOOT, -1, 20, {"shade": 0.15})
	for h: float in [1.0, -1.0]: k.coil(o + Y * 0.055, o + Y * 0.320, 0.0420, 0.0465, 2.5, 0.0020, CORD_RED, {"hand": h})
	for i in 4:
		var w := TAU * i / 4.0 + 0.4; var b := o + Vector3(cos(w) * 0.027, 0.33, sin(w) * 0.027); var d := Vector3(cos(w) * 0.020, 1, sin(w) * 0.020).normalized(); var L := 0.615 - 0.045 * (i % 3)
		k.lathe(b, d, [[0.0, 0.0105], [L * 0.5, 0.0112], [L, 0.0105]], BAMBOO, WOOD, 14); barbed(k, b + d * (L + 0.02), d, Vector3(-sin(w), 0, cos(w)), 0.80); k.lathe(b, d, [[L * 0.62, 0.0110], [L * 0.63, 0.0126], [L * 0.66, 0.0126], [L * 0.67, 0.0110]], CORD_RED, CORD, 14)
	return k

# ------------------------------------------------------------------ sling and slingshot
static func pouch(hx: float, hy: float, hz: float) -> Mk:   # a cradle of hide, its seam stitched, cords knotted through eyelets; y looks to his hand
	var k := Mk.new()
	for s: float in [1.0, -1.0]:
		var P := []; var T := []
		for i in 17:
			var u := lerpf(-1, 1, i / 16.0); var w := pow(1.0 - pow(absf(u), 2.4), 0.62); var A := []; var B := []
			for j in 15: var v := lerpf(-1, 1, j / 14.0); A.append(Vector3(u * hx, -hy + 1.75 * hy * (pow(absf(v * w), 2.2) * 0.62 + pow(absf(u), 2.0) * 0.55) + (0.0 if s < 0.0 else hy * 0.14), v * w * hz)); B.append(Vector2(u * 0.14 + 0.3, 0.5 + 0.5 * v))
			P.append(A); T.append(B)
		k.sheet(P, T, LEATHER, HIDE, {"face": Y * s, "shade": 0.75 if s > 0.0 else 1.0})
	var rim := []
	for i in 49: var f := TAU * i / 48.0; var u := cos(f); var w := pow(maxf(0.0, 1.0 - pow(absf(u), 2.4)), 0.62); rim.append(Vector3(u * hx, -hy + 1.75 * hy * (pow(w, 2.2) * 0.62 + u * u * 0.55) + hy * 0.07, signf(sin(f)) * w * hz))
	k.tube(rim, [hy * 0.10], LINEN, ROPE, 6, {"loop": true, "up": Y})
	for s: float in [1.0, -1.0]: k.lathe(Vector3(s * hx * 0.84, hy * 0.05, 0), Y, [[-hy * 0.16, hy * 0.30], [0.0, hy * 0.36], [hy * 0.16, hy * 0.30], [hy * 0.16, hy * 0.16]], BRASS, -1, 16); k.ball(Vector3(s * hx * 0.96, hy * 0.30, 0), Vector3.ONE * hy * 0.24, LINEN, ROPE, {"n": 12})
	k.blossom(Vector3(0, -hy * 1.02, 0), -Y, minf(hx, hz) * 0.42, BRASS)
	return k

static func stone(r: float, seed_: int, seal := true) -> Mk:   # a river stone, a vein through it, a seal cut in red
	var k := Mk.new(); var ns := FastNoiseLite.new(); ns.seed = seed_; ns.frequency = 0.55; var P := []; var T := []; var n := 22
	for i in n / 2 + 1:
		var A := []; var B := []; var p := PI * i / (n / 2)
		for j in n + 1: var w := TAU * j / n; var d := Vector3(sin(p) * cos(w), cos(p), sin(p) * sin(w)); var e := 1.0 + 0.17 * ns.get_noise_3dv(d * 2.2) + 0.05 * ns.get_noise_3dv(d * 7.0); A.append(d * r * e * Vector3(1.0, 0.86, 1.06)); B.append(Vector2(j / float(n) * 0.4, i / (n / 2.0)))
		P.append(A); T.append(B)
	k.sheet(P, T, ROCK, HAMMERED, {"loop_j": true})
	if seal: k.tube(range(49).map(func(i: int) -> Vector3: var u := i / 48.0; var w := u * TAU * 1.6; var d := Vector3(cos(w) * (0.10 + 0.34 * u), 1.0, sin(w) * (0.10 + 0.34 * u)).normalized(); return d * r * (1.0 + 0.17 * ns.get_noise_3dv(d * 2.2) + 0.05 * ns.get_noise_3dv(d * 7.0)) * Vector3(1.0, 0.86, 1.06)), [[r * 0.035, r * 0.012]], CORD_RED, -1, 6)
	return k

static func loop_() -> Mk:   # the knot round his finger
	var k := Mk.new(); k.tube(range(25).map(func(j: int) -> Vector3: var w := TAU * j / 24.0; return Vector3(cos(w), sin(w), 0) * 0.0125), [0.0025], LINEN, ROPE, 7, {"loop": true, "up": Z}); k.ball(Vector3(0, -0.0135, 0), Vector3.ONE * 0.0036, LINEN, ROPE, {"n": 10}); return k

static func fork() -> Mk:   # cut from the crook of an old branch; first-person size
	var k := Mk.new()
	var H := []; var R := []
	for i in 17: var t := i / 16.0; H.append(Vector3(0.0012 * sin(t * 6.0), lerpf(-0.086, 0.022, t), 0.0015 * sin(t * 4.0))); R.append([0.0118 + 0.0016 * cos(t * 7.0) - 0.0010 * t, 0.0112 + 0.0012 * cos(t * 7.0)])
	k.tube(H, R, WALNUT, WOOD, 24, {"reps": 0.30})
	for sx: float in [1.0, -1.0]:
		var A := bez(Vector3(0, 0.006, 0), Vector3(sx * 0.014, 0.030, 0), Vector3(sx * 0.046, 0.040, 0), Vector3(sx * 0.043, 0.100, 0), 24)
		k.tube(A, range(25).map(func(i: int) -> Array: var t := i / 24.0; var q := 0.0112 - 0.0030 * t + 0.0010 * exp(-pow((t - 0.52) / 0.07, 2.0)); return [q, q]), WALNUT, WOOD, 20, {"reps": 0.28, "up": Z})
		var d: Vector3 = (A[24] - A[22]).normalized(); var c: Vector3 = A[24]
		k.lathe(c, d, [[-0.0225, 0.0078], [-0.0215, 0.0098], [-0.0170, 0.0100], [-0.0160, 0.0080]], BRASS, STUD, 24); k.coil(c - d * 0.0150, c - d * 0.0050, 0.0076, 0.0074, 5.0, 0.0011, CORD_RED, {"up": Z}); k.lathe(c, d, [[-0.0040, 0.0076], [-0.0028, 0.0100], [0.0015, 0.0104], [0.0050, 0.0086], [0.0074, 0.0044], [0.0080, 0.0]], BRASS, WAVES, 26)
	k.ball(Vector3(0, 0.014, 0), Vector3(0.0165, 0.0150, 0.0118), WALNUT, WOOD, {"n": 22})
	for s: float in [1.0, -1.0]: k.lathe(Vector3(0, 0.016, s * 0.0106), Z * s, [[0.0, 0.0092], [0.0018, 0.0092], [0.0026, 0.0082], [0.0026, 0.0]], BRASS, ROPE, 28); k.blossom(Vector3(0, 0.016, s * 0.0132), Z * s, 0.0072, GOLD, 0.3)
	# the handle: hide laced crosswise, a brass butt with a thong
	k.loft(range(9).map(func(i: int) -> Array: var t := i / 8.0; return [Vector3(0, lerpf(-0.072, -0.008, t), 0), X, Z, 0.0140 + 0.0008 * cos(t * 7.0), 0.0134 + 0.0008 * cos(t * 7.0), 2.2]), LEATHER, HIDE, 26, {"bh": 0.042})
	for h: float in [1.0, -1.0]: k.coil(Vector3(0, -0.070, 0), Vector3(0, -0.010, 0), 0.0138, 0.0136, 2.5, 0.0011, LINEN, {"up": Z, "hand": h})
	k.lathe(Vector3.ZERO, -Y, [[0.071, 0.0125], [0.072, 0.0150], [0.080, 0.0152], [0.087, 0.0120], [0.090, 0.0]], BRASS, SMALL, 28); k.lathe(Vector3.ZERO, Y, [[-0.0095, 0.0130], [-0.0085, 0.0152], [-0.0045, 0.0150], [-0.0035, 0.0118]], BRASS, ROPE, 28)
	return k

static func sack() -> Mk:   # a drawn pouch at his hip, its mouth gathered
	var k := Mk.new(); var P := []; var T := []; var O := [[-0.090, 0.0], [-0.088, 0.030], [-0.078, 0.056], [-0.050, 0.071], [-0.010, 0.073], [0.025, 0.062], [0.048, 0.049], [0.058, 0.046], [0.068, 0.052], [0.076, 0.060], [0.078, 0.060], [0.070, 0.050], [0.050, 0.042]]
	for i in O.size():
		var A := []; var B := []; var pl := smoothstep(-0.02, 0.058, O[i][0]) * 0.11
		for j in 57: var w := TAU * j / 56.0; var q: float = O[i][1] * (1.0 + pl * sin(w * 11.0) * 0.7); A.append(Vector3(cos(w) * q, O[i][0], sin(w) * q * 0.80)); B.append(Vector2(0.165 * absf(j / 28.0 - 1.0), i / float(O.size() - 1)))
		P.append(A); T.append(B)
	k.sheet(P, T, LEATHER, HIDE, {"loop_j": true})
	k.tube(range(41).map(func(j: int) -> Vector3: var w := TAU * j / 40.0; return Vector3(cos(w) * 0.0490, 0.056, sin(w) * 0.0395)), [0.0040], CORD_RED, ROPE, 8, {"loop": true, "up": Y})
	for s: float in [1.0, -1.0]: k.tube(bez(Vector3(-0.047, 0.056, s * 0.008), Vector3(-0.072, 0.050, s * 0.014), Vector3(-0.076, 0.020, s * 0.020), Vector3(-0.078, -0.012, s * 0.016), 12), [0.0026], CORD_RED, ROPE, 6); k.ball(Vector3(-0.078, -0.016, s * 0.016), Vector3.ONE * 0.0068, BRASS, SMALL, {"n": 12})
	k.blossom(Vector3(-0.0725, -0.030, 0), -X, 0.022, BRASS)
	return k

static func add(k: Mk, s: Mk, t: Transform3D) -> void:
	var a := k.V.size(); k.V.append_array(s.V); k.N.append_array(s.N); k.C.append_array(s.C); k.U.append_array(s.U); k.U2.append_array(s.U2); k.Q.append_array(s.Q)
	for q in s.I: k.I.append(q + a)
	k.move(t, a)

static func bag() -> Mk:   # with three stones in it
	var k := sack()
	for i in 3:
		add(k, stone(0.027, 5 + i, i == 1), Transform3D(Basis(Vector3(0.3, 1, 0.1).normalized(), i * 2.0), Vector3(0.022 * cos(i * 2.1), 0.072 + i * 0.006, 0.018 * sin(i * 2.1))))
	return k

# ------------------------------------------------------------------ the chistera
## in the hand's own frame: y along the basket, +z = its open side. L, D = how long it is and how far its end has come round; hw = half its width
static func chistera(L: float, D: float, hw: float, g: float) -> Mk:
	var k := Mk.new(); var p := func(t: float) -> Vector3: return Vector3(0, L * t, D * pow(t, 1.87))
	var fr := func(t: float) -> Array: var d: Vector3 = (p.call(minf(1.0, t + 0.01)) - p.call(maxf(0.0, t - 0.01))).normalized(); return [p.call(t), d, X.cross(d).normalized() * (1.0 if X.cross(d).z > 0.0 else -1.0)]
	var wd := func(t: float) -> float: return hw * (0.72 + 0.28 * sin(PI * pow(t, 0.8))) * (1.0 - 0.45 * smoothstep(0.86, 1.0, t))
	var dp := func(t: float) -> float: return hw * (0.62 - 0.12 * t) * (1.0 - 0.35 * smoothstep(0.90, 1.0, t))
	var q := func(t: float, a: float, off: float) -> Vector3: var f: Array = fr.call(t); var s := sin(a * PI * 0.5); var c := cos(a * PI * 0.5); return f[0] + X * (wd.call(t) + off) * s + f[2] * ((1.0 - pow(c, 0.9)) * dp.call(t) - off * c)
	var t0 := 0.10
	for s in 2:   # wicker inside and out
		var P := []; var T := []
		for i in 49: var t := lerpf(t0, 1.0, i / 48.0); P.append(range(25).map(func(j: int) -> Vector3: return q.call(t, lerpf(-1, 1, j / 24.0), 0.0 if s == 0 else 0.0042 * g))); T.append(range(25).map(func(j: int) -> Vector2: return Vector2(t * L / (8.0 * hw * 1.9) * 2.0, fposmod(j / 24.0 * 0.998, 1.0))))
		k.sheet(P, T, [Color8(158, 112, 52), 0.55, 0.0, 12.0], WEAVE, {"face": fr.call(0.4)[2] * (1.0 if s == 0 else -1.0), "shade": range(49).map(func(i: int) -> float: return lerpf(0.55, 1.0, smoothstep(0.0, 0.3, i / 48.0)) if s == 0 else 1.0)})
	for i in 15:   # the chestnut ribs that carry it, outside
		var t := lerpf(t0 + 0.02, 0.97, i / 14.0); k.tube(range(17).map(func(j: int) -> Vector3: return q.call(t, lerpf(-1.0, 1.0, j / 16.0), 0.0058 * g)), [[0.0034 * g, 0.0019 * g]], WALNUT, WOOD, 7, {"reps": 0.25})
	for sx: float in [1.0, -1.0]:   # rims of bent wood, lashed to the wicker
		var A := range(41).map(func(i: int) -> Vector3: return q.call(lerpf(t0, 1.0, i / 40.0), sx, 0.0022 * g)); k.tube(A, range(41).map(func(i: int) -> Array: return [0.0054 * g * (1.0 - 0.35 * i / 40.0), 0.0062 * g * (1.0 - 0.35 * i / 40.0)]), WALNUT, WOOD, 12, {"reps": 0.9})
		for i in 13: var a: Vector3 = A[2 + i * 3]; var d: Vector3 = (A[3 + i * 3] - a).normalized(); k.coil(a - d * 0.004 * g, a + d * 0.004 * g, 0.0060 * g, 0.0060 * g, 2.5, 0.0011 * g, CORD_RED if i % 3 == 0 else LINEN, {"up": X})
	k.tube(range(13).map(func(i: int) -> Vector3: return q.call(1.0, lerpf(-1, 1, i / 12.0), 0.0022 * g)), [0.0042 * g], BRASS, ROPE, 9)   # a brass lip
	for sx: float in [1.0, -1.0]: k.ball(q.call(1.0, sx, 0.0022 * g), Vector3.ONE * 0.0066 * g, BRASS, SMALL, {"n": 12})
	# the glove: hide sewn to its foot, two straps with buckles
	var R := []
	for i in 13: var t := lerpf(-0.14, 0.26, i / 12.0); var f: Array = fr.call(maxf(t, 0.0)); var c: Vector3 = (f[0] if t >= 0.0 else Vector3(0, L * t, 0)) - f[2] * (0.016 * g - 0.010 * g * smoothstep(0.1, 0.26, t)); var w := smoothstep(0.26, 0.15, t); R.append([c, X, f[2], lerpf(hw * 0.62, hw * 0.72, smoothstep(-0.14, 0.15, t)), lerpf(0.005 * g, 0.021 * g, w), 2.8])
	k.loft(R, LEATHER, HIDE, 36, {"bh": hw * 1.5})
	for t: float in [-0.085, 0.045, 0.150]:
		var f: Array = fr.call(maxf(t, 0.0)); var c: Vector3 = (f[0] if t >= 0.0 else Vector3(0, L * t, 0)) - f[2] * 0.014 * g; var w := hw * lerpf(0.66, 0.74, smoothstep(-0.14, 0.15, t))
		k.loft([[c - f[1] * 0.009 * g, X, f[2], w, 0.0215 * g, 2.8], [c - f[1] * 0.008 * g, X, f[2], w + 0.0022 * g, 0.0238 * g, 2.8], [c + f[1] * 0.008 * g, X, f[2], w + 0.0022 * g, 0.0238 * g, 2.8], [c + f[1] * 0.009 * g, X, f[2], w, 0.0215 * g, 2.8]], [Color8(54, 28, 20), 0.6, 0.0, 12.0], HIDE, 36, {"bh": 0.016 * g})
		var b: Vector3 = c - f[2] * 0.0248 * g; for e: float in [1.0, -1.0]: k.tube([b + X * 0.010 * g + f[1] * 0.0092 * g * e, b - X * 0.010 * g + f[1] * 0.0092 * g * e], [0.0017 * g], BRASS, -1, 7); k.tube([b + X * 0.010 * g * e + f[1] * 0.0092 * g, b + X * 0.010 * g * e - f[1] * 0.0092 * g], [0.0017 * g], BRASS, -1, 7)
		k.tube([b - f[1] * 0.0090 * g, b + f[1] * 0.0086 * g - f[2] * 0.0015 * g], [0.0012 * g], BRIGHT, -1, 6)
	k.blossom((fr.call(0.10)[0] as Vector3) - fr.call(0.10)[2] * 0.0365 * g, -fr.call(0.10)[2], 0.011 * g, BRASS)
	return k

static func iron_ball(r: float) -> Mk:
	var k := Mk.new(); k.ball(Vector3.ZERO, Vector3.ONE * r, IRON, HAMMERED, {"n": 32})
	for d: Vector3 in [Vector3(0.2, 1, 0.1).normalized(), Vector3(1, -0.15, 0.2).normalized()]: k.lathe(Vector3.ZERO, d, [[-r * 0.13, r * 0.985], [-r * 0.11, r * 1.035], [r * 0.11, r * 1.035], [r * 0.13, r * 0.985]], BRASS, FRET, 40)
	for s: float in [1.0, -1.0]: k.screw(Vector3(0.0, 0.1, s).normalized() * r, Vector3(0.0, 0.1, s), r * 0.16, BRASS)
	return k

func _init() -> void:
	var g := 1.42   # third person: stouter, as V6.2's
	save("bow_grip", bow_grip(0.100, 0.0172, 0.0205)); save("bow_up", limb(Vector3(0, 0.44, 0.06), 1, 1)); save("bow_lo", limb(Vector3(0, 0.44, 0.06), -1, 1)); save("bow_arrow", arrow(0.52, 1.0)); save("bow_string", string(0.0017))
	save("bow3_grip", bow_grip(0.086, 0.0236, 0.0285)); save("bow3_up", limb(Vector3(0, 0.56, 0.14), 1, g)); save("bow3_lo", limb(Vector3(0, 0.52, 0.14), -1, g)); save("bow3_arrow", arrow(0.64, g)); save("bow3_string", string(0.0034)); save("quiver", quiver())
	put("fpv/w_bow", {"Mesh": "bow_grip", "Mesh2": "bow_up", "Mesh3": "bow_lo", "Mesh4": "bow_arrow", "Mesh5": "bow_arrow", "strA": "bow_string", "strB": "bow_string"})
	put("tpa/bow", {"Mesh": "bow3_grip", "Mesh2": "bow3_up", "Mesh3": "bow3_lo", "arrow": "bow3_arrow", "arrow2": "bow3_arrow", "strA": "bow3_string", "strB": "bow3_string", "Mesh4": "quiver"})
	put("weapons/r_bow_0", {"Mesh": "bow3_grip", "Mesh2": "bow3_up", "Mesh3": "bow3_lo", "Mesh4": "bow3_string", "Mesh5": "bow3_string", "Mesh6": "bow3_arrow", "Mesh7": "bow3_arrow"})
	save("javelin", javelin(1.0)); save("javelin3", javelin(1.35)); save("javelin_case", javelin_case())
	put("fpv/w_javelin", {"Mesh": "javelin"}); put("weapons/r_spear_0", {"Mesh": "javelin3"}); put("tpa/javelin", {"Mesh": "javelin_case"})
	save("sling_pouch", pouch(0.028, 0.015, 0.036)); save("sling_pouch3", pouch(0.055, 0.025, 0.060)); save("sling_stone", stone(0.0205, 3)); save("sling_stone3", stone(0.039, 3)); save("sling_loop", loop_()); save("sling_cord", cord(0.0021, LINEN)); save("sling_cord3", cord(0.0054, LINEN)); save("stone_bag", bag())
	put("fpv/w_sling", {"pouch": "sling_pouch", "stone": "sling_stone", "loop": "sling_loop", "cA": "sling_cord", "cB": "sling_cord"})
	put("tpa/sling", {"cA": "sling_cord3", "cB": "sling_cord3", "pouch": "sling_pouch3", "stone": "sling_stone3", "Mesh": "stone_bag"}); put("weapons/r_sling_0", {"Mesh": "sling_cord3", "Mesh2": "sling_cord3", "Mesh3": "sling_pouch3", "Mesh4": "sling_stone3"})
	var f3 := fork(); f3.move(Transform3D(Basis.from_scale(Vector3(1.60, 1.70, 1.65)), Vector3.ZERO))
	save("shot_fork", fork()); save("shot_fork3", f3); save("shot_band", cord(0.0021, [Color8(168, 96, 54), 0.6, 0.0, 12.0])); save("shot_band3", cord(0.0060, [Color8(168, 96, 54), 0.6, 0.0, 12.0])); save("shot_pouch", pouch(0.022, 0.0095, 0.012)); save("shot_pouch3", pouch(0.052, 0.021, 0.034)); save("shot_stone", stone(0.0115, 4, false)); save("shot_stone3", stone(0.034, 4))
	put("fpv/w_slingshot", {"Mesh": "shot_fork", "bA": "shot_band", "bB": "shot_band", "pouch": "shot_pouch", "stone": "shot_stone"})
	put("tpa/slingshot", {"Mesh": "shot_fork3", "bA": "shot_band3", "bB": "shot_band3", "pouch": "shot_pouch3", "stone": "shot_stone3", "Mesh2": "stone_bag"})
	var c3 := chistera(0.845, 0.245, 0.066, 1.35); var c1 := chistera(0.470, 0.062, 0.055, 1.0)
	c1.move(Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0.004, 0, -0.012)))   # his hand's frame in first person: -z along it, open towards -x
	save("chistera", c1); save("chistera3", c3); save("chi_ball", iron_ball(0.031)); save("chi_ball3", iron_ball(0.040))
	put("fpv/w_chistera", {"Mesh": "chistera", "ball": "chi_ball", "ball2": "chi_ball"}); var b3: Mk = iron_ball(0.040); b3.move(Transform3D(Basis(), Vector3(0, 0.684, 0.204))); save("chi_ball3", b3); put("weapons/r_sling_2", {"Mesh": "chistera3", "Mesh2": "chi_ball3"})
	quit()
