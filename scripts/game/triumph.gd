class_name KsTriumph
extends Node3D
## A realm is won (Battle "victory", after its last boss): before the results, a dozen seconds that belong to him. Night falls (World.day does that by itself),
## the people of the castle run out to him with lanterns, he raises his weapon, and fireworks (KsHanabi) open over the castle.
##   0 .. CUT   from the castle's side: he stands against the last light, and they run to him past the eye
##   CUT ..     from behind them all: the castle with its lit windows, and the sky over it
##   SHOW       the results come up over the picture, which goes on behind them until he goes on
## Any key or click brings the results at once. Only a picture: nothing here is known to the battle, the save or a friend's copy. Child of Game (Game.triumph).

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
const CUT := 3.7
const FIRST := 2.5         # s before a key can skip it; QUIET s without one must come before; from PRESSED s on any key will do
const QUIET := 0.6
const PRESSED := 7.0
const SHOW := 12.5
## who comes, where each stands by him [to his right, towards the castle] (m), when he starts to run, how he cheers, with a lantern?
const CROWD := [["suzu", "suzu", 1.25, 0.25, 0.0, 1.25, true], ["farmer", "farmer", -2.1, 0.9, 0.25, 1.0, false], ["mother", "mother", 2.7, 1.2, 0.35, 0.9, true], ["granny", "granny", -3.5, 0.1, 0.55, 0.55, true],
	["farmer", "farmer_b", 4.0, 0.2, 0.5, 1.1, false], ["mother", "mother_b", -4.7, 1.6, 0.75, 1.0, false]]

var on := false
var t := 0.0
var _last := 0.0          # when a key was last touched
var shown := false                 # the results are up
var _done_cb: Callable
var _mine := -1
var S: KsStorySet
var fire: KsHanabi
var C: Node
var _lamps := {}
var _lamb: KsStorySet.Puppet
var _glow: OmniLight3D              # their lanterns on his face
var _d := Vector3.BACK              # from the castle out to him
var _side := Vector3.RIGHT          # his right as he looks at the castle
var _r := 20.0                      # how far out he stands
var _top := 14.0
var _far := 9.8                     # how far the eye may draw back behind him
var _n := 0
var _P := CapPose.new()
var _from := CapPose.new()
var _up: CapPose
var _hint: Label
var _layer: CanvasLayer
var _rng := RandomNumberGenerator.new()
var _booms: Array = []              # [in s, where, big]: sound takes its time

static func sm(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)

## done: what comes after (the results), called once
## at: where he stands, from a friend whose battle it is (stand())
func begin(done: Callable, at: Variant = null) -> bool:
	C = Nb.node("Captain"); var W := Nb.node("World"); var B := Nb.node("Battle"); var G := get_parent()
	if on: return true
	if C == null or C.rig == null or W == null or not W.get("built_ok") or G.camera == null: return false
	on = true; shown = false; t = 0.0; _last = 0.0; _n = 0; _booms.clear(); _done_cb = done; _mine = B.nth; _rng.seed = 7 + B.nth
	if C.mode == "down": C.respawn()
	if C.pilot != null: C.set_pilot("")
	if C.mode == "tower": C.leave_tower(false, true)
	C.mode = "idle"; C.leap = {}; C.in_tower = null; C.act = null; C.order = null; C.air = false; C.vy = 0.0; C.mvx = 0.0; C.mvz = 0.0
	if C.tpa: C.tpa.hide()
	C.rig.g.visible = true; C.rig.weapon.visible = true
	if at is Array and at.size() == 3 and at.all(func(v): return (v is float or v is int) and is_finite(v)) and Vector2(at[0], at[1]).length() > 0.5: _d = Vector3(at[0], 0, at[1]).normalized(); _r = clampf(at[2], 18.0, 62.0)
	elif _stood != B.nth: stand()
	_settle()
	_from.copy_from(C.stance_pose() if C.arms.is_melee() else C.carry_pose())
	_up = CapPose.make({"h": [-0.34, 1.98, 0.16], "b": [0.10, 1.0, 0.10], "e": [0, -0.1, 1], "free": [0.44, 0.98, 0.10], "L": 0.0, "spPitch": -0.12, "headPitch": -0.34, "lt": 0.16, "rt": -0.14, "lk": 0.05, "rk": 0.06, "la": 0.10, "ra": 0.10})
	C.staged = _body
	_cast()
	if fire == null: fire = KsHanabi.new(); add_child(fire); fire.on_burst = _burst
	if _layer == null:
		_layer = CanvasLayer.new(); _layer.layer = 16; add_child(_layer)
		_hint = preload("res://scripts/ui/kit.gd").label("Any key", 22, Color(1, 0.95, 0.85, 0.75)); _hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 34); _hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; _layer.add_child(_hint)
	_hint.modulate.a = 0.0
	var K := Nb.node("Cam")
	if K: K.mode = "cine"
	G.cine.bars(true)
	return true

## where he stands, found once for a battle: [towards x, towards z, how far]
var _stood := -1
func stand() -> Array:
	C = Nb.node("Captain"); var W := Nb.node("World")
	if C and W and W.get("built_ok"): _place(W); _stood = Nb.node("Battle").nth
	return [_d.x, _d.z, _r]

## where he stands: on the side of the last boss's gate, so the last light is behind him, with nothing between the eye and the castle
func _place(W: Node) -> void:
	var R: float = Nb.node("Castle").outer_r(); _top = maxf(8.0, float(Nb.node("Castle").top))
	_r = clampf(maxf(R + 11.0, _top * 1.2), 18.0, 52.0)   # (the ring of spikes ends 2.9 m outside R)
	var g: float = W.map.gates[Nb.node("Waves").boss_gate(W.map_index, int(W.map.get("waves", 50)))].a; var best := -1e9
	var near := _r
	for i in 41:
		for more: float in [0.0, 5.0, 10.0]:
			var a := g + ceili(i / 2.0) * 0.155 * (1.0 if i % 2 else -1.0); var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x); var r: float = near + more; var v: float = -absf(a - g) * 0.7 - more * 0.06
			if v <= best: continue   # (it only ever gets worse from here)
			for q in [[0.0, 0.0, 1.5], [2.4, -0.6, 1.0], [-2.4, -0.6, 1.0], [4.4, -0.8, 0.8], [-4.6, -1.0, 0.8], [1.5, 5.5, 1.4], [0.8, -6.0, 1.0]]:
				var p: Vector3 = d * (r + q[1]) + s * q[0]; v -= _blocked(Vector2(p.x, p.z), q[2]) * 1.5
				v -= maxf(0.0, W.water_at(p.x, p.z) - W.ground_y(p.x, p.z)) * 4.0 if W.has_method("water_at") else 0.0
			if v <= best: continue
			# both eyes look along this line: a ruin's wall is thin, so it is felt for all the way
			for j in 11:
				var u := -7.5 + j * 1.6; if _blocked(_ground(d * (r + u) + s * (1.1 if u > 0.0 else 0.5)), 2.0) > 0.5: v -= 1.2
			if v <= best: continue
			# a tower is broad above its foot: none near the eye, none between it and the castle
			var e := _ground(d * (r + 8.0) + s * 2.2); var h := _ground(d * (r - 2.0))
			for t_ in C.towers():
				var tp := Vector2(float(C.ev(t_, "x")), float(C.ev(t_, "z"))); v -= clampf(7.0 - Geometry2D.get_closest_point_to_segment(tp, e, h).distance_to(tp), 0.0, 4.0) * 0.8
			v -= absf(W.ground_y(d.x * r, d.z * r) - W.ground_y(d.x * (r + 9.0), d.z * (r + 9.0))) * 0.5
			if v > best: best = v; _d = d; _r = r

func _settle() -> void:
	_side = Vector3(-_d.z, 0, _d.x); _top = maxf(8.0, float(Nb.node("Castle").top))
	_far = 5.2
	while _far < 9.8:   # back as far as nothing stands there; a tower's banners hang well outside its foot
		var at := _ground(_d * (_r + _far + 0.6) + _side * 2.4)
		if _blocked(at, 3.4) > 0.5 or C.towers().any(func(q): return Vector2(float(C.ev(q, "x")), float(C.ev(q, "z"))).distance_to(at) < 9.5): break
		_far += 0.4
	_troops(true)
	var by := _side * (-1.15 if KsNet.co and KsNet.co.in_it and KsNet.co.guest else 0.0)   # (two friends stand side by side, in both pictures)
	C.x = _d.x * _r + by.x; C.z = _d.z * _r + by.z; C.y = C.floor_at(C.x, C.z); C.yaw = atan2(-_d.x, -_d.z); C.vyaw = C.yaw; C.cam_yaw = C.yaw
	if C.get("cloth") and C.cloth.has_method("reset"): C.cloth.reset()

## his troops make room: whoever stands in the picture steps out to its two sides and looks home. Time stands still for them; on stop() they are back where they stood
var _moved: Array = []
func _troops(out: bool) -> void:
	for q in _moved: if is_instance_valid(q[0]): q[0].x = q[1]; q[0].y = q[2]; q[0].z = q[3]; q[0].yaw = q[4]
	_moved.clear()
	if not out: return
	get_parent().interp.clear()
	for u in Nb.node("Units").list:
		var p := Vector3(u.x, 0, u.z) - _d * _r; var a := p.dot(_side); var b := p.dot(_d)
		if absf(a) > 7.0 or b < -9.0 or b > _far + 5.0: continue
		_moved.append([u, u.x, u.y, u.z, u.yaw]); var k := _moved.size(); var sg := 1.0 if a > 0.0 else -1.0
		var to := _d * (_r + clampf(b, -4.0, 1.5)) + _side * sg * (7.0 + 1.5 * (k % 3))
		if _blocked(_ground(to), 0.5) > 0.5: to += _side * sg * 4.0
		u.x = to.x; u.z = to.z; u.y = C.ground_y(to.x, to.z); u.yaw = atan2(-to.x, -to.z)

## something stands within r of q (push() can be nothing in a tight place: deep() never is)
func _blocked(q: Vector2, r: float) -> float:
	for t_ in C.towers(): if Vector2(float(C.ev(t_, "x")), float(C.ev(t_, "z"))).distance_to(q) < 2.9 + r: return 1.0
	return 1.0 if Nb.node("World").solids.deep(q.x, q.y, r * 0.75, C.ground_y(q.x, q.y)) > 0.05 else 0.0

static func _ground(p: Vector3) -> Vector2: return Vector2(p.x, p.z)

func _cast() -> void:
	if S == null or not is_instance_valid(S):
		S = KsStorySet.new(); S.name = "People"; add_child(S); S.props(Nb.node("World"))
		for q in CROWD:
			var P := S.person(q[0], q[1])
			if q[1] == "farmer_b": S.hat(P)
			if q[6]: _lamps[q[1]] = S.lamp(Vector3.ZERO, 0.32, false, 4.5 if q[0] == "suzu" else 0.0); _lamps[q[1]].power = 0.7
			S.cry(P, 0.01)
		_lamb = S.lamb()
	S.visible = true
	if _glow == null: _glow = OmniLight3D.new(); _glow.light_color = Color(1.0, 0.72, 0.42); _glow.omni_range = 8.0; _glow.omni_attenuation = 0.9; _glow.shadow_enabled = false; _glow.light_specular = 0.2; add_child(_glow)
	_glow.visible = true; _glow.global_position = Vector3(_d.x * _r, C.y + 1.9, _d.z * _r) - _d * 3.0 + _side * 1.3
	for k in _lamps: S.lit(_lamps[k], true, true)

## Game, every frame: real seconds (the fight is over; menus may hold the game's own clock)
func update(dt: float) -> void:
	if not on: return
	var B := Nb.node("Battle")
	if B == null or not B.active or B.state != "victory" or B.nth != _mine or get_parent().state != "battle": stop(); return
	t += dt
	if not shown:
		_hint.modulate.a = sm(FIRST, FIRST + 0.7, t)
		if t >= SHOW: finish()
	_glow.light_energy = 2.4 * sm(0.0, 1.6, t) * (0.94 + 0.06 * sin(t * 9.0) * sin(t * 5.3)) * lerpf(1.0, 0.45, sm(CUT, CUT + 0.01, t))
	_people(); S.update(dt); _shells(dt); _film()

func finish() -> void:
	if shown: return
	shown = true; t = maxf(t, CUT + 1.6); _hint.modulate.a = 0.0
	var D: Variant = Nb.v("World", "day")
	if D and D.hour < 57.0: D.show(57.0)
	get_parent().cine.bars(false); Nb.do("Hud", "show_hud", [false])
	_done_cb.call()

## any key goes on to the results: but whoever still fights as the boss falls is pressing keys for that. So nothing counts in the first seconds, and then
## only a press that comes after a moment of quiet; one who is still pressing after PRESSED seconds does mean it
func _input(e: InputEvent) -> void:
	if not on or shown or not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton): return
	var calm := t - _last; _last = t
	if t < FIRST or not e.is_pressed() or e.is_echo() or (calm < QUIET and t < PRESSED): return
	get_viewport().set_input_as_handled(); finish()

## he goes on, or somewhere else: nothing of it is left
func stop() -> void:
	if not on: return
	on = false
	if C: C.staged = Callable()
	_troops(false)
	if fire: fire.clear()
	if _glow: _glow.visible = false; _glow.light_energy = 0.0
	_booms.clear(); _hint.modulate.a = 0.0
	if S and is_instance_valid(S): S.queue_free()
	S = null; _lamps = {}; _lamb = null
	var G := get_parent()
	if not G.cine.on and G.cine._bars_on: G.cine.bars(false)
	var K := Nb.node("Cam")
	if K and K.mode == "cine": K.mode = "strategic"

# ------------------------------------------------------------------------------------------------- him (Captain.step calls this instead of his own)
func _body(dt: float) -> void:
	var k := sm(CUT + 1.0, CUT + 1.55, t); var P := _P
	P.lerp_from(_from, _up, k * k * (3.0 - 2.0 * k))
	P.h.y += 0.02 * sin(t * 2.1) * k + 0.05 * exp(-maxf(0.0, t - CUT - 1.55) * 3.0) * sin(maxf(0.0, t - CUT - 1.55) * 14.0); P.spPitch += 0.012 * sin(t * 1.7); P.headPitch += -0.10 * sm(CUT, CUT + 0.8, t)
	C.y = C.floor_at(C.x, C.z)
	if dt > 0.0: C.cloth.step(dt)
	C.rig.apply(P, Vector3(C.x, C.y, C.z), C.yaw, 0.0, {}, C.arms.is_melee())
	if dt > 0.0: C.cloth.apply(dt)
	if C.shadow: C.shadow.update()

# ------------------------------------------------------------------------------------------------- them
func _g(p: Vector3) -> Vector3: return Vector3(p.x, C.floor_at(p.x, p.z), p.z)

func _people() -> void:
	var me := _d * _r; var i := 0
	for q in CROWD:
		var P: KsStorySet.Puppet = S.people[q[1]]; i += 1
		var at := me + _side * float(q[2]) - _d * float(q[3]); var start := me - _d * 10.5 + _side * (float(q[2]) * 0.4 + (3.3 if q[2] > 0 else -2.0))
		var u := clampf((t - float(q[4])) / 2.2, 0.0, 1.0); P.clear(); var ph := t * (5.6 + 0.4 * (i % 3))
		if u < 1.0:
			var p := start.lerp(at, u); S.stride(P, ph, 1.7); P.b("spine", Vector3(0.24, 0, 0)); P.b("head", Vector3(-0.16, 0, 0)); P.at(_g(p), atan2(at.x - start.x, at.z - start.z)); S.face(P, "happy"); S.cry(P, 0.5)
			if q[6]: _hold(P, q[1], "R" if q[2] > 0 else "L", -1.3)
			else: P.b("uarmL", Vector3(-1.9 + 0.3 * sin(ph * PI), 0, 0.3))
			continue
		# round to the castle, and up with the arms; each in his own time, higher as a shell opens
		var joy: float = float(q[5]) * (0.55 + 0.45 * absf(sin(t * 0.8 + i * 1.9))) * (1.0 if t < 26.0 else 0.6); var b := t * 2.3 * (0.9 + 0.06 * (i % 3)) + i * 0.37; var hop := maxf(0.0, sin(b * PI)); hop = hop * (2.0 - hop)
		var turn := sm(0.0, 0.5, t - float(q[4]) - 2.2); var to_him := atan2(me.x - at.x, me.z - at.z); var home := atan2(-at.x, -at.z); var yaw := lerp_angle(atan2(at.x - start.x, at.z - start.z), lerp_angle(to_him, home, sm(CUT - 0.5, CUT + 0.3, t)), turn)
		P.at(_g(at) + Vector3.UP * 0.20 * hop * joy, yaw)
		var bend := (1.0 - hop) * 0.35 * joy
		for sd in ["L", "R"]: P.b("leg" + sd, Vector3(-bend, 0, 0)); P.b("shin" + sd, Vector3(bend * 1.9, 0, 0))
		P.b("hips", Vector3.ZERO, Vector3(0, -0.05 * bend, 0)); P.b("spine", Vector3(-0.10, 0.08 * sin(b * PI * 0.5), 0)); P.b("head", Vector3(-0.30, 0.1 * sin(t * 0.9 + i), 0))
		var lamp_hand := "" if not q[6] else ("R" if q[2] > 0 else "L")
		for sd in ["L", "R"]:
			if sd == lamp_hand: continue
			var s := 1.0 if sd == "L" else -1.0; P.b("uarm" + sd, Vector3(-2.5 - 0.35 * hop * joy, 0, s * (0.28 + 0.14 * sin(b * PI + s)))); P.b("farm" + sd, Vector3(-0.35 + 0.3 * sin(b * PI * 1.0 + s), 0, 0))
		if q[6]: _hold(P, q[1], lamp_hand, -2.05 - 0.2 * hop)
		S.face(P, "happy"); S.cry(P, 0.35 + 0.35 * hop)
	# the little clockwork lamb between their feet
	var la := me + _side * 0.2 - _d * 1.9; var ls := la - _d * 9.0 + _side * 1.2; var v := clampf((t - 0.5) / 2.1, 0.0, 1.0); var hp := absf(sin(t * 3.1 * PI * 0.5))
	if v < 1.0: S.gallop(_lamb, t * 2.6); _lamb.at(_g(ls.lerp(la, v)), atan2(la.x - ls.x, la.z - ls.z))
	else: S.trot(_lamb, t * 3.1, 0.5); _lamb.at(_g(la) + Vector3.UP * 0.16 * hp, atan2(-la.x, -la.z) + 0.5 * sin(t * 0.9))
	S.eyes(_lamb, S.GOLD, 1.0)

func _hold(P: KsStorySet.Puppet, key: String, sd: String, up: float) -> void:
	P.b("uarm" + sd, Vector3(up, 0, 0.12 if sd == "L" else -0.12)); P.b("farm" + sd, Vector3(-0.3, 0, 0))
	var L: Dictionary = _lamps[key]; L.n.global_position = P.world("hand" + sd) - Vector3(0, 0.34, 0); L.n.rotation = Vector3(sin(t * 6.0 + up) * 0.12, 0, cos(t * 5.0) * 0.12)

# ------------------------------------------------------------------------------------------------- the sky
func _shells(dt: float) -> void:
	fire.step(dt)
	for b in _booms: b[0] -= dt
	for b in _booms.filter(func(q): return q[0] <= 0.0): _snd("hanabiBoom", b[1], clampf(b[2] / 20.0, 0.5, 1.1))
	_booms = _booms.filter(func(q): return q[0] > 0.0)
	if t < CUT or t < _next_at(): return
	_n += 1
	# the first one by itself, straight over the keep; then pairs, and a full sky before the results
	var big := _n == 1 or _n % 7 == 0; var x := 0.0 if _n == 1 else _rng.randf_range(0.25, 1.0) * (1.0 if _n % 2 else -1.0)
	var wide := _top * 0.9 + 17.0; var from := -_d * _rng.randf_range(6.0, 24.0) + _side * x * wide
	from.y = C.ground_y(from.x, from.z)
	var base: float = Nb.node("World").castle_h - from.y
	fire.fire(from, base + _top + (9.0 if big else _rng.randf_range(2.0, 14.0)), 21.0 if big else _rng.randf_range(11.0, 17.0), 0 if _n == 1 else _n * 3 + int(t))
	if t < 30.0: _snd("hanabiUp", from, 0.7)

## when the next shell goes up (s)
func _next_at() -> float:
	if _n == 0: return CUT + 0.1
	if _n < 4: return CUT + 0.9 + _n * 0.75
	if t < SHOW: return CUT + 1.2 + _n * 0.52
	return _last_slow()

var _slow := 0.0
func _last_slow() -> float:   # behind the results it goes on, a shell now and then
	if _slow <= t - 2.6 or _slow > t + 2.6: _slow = t + _rng.randf_range(0.5, 1.5) * (1.0 if t < 40.0 else 1.8)
	return _slow

func _burst(at: Vector3, _c: Color, r: float) -> void:
	_slow = 0.0
	if Nb.v("Game", "camera"): _booms.append([minf(0.45, at.distance_to(get_parent().camera.global_position) / 340.0 * 1.6), at, r])
	if Save.settings().get("reduceFlash", false): for l in fire._lights: l.light_energy *= 0.3

func _snd(n: String, _at: Vector3, k: float) -> void: Nb.do("Sfx", "play", [n, {"possessed": true, "gainK": k}])

# ------------------------------------------------------------------------------------------------- the eye
func _film() -> void:
	var cam: Camera3D = get_parent().camera
	if cam == null: return
	var me := _d * _r; me.y = C.y; var e: Vector3; var l: Vector3; var f: float
	if t < CUT:
		var k := t / CUT
		e = me - _d * (6.6 - 0.9 * k) + _side * (1.7 - 0.9 * k); l = me + Vector3(0, 1.75, 0) + _d * 1.0; f = 50.0 - 4.0 * k
		e.y = maxf(C.floor_at(e.x, e.z), C.y - 0.5) + 1.15
	else:
		var k := 1.0 - exp(-(t - CUT) * 0.16); var far := lerpf(5.2, _far, k)
		e = me + _d * far + _side * (1.6 + 0.9 * k); e.y = maxf(C.ground_y(e.x, e.z), C.y - 1.0) + 1.25 + 1.5 * k
		l = e - _d * 20.0 - _side * 1.6; l.y = e.y + 20.0 * tan(deg_to_rad(13.5 - 2.0 * k)); f = 60.0
	cam.global_position = e
	if e.distance_to(l) > 0.1: cam.look_at(l)
	cam.fov = f
