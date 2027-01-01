class_name CapHam
extends RefCounted
## The hammer's blows (Jan 1, Noah: "make the swing to kick animation cooler and make it all smoother"): one unbroken motion, each blow's
## follow-through the coil of the next. sweep: right to left across him out of a deep coil. gyre: the weight carries on and takes him all the way
## round, the head climbing as it goes, until it stands over his shoulder. fall: off the ground with it, and down. Then the vault
## (Captain hamKick, vault() below): the slam's own momentum throws him head over heels across the planted hammer, he comes out of the
## somersault with both boots, lands beyond it, and tears it out of the ground behind him: that is the next sweep's coil (sweepR).
## Keys and baking are CapAxe's: [t, hand, head, body, (edge)]; he faces +Z, his right is -X, spYaw > 0 = wound to his right.

@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")
@warning_ignore("shadowed_global_identifier") const CapAxe := preload("res://scripts/captain/cap_axe.gd")

const LF := { lt = 0.46, lk = 0.55, rt = -0.44, rk = 0.5, la = 0.15, ra = 0.15 }
const RF := { lt = -0.46, lk = 0.5, rt = 0.5, rk = 0.58, la = 0.15, ra = 0.15 }
const LOW := { lt = -0.68, lk = 0.9, rt = 0.7, rk = 1.04, la = 0.17, ra = 0.17 }
const TUCK := { lt = 0.8, lk = 1.4, rt = 0.25, rk = 1.2, la = 0.12, ra = 0.12 }

static var _made := {}

## n = the place in the chain (0, 1, 2); torn = he comes out of the vault, the hammer already behind him
static func next(n: int, torn: bool) -> Dictionary: return blow("sweepR" if torn else ["sweep", "gyre", "fall"][n % 3])

static func blow(id: String) -> Dictionary:
	if _made.is_empty(): _build()
	return _made[id]

static func _build() -> void:
	var M := func(id: String, o: Dictionary, K: Array) -> void: _made[id] = CapAxe.make(id, o, K, "hammer")
	for v in [["sweep", 0.14], ["sweepR", 0.05]]:
		M.call(v[0], { a = v[1], r = 0.3, dmg = 1.75, step = 1.5, hit = [0.04, 0.19], wide = 1, heavy = 1, fling = { d = 4.2, h = 1.5 } }, [
			[0.0, [-0.36, 1.0, -0.1], [-0.68, -0.1, -0.72], [LF, { spYaw = 1.15, hipYaw = 0.5, spPitch = 0.2, spRoll = 0.1, hipY = -0.3 }]],
			[0.05, [-0.32, 0.98, 0.16], [-0.97, -0.12, 0.1], [LF, { spYaw = 0.85, hipYaw = 0.4, spPitch = 0.26, spRoll = 0.06, hipY = -0.3 }]],
			[0.085, [-0.12, 1.0, 0.46], [-0.4, -0.08, 0.91], [LF, { spYaw = 0.25, hipYaw = 0.1, spPitch = 0.28, hipY = -0.27 }]],
			[0.115, [0.06, 1.05, 0.5], [0.35, 0.0, 0.94], [RF, { spYaw = -0.3, hipYaw = -0.12, spPitch = 0.22, spRoll = -0.05, hipY = -0.22 }]],
			[0.155, [0.26, 1.1, 0.28], [0.95, 0.08, 0.3], [RF, { spYaw = -0.85, hipYaw = -0.36, spPitch = 0.14, spRoll = -0.06, hipY = -0.2 }]],
			[0.26, [0.34, 1.04, -0.04], [0.72, -0.06, -0.69], [RF, { spYaw = -1.15, hipYaw = -0.48, spPitch = 0.18, spRoll = -0.02, hipY = -0.26 }]]])
	M.call("gyre", { a = 0.05, r = 0.34, dmg = 2.45, step = 1.6, hit = [0.02, 0.36], turn = -TAU, wide = 1, heavy = 1, heave = 0.5, fling = { d = 4.8, h = 1.8 } }, [
		[0.0, [0.34, 1.02, -0.06], [0.7, -0.08, -0.71], [RF, { spYaw = -1.15, hipYaw = -0.5, spPitch = 0.2, spRoll = -0.04, hipY = -0.3 }]],
		[0.06, [0.24, 1.04, 0.3], [0.68, -0.08, 0.73], [RF, { spYaw = -0.7, hipYaw = -0.35, spPitch = 0.2, spRoll = -0.1, hipY = -0.28 }], [-1.0, 0.0, 0.6]],
		[0.12, [0.08, 1.08, 0.5], [0.24, -0.02, 0.97], [RF, { spYaw = -0.3, hipYaw = -0.2, spPitch = 0.12, spRoll = -0.14, hipY = -0.22 }], [-1.0, 0.0, 0.25]],
		[0.25, [0.04, 1.18, 0.52], [0.08, 0.16, 0.98], [RF, { spYaw = -0.12, hipYaw = -0.1, spPitch = 0.02, spRoll = -0.1, hipY = -0.16 }], [-1.0, 0.05, 0.1]],
		[0.32, [-0.08, 1.38, 0.44], [-0.24, 0.56, 0.79], [LF, { spYaw = 0.25, hipYaw = 0.1, spPitch = -0.06, spRoll = -0.04, hipY = -0.1 }], [-0.97, 0.15, 0.1]],
		[0.37, [-0.16, 1.62, 0.18], [-0.34, 0.94, 0.05], [LF, { spYaw = 0.45, hipYaw = 0.2, spPitch = -0.16, spRoll = -0.04, hipY = -0.08, headPitch = -0.1 }], [-0.93, -0.28, 0.3]],
		[0.43, [-0.14, 1.74, -0.02], [-0.22, 0.6, -0.77], [LF, { spYaw = 0.4, hipYaw = 0.18, spPitch = -0.28, hipY = -0.18, lt = 0.5, lk = 0.8, rt = -0.1, rk = 0.75 }], [0.0, 0.8, 0.6]]])
	M.call("fall", { a = 0.04, r = 0.3, dmg = 3.1, step = 1.7, hit = [0.1, 0.205], heavy = 1, heave = 0.8, slam = 1, kick = 1, fling = { d = 2.4, h = 2.4 } }, [
		[0.0, [-0.12, 1.76, -0.04], [-0.18, 0.52, -0.84], [LF, { spYaw = 0.3, hipYaw = 0.12, spPitch = -0.3, hipY = -0.1, bdUp = 0.06, lk = 0.8, rk = 0.8 }], [0.0, 0.85, 0.53]],
		[0.07, [-0.03, 1.9, -0.1], [-0.02, 0.2, -0.98], [TUCK, { spPitch = -0.5, hipY = 0.04, bdUp = 0.44, headPitch = 0.14 }], [0.0, 0.98, 0.2]],
		[0.115, [0.0, 1.88, 0.14], [0.0, 0.96, -0.1], [TUCK, { spPitch = -0.24, hipY = 0.0, bdUp = 0.5, lk = 1.2, rk = 1.0 }], [0.0, 0.1, 1.0]],
		[0.15, [0.0, 1.52, 0.5], [0.0, 0.5, 0.87], [LF, { spPitch = 0.24, hipY = -0.14, bdUp = 0.28 }], [0.0, -0.87, 0.5]],
		[0.18, [0.0, 1.0, 0.6], [0.0, -0.16, 0.99], [LOW, { spPitch = 0.58, hipY = -0.3, bdUp = 0.05 }], [0.0, -0.99, -0.16]],
		[0.2, [0.0, 0.76, 0.56], [0.0, -0.4, 0.92], [LOW, { spPitch = 0.72, hipY = -0.4, bdUp = 0.0, headPitch = -0.2 }], [0.0, -0.92, -0.4]],
		[0.24, [0.0, 0.74, 0.56], [0.0, -0.42, 0.91], [LOW, { spPitch = 0.74, hipY = -0.41, bdUp = 0.0, headPitch = -0.2 }], [0.0, -0.91, -0.42]]])

# ------------------------------------------------------------------ the vault
const VAULT := 0.6                # s, slam to landing
const BOOTS := [0.34, 0.52]       # s: when his boots strike
const TEAR := 0.45                # s: the hammer comes out of the ground
## flip = his turn about the hips (TAU = once over), up = m off the ground, arm = how near the left hand still holds on (1, 0)
const KV := [
	{ t = 0.0, flip = 0.0, up = 0.0, hipY = -0.41, spPitch = 0.74, lt = -0.68, lk = 0.9, rt = 0.7, rk = 1.04, headPitch = -0.2 },
	{ t = 0.07, flip = 0.3, up = 0.14, hipY = -0.3, spPitch = 0.66, lt = -0.6, lk = 0.5, rt = 0.45, rk = 0.75, lf = 0.5, rf = 0.3, headPitch = 0.0 },
	{ t = 0.17, flip = 1.55, up = 0.95, hipY = 0.0, spPitch = 0.34, lt = -0.3, lk = 0.45, rt = 0.35, rk = 0.75, lf = 0.6, rf = 0.6, headPitch = 0.2 },
	{ t = 0.27, flip = 3.35, up = 1.4, hipY = 0.0, spPitch = 0.4, lt = 1.0, lk = 1.35, rt = 1.3, rk = 1.6, lf = 0.4, rf = 0.4, headPitch = 0.3 },
	{ t = 0.34, flip = 4.55, up = 1.15, hipY = 0.0, spPitch = 0.42, lt = 1.5, lk = 1.5, rt = 1.55, rk = 1.55, headPitch = 0.45 },
	{ t = 0.395, flip = 5.1, up = 0.88, hipY = 0.0, spPitch = 0.14, lt = 0.18, lk = 0.02, rt = 0.06, rk = 0.05, lf = -0.35, rf = -0.35, headPitch = 0.5 },
	{ t = 0.46, flip = 5.28, up = 0.6, hipY = 0.0, spPitch = 0.12, lt = 0.2, lk = 0.03, rt = 0.05, rk = 0.08, lf = -0.3, rf = -0.3, headPitch = 0.45 },
	{ t = 0.54, flip = 5.95, up = 0.16, hipY = -0.12, spPitch = 0.3, spYaw = 0.5, hipYaw = 0.2, lt = 0.5, lk = 0.65, rt = -0.25, rk = 0.5, headPitch = 0.1 },
	{ t = 0.6, flip = TAU, up = 0.0, hipY = -0.3, spPitch = 0.28, spYaw = 1.05, hipYaw = 0.45, spRoll = 0.08, lt = 0.46, lk = 0.6, rt = -0.44, rk = 0.55 }]

## a number through the keys without a stop at any of them, and never past one that turns it round
static func track(k: String, t: float) -> float:
	var i := 0; var n := KV.size()
	while i < n - 2 and t > KV[i + 1].t: i += 1
	var a: Dictionary = KV[i]; var b: Dictionary = KV[i + 1]
	var h: float = b.t - a.t; var pa: float = a.get(k, 0.0); var pb: float = b.get(k, 0.0); var d := (pb - pa) / h
	var m0 := 0.0; var m1 := 0.0
	if i > 0: m0 = _slope((pa - float(KV[i - 1].get(k, 0.0))) / (a.t - KV[i - 1].t), d)
	if i < n - 2: m1 = _slope(d, (float(KV[i + 2].get(k, 0.0)) - pb) / (KV[i + 2].t - b.t))
	var u := clampf((t - a.t) / h, 0.0, 1.0); var u2 := u * u; var u3 := u2 * u
	return pa * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * h * (u3 - 2.0 * u2 + u) + pb * (3.0 * u2 - 2.0 * u3) + m1 * h * (u3 - u2)
static func _slope(a: float, b: float) -> float: return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0

## how far along his way he is, 0..1: the slam's run carries straight on, most of it in the air
static func run(t: float) -> float:
	var u := clampf(t / (VAULT * 0.94), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u) * 0.75 + u * 0.25

## his pose t s into the vault. head = the planted hammer's head from where he stands, in his own space (g); tip = the head's middle along the haft; scl = his size
static func vault(start: CapPose, t: float, head: Vector3, tip: float, scl: float, out: CapPose) -> CapPose:
	out.copy_from(start)
	for k in ["hipY", "spYaw", "hipYaw", "spPitch", "spRoll", "lt", "lk", "rt", "rk", "lf", "rf", "headPitch"]: out.set(k, track(k, t))
	out.la = 0.12; out.ra = 0.12; out.hipPitch = 0.0
	var flip := track("flip", t); var up := track("up", t)
	out.bdP = wrapf(flip, -PI, PI); out.bdUp = up; out.bdW = 1.0
	out.L = 1.0 if t < 0.3 else 0.0
	out.free = Vector3(0.5, 1.3, 0.15).lerp(Vector3(0.36, 1.05, 0.3), smoothstep(0.46, 0.6, t))
	# the hand: out ahead of his shoulder, wherever the somersault has taken that; the haft runs from the head through it
	var c := Basis(Vector3.RIGHT, flip); var hips := Vector3(0, 0.96 + out.hipY + up / scl, 0)
	var hand := hips + c * (Vector3(-0.06, 0.06, 0) + Basis(Vector3.RIGHT, out.spPitch) * Vector3(0, 0.58, 0.4))
	hand = start.h.lerp(hand, smoothstep(0.0, 0.14, t))
	var b := head - hand; var s := clampf(b.length(), 0.3, tip + 0.12); b = b.normalized()
	var q := CapPose.quat(b, start.q * Vector3.BACK)
	q = start.q.slerp(q, smoothstep(0.0, 0.05, t))
	out.h = head - q * Vector3(0, tip, 0); out.gr = tip - s; out.gl = out.gr - 0.18
	if t < 0.05: out.h = start.h.lerp(out.h, t / 0.05)
	# and out of the ground: dragged round behind him into the next sweep's coil
	var tear := smoothstep(TEAR - 0.03, VAULT, t)
	if tear > 0.0:
		var to := blow("sweepR").from as CapPose
		out.h = out.h.lerp(to.h, tear); out.q = out.q.slerp(to.q, tear); out.gr *= 1.0 - tear; out.gl = 0.0
	return out
