class_name CapCloth
extends RefCounted
## What hangs off the captain swings on springs (V6.2 Captain.clothStep / sodeStep / hangStep / skirtStep, batches 39-46):
## the cape streams back as he runs, lifts as he falls and swings out on a turn; the shoulder plates (sode) rock with his speed
## changes and lift as he falls; the scabbard's end kicks up and lags his turns, the back banner leans and whips; the tassets
## (skirt plates) are pushed by the thigh on their side. Bones of the exported look (sodes.N, hangs.scab /
## hangs.ban, skirt.N.piv); this sets them after CapRig.apply.

const CLOTH := { k = 38.0, d = 7.0, run = 0.05, lift = 0.045, turn = 0.12, max = 0.75 }
const SODE_SPR := { k = 70.0, d = 8.0, acc = 0.016, fall = 0.035, max = 0.42 }
const HANG_SPR := { sk = 95.0, sd = 8.0, sm = 0.5, sRun = 0.014, sStep = 0.07, sFall = 0.03, sAcc = 0.005, sTurn = 0.05,
	bk = 70.0, bd = 5.5, bm = 0.28, bRun = 0.009, bAcc = 0.004, bFall = 0.008, bTurn = 0.022 }
const SKIRT_SPR := { k = 150.0, d = 11.0, lead = 0.85, trail = 0.18, side = 0.45, max = 1.1 }

var C
var cl := { x = 0.0, z = 0.0, vx = 0.0, vz = 0.0, yaw = 0.0 }
var so := { a = 0.0, av = 0.0, b = 0.0, bv = 0.0, fs = 0.0 }
var hg := { sx = 0.0, svx = 0.0, sy = 0.0, svy = 0.0, bx = 0.0, bvx = 0.0, bz = 0.0, bvz = 0.0, yaw = 0.0, fs = 0.0 }
var sk := []   # per tasset {x, v, side, front}
var _rig = null
var cape: Node3D
var cape_rest := Transform3D()

func _init(captain) -> void:
	C = captain
	cl.yaw = C.yaw; hg.yaw = C.yaw

func _fs() -> float: return C.mvx * sin(C.yaw) + C.mvz * cos(C.yaw)

## the springs, per frame before the pose (V6.2 calls them at the top of Captain.pose)
func step(dt: float) -> void:
	if not (dt > 0.0): return
	var fs := _fs()
	# the cape
	var yr: float = angle_difference(cl.yaw, C.yaw) / dt
	cl.yaw = C.yaw
	var tx: float = clampf(CLOTH.run * maxf(0.0, fs) + CLOTH.lift * maxf(0.0, -C.vy) * (1.0 if C.air else 0.0) - 0.02 * maxf(0.0, C.vy), -0.15, CLOTH.max)
	var tz := clampf(-CLOTH.turn * yr, -0.4, 0.4)
	cl.vx += ((tx - cl.x) * CLOTH.k - cl.vx * CLOTH.d) * dt; cl.x += cl.vx * dt
	cl.vz += ((tz - cl.z) * CLOTH.k * 0.8 - cl.vz * CLOTH.d) * dt; cl.z += cl.vz * dt
	# the shoulder plates
	var af: float = (fs - so.fs) / dt
	so.fs = fs
	var ta := clampf(SODE_SPR.acc * af, -SODE_SPR.max, SODE_SPR.max)
	var tb := clampf(SODE_SPR.fall * maxf(0.0, -C.vy) * (1.0 if C.air else 0.0), 0.0, SODE_SPR.max)
	so.av += ((ta - so.a) * SODE_SPR.k - so.av * SODE_SPR.d) * dt; so.a = clampf(so.a + so.av * dt, -SODE_SPR.max, SODE_SPR.max)
	so.bv += ((tb - so.b) * SODE_SPR.k - so.bv * SODE_SPR.d) * dt; so.b = clampf(so.b + so.bv * dt, -0.15, SODE_SPR.max)
	# the scabbard and the banner
	var hdt := minf(dt, 0.05)
	var K := HANG_SPR
	var haf: float = clampf((fs - hg.fs) / hdt, -60.0, 60.0)
	hg.fs = fs
	var hyr: float = clampf(angle_difference(hg.yaw, C.yaw) / hdt, -14.0, 14.0)
	hg.yaw = C.yaw
	var fall: float = clampf(-C.vy, -8.0, 14.0) if C.air else 0.0
	var stp: float = absf(sin(C.step_t)) * minf(1.0, C.move_k)
	_spring("sx", "svx", K.sRun * fs + K.sStep * stp + K.sFall * fall - K.sAcc * haf, K.sk, K.sd, K.sm, hdt)
	_spring("sy", "svy", -K.sTurn * hyr, K.sk, K.sd, K.sm, hdt)
	_spring("bx", "bvx", -K.bRun * fs - K.bAcc * haf + K.bFall * fall, K.bk, K.bd, K.bm, hdt)
	_spring("bz", "bvz", K.bTurn * hyr, K.bk, K.bd, K.bm, hdt)

func _spring(p: String, v: String, t: float, k: float, d: float, m: float, dt: float) -> void:
	hg[v] += ((t - hg[p]) * k - hg[v] * d) * dt
	hg[p] = clampf(hg[p] + hg[v] * dt, -m, m)

## lay them on the bones, after CapRig.apply
func apply(dt: float) -> void:
	var R = C.rig
	if R == null: return
	var sk_ := R.skel as Skeleton3D
	R.drift(dt)   # the HD looks: the cape's cloth, the gears that turn
	if R.root != _rig:   # a new look (CapRig.load_look swaps the model under the same rig)
		_rig = R.root
		sk = []
		cape = R.g.find_child("capeM", true, false)
		if cape: cape_rest = cape.transform
		for P in R.meta.get("skirt", []):
			sk.append({ x = 0.0, v = 0.0, side = float(P.get("side", 0)), front = float(P.get("front", 0)) })
	if cape and is_instance_valid(cape):   # the cape is a mesh on the spine's BoneAttachment3D, turned about its hinge
		var H: Array = R.meta.get("capeHinge", [0, 0.43, -0.18])
		var h := Vector3(H[0], H[1], H[2])
		var q := Quaternion.from_euler(Vector3(cl.x, 0, cl.z))
		cape.transform = Transform3D(Basis(q), h - q * h) * cape_rest
	for s in ["sodes.0", "sodes.1"]:   # on their springs (CapRig.apply has already set the third of the arm's turn)
		if R.bi.has(s):
			var i: int = R.bi[s]
			var sg := -1.0 if R.rest[s].x < 0 else 1.0
			sk_.set_bone_pose_rotation(i, sk_.get_bone_pose_rotation(i) * Quaternion.from_euler(Vector3(so.a, 0, sg * so.b)))
	if R.bi.has("hangs.scab"): sk_.set_bone_pose_rotation(R.bi["hangs.scab"], Quaternion.from_euler(Vector3(hg.sx, hg.sy, 0)))
	if R.bi.has("hangs.ban"): sk_.set_bone_pose_rotation(R.bi["hangs.ban"], Quaternion.from_euler(Vector3(hg.bx, 0, hg.bz)))
	if sk.size() and dt > 0.0:   # the tassets: a front plate rides up as its thigh swings forward, a back plate as it swings back
		var Ks := SKIRT_SPR
		var sdt := clampf(dt, 0.001, 0.05)
		var tl: float = sk_.get_bone_pose_rotation(R.bi["legL.thigh"]).get_euler().x
		var tr: float = sk_.get_bone_pose_rotation(R.bi["legR.thigh"]).get_euler().x
		for j in sk.size():
			var P: Dictionary = sk[j]
			var th: float = tl if P.side > 0 else (tr if P.side < 0 else (tl + tr) * 0.5)
			var f: float = P.front
			var want: float
			if f > 0.3: want = Ks.lead * minf(0.0, th) + Ks.trail * maxf(0.0, th)
			elif f < -0.3: want = Ks.lead * maxf(0.0, th) + Ks.trail * minf(0.0, th)
			else: want = Ks.side * th
			P.v += ((want - P.x) * Ks.k - P.v * Ks.d) * sdt
			P.x = clampf(P.x + P.v * sdt, -Ks.max, Ks.max)
			var bn := "skirt.%d.piv" % j
			if R.bi.has(bn): sk_.set_bone_pose_rotation(R.bi[bn], Quaternion.from_euler(Vector3(P.x, 0, 0)))
