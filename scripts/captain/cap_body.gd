class_name CapBody
extends RefCounted
## (And how the big automaton he pilots does: the same way, heavier: see mech.)
## How the captain's body carries his arms: planted feet, knees that give, hips that drive a blow, a real running stride.
## Captain.pose() lets it finish his pose P just before CapRig.apply. It never touches the pose a blow is measured from
## (Captain.sample_pose / blade_at), so timing, reach and hits don't depend on anything in here.
##
## Every frame each foot gets a place (the ankle, in g space: his model's own space, he faces +Z, his left is +X) and CapRig
## bends the knees to reach it (rig.feet). Where a foot goes depends on what he is doing:
##   RUN    the feet run on a path: on the ground they move back exactly as fast as he moves forward, so they don't slide
##   STAND  the feet stay where they stand in the world; one steps after him when it is left too far behind (blows, turning)
##   FREE   the pose's own legs (in the air, a dodge, a whirlwind), kept above the ground
## On top come the hips (weight back in the wind-up, forward and down in the strike) and the chest, on springs, so he overshoots a little.

enum { FREE, STAND, RUN }
const LEG := 0.86          # thigh + shin
const REACH := 0.852
const TOE := 0.13          # the ball of the foot, ahead of the ankle
const HIP_LOW := -0.42     # the deepest crouch
const RUN_FROM := 0.55     # g units a second: faster than this he runs, slower he steps

var C                      # the Captain autoload
var mode := FREE
var mech := 0.0            # 1 = the piloted automaton: slower springs, a flatter and wider stride, weight that sways and lands
var run_k := 0.0           # 1 = his arms swing with the stride, 0 = they hold the weapon at the ready
var ankle := 0.1           # the ankle's height when he stands
var hip_y := 0.0           # the thigh joints, from the hips
var hip_x := 0.095
## per foot, left then right
var out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]        # where the ankle is (g space)
var pitch: Array[float] = [0.0, 0.0]                          # + = toes down
var turn: Array[float] = [0.0, 0.0]
var _turn: Array[float] = [0.0, 0.0]
var _off: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]       # what is left of a change of mode, fading
var _poff: Array[float] = [0.0, 0.0]
var _at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]        # STAND: the planted ankle (world x, height over the ground, world z)
var _yaw: Array[float] = [0.0, 0.0]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _yaw0: Array[float] = [0.0, 0.0]
var _k: Array[float] = [1.0, 1.0]                             # a step's progress (1 = planted)
var _dur: Array[float] = [0.2, 0.2]
var _p: Array[float] = [0.0, 0.0]
var _on := false
var _pos := Vector3.ZERO
var _vel := Vector2.ZERO    # world, g units a second
var _acc := Vector2.ZERO
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _step_t0 := 0.0
var _omega := 11.0
var _act = null
var _hip := Vector3.ZERO
var _hip_v := Vector3.ZERO
var _sp := Vector4.ZERO     # spYaw, spPitch, spRoll, headPitch on their spring
var _sp_v := Vector4.ZERO

func _init(c) -> void: C = c

## forget everything (a new body, a leap, a teleport)
func reset() -> void: _on = false

func _measure(R: CapRig) -> void:
	hip_x = absf(R.rest["legL.thigh"].x)
	hip_y = R.rest["legL.thigh"].y
	ankle = CapRig.CR.HIP + hip_y - LEG

static func _spring3(x: Vector3, v: Vector3, to: Vector3, w: float, z: float, dt: float) -> Array:
	v += ((to - x) * w * w - v * 2.0 * z * w) * dt
	return [x + v * dt, v]

## where the pose's own leg angles would put an ankle (g space), with the hips at the height the pose gives them
func _pose_foot(P: CapPose, i: int) -> Vector3:
	var th := P.lt if i == 0 else P.rt
	var kn := P.lk if i == 0 else P.rk
	var ab := P.la if i == 0 else -P.ra
	var d := Basis.from_euler(Vector3(-th, 0, ab), EULER_ORDER_XYZ) * (Vector3(0, -0.43, 0) + Vector3(0, -cos(kn), -sin(kn)) * 0.43)
	var h := Basis.from_euler(Vector3(0, P.hipYaw, 0)) * Vector3(hip_x if i == 0 else -hip_x, 0, 0)
	return Vector3(h.x + P.hipX, CapRig.CR.HIP + P.hipY + hip_y, h.z + P.hipZ) + d

# ---------------------------------------------------------------- the stride
## swing-phase keys: [share of the swing, z, height, toes-down], z as a share of the stance's front (> 0) or back (< 0) reach
## a jog's and a sprint's; a slow step is the jog's with a low foot
const SW_U: Array[float] = [0.0, 0.28, 0.54, 0.8, 1.0]
const SW_Y: Array[float] = [0.075, 0.36, 0.36, 0.17, 0.0]
const SW_YS: Array[float] = [0.09, 0.5, 0.52, 0.27, 0.0]
const SW_P: Array[float] = [0.65, 1.25, 0.75, 0.05, -0.12]

static func _keys(u: float, K: Array[float], m0: float, m1: float) -> float:
	var i := 0
	while i < 3 and u > SW_U[i + 1]: i += 1
	var h := SW_U[i + 1] - SW_U[i]
	var a := m0 if i == 0 else (K[i + 1] - K[i - 1]) / (SW_U[i + 1] - SW_U[i - 1])
	var b := m1 if i == 3 else (K[i + 2] - K[i]) / (SW_U[i + 2] - SW_U[i])
	var t := (u - SW_U[i]) / h
	var t2 := t * t
	var t3 := t2 * t
	return K[i] * (2.0 * t3 - 3.0 * t2 + 1.0) + a * h * (t3 - 2.0 * t2 + t) + K[i + 1] * (3.0 * t2 - 2.0 * t3) + b * h * (t3 - t2)

## the running foot at phase f (0 = it lands): [distance along the way he goes, height, toes-down]
func _stride(f: float, v: float, duty: float, spr: float) -> Array:
	var T := TAU / _omega
	var trav := v * duty * T
	var fr := trav * 0.44
	var bk := -trav * 0.56
	var kr := clampf((v - 0.8) / 4.5, 0.0, 1.0)
	if f < duty:
		var s := f / duty
		var heel := smoothstep(0.55, 1.0, s)
		return [lerpf(fr, bk, s), heel * 0.075, -0.12 * kr * (1.0 - smoothstep(0.0, 0.18, s)) + heel * 0.65]
	var u := (f - duty) / (1.0 - duty)
	var m := -v * (1.0 - duty) * T   # leaving and meeting the ground at the ground's own speed
	var Z: Array[float] = [bk, bk - 0.12 * kr, lerpf(0.0, -0.05, kr), fr + 0.13 * kr, fr]
	var y := lerpf(_keys(u, SW_Y, 0.9, -0.5), _keys(u, SW_YS, 1.2, -0.7), spr) * lerpf(0.3, 1.0 - 0.35 * mech, kr)
	return [_keys(u, Z, m * 0.6, m * 0.6), maxf(0.0, y), _keys(u, SW_P, 2.0, 0.0) * lerpf(0.45, 1.0, kr)]

# ---------------------------------------------------------------- every frame
## the last word on the pose before the rig: P's angles and the feet. dt = game time.
func step(P: CapPose, dt: float) -> void:
	var R: CapRig = C.rig
	var Sc: float = R.scl
	var yaw: float = C.vyaw
	var pos := Vector3(C.x, C.y, C.z)
	var A = C.act
	var kind: String = A.kind if A != null else ""
	mech = 1.0 if C.pilot != null else 0.0
	if _on and pos.distance_squared_to(_pos) > 9.0:   # moved in one go: his feet go with him
		_pos = pos; _vel = Vector2.ZERO; _acc = Vector2.ZERO
		if mode == STAND: _change(FREE, P)
	if not _on:
		_measure(R)
		_on = true; mode = FREE
		_vel = Vector2.ZERO; _acc = Vector2.ZERO; _lean = Vector2.ZERO; _lean_v = Vector2.ZERO
		_hip = Vector3.ZERO; _hip_v = Vector3.ZERO; _sp = Vector4(P.spYaw, P.spPitch, P.spRoll, P.headPitch); _sp_v = Vector4.ZERO
		_step_t0 = C.step_t; _run_w = 0.0; _drop = 0.0
		for i in 2: out[i] = _pose_foot(P, i); _off[i] = Vector3.ZERO; _poff[i] = 0.0; _k[i] = 1.0
		_pos = pos
	if dt > 1e-4:
		var v1 := Vector2(pos.x - _pos.x, pos.z - _pos.z) / (dt * Sc)
		var v0 := _vel
		_vel = _vel.lerp(v1, 1.0 - exp(-30.0 * dt))
		_acc = _acc.lerp((_vel - v0) / dt, 1.0 - exp(-14.0 * dt))
		_omega = lerpf(_omega, clampf((C.step_t - _step_t0) / dt, 6.0, 18.0), 1.0 - exp(-20.0 * dt))
	_pos = pos; _step_t0 = C.step_t
	var cy := cos(yaw)
	var sy := sin(yaw)
	var vl := Vector2(_vel.x * cy - _vel.y * sy, _vel.x * sy + _vel.y * cy)   # his way, as he sees it: x left, y ahead
	var al := Vector2(_acc.x * cy - _acc.y * sy, _acc.x * sy + _acc.y * cy)
	var v := vl.length()
	var spr := 1.0 if C.sprinting else 0.0
	# ---- what the feet do
	var grounded: bool = not C.air and C.flip_k <= 0.0 and P.bdW < 0.5 and absf(P.bdUp) < 0.01
	var turning: bool = kind == "cut" and bool(A.M.get("turn", 0)) and A.t < A.M.strikeEnd   # the Steam Whirl spins him round on the spot
	var want_run: bool = grounded and C.move_k > 0.05 and v > RUN_FROM * (0.7 if mode == RUN else 1.0) and kind in ["", "pose", "iaiCharge", "hamCharge"]
	var m := RUN if want_run else (STAND if grounded and not (kind in ["dodge", "whirl", "hamLeap", "hamKick", "plunge", "iaiDash", "storm"]) and not turning else FREE)
	var ready: float = C.guard_k * (1.0 - spr)
	run_k += ((1.0 - ready if m == RUN and kind == "" else 0.0) - run_k) * (1.0 - exp(-11.0 * dt))
	var hip_to := Vector3.ZERO   # the hips' own swing on top of the pose
	var stiff := 21.0
	var twist := 0.0
	# ---- the blow: weight onto the back foot, then through the hips onto the front one, and down
	if kind == "cut" or kind == "seq" or kind == "iaiZan":
		var M: Dictionary = A.M
		var t: float = A.t
		var s0: float = M.get("hitT0", M.a)
		var wind := smoothstep(0.0, 1.0, clampf(t / maxf(0.03, s0), 0.0, 1.0))
		var hit := smoothstep(0.0, 1.0, clampf((t - s0 + 0.03) / maxf(0.05, float(M.strikeEnd) - s0), 0.0, 1.0)) if kind == "cut" else 1.0
		var back := smoothstep(0.25, 1.0, clampf((t - float(M.strikeEnd)) / maxf(0.05, float(M.r)), 0.0, 1.0))
		var hv := 1.0 if M.get("heavy", 0) else 0.0
		hip_to = Vector3(-0.055 * P.spYaw * (1.0 - back), -lerpf(0.02, 0.12 + 0.05 * hv, hit) * wind * (1.0 - back),
			lerpf(-0.07 - 0.03 * hv, 0.11 + 0.04 * hv, hit) * wind * (1.0 - back))
		twist = 0.38 * (1.0 - back)
		stiff = 26.0
	elif kind == "iaiCharge" or kind == "hamCharge": hip_to = Vector3(0, -0.07, -0.05); twist = 0.25
	elif kind == "whirl": hip_to.y = -0.1
	elif kind == "dodge":
		var env := sin(PI * clampf(A.t / A.dur, 0.0, 1.0))
		hip_to.y = -0.12 * env
	elif m == STAND:
		hip_to.y = -0.008 - 0.055 * C.guard_k   # soft knees; lower and springy when a fight is near
		hip_to.y += 0.012 * sin(C.sim_t * 4.2) * C.guard_k
		hip_to.x = 0.05 * sin(C.idle_t * 0.42) * smoothstep(0.6, 2.2, C.idle_t)   # he rests on one leg, then the other
	if C.hit_jolt > 0.0:   # a blow rocks him onto his heels and buckles his knees
		hip_to += Vector3(0, -0.12, -0.08 * cos(angle_difference(C.vyaw, C.hit_dir))) * C.hit_jolt
	P.hipYaw += (P.spYaw - P.hipYaw) * twist
	# leaning into a start, a turn and a stop
	if dt > 0.0:
		var lt := Vector2(clampf(al.x * 0.0042, -0.2, 0.2), clampf(al.y * 0.0042, -0.24, 0.2)) if m != FREE and kind == "" else Vector2.ZERO
		var n := ceili(dt / 0.012)
		var h := dt / n
		stiff *= 1.0 - 0.3 * mech
		var damping := 0.62 + 0.1 * mech
		for i in n:
			_lean_v += ((lt - _lean) * 196.0 - _lean_v * 17.0) * h; _lean += _lean_v * h
			var r := _spring3(_hip, _hip_v, hip_to, stiff, damping, h)
			_hip = r[0]; _hip_v = r[1]
	P.spPitch += _lean.y * 0.6; P.hipPitch += _lean.y * 0.4; P.spRoll -= _lean.x * 0.7; P.hipRoll -= _lean.x * 0.3
	P.headPitch -= _lean.y * 0.5
	P.hipY -= maxf(0.0, -_lean.y) * 0.45
	# ---- the run
	_run_w += ((1.0 if m == RUN else 0.0) - _run_w) * (1.0 - exp(-(18.0 if m == RUN else 13.0) * dt))
	if m == RUN: _way(vl, v, dt); _run_v = v
	if _run_w > 0.01: _run_body(P, _run_v, spr, _run_w)
	P.hipX += _hip.x; P.hipZ += _hip.z; P.hipY += _hip.y
	P.hipY = maxf(P.hipY, HIP_LOW)
	_chest(P, dt)
	# ---- the feet
	if m != mode: _change(m, P)
	match mode:
		RUN: _feet_run(vl, v, spr)
		STAND: _feet_stand(P, A, kind, dt)
		FREE: _feet_free(P, A, kind)
	_act = A
	for i in 2:
		_turn[i] = lerp_angle(_turn[i], turn[i], 1.0 - exp(-28.0 * dt)); turn[i] = _turn[i]
		_off[i] *= exp(-15.0 * dt); _poff[i] *= exp(-15.0 * dt)
	_reach(P, dt)
	R.feet = self

## the chest and head on a spring instead of a plain filter: they arrive a touch late and go a touch too far
func _chest(P: CapPose, dt: float) -> void:
	var to := Vector4(P.spYaw, P.spPitch, P.spRoll, P.headPitch)
	if dt > 0.0:
		var n := ceili(dt / 0.012)
		var h := dt / n
		var w := 26.0 - 5.0 * mech
		for i in n:
			_sp_v += ((to - _sp) * w * w - _sp_v * 1.27 * w) * h   # damped 0.63
			_sp += _sp_v * h
	P.spYaw = _sp.x; P.spPitch = _sp.y; P.spRoll = _sp.z; P.headPitch = _sp.w

var _run_w := 0.0     # the stride's share of his body, easing in and out
var _run_v := 0.0
var _face := 0.0      # how far the hips and feet turn toward a sideways run
var _fwd := 1.0       # 1 = running ahead, -1 = backwards, easing between
var _backs := false
func _way(vl: Vector2, v: float, dt: float) -> void:
	var ang := atan2(vl.x, vl.y)
	_backs = absf(ang) > (1.6 if _backs else 1.95)   # backwards: the hips still face ahead
	if _backs: ang = wrapf(ang + PI, -PI, PI)
	var e := 1.0 - exp(-14.0 * dt)
	if v > 0.3: _face += (clampf(ang, -1.3, 1.3) * 0.62 - _face) * e
	_fwd += ((-1.0 if _backs else 1.0) - _fwd) * e

## hips, chest and arms of a stride (the left foot is under him at step_t = 0)
func _run_body(P: CapPose, v: float, spr: float, w: float) -> void:
	var k := clampf(v / 5.0, 0.0, 1.0) * w
	var ph: float = C.step_t
	var fwd := _fwd
	var face := _face
	var lead := cos(ph + 1.15)   # + = the left leg swings ahead
	P.hipY -= (lerpf(0.035, 0.075, k) + 0.02 * spr) * w
	P.hipY -= (0.022 + 0.018 * k) * w * cos(2.0 * (ph - 0.25))
	P.hipX += (0.022 + 0.03 * mech) * w * cos(ph)   # an automaton rolls its weight from foot to foot
	P.hipRoll += (0.075 + 0.025 * mech) * k * cos(ph)
	P.spRoll -= (0.095 - 0.055 * mech) * k * cos(ph - 0.2)
	P.hipYaw = lerpf(P.hipYaw, face - 0.17 * k * lead * fwd, w)
	P.spYaw += face * 0.25 * w + (0.12 + 0.16 * run_k) * k * lead * fwd
	var tip := k * lerpf(-0.25, 1.0 - 0.3 * mech, fwd * 0.5 + 0.5)
	P.hipPitch += (0.13 + 0.07 * spr) * tip
	P.spPitch += (0.13 + 0.1 * spr) * tip + 0.025 * k * cos(2.0 * ph)
	P.headPitch -= (0.16 + 0.12 * spr) * tip
	_arms(P, lead * fwd, k, spr)

## the arms: bent at the elbow, each swinging with the other side's leg. A lone sword trails low behind him; a hammer stays on its shoulder
func _arms(P: CapPose, lead: float, k: float, spr: float) -> void:
	var R: CapRig = C.rig
	var w := R.w
	var rng: bool = not C.arms.is_melee()
	var r := run_k * k
	var up := P.hipY
	var lean := (P.hipPitch + P.spPitch) * 0.45
	var l_f := 0.5 - 0.5 * lead   # how far forward the left hand is
	var r_f := 0.5 + 0.5 * lead
	var big := 1.0 + 0.18 * spr
	if rng:   # his hands work the weapon; the free one swings when nothing holds it
		if mech > 0.0: P.free += Vector3(0.0, up * 0.6, -0.2 * lead) * k * (1.0 - C.ready_k)
		elif not C.tpa.left_held: P.free = P.free.lerp(_hand(l_f, 1.0, big, up, lean), k * (1.0 - C.ready_k))
		P.h += Vector3(0, 0.02 * cos(2.0 * C.step_t), 0.05 * lead) * k * (1.0 - C.ready_k)
		return
	var bob := 0.018 * cos(2.0 * C.step_t - 0.5) * k
	P.h += Vector3(0.012 * lead, up * 0.6 - bob, 0.0) * k * (1.0 - run_k)   # at the ready: the guard rides on the hips
	P.free += Vector3(0.012 * lead, up * 0.6 - bob, 0.0) * k * (1.0 - run_k)
	if r < 0.001: return
	var twin: bool = w.get("twinKat", false) and R.weaponL != null
	var pole: bool = w.get("pole", false)
	var heavy: bool = w.get("heavy", false)
	var axe: bool = R.weaponL != null and not twin or w.get("kind", "") == "axe"
	var lh := _hand(l_f, 1.0, big, up, lean)
	if R.weaponL != null: lh = P.free + (lh - _hand(0.35, 1.0, 1.0, 0.0, 0.0)) * (0.75 if twin else 0.6)
	P.free = P.free.lerp(lh, r)
	var amt := 0.12 if heavy else (0.3 if pole else (0.75 if twin else 0.6))
	if twin or axe or pole or heavy:
		P.h += (_hand(r_f, -1.0, big, up, lean) - _hand(0.4, -1.0, 1.0, 0.0, 0.0)) * amt * r
		if twin or axe:   # the blades tip with the swing
			P.q = Quaternion(Vector3.RIGHT, -0.28 * lead * r) * P.q
			P.qL = Quaternion(Vector3.RIGHT, 0.28 * lead * r) * P.qL
		elif pole: P.q = Quaternion(Vector3.RIGHT, (-0.5 - 0.08 * lead) * r) * P.q
	else:
		var rh := _hand(r_f, -1.0, 0.8 * big, up, lean) + Vector3(-0.04, -0.08, -0.05)
		P.h = P.h.lerp(rh, r)
		P.q = Quaternion(Vector3.UP, -PI * 0.93 * r) * P.q   # round the outside, from ahead of him to behind
		P.q = Quaternion(Vector3.RIGHT, (0.1 - 0.2 * lead) * r) * P.q
	if P.L >= 0.5 and r > 0.35: P.L = 0.0

## a swinging hand: f 0 = behind the hip, 1 = up in front of the chest; side + = left
func _hand(f: float, side: float, big: float, up: float, lean: float) -> Vector3:
	var a := Vector3(0.33, 0.98, -0.17 * big)
	var b := Vector3(0.13, 1.27 + 0.25 * (big - 1.0), 0.2 * big)
	var p := a.lerp(b, f) + Vector3(0.03, -0.08, 0.0) * sin(PI * f)   # low past the hip
	return Vector3(p.x * side, p.y + up, p.z + lean)

# ---------------------------------------------------------------- the feet
func _change(m: int, _P: CapPose) -> void:
	var prev := mode
	mode = m
	if m == STAND:
		for i in 2:   # a foot on the ground stays; one in the air comes down where it belongs
			var w := _to_world(out[i])
			_at[i] = w; _yaw[i] = C.vyaw + turn[i]; _p[i] = pitch[i]; _off[i] = Vector3.ZERO; _poff[i] = 0.0
			_k[i] = 1.0
			if w.y > 0.05 or prev == FREE: _lift(i, 0.13 if prev == RUN else 0.11)
			elif w.y > 0.0: _at[i].y = 0.0
	else:
		for i in 2: _off[i] = Vector3.INF   # taken below, once the new place is known

func _settle(i: int, want: Vector3, pit: float) -> void:
	if not _off[i].is_finite():
		_off[i] = out[i] - want; _poff[i] = pitch[i] - pit
	out[i] = want + _off[i]; pitch[i] = pit + _poff[i]

## an ankle in the world: x, z, and in y its height over the ground there beyond standing height (g units)
func _to_world(p: Vector3) -> Vector3:
	var w := _flat(p)
	return Vector3(w.x, p.y - ankle - _ground(w.x, w.z), w.z)

## its place on the map only (no look at the ground)
func _flat(p: Vector3) -> Vector3:
	var Sc: float = C.rig.scl
	var c := cos(C.vyaw); var s := sin(C.vyaw)
	return Vector3(C.x + (p.x * c + p.z * s) * Sc, 0.0, C.z + (-p.x * s + p.z * c) * Sc)

func _under(p: Vector3) -> float:
	var w := _flat(p)
	return _ground(w.x, w.z)

## an automaton's foot comes down: the shock goes up through its knees (Captain.pilot_step)
func thud() -> void: _hip_v.y -= 0.55

func _to_g(w: Vector3) -> Vector3:
	var Sc: float = C.rig.scl
	var c := cos(C.vyaw); var s := sin(C.vyaw)
	var dx: float = (w.x - C.x) / Sc
	var dz: float = (w.z - C.z) / Sc
	return Vector3(dx * c - dz * s, w.y + ankle + _ground(w.x, w.z), dx * s + dz * c)

## the ground under a foot against the ground under him (g units)
func _ground(wx: float, wz: float) -> float:
	return clampf((C.floor_at(wx, wz) - C.y) / C.rig.scl, -0.22, 0.26)

func _feet_run(vl: Vector2, v: float, spr: float) -> void:
	var face := _face
	var T := TAU / _omega
	var duty := clampf(0.8 / maxf(0.1, v * T), 0.19, 0.62)   # his legs reach 0.8 along the ground, however fast he goes
	var dir := vl / maxf(1e-3, v)
	var back := -1.0 if _backs else 1.0
	for i in 2:
		var f := fposmod(C.step_t / TAU + duty * 0.5 + 0.5 * i, 1.0)
		var s := _stride(f, v, duty, spr)
		var side := 1.0 if i == 0 else -1.0
		var w := lerpf(0.085, 0.05, clampf(v / 6.0, 0.0, 1.0)) + 0.05 * absf(dir.x) + 0.035 * mech   # a runner's feet land close to one line
		var p := Vector3(side * w * cos(face) + dir.x * s[0], 0.0, -side * w * sin(face) + dir.y * s[0])
		if absf(dir.x) > 0.5 and f >= duty: p.z += side * 0.09 * signf(dir.x) * sin(PI * (f - duty) / (1.0 - duty))   # sideways: the feet pass each other
		p.y = ankle + s[1] * (1.0 if back > 0.0 else 0.6)
		p.y += _under(p)
		turn[i] = face + side * 0.07
		_settle(i, p, s[2] * back if back > 0.0 or f >= duty else s[2] * 0.6)

## the foot's place under the pose, in the world, dt seconds from now
func _home(P: CapPose, i: int, ahead: float) -> Vector3:
	var h := _pose_foot(P, i)
	var side := 1.0 if i == 0 else -1.0
	h.x = side * maxf(side * h.x, 0.125)   # never crossed
	if absf(P.lt - P.rt) < 0.12: h.z += side * (0.05 + 0.1 * C.guard_k)   # a pose with its legs side by side: the left foot goes a little ahead
	var w := _flat(h)
	return Vector3(w.x + _vel.x * C.rig.scl * ahead, 0.0, w.z + _vel.y * C.rig.scl * ahead)

func _lift(i: int, dur: float) -> void:
	_from[i] = _at[i]; _yaw0[i] = _yaw[i]; _k[i] = 0.0; _dur[i] = dur

func _feet_stand(P: CapPose, A, kind: String, dt: float) -> void:
	var Sc: float = C.rig.scl
	var hot := kind == "cut" or kind == "iaiZan" or kind == "seq"
	var home := [_home(P, 0, 0.0), _home(P, 1, 0.0)]
	# a new blow that carries him forward: the leading foot goes first and lands with it
	if hot and A != _act and kind == "cut" and float(A.step) > 0.35 * Sc:
		var M: Dictionary = A.M
		var e: CapPose = M.segs[-1].to
		var ld := 0 if _pose_foot(e, 0).z > _pose_foot(e, 1).z else 1
		if _k[ld] >= 1.0: _lift(ld, clampf(float(M.hitT1) / C.spd_mul(), 0.1, 0.26))
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var toe: float = C.vyaw + side * 0.2 + P.hipYaw * 0.4
		if _k[i] >= 1.0:
			var far := Vector2(home[i].x - _at[i].x, home[i].z - _at[i].z).length() / Sc
			var ty := absf(angle_difference(_yaw[i], toe))
			var other := _k[1 - i] >= 1.0
			var lim := 0.24 if hot else (0.15 if C.idle_t < 0.25 else 0.07)   # once he has stopped he settles his feet
			if far > 1.5: _at[i] = home[i]; _yaw[i] = toe
			elif (other and (far > lim or ty > 0.65)) or far > 0.6: _lift(i, 0.12 if hot or far > 0.35 else 0.19)
		if _k[i] < 1.0:
			_k[i] = minf(1.0, _k[i] + dt / _dur[i])
			var k := _k[i]
			_to[i] = _home(P, i, (1.0 - k) * _dur[i])
			var e2 := k * k * (3.0 - 2.0 * k)
			var len := Vector2(_to[i].x - _from[i].x, _to[i].z - _from[i].z).length() / Sc
			_at[i] = _from[i].lerp(_to[i], e2)
			_at[i].y = _from[i].y * (1.0 - e2) + sin(PI * k) * clampf(0.035 + len * 0.13, 0.04, 0.16)
			_yaw[i] = lerp_angle(_yaw0[i], toe, e2)
			_p[i] = lerpf(_p[i], 0.45 * sin(PI * minf(1.0, k * 1.35)) * clampf(len * 1.6, 0.0, 1.0), 1.0 - exp(-40.0 * dt))
		else: _p[i] = lerpf(_p[i], 0.0, 1.0 - exp(-30.0 * dt))
		turn[i] = angle_difference(C.vyaw, _yaw[i])
		out[i] = _to_g(_at[i]); pitch[i] = _p[i]

var _lead := 1.0
func _feet_free(P: CapPose, A, kind: String) -> void:
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var p := _pose_foot(P, i)
		var pit := (P.lf if i == 0 else P.rf)
		if kind == "dodge" and not C.air:   # a long low bound: one leg reaches the way he goes, the other pushes off
			var env := sin(PI * clampf(A.t / A.dur, 0.0, 1.0))
			var d := Vector2(A.dx * cos(C.vyaw) - A.dz * sin(C.vyaw), A.dx * sin(C.vyaw) + A.dz * cos(C.vyaw))
			if A != _act: _lead = signf(d.x) if absf(d.x) > 0.35 else 1.0   # chosen once: the legs don't swap halfway
			var ahead := side * _lead
			var r := 0.44 if ahead > 0.0 else -0.52
			p = p.lerp(Vector3(side * 0.09 + d.x * r, ankle + (0.1 if ahead > 0.0 else 0.07), d.y * r), env)
			pit = lerpf(pit, 0.0 if ahead > 0.0 else 0.8, env)
		if not C.air and C.flip_k <= 0.0 and P.bdW < 0.5:
			p.y = maxf(p.y, ankle + _under(p))
		turn[i] = P.hipYaw * 0.5
		_settle(i, p, pit)

## a foot he can't reach comes up on its toes; past that the hips sink to it
var _drop := 0.0
func _reach(P: CapPose, dt: float) -> void:
	var need := 0.0
	for i in 2:
		var hb := Basis.from_euler(Vector3(P.hipPitch, P.hipYaw, P.hipRoll))
		var H := Vector3(P.hipX, CapRig.CR.HIP + P.hipY, P.hipZ) + hb * Vector3(hip_x if i == 0 else -hip_x, hip_y, 0)
		var a := out[i]
		var d := H.distance_to(a)
		if d <= REACH or mode == FREE: continue
		var p0 := maxf(0.0, pitch[i])
		var p := p0
		var fd := Vector3(sin(turn[i]), 0, cos(turn[i]))
		var b := a
		while d > REACH and p < 0.95:
			p += 0.07
			b = a + Vector3.UP * TOE * (sin(p) - sin(p0)) + fd * TOE * (cos(p0) - cos(p))
			d = H.distance_to(b)
		out[i] = b; pitch[i] = maxf(pitch[i], p)
		if d > REACH and mode == STAND:
			var flat := Vector2(H.x - b.x, H.z - b.z).length()
			var top := b.y + sqrt(maxf(0.09, REACH * REACH - flat * flat))
			need = maxf(need, clampf(H.y - top, 0.0, 0.2))
	_drop += (need - _drop) * (1.0 - exp(-(26.0 if need > _drop else 10.0) * dt))
	P.hipY = maxf(HIP_LOW, P.hipY - _drop)
