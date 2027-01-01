class_name CapRescue
extends Node
## What happens while the captain is down (Noah, Dec 30: "have some death music, an animation of one of your hearts dissappearing, and maybe
## have someone from your village come drag your body back into base so you can heal"). Child of Captain (Captain.rescue); Captain.step calls
## step() while his mode is "down". It fills the CAP_RESPAWN seconds he was out anyway, whatever their number: all times below are for 7.
##   0    the blow: slow motion, the colour drains, the letterbox closes, the lament starts (Music.fallen, tools/music/fallen.py)
##   .5   he sinks onto his sword; his hearts stand large on the screen, and at BREAK one cracks and falls out of its frame
##   1    he goes over backwards
##   1.6  two of the village run in from the castle's side with a lantern (KsStorySet's people), a string of firecrackers clears them some room,
##        one takes him under the arms, and they drag him toward home
##   4.85 dark, then before the castle: they lay him down, light goes over him, he sits up, kneels, stands; the eye swings round behind him
##   7    Captain.respawn, his again, with the eye where the game's own camera has it
## The last heart: nobody carries him anywhere. They kneel, the lantern goes out, and the defeat takes over.
## Nothing here changes the fight but the firecrackers' shove. A captain nobody drives (bots, sims) just falls and lies there: no people, no picture.

const T := 7.0
const BREAK := 1.45      # fallen.py's BREAK, in the music's own seconds (real time)
const RUN := 1.45        # they come into the picture
const GRAB := 2.5
const PULL := 3.0
const CUT := 4.85
const DRAG := 3.2        # m
const HANDS := [["farmer", 0.9], ["mother", 0.92], ["granny", 0.86], ["farmer", 0.9]]   # who takes him, by the fall
const WORDS := [["You are not done yet. Get up.", "Suzu"], ["We still need you, brother.", "Suzu"], ["Nine lanterns. One of them is yours.", "Suzu"]]

var C                    # Captain
var on := false          # the scene is up (with its people and its picture)
var last := false        # it was the last heart
var u := 0.0             # seconds into the scene, of T
var real := 0.0          # and in real time
var fall_n := 0          # falls in this battle
var S: KsStorySet        # their stage: built once a battle, hidden in between
var ui: CanvasLayer
var hearts: Hearts
var _black: ColorRect
var _say: Label
var _who: Label
var _dir := Vector2(0, -1)     # the way they drag him
var _at := Vector2.ZERO        # where he fell
var _hand: KsStorySet.Puppet
var _girl: KsStorySet.Puppet
var _lamp: Dictionary
var _side := 1.0
var _yaw0 := 0.0
var _cyaw := 0.0
var _cyaw0 := 0.0
var _cp0 := 0.0
var _fov0 := 60.0
var _from := CapPose.new()
var _P := CapPose.new()
var _K := {}
var _done := {}
var _home := false
var _bang := 0.0
var _vy := 0.0

func _init(cap) -> void: C = cap; name = "Rescue"

# ================================================================================================= the poses of his fall
## hh = how high his hips are over the ground (m); q from the blade's direction and its edge
func _keys() -> void:
	var k := func(hh: float, o: Dictionary) -> CapPose:
		var p := CapPose.make(o); p.bdUp = hh - (CapRig.CR.HIP + p.hipY) * _scl(); return p
	_K = {
		"reel": k.call(1.3, {"h": [-0.42, 1.0, 0.2], "b": [-0.45, -0.3, 0.8], "e": [0, -0.8, -0.4], "free": [0.5, 1.12, 0.1], "L": 0.0, "hipY": -0.09, "spPitch": -0.36, "spRoll": 0.12, "headPitch": -0.3, "lt": 0.35, "lk": 0.55, "rt": -0.3, "rk": 0.5}),
		"knees": k.call(0.74, {"h": [-0.04, 0.8, 0.44], "b": [0.02, -1.0, 0.12], "e": [0, 0.12, 1], "L": 1.0, "hipY": -0.46, "spPitch": 0.42, "headPitch": 0.5, "lt": 0.05, "lk": 1.5, "rt": -0.06, "rk": 1.5, "la": 0.12, "ra": 0.12, "lf": 0.9, "rf": 0.9}),
		"lie": k.call(0.19, {"h": [-0.03, 1.2, 0.2], "b": [0.05, -1.0, 0.03], "e": [0, 0.03, 1], "L": 1.0, "bdP": -PI / 2, "headPitch": 0.05, "spRoll": 0.03, "lt": 0.04, "lk": 0.06, "rt": 0.16, "rk": 0.34, "la": 0.16, "ra": 0.2, "lf": -0.5, "rf": -0.4}),
		"drag": k.call(0.19, {"h": [-0.03, 1.14, 0.22], "b": [0.05, -1.0, 0.14], "e": [0, 0.14, 1], "L": 1.0, "bdP": -PI / 2 + 0.62, "headPitch": 0.45, "spRoll": -0.06, "lt": 0.6, "lk": 0.04, "rt": 0.66, "rk": 0.12, "la": 0.1, "ra": 0.16, "lf": -0.5, "rf": -0.4}),
		"sit": k.call(0.2, {"h": [-0.24, 0.98, 0.3], "b": [0.1, -0.35, 0.9], "e": [0, -0.9, -0.35], "free": [0.34, 0.86, -0.12], "L": 0.0, "bdP": -0.42, "spPitch": 0.12, "headPitch": 0.1, "lt": 1.15, "lk": 0.12, "rt": 1.6, "rk": 1.25, "la": 0.14, "ra": 0.12, "lf": -0.35, "rf": -0.2}),
		"kneel": k.call(0.76, {"h": [-0.05, 0.86, 0.46], "b": [0.02, -1.0, 0.1], "e": [0, 0.1, 1], "L": 1.0, "hipY": -0.45, "spPitch": 0.2, "headPitch": -0.12, "lt": 1.42, "lk": 1.45, "rt": -0.1, "rk": 1.45, "la": 0.14, "ra": 0.08, "rf": 0.9}),
	}

func _scl() -> float: return C.rig.scl if C.rig else 1.5
static func sm(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)

func _pose_at(t: float) -> CapPose:
	var P := _P
	if t < 0.5: P.lerp_from(_from, _K.reel, sm(0.0, 0.26, t))
	else: P.copy_from(_K.reel)
	if t > 0.34: P.lerp_from(P, _K.knees, sm(0.34, 0.8, t))
	if t > 0.98: P.lerp_from(P, _K.lie, pow(clampf((t - 0.98) / 0.44, 0.0, 1.0), 1.7))
	if t > 1.42 and t < 1.7: P.hipY += 0.03 * sin((t - 1.42) / 0.28 * PI); P.headPitch += 0.14 * sin((t - 1.42) / 0.28 * PI)
	if on and not last:
		if t > GRAB + 0.1: P.lerp_from(P, _K.drag, sm(GRAB + 0.1, PULL, t) * (1.0 - sm(CUT + 0.1, CUT + 0.5, t)))
		if t > PULL and t < CUT + 0.1:
			var j := sin((t - PULL) * 2.2 * TAU)
			P.headPitch += 0.05 * j; P.spRoll += 0.05 * sin((t - PULL) * 1.1 * TAU); P.lt += 0.05 * j; P.rt -= 0.05 * j
		if t > 5.55: P.lerp_from(P, _K.sit, sm(5.55, 6.02, t))
		if t > 6.02: P.lerp_from(P, _K.kneel, sm(6.02, 6.45, t))
		if t > 6.45: P.lerp_from(P, C.stance_pose() if C.arms.is_melee() else C.carry_pose(), sm(6.45, 6.95, t))
	return P

# ================================================================================================= start and end
## Captain.knock_out: he is down. show: someone watches him; lost: a heart went with it; left: how many he has now
func begin(show: bool, lost: bool, left: int) -> void:
	stop()
	u = 0.0; real = 0.0; _done = {}; _home = false; _bang = 0.0; _vy = 0.0
	last = lost and left <= 0
	_from.copy_from(C.P); _keys()
	_yaw0 = C.yaw; _at = Vector2(C.x, C.z)
	if C.art: C.art.catch_axes(true)
	if C.tpa: C.tpa.hide()
	C.arms.aimK = 0.0
	C.rig.weapon.visible = true; C.rig.g.visible = true
	_dir = _way()
	if not show: return
	on = true; fall_n += 1
	_cast(); _screen()
	hearts.start(left + 1 if lost else 0, last)
	_cyaw0 = C.cam_yaw; _cp0 = C.cam_pitch; _fov0 = C.camera.fov if C.camera else 60.0
	_cyaw = _view()
	_side = 1.0 if Vector2(-_dir.y, _dir.x).dot(Vector2(sin(_cyaw), cos(_cyaw))) > 0.0 else -1.0   # Suzu on the far side of him: she hides nothing
	var G = C._n("Game")
	if G:
		if G.has_method("slow_mo"): G.slow_mo(0.9, 0.35, true)
		if G.get("cine"): G.cine.bars(true)
	var M = C._n("Music")
	if M and M.has_method("fallen"): M.fallen("fallen_last" if last else "fallen%d" % (1 + (fall_n - 1) % 3), 7.4 if not last else 4.0)
	var X = C._n("Sfx")
	if X and X.has_method("duck"): X.duck(6.4 if not last else 3.6, 0.42)

## the picture is the game's again (he is up; or the battle ended under it)
func stop(leave := false) -> void:
	_go = 1.3 if leave and on and _home else 0.0
	if S and is_instance_valid(S) and _go <= 0.0: S.visible = false
	if ui: ui.visible = false
	if not on: return
	on = false
	if hearts: hearts.quit()
	var F = C._n("FX")
	if F and F.get("look"): F.look.desat = 0.0
	var G = C._n("Game")
	if G and G.get("cine") and not G.cine.on: G.cine.bars(false)

## he is up again: they run back to the castle, past the eye
var _go := 0.0
func after(dt: float) -> void:
	if _go <= 0.0 or S == null or not is_instance_valid(S): return
	_go -= dt; u += dt; var i := 0
	for Q: KsStorySet.Puppet in [_hand, _girl]:
		var p := Vector2(Q.n.position.x, Q.n.position.z); var out := (1.0 if p.x > C.x else -1.0) * (3.4 if i == 0 else 3.0); i += 1
		var d := (Vector2(C.x + out, C.z - 9.0) - p).normalized()
		_run(Q, p + d * 6.5 * dt, p + d * 4.0, u * (5.2 if Q == _hand else 6.6)); S.face(Q, "happy")
	var far := "L" if _side > 0 else "R"
	_girl.b("uarm" + far, Vector3(-1.35, 0, 0)); _lamp_at(_girl, far); S.update(dt)
	if _go <= 0.0: S.visible = false

## a new battle, or he is taken off the field: nothing is left of them
func clear() -> void:
	stop(); fall_n = 0; last = false
	if S and is_instance_valid(S): S.queue_free()
	S = null; _hand = null; _girl = null

## the way home from here, or as near to it as leaves them room
func _way() -> Vector2:
	var p := _at; var home := -p.normalized() if p.length() > 1.0 else Vector2(0, 1)
	var Ca = C._n("Castle"); var wall: float = (Ca.outer_r() if Ca else 10.0) + 1.0
	var best := home; var score := -1e9
	for i in 13:
		var a := (ceili(i / 2.0) * 0.26) * (1.0 if i % 2 else -1.0)
		var d := home.rotated(a); var s := -absf(a) * 0.8
		for k in [1.5, 3.0, 4.5, 6.0]:
			var q: Vector2 = p + d * k
			if p.length() > wall and q.length() < wall: s -= 2.0
			s -= _blocked(q, 1.0) * 1.5
			var W = C._n("World")
			if W and W.has_method("water_at") and W.water_at(q.x, q.y) - C.ground_y(q.x, q.y) > 0.4: s -= 1.0
			s -= maxf(0.0, absf(C.ground_y(q.x, q.y) - C.ground_y(p.x, p.y)) - k * 0.45)
		if s > score: score = s; best = d
	return best

## 1 where a tower, a house or a rock stands
func _blocked(q: Vector2, r: float) -> float:
	for t in C.towers(): if Vector2(float(C.ev(t, "x")), float(C.ev(t, "z"))).distance_to(q) < 2.9 + r: return 1.0
	var W = C._n("World")
	if W and W.get("solids") != null and W.solids.push(q.x, q.y, r * 0.6, C.ground_y(q.x, q.y)).distance_to(q) > 0.05: return 1.0
	return 0.0

## the side to watch from: across the way they drag him, as near as can be to where the eye is, with the least in between
func _view() -> float:
	var base := atan2(_dir.x, _dir.y); var best: float = C.cam_yaw; var score := -1e9
	var y0: float = C.cam_yaw; var p0: float = C.cam_pitch; C.cam_pitch = -0.2
	var foes := []
	C.for_foes(C.x, C.z, 8.0, func(e): foes.append(Vector2(e.x - C.x, e.z - C.z)))
	for i in 12:
		var off := PI / 2 * (1 if i % 2 else -1) + (i / 2 - 2.5) * 0.24
		C.cam_yaw = base + off
		var eye: Vector3 = C.cam_eye(); var d := Vector2(eye.x - C.x, eye.z - C.z)
		var s := minf(d.length(), 6.0) * 0.6 - absf(angle_difference(y0, C.cam_yaw)) * 0.25 - absf(absf(off) - PI / 2) * 0.3
		for f: Vector2 in foes: if f.dot(d.normalized()) > 0.5 and absf(f.cross(d.normalized())) < 1.6: s -= 0.12
		if s > score: score = s; best = C.cam_yaw
	C.cam_yaw = y0; C.cam_pitch = p0
	return best

# ================================================================================================= one frame
func step(dt: float, real_dt: float) -> void:
	var k := T / float(C.CAP_RESPAWN)
	u = (C.CAP_RESPAWN - C.down_t) * k; real += real_dt
	if on:
		var B = C._n("Battle"); var st := str(B.get("state")) if B else ""
		if st == "victory" or (st in ["breach", "defeat"] and not last): stop()
	if last and on: u = minf(real * 0.92, T)   # (the defeat's slow motion must not hold them)
	_body(dt)
	if on:
		if last: _mourn(dt)
		else: _carry(dt)
		S.update(real_dt)
		_film(real_dt)
		_overlay(real_dt)

func once(id: String, at: float) -> bool:
	if u < at or _done.has(id): return false
	_done[id] = true; return true

func _floor(q: Vector2) -> float: return C.move.floor_at(q.x, q.y, C.y + 0.4)
func _g3(q: Vector2, up := 0.0) -> Vector3: return Vector3(q.x, _floor(q) + up, q.y)

## his body: where it lies and how
func _body(dt: float) -> void:
	var face := atan2(-_dir.x, -_dir.y)   # his head toward home
	C.mvx = 0.0; C.mvz = 0.0
	if on and not last:
		if u >= CUT and not _home:
			_home = true
			var h: Vector2 = C.out_spot(0.0)
			_at = h + Vector2(0, 0.9); _dir = Vector2(0, -1); face = 0.0
			C.x = _at.x; C.z = _at.y; C.y = C.floor_at(C.x, C.z); C.move._p_t = -1.0
			C.cam_yaw = PI - 0.75 * _side; _side_home()
		var way := 0.0
		if not _home:
			var q := clampf((u - PULL) / (CUT - PULL), 0.0, 1.0); way = DRAG * (q - 0.045 * sin(q * TAU * 3.0))   # heave by heave
		else: way = 0.9 * sm(CUT - 0.1, CUT + 0.35, u)
		C.x = _at.x + _dir.x * way; C.z = _at.y + _dir.y * way
		if not _home and u > PULL and _blocked(Vector2(C.x, C.z) + _dir * 1.6, 0.4) > 0.0: _at -= _dir * dt * DRAG / (CUT - PULL); C.x = _at.x + _dir.x * way; C.z = _at.y + _dir.y * way
	var fl: float = C.floor_at(C.x, C.z)
	if C.y > fl + 0.05 and not _home: _vy -= 24.0 * dt; C.y = maxf(fl, C.y + _vy * dt)
	else: C.y = fl if _home or fl < C.y + 0.35 else C.y + 4.0 * dt; _vy = 0.0   # (dragged up a ledge, not snapped onto it)
	C.yaw = lerp_angle(_yaw0, face, sm(0.05, 0.95, u)) if not _home else 0.0
	C.vyaw = C.yaw
	var P := _pose_at(u)
	var flat := clampf(-P.bdP / (PI / 2), 0.0, 1.0)
	if flat > 0.3:   # he lies along the slope
		var f := Vector2(sin(C.yaw), cos(C.yaw)); var p := Vector2(C.x, C.z)
		P.bdP += atan2(C.floor_at(p.x - f.x, p.y - f.y) - C.floor_at(p.x + f.x * 1.2, p.y + f.y * 1.2), 2.2) * flat
	if dt > 0.0: C.cloth.step(dt)
	C.rig.apply(P, Vector3(C.x, C.y, C.z), C.yaw, 0.0, {}, C.arms.is_melee())
	if dt > 0.0: C.cloth.apply(dt)
	if C.shadow: C.shadow.update()
	if once("knees", 0.72): C.snd("capHurt", {"x": C.x, "z": C.z, "sev": 0, "possessed": on})
	if once("thud", 1.4):
		C.fx(&"smoke", [C.x, C.y + 0.25, C.z, 10, 1.3, [0.56, 0.5, 0.42], 0.5, 1.1, 0.7]); C.snd("capDown", {"x": C.x, "z": C.z})
		if on: C.cam_shake(0.22)

# ================================================================================================= the village
func _cast() -> void:
	ready_crew()
	S.visible = true
	for k in S.people: S.people[k].n.visible = false
	var H: Array = HANDS[(fall_n - 1) % HANDS.size()]
	_hand = S.person(H[0]); _girl = S.person("suzu")
	S.lit(_lamp, true, true)

## their stage, before it is needed (KsWarm draws it once behind the battle's load)
func ready_crew() -> void:
	_ready_screen()
	if S and is_instance_valid(S) and S.is_inside_tree(): return
	S = KsStorySet.new(); S.name = "Rescuers"; C._root.add_child(S); S.props(C._n("World"))
	for H in HANDS: S.person(H[0])
	var sz: KsStorySet.Puppet = S.person("suzu"); S.cry(sz, 0.01)
	_lamp = S.lamp(Vector3.ZERO, 0.34, false, 7.0); _lamp.power = 0.7
	S.visible = false

## KsWarm: everything of theirs on the screen for a few frames, too small to see
func show_tiny(cam: Camera3D) -> void:
	S.visible = true; var i := 0
	for k in S.people: S.people[k].n.visible = true; S.people[k].n.transform = _speck(cam, i); i += 1
	S.lit(_lamp, true, true); _lamp.n.visible = true; _lamp.n.global_transform = _speck(cam, i)
	for k in S.people: S.face(S.people[k], "asleep")
	S.cry(S.people.suzu, 0.7); S.update(0.0)
func _speck(cam: Camera3D, i: int) -> Transform3D:
	return cam.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.004), Vector3(0.02 * i, -0.4, -4.0))
func tiny_over() -> void:
	if on or S == null or not is_instance_valid(S): return
	S.visible = false; _lamp.n.scale = Vector3.ONE
	for k in S.people: S.face(S.people[k], "calm")

## a hand of theirs to a point in the world: two bones, the elbow kept out and down
static func reach(Q: KsStorySet.Puppet, sd: String, to: Vector3, out := 0.5) -> void:
	var inv := Q.sk.global_transform.affine_inverse(); var spg := Q.sk.get_bone_global_pose(Q.bi.spine)
	var sgn := 1.0 if sd == "L" else -1.0
	var qs := spg.basis.get_rotation_quaternion(); var s: Vector3 = spg * (Q.rest["uarm" + sd] as Vector3); var g := inv * to
	var v1: Vector3 = Q.rest["farm" + sd]; var v2: Vector3 = Q.rest["hand" + sd]; var l1 := v1.length(); var l2 := v2.length()
	var d := g - s; var l := clampf(d.length(), 0.08, l1 + l2 - 0.002); d = d.normalized()
	var pole := qs * Vector3(sgn * out, -0.6, -0.5); pole = (pole - d * pole.dot(d)).normalized()
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var e := s + d * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x)); var h := s + d * l
	var q1 := Quaternion(v1.normalized(), (qs.inverse() * (e - s)).normalized()); var g1 := qs * q1
	Q.sk.set_bone_pose_rotation(Q.bi["uarm" + sd], q1)
	Q.sk.set_bone_pose_rotation(Q.bi["farm" + sd], Quaternion(v2.normalized(), (g1.inverse() * (h - e)).normalized()))

func _body_pt(bone: String, off := Vector3.ZERO) -> Vector3:
	var R: CapRig = C.rig
	return R.g.transform * (R.skel.get_bone_global_pose(R.bi[bone]) * off)

func _face_to(Q: KsStorySet.Puppet, p: Vector2, to: Vector2, lean := 0.0) -> void:
	var d := to - p; Q.at(_g3(p), atan2(d.x, d.y) if d.length() > 0.01 else 0.0, Vector3(lean, 0, 0))

func _lamp_at(Q: KsStorySet.Puppet, sd := "L") -> void:
	var p := Q.world("hand" + sd); _lamp.n.global_position = p - Vector3(0, 0.36, 0); _lamp.n.rotation = Vector3(sin(real * 7.0) * 0.12, 0, cos(real * 5.0) * 0.12)

func _run(Q: KsStorySet.Puppet, p: Vector2, to: Vector2, ph: float) -> void:
	Q.clear(); Q.n.visible = true
	S.stride(Q, ph, 1.7); Q.b("spine", Vector3(0.3, 0, 0)); Q.b("head", Vector3(-0.2, 0, 0)); _face_to(Q, p, to)

func _kneel(Q: KsStorySet.Puppet, k := 1.0, bend := 0.5) -> void:
	var th: float = (Q.rest.shinL as Vector3).length()
	Q.b("hips", Vector3(0.1 * k, 0, 0), Vector3(0, -(th + 0.02) * k, 0))
	for sd in ["L", "R"]: Q.b("leg" + sd, Vector3(-0.35 * k, 0, 0)); Q.b("shin" + sd, Vector3(1.85 * k, 0, 0))
	Q.b("spine", Vector3(bend * k, 0, 0))

func _carry(dt: float) -> void:
	var body := Vector2(C.x, C.z); var side := Vector2(-_dir.y, _dir.x) * _side; var sc: float = 0.98 * _scl() / 1.5
	if not _home:
		_hand.n.visible = u > RUN; _girl.n.visible = u > RUN; _lamp.n.visible = u > RUN
		if u <= RUN: return
		var post := body + _dir * (1.0 + 0.72) * sc; var gpost := body + side * 1.15 - _dir * 0.35   # (beside his belly: nearer his head the one who carries hides her)
		if u < GRAB:
			var q := (u - RUN) / (GRAB - RUN); q = 1.0 - pow(1.0 - q, 1.35)
			var a := post + _dir * 6.4 + side * 0.4; var b := gpost + _dir * 7.0 + side * 0.9
			_run(_hand, a.lerp(post, q), body, u * 5.2); _run(_girl, b.lerp(gpost, clampf(q * 1.04, 0, 1)), body, u * 6.6)
		else:
			_haul(post, body); _girl.clear(); _girl.n.visible = true
			var w := 1.0 if u > PULL else 0.0
			S.stride(_girl, u * 3.0, 0.75 * w); _girl.b("spine", Vector3(0.24, 0, 0)); _girl.b("head", Vector3(0.12, 0.0, 0))
			_face_to(_girl, gpost + _dir * 0.25 * sin(u * 2.0) * w, body + _dir * 0.3)
			reach(_girl, "R" if _side > 0 else "L", _body_pt("spine", Vector3(0, 0.3, 0.12)))
		var lh := "L" if _side > 0 else "R"
		_girl.b("uarm" + lh, Vector3(-1.35, 0, 0.2 if lh == "L" else -0.2)); _girl.b("farm" + lh, Vector3(-0.35, 0, 0)); _lamp_at(_girl, lh)
		S.face(_hand, "sad"); S.face(_girl, "afraid"); S.cry(_girl, 0.75 * sm(RUN, RUN + 0.2, u) * (1.0 - sm(GRAB - 0.1, GRAB + 0.3, u)))
		_crackers()
		if u > PULL:   # his heels plough the ground
			_bang -= dt
			if _bang <= 0.0:
				_bang = 0.16
				if C.wade() > 0.25: C.ground_splash(C.x, C.z, 0.35)
				else: C.fx(&"smoke", [C.x - _dir.x * 1.2, C.y + 0.12, C.z - _dir.y * 1.2, 1, 0.8, [0.6, 0.54, 0.45], 0.4, 0.8, 0.3])
				if not _done.has("scrape%d" % int(u * 2.0)): _done["scrape%d" % int(u * 2.0)] = true; C.snd("dash", {"x": C.x, "z": C.z, "soft": true})
		return
	# home: laid down, seen to, and on his feet
	var up := sm(6.3, 6.8, u); var hs := Vector2(-1.0, 0.0) * _side
	var by := body + Vector2(0, -1.0 * sc * 1.72)
	_haul(by - Vector2(0, 0.5) * sm(CUT + 0.4, CUT + 0.8, u), body, 1.0 - sm(CUT + 0.35, CUT + 0.75, u))
	S.face(_hand, "happy" if u > 5.9 else "calm")
	var gp := body - hs * 1.0 + Vector2(0, -0.45); _girl.clear(); _girl.n.visible = true
	_kneel(_girl, 1.0 - up, 0.35); _face_to(_girl, gp - hs * 0.5 * up, body + Vector2(0, -0.5 * (1.0 - up)))
	var near := "L" if _side < 0 else "R"; var far := "R" if near == "L" else "L"
	if u < 5.75: reach(_girl, near, _body_pt("spine", Vector3(0, 0.22, 0.14)))
	else: _girl.b("uarm" + near, Vector3(-0.5 * (1.0 - up), 0, 0)); _girl.b("farm" + near, Vector3(-0.5, 0, 0))
	_girl.b("uarm" + far, Vector3(-1.2 - 0.5 * up, 0, 0)); _girl.b("farm" + far, Vector3(-0.5, 0, 0)); _girl.b("head", Vector3(0.25 - 0.55 * up, 0, 0)); _lamp_at(_girl, far); _lamp.n.visible = true
	if u < 5.6: S.face(_girl, "sad")
	else: S.face(_girl, "happy")
	S.cry(_girl, 0.0)
	if once("heal", 5.2): C.snd("repair", {"x": C.x, "z": C.z, "possessed": true})
	if u > 5.1 and u < 6.3:   # warm light rises over him
		_bang -= dt
		if _bang <= 0.0:
			_bang = 0.09; var a := randf() * TAU; var r := 0.3 + randf() * 0.6
			C.fx(&"glow", [C.x + cos(a) * r, C.y + 0.2 + (u - 5.1) * 1.1 + randf() * 0.4, C.z - 0.6 + sin(a) * r, 0.42, [1.5, 2.6, 1.1] if randf() < 0.6 else [3.0, 2.2, 0.9], 0.5])
	if once("up", 6.86): C.fx(&"ring", [C.x, C.y + 0.15, C.z, 3, [3, 2.4, 1], 0.6]); C.fx(&"glow", [C.x, C.y + 1.6, C.z, 3.2, [3, 2.4, 1], 0.3])

## the one who carries: bent over him, both hands under his arms (k 1), or straightening up (k 0)
func _haul(p: Vector2, body: Vector2, k := 1.0) -> void:
	var gr := sm(GRAB, GRAB + 0.25, u) * k; _hand.n.visible = true
	bend(S, _hand, _g3(p), atan2(body.x - p.x, body.y - p.y), gr, 1.0 if u > PULL and not _home else 0.0, u, _body_pt("armL.up", Vector3(0.03, -0.05, 0)), _body_pt("armR.up", Vector3(-0.03, -0.05, 0)))

## (KsMate draws the friend's helper with it too) al, ar: under his arms
static func bend(set_: KsStorySet, Q: KsStorySet.Puppet, p: Vector3, yaw: float, gr: float, w: float, t: float, al: Vector3, ar: Vector3) -> void:
	Q.clear()
	set_.stride(Q, -t * 2.2 * 2.0, 0.6 * w, false)
	Q.b("hips", Vector3(0.35 * gr, 0, 0), Vector3(0, -0.11 * gr + 0.015 * sin(t * 4.4 * TAU) * w, -0.05 * gr))
	for sd in ["L", "R"]: if w == 0.0: Q.b("leg" + sd, Vector3(-0.7 * gr, 0, 0)); Q.b("shin" + sd, Vector3(0.85 * gr, 0, 0))
	Q.b("spine", Vector3(0.75 * gr + 0.05 * sin(t * 2.2 * TAU) * w, 0, 0)); Q.b("head", Vector3(-0.45 * gr, 0, 0))
	Q.at(p, yaw)
	if gr > 0.02: reach(Q, "R", al); reach(Q, "L", ar)
	else: Q.b("uarmL", Vector3(-0.35, 0, 0.12)); Q.b("uarmR", Vector3(-0.35, 0, -0.12)); Q.b("farmL", Vector3(-0.7, 0, 0)); Q.b("farmR", Vector3(-0.7, 0, 0))

## is he being dragged just now (what a friend's copy is told)
func hauled() -> bool: return on and not last and u > GRAB + 0.1 and u < CUT

## a string of firecrackers: noise, sparks, smoke, and the foes round him give way for a moment
func _crackers() -> void:
	for i in 7:
		if once("cr%d" % i, 1.5 + i * 0.09):
			var a := i * 2.4; var p := _at + Vector2(cos(a), sin(a)) * (1.8 + 0.25 * i); var y := _floor(p)
			C.fx(&"sparks", [p.x, y + 0.4, p.y, 9, 6, [4.2, 2.4, 0.8], 0.4, 0.07]); C.fx(&"smoke", [p.x, y + 0.4, p.y, 2, 1.2, [0.7, 0.66, 0.6], 0.42, 1.1, 1.0])
			if i % 2 == 0: C.snd("musket", {"x": p.x, "z": p.y})
	for q in [["shove1", 1.55, 3.0], ["shove2", 2.4, 2.0]]:
		if not once(q[0], q[1]): continue
		var Cb = C._n("Combat")
		if Cb: C.for_foes(C.x, C.z, 5.0, func(e): if C.ev(e, "alive", true): Cb.knock(e, q[2]))

## the last heart: they come too late
func _mourn(_dt: float) -> void:
	var body := Vector2(C.x, C.z); var side := Vector2(-_dir.y, _dir.x) * _side
	_hand.n.visible = u > 1.2; _girl.n.visible = u > 1.2; _lamp.n.visible = u > 1.2
	if u <= 1.2: return
	var post := body + _dir * 1.9 - side * 0.5; var gpost := body + side * 0.95 + _dir * 0.55; var q := sm(1.2, 2.3, u)
	if q < 0.98:
		_run(_girl, (gpost + _dir * 6.5).lerp(gpost, q), body, u * 6.6); _run(_hand, (post + _dir * 7.0).lerp(post, q), body, u * 5.2)
	else:
		var kn := sm(2.27, 2.6, u)
		_girl.clear(); _kneel(_girl, kn, 0.7); _girl.b("head", Vector3(0.35 * kn, 0, 0)); _face_to(_girl, gpost, body + _dir * 0.7); reach(_girl, "R" if _side > 0 else "L", _body_pt("spine", Vector3(0, 0.25, 0.14)))
		_hand.clear(); _kneel(_hand, sm(2.6, 3.1, u), 0.3); _hand.b("head", Vector3(0.6 * sm(2.5, 3.0, u), 0, 0)); _face_to(_hand, post, body)
	var lh := "L" if _side > 0 else "R"
	_girl.b("uarm" + lh, Vector3(lerpf(-1.3, -0.5, sm(2.4, 3.0, u)), 0, 0)); _girl.b("farm" + lh, Vector3(-0.35, 0, 0)); _lamp_at(_girl, lh)
	S.face(_hand, "sad"); S.face(_girl, "sad" if u > 2.4 else "afraid"); S.cry(_girl, 0.7 * (1.0 - sm(2.3, 2.7, u)))
	_crackers()
	if once("dark", 3.1): S.lit(_lamp, false)

# ================================================================================================= the picture
func _side_home() -> void:   # the freer side to swing round him on
	var a: float = C.cam_yaw; var e1: Vector3 = C.cam_eye(); C.cam_yaw = -a; var e2: Vector3 = C.cam_eye(); var c := Vector3(C.x, C.y, C.z)
	C.cam_yaw = a if e1.distance_to(c) >= e2.distance_to(c) - 0.5 else -a

func _film(real_dt: float) -> void:
	var cam: Camera3D = C.camera
	if cam == null: return
	C.arms.view_model(C, false, real_dt)
	var tight := 0.0; var low := 0.0; var aim := Vector3(C.x, C.y, C.z); var fov := _fov0
	if not _home:
		var k := sm(0.0, 1.5, u)
		C.cam_yaw = lerp_angle(_cyaw0, _cyaw, k) + (0.1 * sm(1.5, CUT, u)); C.cam_pitch = lerpf(_cp0, -0.16, k)
		tight = k * (0.36 - 0.08 * sm(GRAB, CUT, u) + (0.1 * sm(2.0, 3.5, u) if last else 0.0)); low = k; fov = lerpf(_fov0, 52.0, k)
		aim += Vector3(_dir.x, 0, _dir.y) * 0.8 * sm(1.0, 2.6, u)
	else:
		var k := sm(5.75, 6.95, u); var a0: float = C.cam_yaw if not _done.has("a0") else _done.a0
		_done.a0 = a0
		C.cam_yaw = lerpf(a0, 0.0, k); C.cam_pitch = lerpf(-0.12, -0.25, k)
		tight = 0.42 * (1.0 - k); low = 1.0 - k; fov = lerpf(50.0, float(C.opts_().get("fov", 75.0)) - 4.0, k)
		aim += Vector3(0, 0, -0.7) * (1.0 - sm(5.6, 6.4, u))
	var eye: Vector3 = C.cam_eye()
	var look := aim + Vector3.UP * lerpf(2.2, 0.75 if not _home else lerpf(0.6, 1.5, sm(5.6, 6.6, u)), low)
	var play := Vector3(C.x + sin(C.cam_yaw) * 5.0, C.y + 2.2 + sin(C.cam_pitch) * 5.0, C.z + cos(C.cam_yaw) * 5.0)
	look = play.lerp(look, low)
	eye = eye.lerp(aim + Vector3.UP * 1.0, tight); eye.y = maxf(eye.y - 1.0 * low, C.ground_y(eye.x, eye.z) + 0.7)
	cam.global_position = eye
	if eye.distance_to(look) > 0.05: cam.look_at(look)
	cam.fov = fov
	C._eye_ok = false

# ================================================================================================= the screen
func _ready_screen() -> void:
	if ui == null:
		ui = CanvasLayer.new(); ui.layer = 14; add_child(ui)
		_black = ColorRect.new(); _black.color = Color.BLACK; _black.set_anchors_preset(Control.PRESET_FULL_RECT); _black.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(_black)
		hearts = Hearts.new(); hearts.set_anchors_preset(Control.PRESET_FULL_RECT); hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(hearts)
		_say = Kit.label("", 32, Color("#fff1d6"), Kit.serif); _who = Kit.label("", 22, Color("#e8c98a"), Kit.serif)
		for q in [[_who, -226.0, -192.0], [_say, -198.0, -150.0]]:
			var l: Label = q[0]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.anchor_right = 1.0; l.anchor_top = 1.0; l.anchor_bottom = 1.0; l.offset_top = q[1]; l.offset_bottom = q[2]; ui.add_child(l)
		ui.visible = false

func _screen() -> void:
	_ready_screen(); ui.visible = true; _black.color.a = 0.0; _say.modulate.a = 0.0; _who.modulate.a = 0.0
	var w: Array = WORDS[(fall_n - 1) % WORDS.size()]
	_say.text = w[0]; _who.text = w[1]

func _overlay(real_dt: float) -> void:
	hearts.update(real_dt, real)
	var F = C._n("FX")
	if F and F.get("look"): F.look.desat = 0.6 * sm(0.1, 1.2, u) * (1.0 - sm(CUT + 0.2, 6.3, u) if not last else 1.0)
	var dim := 0.26 * sm(0.2, 1.3, u)
	if last: _black.color.a = dim + 0.2 * sm(3.0, 3.8, u); return
	_black.color.a = dim * (1.0 - sm(5.2, 6.0, u)) + (1.0 - dim) * sm(CUT - 0.28, CUT - 0.02, u) * (1.0 - sm(CUT + 0.05, CUT + 0.35, u))
	var a := sm(5.15, 5.4, u) * (1.0 - sm(6.5, 6.85, u)); _say.modulate.a = a; _who.modulate.a = a

## his hearts, large: the one he lost beats twice, cracks, and falls out of its frame in two halves and splinters
class Hearts extends Control:
	var ON: Texture2D = load("res://assets/ui/hud/heart_big.svg")
	var OFF: Texture2D = load("res://assets/ui/hud/heart_big_off.svg")
	const CRACK := [Vector2(0.5, 0.2), Vector2(0.44, 0.32), Vector2(0.56, 0.42), Vector2(0.43, 0.54), Vector2(0.55, 0.66), Vector2(0.47, 0.78), Vector2(0.5, 0.95)]
	var n := 0           # hearts he had (0: none are lost here)
	var t := -1.0
	var bits := []
	var dark := false
	func start(had: int, last_: bool) -> void: n = had; t = 0.0 if had > 0 else -1.0; bits = []; dark = last_; visible = had > 0; queue_redraw()
	func quit() -> void: t = -1.0; visible = false
	func update(_dt: float, real_: float) -> void:
		if n <= 0 or t < 0.0: return
		var was := t; t = real_
		if was < BREAK and t >= BREAK:
			Nb.do("Sfx", "play", ["plateBreak", {"possessed": true}])
			var r := RandomNumberGenerator.new(); r.seed = 7
			for i in 16: bits.append([Vector2(r.randf_range(-0.2, 0.2), r.randf_range(-0.3, 0.25)), Vector2(r.randf_range(-1.1, 1.1), r.randf_range(-1.5, 0.1)), r.randf_range(0.03, 0.08), r.randf() * TAU, r.randf_range(-7, 7)])
		visible = t < 4.4; queue_redraw()
	func _half(c: Vector2, s: float, left: bool, off: Vector2, rot: float, a: float) -> void:
		var uv := PackedVector2Array(); uv.append(Vector2(0.0 if left else 1.0, 0.0)); uv.append(Vector2(0.5, 0.0))
		for p: Vector2 in CRACK: uv.append(p)
		uv.append(Vector2(0.5, 1.0)); uv.append(Vector2(0.0 if left else 1.0, 1.0))
		var pts := PackedVector2Array(); var piv := Vector2(0.3 if left else 0.7, 0.5)
		for p in uv: pts.append(c + off + ((p - piv).rotated(rot) + piv - Vector2(0.5, 0.5)) * s)
		draw_colored_polygon(pts, Color(1, 1, 1, a), uv, ON)
	func _draw() -> void:
		if n <= 0 or t < 0.0: return
		var a := smoothstep(0.35, 0.7, t) * (1.0 - smoothstep(3.7, 4.3, t)); if a <= 0.0: return
		var sz := size.y * 0.18; var gap := sz * 1.12; var y := size.y * 0.232 - sz * 0.12 * smoothstep(0.35, 0.9, t)
		var total := 3
		for i in total:
			var c := Vector2(size.x * 0.5 + (i - 1) * gap, y); var lost := i == n - 1
			var s := sz * (1.0 if not lost else 1.1)
			if i < n - 1 or i > n - 1:
				draw_texture_rect(ON if i < n - 1 else OFF, Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(1, 1, 1, a * (0.85 if i < n - 1 else 0.6))); continue
			var beat := 0.0
			for b in [0.5, 0.7, 1.1, 1.3]: beat += exp(-absf(t - b - 0.05) * 16.0)
			if t < BREAK:
				s *= 1.0 + 0.16 * beat; var sh := smoothstep(1.2, BREAK, t); c += Vector2(sin(t * 90.0), cos(t * 77.0)) * sz * 0.02 * sh
				draw_texture_rect(ON, Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(1.0 + 0.5 * beat, 1.0 + 0.2 * beat, 1.0 + 0.2 * beat, a))
				var m := int(ceilf(sh * CRACK.size()))
				if m > 1:
					var ln := PackedVector2Array(); for k in m: ln.append(c + (CRACK[k] - Vector2(0.5, 0.5)) * s)
					draw_polyline(ln, Color(1, 0.95, 0.8, a), sz * 0.035, true)
				continue
			var q := t - BREAK; var fade := a * (1.0 - smoothstep(0.45, 0.95, q)); s = sz * 1.1
			draw_texture_rect(OFF, Rect2(c - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), false, Color(1, 1, 1, a * 0.8 * smoothstep(0.0, 0.4, q)))
			if q < 0.18: draw_circle(c, sz * (0.5 + 3.0 * q), Color(1, 0.55, 0.4, a * 0.5 * (1.0 - q / 0.18)))
			if fade > 0.0:
				for sd in [true, false]:
					var d := -1.0 if sd else 1.0
					_half(c, s, sd, Vector2(d * sz * (0.04 + 0.12 * q), sz * (-0.3 * q + 2.3 * q * q)), d * (0.1 + 0.22 * q) * minf(1.0, q * 4.0), fade)
				for b in bits:
					var p: Vector2 = c + (b[0] + b[1] * q + Vector2(0, 1.7 * q * q)) * sz; var r: float = b[2] * sz; var g: float = b[3] + b[4] * q
					draw_colored_polygon(PackedVector2Array([p + Vector2(r, 0).rotated(g), p + Vector2(r * 0.8, 0).rotated(g + 2.2), p + Vector2(r * 0.9, 0).rotated(g + 4.1)]), Color(0.95, 0.16, 0.2, fade))
