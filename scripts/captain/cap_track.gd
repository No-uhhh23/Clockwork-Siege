extends RefCounted
## Where the crosshair's point lies from him, out of first person (Noah, Dec 31: "x tracks but y does not ... both should track"). The eye hangs
## above and behind him, so a barrel held at the view's own pitch would still point over the crosshair: what he holds is laid on the POINT the
## crosshair is on, the one his shots fly to (CapArms.aim_point). CapTPA (his own weapons) and CapPA (the automaton's) pose with it.

const CHEST := Vector3(0, 1.38, 0)   # what the angles are measured from, character space
const DOWN := -1.2
const UP := 1.3
const SIDE := 0.6                    # the arms follow the view this far aside by themselves; the body turns the rest
var pitch := 0.0                     # + = up
var yaw := 0.0                       # + = to his left
var at := Vector3(0, 1.38, 30)       # the point, character space
var far := Vector3.ZERO              # the point itself, in the world
var off := 0.0                       # how far the view looks aside of his body
var _inv := 1.0 / 30.0               # 1 / the distance along the view: glides when the crosshair slips off a foe onto the field far behind
var _to := 1.0 / 30.0
var _n := 0
var _k := 1.0

func step(C, rng: float, real_dt: float) -> void:
	var S: float = C.S()
	var chest := Vector3(C.x, C.y + CHEST.y * S, C.z)
	var d: Vector3 = C.aim_dir
	if C.camera == null or not C.ctl or d == Vector3.ZERO:
		pitch = C.damp(pitch, 0.0, 10.0, real_dt); yaw = C.damp(yaw, 0.0, 10.0, real_dt); off = 0.0
		at = CHEST + ray(pitch, yaw) * 20.0; far = chest + Vector3(sin(C.vyaw), 0, cos(C.vyaw)) * 20.0
		return
	var o: Vector3 = C.camera.global_position
	if _n % 3 == 0: _to = 1.0 / maxf(1.0, o.distance_to(C.arms.aim_point(C, rng).p))   # (a walk along the view: not every frame)
	_n += 1
	_inv = C.damp(_inv, _to, 16.0, real_dt)
	far = o + d / _inv
	var v := far - chest
	var flat := Vector2(v.x, v.z).length()
	off = angle_difference(C.vyaw, atan2(v.x, v.z)) if flat > 0.5 else 0.0
	_k = move_toward(_k, 1.0 - smoothstep(1.2, 2.0, absf(off)), 5.0 * real_dt)   # he runs toward the eye: the gun looks where he runs
	var k := _k
	pitch = clampf(atan2(v.y, maxf(flat, 0.5)), DOWN, UP) * k
	yaw = move_toward(yaw, clampf(off, -SIDE, SIDE) * k, 8.0 * real_dt)   # (he whirls round: the arms come after the body, they do not add their own swing to it)
	at = CHEST + ray(pitch, yaw) * maxf(3.0, v.length()) / S

static func ray(p: float, y: float) -> Vector3: return Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
## the turn that takes straight ahead to the aim
func turn(k := 1.0) -> Quaternion: return Quaternion(Vector3.UP, yaw * k) * Quaternion(Vector3.RIGHT, -pitch * k)
## a point of the pose carried round his shoulders with the aim
func round_(p: Vector3, k := 1.0) -> Vector3: return CHEST + turn(k) * (p - CHEST)
## the way from a point of the pose to what he aims at
func from(p: Vector3) -> Vector3: return (at - p).normalized()
## a weapon's turn: its length (+Y) along `to`, its edge (+Z) kept under it as the pose q had it
func lay(q: Quaternion, to: Vector3) -> Quaternion: return CapPose.quat(to, turn() * (q * Vector3.BACK))
