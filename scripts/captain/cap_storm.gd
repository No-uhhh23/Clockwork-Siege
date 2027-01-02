class_name CapStorm
extends RefCounted
## RAIJIN'S TWIN AXES, the last form of the axes (Jan 2, 2027, Noah: "way cooler ... an insane special ability. Think Thor's axes").
## Every blow carries lightning (zap, thrown axes with a live arc between them) and fills the storm; full, [C] calls it down:
##   call   he crosses the axes over his head, the sky goes dark, a great bolt strikes them
##   fly    he rises on it; the axes wheel round under him and grind up whoever is there, the arcs run up to his hands; the sky strikes where he looks;
##          WASD carries him over the field
##   gather a click, or the time is up: the axes come home
##   dive   he falls on the spot he looks at; the thunderclap rolls outwards and throws the horde back; Blood Rage follows
## Untouchable from call to landing. Owned by CapArt (art.storm); the lightning is StormBolts, one draw call.

@warning_ignore("shadowed_global_identifier") const CapMoves := preload("res://scripts/captain/cap_moves.gd")
@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")
const Bolts := preload("res://scripts/fx/storm_bolts.gd")
const CLOUD := preload("res://shaders/fx/storm_cloud.gdshader")
const DREAD := preload("res://shaders/fx/titan_dread.gdshader")
const DECK := preload("res://assets/world/flora/cloud_deck.png")
const STEEL := preload("res://shaders/ks_arms_storm.tres")

const NEED := 100.0
const GAIN := { bite = 0.7, kill = 1.4, rate = 2.9, pool = 7.0 }   # filled by blows, never faster than `rate` a second: about 35 s of fighting
const T := { bolt = 0.5, call = 0.78, fly = 3.9, gather = 0.34, dive = 0.3, land = 0.72 }
const HIGH := 6.4      # m he hangs over the field
const SPEED := 8.5     # m/s he can move there
const SKY := { every = 0.115, r = 2.7, dmg = 2.5, reach = 27.0, area = 9.0, boss = 1.3 }
const WHEEL := { r = 4.6, hit = 6.0, tick = 0.2, dmg = 0.6, spin = 7.5 }
const CLAP := { r = 13.5, dmg = 8.5, v = 42.0, d = 5.0, h = 3.0 }
const ZAP := { every = 0.24, n = 3, dmg = 0.36, r = 7.0 }   # the lightning in an ordinary blow
const KILLS := 4       # foes that may fall to it in one frame (the rest in the next ones: a whole horde at once is a long frame)
const BLUE := [1.5, 2.6, 4.6]

var A   # CapArt
var C   # Captain
var charge := 0.0
var bolts: StormBolts
var cam := 0.0         # how far the view has drawn back (0..1)
var _pool := 3.0
var _zap_t := -9.0
var _rate_t := -9.0
var _cloud: MeshInstance3D
var _cm: ShaderMaterial
var _veil: MeshInstance3D
var _vm: ShaderMaterial
var _dark := 0.0
var _flash := [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _lit := 0.0
var _aim := Vector3.ZERO
var _clap := {}        # the thunderclap rolling outwards: {x, z, r, hits, dmg}
var _left := 0         # foes that may still fall this frame
var _tr := [null, null]
var _arm := 0.0        # which hand conducts: -1 left .. 1 right
var _arm_to := 1.0
var _spark := 0.0
var _rag := 0
var own := true         # false: a friend's storm, drawn on this screen by KsMateShow (nothing in it strikes)
var veil_k := 1.0      # how much of the darkness this screen gets
var _said := false     # the friend has been told of a storm

func _init(art) -> void: A = art; C = art.C

## the storm axes are in his hands (the last form, not another line's, not an automaton's arms)
func fits() -> bool: return C.rig != null and C.pilot == null and C.rig.weapon_id == "axe4" and C.rig.weaponL != null and A.art() == "axe"
func on() -> bool: return C.act != null and C.act.kind == "storm"
func full() -> bool: return charge >= NEED
func _calm() -> bool: return C._reduce_flash()

# ================================================================= filling it
func fill(killed: bool) -> void:
	if on() or not fits(): return
	var was := full(); var v: float = minf(_pool, GAIN.kill if killed else GAIN.bite)
	_pool -= v; charge = minf(NEED, charge + v)
	if full() and not was:
		C.snd("capStormReady", { possessed = true })
		C.fx(&"ring", [C.x, C.y + 0.2, C.z, 3.4, [1.2, 2.2, 4.0], 0.5, 1.2])
		for w in heads(): C.fx(&"crackle", [w.x, w.y, w.z, BLUE, 5, 1.3, 0.2])
		C.tell(KsShow.FULL, [])
		var Sv: Node = C._n("Save")
		var told: Dictionary = Sv.data.tutorial if Sv and Sv.get("data") is Dictionary and Sv.data.get("tutorial") is Dictionary else {}
		if int(told.get("storm", 0)) < 3:
			told.storm = int(told.get("storm", 0)) + 1
			C.note("[b]THE STORM IS READY[/b] · press [key]C[/key]", "#8fd0ff")

## an axe has bitten: lightning leaps on from there
func zap(e, dmg: float) -> void:
	if not fits() or on() or C.sim_t - _zap_t < ZAP.every: return
	_zap_t = C.sim_t
	var Cb: Node = C._n("Combat")
	if Cb == null or not Cb.has_method("chain"): return
	var y: float = e.y + A._up(e)
	zap_look(e.x, y, e.z); C.tell(KsShow.ZAP, [e.x, y, e.z])
	Cb.chain(C.strike_src(), e, ZAP.n + 1, dmg * ZAP.dmg, ZAP.r, 0.85, "magic", {}, {}, true)

func zap_look(x: float, y: float, z: float) -> void:
	C.fx(&"crackle", [x, y, z, BLUE, 3, 1.5, 0.14])
	if C.fx_spend(1): C.snd("capStormZap", { possessed = true, x = x, z = z })

## the leap buries them: the sky answers
func struck_ground(x: float, y: float, z: float) -> void:
	if not fits(): return
	C.tell(KsShow.LEAP, [x, y, z]); leap_look(x, y, z)

func leap_look(x: float, y: float, z: float) -> void:
	_need()
	bolts.strike(Vector3(x + randf_range(-3, 3), y + 26.0, z + randf_range(-3, 3)), Vector3(x, y, z), 0.5, 0.45, 0.9)
	C.fx(&"light", [x, y + 1.5, z, 12.0, [1.4, 2.4, 4.4], 0.3]); _ground_arcs(x, y, z, 5, 4.2)
	C.snd("capStormBolt", { possessed = true, x = x, z = z, gainK = 0.7 })

var _ground := []   # arcs along the ground still to be drawn, one a frame: each is some 2 ms of work, and twelve at once were a long frame
func _ground_arcs(x: float, y: float, z: float, n: int, r: float) -> void:
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + (i + randf() * 0.6) / n * TAU; var q := r * randf_range(0.7, 1.1)
		var bx := x + cos(a) * q; var bz := z + sin(a) * q; var mx := x + cos(a + 0.2) * q * 0.5; var mz := z + sin(a + 0.2) * q * 0.5
		_ground.append([[x, y + 0.15, z, mx, C.ground_y(mx, mz) + 0.16, mz, bx, C.ground_y(bx, bz) + 0.14, bz], [1.3, 2.5, 4.8], 0.3, 0.05, 0.35])

# ================================================================= calling it
## [C]. True when he starts
func call_it() -> bool:
	if not fits():
		return false
	if on(): return false
	if not full():
		C.snd("deny", {}); C.toast("The storm gathers · %d%%" % int(charge)); return false
	var B = C.act
	if C.mode != "idle" and C.mode != "move" or C.cmd != null or (B != null and B.kind in ["iaiDash", "iaiZan", "plunge"]): return false
	if A.fly_ax.size(): A.catch_axes(true)
	_need()
	C._start.copy_from(C.P)
	C.act = { kind = "storm", ph = "call", t = 0.0, p = 0.0, struck = false, sky = 0.0, tick = 0.0, n = 0, wheel = 0.0, vx = 0.0, vz = 0.0, player = true }
	C.combo_n = 0; C.buf = false; C.guard = false; C.combat_t = C.sim_t; C.yaw = C.cam_yaw
	if C.block: C.block.release_all()
	charge = 0.0; A.whirl_cd = 0.0; _clap = {}
	C.snd("capStormCall", { possessed = true })
	C.tell(KsShow.CALL, []); _said = true
	Bus.emit("captainStorm", true)
	return true

func _need() -> void:
	if C._root == null or not is_instance_valid(C._root): return
	if bolts == null or not is_instance_valid(bolts): bolts = Bolts.new(); C._root.add_child(bolts)
	if _cloud == null or not is_instance_valid(_cloud):
		_cloud = cloud_node(); _cm = _cloud.material_override; C._root.add_child(_cloud)
		_veil = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); _veil.mesh = q; _vm = ShaderMaterial.new(); _vm.shader = DREAD; _vm.set_shader_parameter("cloud_deck", DECK); _vm.render_priority = -98   # (after the grass, -99)
		_veil.material_override = _vm; _veil.extra_cull_margin = 16384.0; _veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _veil.visible = false
		_vm.set_shader_parameter("glow", Vector3(0.2, 0.5, 1.35)); _vm.set_shader_parameter("near_far", Vector2(70.0, 420.0)); _vm.set_shader_parameter("from", Vector2(0.5, 0.1)); _vm.set_shader_parameter("hot_from", 1e6)   # (no glint keeps its light: every hull's edge sparkled)
		C._root.add_child(_veil)

static func cloud_node() -> MeshInstance3D:
	var n := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(340, 340); p.subdivide_width = 23; p.subdivide_depth = 23; n.mesh = p   # (from his height only its far side is in view)
	var m := ShaderMaterial.new(); m.shader = CLOUD; m.set_shader_parameter("cloud_deck", DECK); m.render_priority = -97; n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 400.0; n.top_level = true; n.visible = false
	return n

func clear() -> void:
	for n in [bolts, _cloud, _veil]:
		if n and is_instance_valid(n): n.queue_free()
	for i in 2:
		if _tr[i] and is_instance_valid(_tr[i]): _tr[i].queue_free()
		_tr[i] = null
	bolts = null; _cloud = null; _veil = null; _dark = 0.0; cam = 0.0; _clap = {}; charge = 0.0; _ground.clear()

# ================================================================= his flight
## the keys while it lasts (Captain.update_control): WASD carries him, a click brings him down early
func steer(dt: float, mx: float, mz: float, fx: float, fz: float) -> void:
	var S: Dictionary = C.act
	var l := Vector2(mx, mz).length(); var w := Vector2.ZERO
	if l > 0.0 and S.ph == "fly": w = Vector2(fx * mz + fz * mx, fz * mz - fx * mx) / l * SPEED
	var k := 1.0 - exp(-4.5 * dt)
	S.vx = lerpf(S.vx, w.x, k); S.vz = lerpf(S.vz, w.y, k)
	C.mvx = S.vx; C.mvz = S.vz; C.move_k = C.damp(C.move_k, 0.0, 12.0, dt); C.sprinting = false; C.guard = false
	if S.ph == "fly" and S.p > 0.5 and C.inp.atk_down: S.early = true

## where the middle of his view meets the field, no farther from him than `far`
func _look(far: float) -> Vector3:
	var gy: float = C.ground_y(C.x, C.z); var d := Vector2(sin(C.cam_yaw), cos(C.cam_yaw)) * minf(far, 13.0)
	if C.ctl and C.camera:
		var o: Vector3 = C.camera.global_position; var v: Vector3 = -C.camera.global_basis.z
		var t: float = (o.y - gy) / maxf(0.06, -v.y); var p := o + v * t
		d = Vector2(p.x - C.x, p.z - C.z).limit_length(far) if v.y < 0.0 else d.normalized() * far
	var x: float = C.x + d.x; var z: float = C.z + d.y
	return Vector3(x, C.ground_y(x, z), z)

func step(S: Dictionary, dt: float) -> void:
	S.p += dt; _left = KILLS
	C.iframe_t = maxf(C.iframe_t, 0.3); C.combat_t = C.sim_t; C.jump_buf = null
	if not C.ctl and S.ph in ["call", "fly"]: S.early = true
	C.yaw = C.ang_approach(C.yaw, C.cam_yaw if C.ctl else C.yaw, dt * 9.0)
	_aim = _look(SKY.reach if S.ph == "fly" else 15.0) if S.ph != "dive" and S.ph != "land" else _aim
	match S.ph:
		"call":
			if not S.struck and S.p >= T.bolt: _called(S)
			if S.struck: _rise(minf(1.0, (S.p - T.bolt) / 1.0), dt)
			if S.p >= T.call: _phase(S, "fly"); _loose()
		"fly":
			C.x += S.vx * dt; C.z += S.vz * dt
			_rise(1.0, dt); _sky(S, dt); _wheel(S, dt)
			if S.p >= T.fly or S.get("early", false): _phase(S, "gather"); C.snd("capAxeCatch", { possessed = true }); C.tell(KsShow.GATHER, [])
		"gather":
			C.x += S.vx * dt; C.z += S.vz * dt
			_rise(1.18, dt); _home(S, clampf(S.p / T.gather, 0.0, 1.0), dt)
			if S.p >= T.gather:
				A.catch_axes(true); _phase(S, "dive"); S.x0 = C.x; S.z0 = C.z; C.yaw = atan2(_aim.x - C.x, _aim.z - C.z) if Vector2(_aim.x - C.x, _aim.z - C.z).length() > 1.0 else C.yaw
				C.snd("capPlunge", { possessed = true }); C.tell(KsShow.DIVE, [])
		"dive":
			var k := clampf(S.p / T.dive, 0.0, 1.0); var g: float = C.ground_y(C.x, C.z)
			C.x = lerpf(S.x0, _aim.x - sin(C.yaw) * 1.2, k); C.z = lerpf(S.z0, _aim.z - cos(C.yaw) * 1.2, k)
			C.vy = -maxf(4.0, (C.y - g) / maxf(0.02, T.dive - S.p)) + 12.0 * dt; C.air = true
			if C.y - g < 0.5 or S.p > T.dive + 0.25: C.y = g; C.vy = 0.0; C.air = false; _land(S)
		"land":
			if S.p >= T.land: C.act = null; C.combo_t = 0.4

func _phase(S: Dictionary, ph: String) -> void: S.ph = ph; S.p = 0.0; C._start.copy_from(C.P)

## his height is his own (CapMove.height adds the fall back in)
func _rise(k: float, dt: float) -> void:
	var to: float = C.ground_y(C.x, C.z) + HIGH * (smoothstep(0.0, 1.0, k) if k < 1.0 else k) + 0.22 * sin(C.sim_t * 2.3) * minf(1.0, k)
	var v: float = clampf((to - C.y) * 7.0, -9.0, 11.0)
	C.air = true; C.hop2 = true; C.vy = lerpf(C.vy + 24.0 * dt, v, 1.0 - exp(-14.0 * dt)) + 12.0 * dt

func heads() -> Array:
	var L := []
	if C.rig == null or C.rig.weapon == null: return L
	for w in _axes(): if w and w.is_inside_tree(): L.append(w.global_transform * Vector3(0, 0.78, 0.1))
	return L

## the two axes as drawn, in his hands or out of them
func _axes() -> Array: return A.fly_ax.map(func(f): return f.g.get_child(0)) if A.fly_ax.size() else [C.rig.weapon, C.rig.weaponL]
func _out() -> bool: return A.fly_ax.size() > 0 or not own and C.rig.weapon.position.length() > 2.2   # (a friend's fly as his rig's own weapons: KsMate)
func _hands() -> Array: return [C.rig.to_world(C.P.h), C.rig.to_world(C.P.free)] if own else [C.rig.hand_pos("R"), C.rig.hand_pos("L")]

## the great bolt falls on the crossed axes
func _called(S: Dictionary) -> void:
	S.struck = true
	var h := heads(); var p: Vector3 = (h[0] + h[1]) * 0.5 if h.size() > 1 else Vector3(C.x, C.y + 4.0, C.z)
	C.tell(KsShow.BOLT, [p.x, p.y, p.z]); bolt_look(p)
	var s_ = C.strike_src()
	C.for_foes(C.x, C.z, 8.0, func(e):
		if not A._ev(e, "alive", true): return
		var d := Vector2(e.x - C.x, e.z - C.z); var l := maxf(0.1, d.length())
		if l < 7.0: A.fling(e, d.x / l, d.y / l, 3.0, 1.4, { src = s_ }))

func bolt_look(p: Vector3) -> void:
	for i in 3: bolts.strike(p + Vector3(randf_range(-5, 5), 34.0, randf_range(-5, 5)), p, [1.5, 0.7, 0.6][i], 0.75, 1.0 if i == 0 else 0.7)
	_bang(p.x, p.z, 1.0); _ground_arcs(C.x, C.ground_y(C.x, C.z), C.z, 9, 6.5)
	C.fx(&"glow", [p.x, p.y, p.z, 3.4, [2.0, 3.2, 5.0], 0.35]); C.fx(&"light", [p.x, p.y, p.z, 20.0, [2.0, 3.4, 5.6], 0.5])
	C.fx(&"ring", [C.x, C.y + 0.2, C.z, 7.0, [1.6, 2.8, 4.8], 0.5, 1.8]); C.fx(&"sparks", [p.x, p.y, p.z, 26, 10, [2.2, 3.4, 5.0], 0.6, 0.09])
	C.snd("capStormHit", { possessed = true })
	C.cam_shake(0.75); C.view_kick(-1.2, 0.0, 0.0, 6.0); C._game(&"hit_stop", [0.07])

## the axes leave his hands and begin to wheel (in art.fly_ax: a friend in co-op sees them there)
func _loose() -> void:
	A._fly_rig = C.rig
	for s in [1, -1]:
		var w: Node3D = C.rig.weapon if s > 0 else C.rig.weaponL
		var g := Node3D.new(); var m: Node3D = w.duplicate(); m.visible = true
		m.transform = Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)), Vector3(0, 0, -0.35)); g.add_child(m); g.scale = Vector3.ONE * C.rig.scl * 1.25
		C._root.add_child(g); g.global_position = w.global_position
		A.fly_ax.append({ g = g, s = s, t = 0.0, from = w.global_position }); w.visible = false
	C.snd("capAxeThrow", { possessed = true }); C.tell(KsShow.FLY, [])

func _wheel(S: Dictionary, dt: float) -> void:
	S.wheel += dt * WHEEL.spin * minf(1.0, 0.4 + S.p * 1.5)
	var k := CapMoves.ease_k(CapMoves.Ez.OUT, clampf(S.p / 0.5, 0.0, 1.0))
	for f in A.fly_ax:
		var a: float = S.wheel + (0.0 if f.s > 0 else PI); var r: float = WHEEL.r * (1.0 + 0.12 * sin(S.wheel * 0.37))
		var x: float = C.x + sin(a) * r; var z: float = C.z + cos(a) * r
		_fly(f, (f.from as Vector3).lerp(Vector3(x, C.ground_y(x, z) + 1.25, z), k), a + PI / 2, dt)
	S.tick -= dt
	if S.tick > 0.0 or S.p < 0.3 or S.get("hot", false): S.hot = false; return   # (not in the frame of a stroke)
	S.tick = WHEEL.tick
	var dmg: float = A.art_dmg(WHEEL.dmg); var s_ = C.strike_src(); var n := [0]
	C.for_foes(C.x, C.z, WHEEL.hit + 3.0, func(e):
		if not A._ev(e, "alive", true) or A._ev(e, "kite", false) or _left <= 0: return
		var d := Vector2(e.x - C.x, e.z - C.z); var l := maxf(0.05, d.length())
		if l - A._rad(e) * 0.6 > WHEEL.hit: return
		n[0] += 1
		_hurt(e, dmg, Vector2(d.y, -d.x) / l, s_)
		if n[0] <= 2: C.fx(&"dir_sparks", [e.x, e.y + A._up(e), e.z, d.y / l, 0.6, -d.x / l, 7, 8, [2.2, 3.2, 4.8], 0.3, 0.07]); CapSnd.hit(C, e, false, false, 0.5))

func _fly(f: Dictionary, p: Vector3, hd: float, dt: float) -> void:
	f.t += dt; f.g.position = p
	f.g.basis = Basis.from_euler(Vector3(f.t * 22.0, hd, f.s * 0.2), EULER_ORDER_YZX).scaled(Vector3.ONE * C.rig.scl * 1.25)

## and come home to them
func _home(_S: Dictionary, k: float, dt: float) -> void:
	for f in A.fly_ax:
		if not f.has("back"): f.back = f.g.position
		var to: Vector3 = C.rig.to_world(C.P.h if f.s > 0 else C.P.free)
		_fly(f, (f.back as Vector3).lerp(to, k * k * (3.0 - 2.0 * k)) + Vector3.UP * sin(k * PI) * 1.2, C.yaw, dt)

## the sky strikes round the spot he looks at: someone there, or the bare ground
func _sky(S: Dictionary, dt: float) -> void:
	S.sky -= dt
	if S.sky > 0.0 or S.p < 0.18: return
	S.sky = SKY.every * randf_range(0.8, 1.2); S.n += 1
	var L := []; var big := []
	C.for_foes(_aim.x, _aim.z, SKY.area, func(e):
		if not A._ev(e, "alive", true) or L.size() > 60: return
		if Vector2(e.x - _aim.x, e.z - _aim.z).length() < SKY.area: L.append(e); if e is Foe and (e.boss or e.warlord or e.titan or e.brute or e.heart_boss > 0): big.append(e))
	var e = big.pick_random() if big.size() and S.n % 2 else (L.pick_random() if L.size() else null)
	var p: Vector3
	if e != null: p = Vector3(e.x, (e.y + A._up(e)) if A._ev(e, "kite", false) or big.has(e) else C.ground_y(e.x, e.z), e.z)
	else: var a := randf() * TAU; var r := sqrt(randf()) * SKY.area; p = Vector3(_aim.x + cos(a) * r, 0, _aim.z + sin(a) * r); p.y = C.ground_y(p.x, p.z)
	_strike(S, p, big.has(e))

func _strike(S: Dictionary, p: Vector3, big: bool) -> void:
	_arm_to = -_arm_to; S.hot = true
	C.tell(KsShow.STROKE, [p.x, p.y, p.z, float(big), float(S.n % 6)]); stroke_look(p, big, S.n)
	var dmg: float = A.art_dmg(SKY.dmg); var s_ = C.strike_src()
	C.for_foes(p.x, p.z, SKY.r + 3.0, func(e):
		if not A._ev(e, "alive", true) or _left <= 0: return
		var d := Vector2(e.x - p.x, e.z - p.z); var l := maxf(0.05, d.length())
		if l - A._rad(e) * 0.6 > SKY.r: return
		_hurt(e, dmg * (SKY.boss if big else 1.0) * (1.0 - 0.35 * clampf(l / SKY.r, 0.0, 1.0)), d / l, s_)
		if A._ev(e, "alive", true) and e is Object and not A._ev(e, "boss", false): e.stagger_t = maxf(e.stagger_t, 0.4))

func stroke_look(p: Vector3, big: bool, n: int) -> void:
	bolts.strike(p + Vector3(randf_range(-6, 6), 33.0, randf_range(-6, 6)), p, 0.62 if big or n % 3 == 0 else 0.42, 0.5, 1.0)
	_bang(p.x, p.z, 0.5)
	var gy: float = C.ground_y(p.x, p.z)
	C.fx(&"light", [p.x, gy + 1.6, p.z, 10.0, [1.5, 2.6, 4.6], 0.26]); C.fx(&"ring", [p.x, gy + 0.15, p.z, SKY.r, [1.3, 2.4, 4.4], 0.28, 1.1])
	C.fx(&"sparks", [p.x, p.y + 0.3, p.z, 9, 8, [2.0, 3.2, 5.0], 0.4, 0.08])
	if n % 2: _ground_arcs(p.x, gy, p.z, 3, 2.6)
	if not C.ground_splash(p.x, p.z, 0.9): KsU.gnd(&"zap", [p.x, p.z, 1.2, 1.0])   # (a stroke into water throws it up)
	C.snd("capStormBolt", { possessed = true, x = p.x, z = p.z }); C.cam_shake_at(0.16, p.x, p.z)

func _hurt(e, dmg: float, way: Vector2, s_) -> void:
	C.set_blow(s_, way.x * 2.6, way.y * 2.6, 1.4)
	C.cap_dmg(e, dmg, "magic", s_, { shred = 1.5, fxDir = way }); C.blow = null
	if not A._ev(e, "alive", true): _left -= 1; C.art_kill(e)
	elif e is Object: e.flinch = 1.0

## the cloud lights up over there, the land with it
func _bang(x: float, z: float, k: float) -> void:
	if _cloud and is_instance_valid(_cloud):
		_rag = (_rag + 1) % 3; _flash[_rag] = Vector4(x - _cloud.global_position.x, z - _cloud.global_position.z, k, 0)
	_lit = maxf(_lit, (0.5 if k > 0.9 else 0.08) * (0.4 if _calm() else 1.0))   # (only the two great strokes light the whole land: nine a second would flicker)

func _land(S: Dictionary) -> void:
	_phase(S, "land")
	C.land_k = 1.0
	var x: float = C.x + sin(C.yaw) * 1.5; var z: float = C.z + cos(C.yaw) * 1.5
	C.tell(KsShow.LAND, [x, z]); land_look(x, z)
	if C._n("World").get("fell"): C._n("World").fell.blow(x, z, CLAP.r * 0.75, 4.5, true)
	_clap = { x = x, z = z, r = 2.5, hits = {}, dmg = A.art_dmg(CLAP.dmg), n = 0 }
	A.rage_t = 0.0; A.add_fury(100.0)
	Bus.emit("captainStorm", false)

func land_look(x: float, z: float) -> void:
	var y: float = C.ground_y(x, z)
	for i in 7:
		var a := i * TAU / 7.0; var r := 0.0 if i == 0 else randf_range(3.5, 9.0); var px := x + cos(a) * r; var pz := z + sin(a) * r
		bolts.strike(Vector3(px + randf_range(-5, 5), y + 32.0, pz + randf_range(-5, 5)), Vector3(px, C.ground_y(px, pz), pz), 1.5 if i == 0 else 0.5, 0.8 if i == 0 else 0.55, 1.0)
	_bang(x, z, 1.0); _ground_arcs(x, y, z, 12, 10.0)
	C.fx(&"light", [x, y + 2.5, z, 24.0, [2.2, 3.6, 6.0], 0.6]); C.fx(&"glow", [x, y + 1.0, z, 4.5, [2.0, 3.2, 5.2], 0.3])
	C.fx(&"ring", [x, y + 0.2, z, CLAP.r, [1.8, 3.0, 5.0], 0.55, 2.4]); C.fx(&"ring", [x, y + 0.25, z, CLAP.r * 0.55, [2.6, 3.4, 4.6], 0.35, 1.4])
	C.fx(&"sparks", [x, y + 0.4, z, 40, 14, [2.2, 3.4, 5.2], 0.7, 0.1])
	if not C.ground_splash(x, z, 2.6):
		A._dust_out(x, y, z, 18, 2.4, 13.0, 1.2)
		for i in 16: C.fxa(&"chunks", [x + randf_range(-1, 1), y + 0.2, z + randf_range(-1, 1), randf_range(-6, 6), randf_range(5, 12), randf_range(-6, 6), randf_range(0.1, 0.26), [0.4, 0.33, 0.25], 1.3, 12])
	if C.rocks:
		C.rocks.add_crack(x, z, 9.0, 0.0)
		for i in 9: var a := (i + randf() * 0.6) / 9.0 * TAU; C.rocks.add_rock(x + cos(a) * 4.6, z + sin(a) * 4.6, randf_range(0.6, 0.95), randf() * 0.06)
	KsU.gnd(&"zap", [x, z, 4.2, 3.0])
	C.snd("capStormSlam", { possessed = true }); C.snd("quake", { x = x, z = z, possessed = true, gainK = 0.6 })
	C.cam_shake(1.1); C.view_kick(-2.6, 0.0, 0.0, 6.0); C.cam_push(0.0, -1.0, 0.0, 0.25); C._game(&"hit_stop", [0.11]); C._game(&"slow_mo", [0.3, 0.4])

## the thunderclap rolls out: whoever its front has passed is struck once, so many a frame
func _clap_step(dt: float) -> void:
	_clap.r = minf(CLAP.r, _clap.r + CLAP.v * dt)
	var s_ = C.strike_src(); var c := _clap; var more := [false]
	C.for_foes(c.x, c.z, c.r + 2.0, func(e):
		if c.hits.has(e) or not A._ev(e, "alive", true): return
		var d := Vector2(e.x - c.x, e.z - c.z); var l := maxf(0.1, d.length())
		if l - A._rad(e) * 0.6 > c.r: return
		if _left <= 0: more[0] = true; return
		c.hits[e] = true; c.n += 1
		var dm: float = c.dmg * (1.0 - 0.45 * clampf(l / CLAP.r, 0.0, 1.0)); var u := d / l
		if A._hp(e) <= dm and c.n < 14 and A.home_run(e, u.x, u.y, dm): _left -= 1; return
		_hurt(e, dm, u, s_)
		if A._ev(e, "alive", true): A.fling(e, u.x, u.y, CLAP.d, CLAP.h * randf_range(0.7, 1.1), { dmg = dm * 0.15, src = s_ }))
	if c.r >= CLAP.r and not more[0]: _clap = {}; if c.n: C._foot_hit()

# ================================================================= his body
func pose(S: Dictionary, out: CapPose) -> CapPose:
	match S.ph:
		"call": return CapMoves.sample(CapAxe.blow("stormCall"), S.p, C._start, C._start, out)
		"fly":
			var a := CapAxe.blow("stormFly").from as CapPose; var b := CapAxe.blow("stormFlyL").from as CapPose
			_mix.lerp_from(a, b, 0.5 - 0.5 * _arm)
			var t: float = S.p; _mix.lt += 0.1 * sin(t * 2.3); _mix.rt += 0.1 * sin(t * 2.1 + 1.5); _mix.spRoll += 0.05 * sin(t * 1.7)
			return out.lerp_from(C._start, _mix, CapMoves.e_io(C.sat(S.p / 0.3)))
		"gather": return out.lerp_from(C._start, CapAxe.blow("stormReach").from, CapMoves.ease_k(CapMoves.Ez.OUT, C.sat(S.p / 0.22)))
		"dive": return CapMoves.sample(CapAxe.blow("stormDive"), S.p, C._start, C._start, out)
		_: return CapMoves.sample(CapAxe.blow("stormLand"), S.p, C._start, C._base, out)
var _mix := CapPose.new()
var _hist := [[], []]   # where the two heads were in the last frames

# ================================================================= every frame
## before anything of his step can return (a tower, a fall): a storm whose act is gone ends here
func watch(dt: float) -> void:
	_pool = minf(GAIN.pool, _pool + GAIN.rate * dt)
	var away: bool = C.mode in ["tower", "keep", "down", "leap"] or C.staged.is_valid()
	if on() and (away or not fits()): C.act = null
	if C.rig != null and not on() and A.fly_ax.size() and A.fly_ax[0].has("from"): A.catch_axes(true); Bus.emit("captainStorm", false)
	if _said and not on(): _said = false; C.tell(KsShow.END, [])
	if away: show(dt)

## after his pose: the arcs, the trails, the sky
func show(dt: float) -> void:
	if dt > 0.0 and _ground.size(): C.fx(&"ground_arc", _ground.pop_front())
	if _clap.size() and dt > 0.0:
		if not on(): _left = KILLS
		_clap_step(dt)
	var S = C.act if on() else null
	_arm = C.damp(_arm, _arm_to, 11.0, dt)
	var up: bool = S != null and S.ph in ["call", "fly", "gather"]
	cam = C.damp(cam, 1.0 if S != null and S.ph in ["fly", "gather"] else 0.0, 3.2 if up else 5.0, dt)
	if cam < 0.002: cam = 0.0
	_sky_step(S, up, dt)
	var mine: bool = fits() and C.mode in ["idle", "move"] and C.rig.g.visible
	if mine and (bolts == null or not is_instance_valid(bolts)): _need()
	if mine and dt > 0.0: _arcs(S, dt)
	_trails(S)
	if bolts and is_instance_valid(bolts): bolts.update(dt, _calm())

func _sky_step(S, up: bool, dt: float) -> void:
	if _cloud == null or not is_instance_valid(_cloud): return
	_dark = move_toward(_dark, 1.0 if up else 0.0, dt / (0.45 if up else 1.5))
	_lit = maxf(0.0, _lit - dt * 3.2)
	for i in 3: _flash[i].z = maxf(0.0, _flash[i].z - dt * 3.4)
	var seen := _dark > 0.0
	_cloud.visible = seen; _veil.visible = seen and veil_k > 0.01 and C.ctl and not Perf.key() in ["lite", "low"]
	if not seen: _lit = 0.0; return
	var k := smoothstep(0.0, 1.0, _dark)
	if S != null and S.ph == "call" and S.p < 0.1: _cloud.global_position = Vector3(C.x, C.ground_y(C.x, C.z) + 30.0, C.z)
	elif S != null: _cloud.global_position = _cloud.global_position.lerp(Vector3(C.x, C.ground_y(C.x, C.z) + 30.0, C.z), 1.0 - exp(-1.2 * dt))
	_cm.set_shader_parameter("k", k); _cm.set_shader_parameter("now", fposmod(C.sim_t, 600.0)); _cm.set_shader_parameter("heart", 0.55 + 0.25 * sin(C.sim_t * 5.0) * (0.0 if _calm() else 1.0) + _lit)
	_cm.set_shader_parameter("flash", _flash)
	_vm.set_shader_parameter("k", 0.72 * k * veil_k); _vm.set_shader_parameter("lit", _lit)

## the arcs that live on the axes: a spark now and then, crawling all over them when the storm is full, and between them and his hands in the air
func _arcs(S, dt: float) -> void:
	var g := charge / NEED if S == null else 1.0
	if own or not Captain.art.storm.fits(): STEEL.set_shader_parameter("storm", 1.0 + 1.3 * g * g)   # (one steel for all: his own charge comes first)
	var fight: bool = C.act != null and C.act.kind in ["cut", "whirl"]
	if fight: g = maxf(g, 0.5)
	var L := _axes()
	if L.size() < 2 or not L[0].is_inside_tree(): return
	var sc: float = C.rig.scl; var ln := 0.05 * sc; var n := 1 + int(g * 2.0) if g < 1.0 else 3
	for i in 2:
		var W: Transform3D = L[i].global_transform
		for j in n:   # horn to horn over the edge, down the haft, round the drum: each comes and goes at its own pace
			var w := sin(C.sim_t * (3.1 + j * 1.7) + i * 2.0 + j * 4.0); var k := smoothstep(0.55 - 1.3 * g, 1.0, w) * (0.35 + 0.65 * g)
			var a: Vector3 = [Vector3(0, 1.08, 0.32), Vector3(0.03, 0.95, 0.02), Vector3(0, 0.66, -0.2)][j]; var b: Vector3 = [Vector3(0, 0.42, 0.33), Vector3(-0.03, 0.3, 0.02), Vector3(0, 1.1, 0.05)][j]
			bolts.hold(i * 3 + j, W * a, W * b, ln * (1.0 + g), k)
	_spark -= dt * (0.6 + 5.0 * g)
	if _spark <= 0.0:
		_spark = 1.0; var p: Vector3 = L[randi() % 2].global_transform * Vector3(0, randf_range(0.5, 1.05), randf_range(0.0, 0.35))
		C.fx(&"sparks", [p.x, p.y, p.z, 2, 2.5, [1.8, 3.0, 5.0], 0.35, 0.05])
	var h := heads()
	for i in 2:   # a blow draws its lightning after it: from where the head was a moment ago to where it is
		_hist[i].append(h[i])
		if _hist[i].size() > 6: _hist[i].pop_front()
		if not fight: continue
		for j in 2:
			var q: Vector3 = _hist[i][maxi(0, _hist[i].size() - 3 - j * 3)]; var l: float = q.distance_to(h[i])
			if l > 0.7 and l < 9.0: bolts.hold(15 + i * 2 + j, h[i], q, 0.2 - 0.07 * j, 1.0 - 0.3 * j, 2)
	if S != null:
		var hs := _hands(); var hr: Vector3 = hs[0]; var hl: Vector3 = hs[1]; var body := Vector3(C.x, C.y + 2.0, C.z)
		if _out():
			bolts.hold(6, hr, h[0], 0.2, 1.0, 2); bolts.hold(7, hl, h[1], 0.2, 1.0, 2); bolts.hold(8, h[0], h[1], 0.16, 0.8, 2)
			bolts.hold(9, hr, body, 0.1, 0.8); bolts.hold(10, hl, body, 0.1, 0.8)
			for i in 4:   # the wheel's rim: from one axe round to the other
				var a0: float = S.wheel + i * PI / 2; var a1: float = a0 + PI / 2; var r: float = WHEEL.r
				var q0 := Vector3(C.x + sin(a0) * r, 0, C.z + cos(a0) * r); var q1 := Vector3(C.x + sin(a1) * r, 0, C.z + cos(a1) * r)
				q0.y = C.ground_y(q0.x, q0.z) + 0.5; q1.y = C.ground_y(q1.x, q1.z) + 0.5
				bolts.hold(11 + i, q0, q1, 0.13, 0.75 * C.sat(S.p * 2.5) if S.ph == "fly" else 0.0, 1)
			C.fx(&"light", [C.x, C.y - 1.0, C.z, 13.0, [0.9, 1.7, 3.2], 0.08])
		elif S.ph != "land":
			bolts.hold(6, h[0], h[1], 0.16, 1.0, 2); bolts.hold(7, h[0], body, 0.12, 0.8 if S.get("struck", false) else 0.0, 1); bolts.hold(8, h[1], body, 0.12, 0.8 if S.get("struck", false) else 0.0, 1)
			if S.ph == "dive": C.fx(&"light", [C.x, C.y + 2.0, C.z, 12.0, [1.2, 2.2, 4.0], 0.1])
	elif _out() and h.size() > 1: bolts.hold(6, h[0], h[1], 0.24, 1.0, 4); bolts.hold(7, h[1], h[0], 0.12, 0.8)   # thrown: a live arc runs between them
	elif fight: pass
	elif g >= 1.0: bolts.hold(6, h[0], h[1], 0.07, 0.7 * smoothstep(0.3, 1.0, sin(C.sim_t * 2.7)))

var _tp := [null, null]
## the long blue smear the heads leave as they fly
func _trails(S) -> void:
	var fly: bool = fits() and _out(); var X := _axes() if fly else []
	for i in 2:
		var t = _tr[i]
		if fly and (t == null or not is_instance_valid(t)):
			if C._root == null: return
			t = CapTrail.new(); C._root.add_child(t); _tr[i] = t
		if t == null or not is_instance_valid(t): continue
		if not fly: _tp[i] = null
		elif i < X.size() and not (S != null and S.ph == "gather"):
			var p: Vector3 = X[i].global_transform * Vector3(0, 0.35, 0); var c: Vector3 = _tp[i] if _tp[i] != null else p; _tp[i] = p   # (the point it spins about)
			t.rich = 0.34; t.col = Color(0.8, 1.7, 4.4)
			var n := 4
			for j in range(1, n + 1):
				var q := c.lerp(p, float(j) / n); t.push(q + Vector3.DOWN * 0.3, q + Vector3.UP * 0.3, C.sim_t - 0.016 * (1.0 - float(j) / n))
		t.update(C.sim_t)
