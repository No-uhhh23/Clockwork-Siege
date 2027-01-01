class_name CapPose
extends RefCounted
## A captain pose (V6.2 capPose, game.js 39082): the hilt position + weapon orientation in character space plus the body's angles.
## Character space: he faces +Z, his right hand side is -X. h = where the right hand closes on the grip, q = the weapon's turn
## (+Y up the blade, +Z the edge), qL / free = the left hand's weapon turn / where it reaches. L < 0.5 = the left hand lets go.

const KEYS := ["hipY", "hipYaw", "hipPitch", "spYaw", "spPitch", "spRoll", "lt", "lk", "rt", "rk", "la", "ra", "L", "headPitch",
	"gl", "gr", "lf", "rf", "bdP", "bdR", "bdUp", "bdW", "hipX", "hipZ", "hipRoll"]
## the body keys Captain.smooth_body eases (CAP_SMOOTH; the chest and head are on CapBody's spring)
const SMOOTH := ["hipY", "hipYaw", "hipPitch", "lt", "lk", "rt", "rk", "la", "ra", "lf", "rf"]

var h := Vector3(0, 1.08, 0.34)
var q := Quaternion.IDENTITY
var qL := Quaternion.IDENTITY
var free := Vector3(0.3, 0.92, 0.05)
var hipY := 0.0
var hipYaw := 0.0
var hipPitch := 0.0
var spYaw := 0.0
var spPitch := 0.0
var spRoll := 0.0
var lt := 0.0
var lk := 0.0
var rt := 0.0
var rk := 0.0
var la := 0.0
var ra := 0.0
var L := 1.0
var headPitch := 0.0
var gl := 0.0
var gr := 0.0   # the right hand slid this far up the haft (the hammer's vault)
var lf := 0.0
var rf := 0.0
var bdP := 0.0
var bdR := 0.0
var bdUp := 0.0
var bdW := 0.0
## the hips aside, ahead and tipped (CapBody writes them; no exported pose has them)
var hipX := 0.0
var hipZ := 0.0
var hipRoll := 0.0

## capQuat: a turn whose +Y runs along b and whose +Z faces e (made square to b)
static func quat(b: Vector3, e: Vector3) -> Quaternion:
	var Y := b.normalized()
	var Z := e - Y * e.dot(Y)
	if Z.length_squared() < 1e-6:
		Z = Vector3(0, 0, 1) - Y * Y.z
	Z = Z.normalized()
	var X := Y.cross(Z).normalized()
	return Basis(X, Y, Z).get_rotation_quaternion()

## From V6.2's exported JSON (data/cp.json, the from/to of data/moves.json): {h, q:{_x.._w}, free, qL, hipY, ...}
static func from_json(d: Dictionary) -> CapPose:
	var p := CapPose.new()
	if d.has("h"): p.h = _v3(d.h)
	if d.has("q"): p.q = _qt(d.q)
	p.qL = _qt(d.qL) if d.has("qL") else Quaternion(p.q.x, -p.q.y, -p.q.z, p.q.w)
	if d.has("free"): p.free = _v3(d.free)
	for k in KEYS:
		if d.has(k) and d[k] != null: p.set(k, float(d[k]))
	return p

## Like V6.2's capPose({...}) from b / e vectors (used for poses built at runtime: the flurry pool)
static func make(o: Dictionary = {}) -> CapPose:
	var p := CapPose.new()
	p.h = _v3(o.get("h", [0, 1.08, 0.34]))
	p.q = quat(_v3(o.get("b", [0, 0.62, 0.78])), _v3(o.get("e", [0, -0.78, 0.62])))
	p.free = _v3(o.get("free", [0.3, 0.92, 0.05]))
	p.qL = quat(_v3(o.bL), _v3(o.eL)) if o.has("bL") else Quaternion(p.q.x, -p.q.y, -p.q.z, p.q.w)
	for k in KEYS:
		if o.has(k): p.set(k, float(o[k]))
	return p

func copy_from(s: CapPose) -> CapPose:
	h = s.h; q = s.q; qL = s.qL; free = s.free
	hipY = s.hipY; hipYaw = s.hipYaw; hipPitch = s.hipPitch; spYaw = s.spYaw; spPitch = s.spPitch; spRoll = s.spRoll
	lt = s.lt; lk = s.lk; rt = s.rt; rk = s.rk; la = s.la; ra = s.ra; L = s.L; headPitch = s.headPitch; gl = s.gl; gr = s.gr
	lf = s.lf; rf = s.rf; bdP = s.bdP; bdR = s.bdR; bdUp = s.bdUp; bdW = s.bdW
	hipX = s.hipX; hipZ = s.hipZ; hipRoll = s.hipRoll
	return self

func duplicate_pose() -> CapPose:
	return CapPose.new().copy_from(self)

## capPoseLerp(this, a, b, t)
func lerp_from(a: CapPose, b: CapPose, t: float) -> CapPose:
	h = a.h.lerp(b.h, t); q = a.q.slerp(b.q, t); qL = a.qL.slerp(b.qL, t); free = a.free.lerp(b.free, t)
	hipY = lerpf(a.hipY, b.hipY, t); hipYaw = lerpf(a.hipYaw, b.hipYaw, t); hipPitch = lerpf(a.hipPitch, b.hipPitch, t)
	spYaw = lerpf(a.spYaw, b.spYaw, t); spPitch = lerpf(a.spPitch, b.spPitch, t); spRoll = lerpf(a.spRoll, b.spRoll, t)
	lt = lerpf(a.lt, b.lt, t); lk = lerpf(a.lk, b.lk, t); rt = lerpf(a.rt, b.rt, t); rk = lerpf(a.rk, b.rk, t)
	la = lerpf(a.la, b.la, t); ra = lerpf(a.ra, b.ra, t); L = lerpf(a.L, b.L, t); headPitch = lerpf(a.headPitch, b.headPitch, t)
	gl = lerpf(a.gl, b.gl, t); gr = lerpf(a.gr, b.gr, t); lf = lerpf(a.lf, b.lf, t); rf = lerpf(a.rf, b.rf, t)
	bdP = lerpf(a.bdP, b.bdP, t); bdR = lerpf(a.bdR, b.bdR, t); bdUp = lerpf(a.bdUp, b.bdUp, t); bdW = lerpf(a.bdW, b.bdW, t)
	hipX = lerpf(a.hipX, b.hipX, t); hipZ = lerpf(a.hipZ, b.hipZ, t); hipRoll = lerpf(a.hipRoll, b.hipRoll, t)
	return self

static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

static func _qt(d) -> Quaternion:
	if d is Dictionary:
		return Quaternion(float(d._x), float(d._y), float(d._z), float(d._w)).normalized()
	return Quaternion(float(d[0]), float(d[1]), float(d[2]), float(d[3])).normalized()
