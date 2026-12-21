class_name CapArms
extends RefCounted
## The captain's arms (V6.2 Arms, batch 17/28/32/34/35, game.js 42229-43160): which line he carries (blade, hammer, axe = melee;
## bow, sling, spear = ranged), the form of it, and the ranged weapons' aim, rate and shots. Tables come straight from V6.2:
## data/arms_paths.json (ARMS_PATHS), data/ranged_k.json (RANGED_K), data/drop.json / drop_land.json (how shots fall).
## Shots go out through the shared contract Combat.fire({...}) with V6.2's fields (kind, x,y,z, tx,ty,tz, speed, dmg, pierce,
## range, splash, grav, src ...). Aiming (RMB) goes first person: the weapon is drawn in front of the eye (VM_POSE).
## Not ported yet (see HANDOFF): TPA's worked third-person animations (draw, sling whirl, reload), FPV's skinned first-person
## arms, throwables (R), the spear's stab / hold-throw, the twin guns' alternate fire, minigun spin-up audio, the sniper scope overlay.

const MELEE := ["blade", "hammer", "axe"]
const AIM_BONUS := 1.25
## the first-person hold per weapon family: x, y, z (camera space), roll, pitch, yaw, scale (V6.2 VM_POSE)
const VM_POSE := { bow = [0.03, -0.13, -0.5, 1.15, 0.02, 0, 0.6], gun = [0.13, -0.14, -0.4, 0, 0.03, -0.03, 0.6], mini = [0.17, -0.19, -0.38, 0, 0.04, -0.06, 0.6],
	sling = [0.19, -0.21, -0.5, 0, 0.6, 0, 0.6], basket = [0.21, -0.25, -0.48, 0, 0.5, -0.1, 0.6], mortar = [0.19, -0.23, -0.52, 0, 0.35, -0.05, 0.6], rocket = [0.17, -0.15, -0.38, 0, 0.02, -0.04, 0.5] }

var main := "blade"
var si := {}          # line -> carried form index
var lv := {}          # line -> upgrade level (old scale, Arms.lvE)
var blade_tier := 3   # the katana line's look at evo 0 (ARMOR_SETS.weapon tier: 0 stick, 1 bokken, 2.. katanas)
var aimK := 0.0
var fireT := 0.0
var spinV := 0.0
var spinA := 0.0        # the rotary barrels' angle
var shot_t := -99.0      # sim time of the last shot (first-person arms)
var kick := 0.0
var shots := 0
var vm: Node3D        # the first-person weapon (a copy of the one in his hand)
var _poses := {}

func paths() -> Dictionary: return KsData.table("arms_paths")
func is_melee(k: String = main) -> bool:
	if Captain.pilot != null: return not (Captain.pa and Captain.pa.on())   # the automaton fights with its own weapon
	return k in MELEE
func stage_idx(k: String = main) -> int: return int(si.get(k, 0))
func stage(k: String = main) -> Dictionary: return paths()[k].stages[clampi(stage_idx(k), 0, paths()[k].stages.size() - 1)]

## the weapon model for the carried line and form (assets/models/weapons)
func weapon_id(k: String = main) -> String:
	var s := stage_idx(k)
	match k:
		"blade": return "w%d" % blade_tier if s <= 0 else ("evo%d" % s)
		"hammer", "axe": return "%s%d" % [k, s]
	return "r_%s_%d" % [k, s]

func set_main(C, k: String, form: int = -1) -> void:
	if not paths().has(k):
		return
	main = k
	if form >= 0:
		si[k] = clampi(form, 0, paths()[k].stages.size() - 1)
	if C.rig:
		C.rig.set_weapon(weapon_id())
	if vm:
		vm.queue_free()
		vm = null
	Bus.emit("armsMain", k, stage_idx(k))

## Z cycles the lines (V6.2 Arms.cycle: every line he owns; here every line)
func cycle(C) -> void:
	var A := KsU.node("Arms")   # the save half (scripts/meta/arms.gd): found lines only, persisted; it syncs back into this
	if A and A.has_method("cycle"):
		A.cycle(); return
	var order := ["blade", "hammer", "axe", "bow", "sling", "spear"]
	set_main(C, order[(order.find(main) + 1) % order.size()])

## Arms.rangedStats at level lv (the form's own power x RANGED_K, as V6.2)
func ranged_stats(k: String = main) -> Dictionary:
	var ST := stage(k)
	var L := minf(float(lv.get(k, 0)), 24.0)
	var top := stage_idx(k)
	var within := L - top * 5.0
	var mul := (1.0 + 0.07 * within + 0.04 * L)
	var K: Array = KsData.table("ranged_k").get(k, [])
	var kk: float = K[top] if top < K.size() else 1.0
	return { mul = mul, dmg = float(ST.dmg) * mul * kk, rate = float(ST.rate) * (1.0 + 0.03 * within), range = float(ST.get("range", 50)),
		splash = float(ST.get("splash", 0.0)), speed = float(ST.get("speed", 60)), pierce = int(ST.get("pierce", 1)) }

func _mk(o: Dictionary) -> CapPose:
	var d := { L = 1, spPitch = 0.04 }
	d.merge(o, true)
	return CapPose.make(d)

## the aiming pose (character space) for the carried ranged weapon (Arms.pose)
func aim_pose() -> CapPose:
	if _poses.is_empty():
		_poses = {
			bow0 = _mk({ h = [-0.02, 1.3, 0.24], b = [0.08, 0.06, 1], e = [0, -1, 0], gl = 0.34 }),
			gun = _mk({ h = [-0.08, 1.36, 0.12], b = [0.03, 0.02, 1], e = [0, -1, 0], gl = 0.42 }),
			mini = _mk({ h = [-0.35, 1.0, 0.2], b = [0.04, 0.03, 1], e = [0, -1, 0], L = 0, free = [0.35, 1.0, 0.2], bL = [-0.04, 0.03, 1], eL = [0, -1, 0], spPitch = 0.05, la = 0.1, ra = 0.1, lk = 0.1, rk = 0.1, hipY = -0.02 }),
			sling = _mk({ h = [-0.2, 1.5, 0.12], b = [0.1, 0.9, 0.3], e = [0, 0, -1], L = 0, free = [0.32, 1.2, 0.3] }),
			basket = _mk({ h = [-0.2, 1.28, 0.24], b = [0.08, 0.7, 0.7], e = [0, 0.7, -0.7], L = 0, free = [0.3, 1.2, 0.35] }),
			mortar = _mk({ h = [-0.08, 1.2, 0.24], b = [0.05, 0.7, 0.7], e = [0, 0, -1], gl = 0.25 }),
			rocket = _mk({ h = [-0.36, 1.32, 0.24], b = [0, 1, 0], e = [0, 0, 1], L = 0, free = [0.36, 1.32, 0.24], bL = [0, 1, 0], eL = [0, 0, 1], spPitch = 0.04, la = 0.1, ra = 0.1, lk = 0.1, rk = 0.1, hipY = -0.02 }),
			spear = _mk({ h = [-0.15, 1.06, -0.14], b = [0.05, 0.13, 1], e = [0, -1, 0], gl = 0.5, spYaw = -0.3, hipYaw = -0.08 }),
			carry = _mk({ h = [-0.26, 0.95, 0.1], b = [0.05, -0.35, 1], e = [0, -1, -0.3], L = 0, free = [0.27, 0.9, 0.02] }),
		}
	return _poses[family_pose()]

func family_pose() -> String:
	var s := stage_idx()
	if main == "spear": return "spear" if s <= 0 else "gun"
	if main == "bow": return "bow0" if s <= 0 else ("gun" if s <= 2 else "mini")
	return "sling" if s <= 1 else ("basket" if s == 2 else ("mortar" if s == 3 else "rocket"))

func vm_family() -> String:
	var f := family_pose()
	return { bow0 = "bow", spear = "gun" }.get(f, f)

## per frame from Captain.update_control (ranged lines only do anything here)
func update(C, dt: float, real_dt: float) -> void:
	fireT = maxf(0.0, fireT - dt)
	while not _pend.is_empty() and C.sim_t >= _pend[0][0]:
		_pend.pop_front()
		_go(C)
	kick = maxf(0.0, kick - real_dt * 7.0)
	if C.inp.cycle_hit:
		cycle(C)
	var ranged: bool = not is_melee() and C.ctl
	aimK = Captain.damp(aimK, 1.0 if ranged and C.inp.aim else 0.0, 10.0, real_dt)
	if not ranged:
		spinV = 0.0
		sp_press = false; sp_ready = false; stab_a = {}
		return
	var ST := stage()
	var want: bool = C.inp.atk and not (C.act and C.act.kind == "dodge")
	# batch 35: the spear line. Out of first person a TAP stabs, HOLD (CAP_HOLD) and let go hurls it (up to 0.6 s more throws
	# harder). Aimed, every click hurls. The bayonet guns stab whatever is close in front instead of shooting it (not aiming)
	stabT = maxf(0.0, stabT - dt)
	if not stab_a.is_empty(): _stab_step(C, dt)
	var aimed := aimK > 0.5
	if ST.get("kind", "") == "yari" and not aimed:
		if C.inp.atk_down and not (C.act and C.act.kind == "dodge"):
			sp_press = true; sp_ready = false; throw_charge = 0.0
		if sp_press:
			C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, dt * 14.0); C.combat_t = C.sim_t
			if C.inp.atk:
				var hf: float = C.inp.atk_held
				if hf >= CapMoves.CAP_HOLD and fireT <= 0.25:
					sp_ready = true; throw_charge = clampf((hf - CapMoves.CAP_HOLD) / 0.6, 0.0, 1.0)
			else:
				sp_press = false
				if sp_ready: sp_ready = false; throw_buf = C.sim_t
				else: stab_buf = C.sim_t   # a tap a moment early still stabs when the spear is back in hand
		if throw_buf > 0.0 and fireT <= 0.0: throw_buf = 0.0; shoot(C)
		if throw_buf > 0.0 and C.sim_t - throw_buf > 0.5: throw_buf = 0.0
		if stab_buf > 0.0 and stabT <= 0.0 and fireT <= 0.05 and not sp_press: stab_buf = 0.0; stab(C, ST)
		if stab_buf > 0.0 and C.sim_t - stab_buf > 0.3: stab_buf = 0.0
		return
	if sp_press or sp_ready: throw_charge = 0.0
	sp_press = false; sp_ready = false; throw_buf = 0.0; stab_buf = 0.0
	if ST.get("stab") and want and not aimed and stabT <= 0.0 and stab_a.is_empty() and stab_foes(C, ST.stab, 1).size():
		stab(C, ST)
		return
	if not stab_a.is_empty(): return   # the bayonet is out: no shot until it comes back
	spinV = Captain.damp(spinV, 1.0 if want and ST.get("spin", false) else 0.0, 2.2 if want else 1.4, dt)
	spinA = fmod(spinA + spinV * 40.0 * dt, TAU)
	if want or aimK > 0.5:
		C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, dt * (30.0 if aimK > 0.5 else 14.0))
		if want:
			C.combat_t = C.sim_t
	if want and fireT <= 0.0 and (not ST.get("spin", false) or spinV > 0.55):
		shoot(C)
	if ST.get("rocket", false) and want and twin() and C.gunfx: C.gunfx.trigger()   # batch 47: the nest on his back

## Arms.aimPoint(range, 0, exact): the view ray stops at the first foe it passes through (or the ground) - no aim assist (batch 51)
func aim_point(C, rng: float) -> Dictionary:
	var cam: Camera3D = C.camera
	var o: Vector3 = cam.global_position if cam else Vector3(C.x, C.y + 2.2, C.z)
	var d: Vector3 = -cam.global_basis.z if cam else Vector3(sin(C.cam_yaw), 0, cos(C.cam_yaw))
	var tg := rng
	var s := 2.0
	while s <= rng:
		var p := o + d * s
		if p.y < C.ground_y(p.x, p.z):
			tg = s
			break
		s += 1.5
	var bt := [tg, null]
	C.for_foes(C.x, C.z, rng, func(e):
		if not e.alive: return
		var sc: float = C.ev(e, "scale", 1.0)
		var c: Vector3 = Vector3(e.x, e.y + C.ev(e.def, "center", 0.6) * sc, e.z) - o
		var tt := c.dot(d)
		if tt < 0.5 or tt > bt[0]: return
		var r: float = C.ev(e.def, "rad", 1.0) * sc * 0.92
		if (c - d * tt).length_squared() < r * r:
			bt[0] = tt; bt[1] = e)
	return { p = o + d * bt[0], hit = bt[1] }

func muzzle(C, left := false) -> Vector3:
	if aimK > 0.5 and vm and vm.is_inside_tree() and vm.visible:
		return vm.muzzle_world()
	var tp = C.tpa
	if tp and tp.root and is_instance_valid(tp.root) and tp.root.visible and C.sim_t - tp.mz_t < 0.3:   # where the weapon you see is (TPA.mzW)
		var lag := clampf(C.sim_t - tp.mz_t, 0.0, 0.1)
		return (tp.mz_wl if left else tp.mz_w) + Vector3(C.mvx, 0, C.mvz) * lag
	var f := Vector3(sin(C.yaw), 0, cos(C.yaw))
	var r := Vector3(cos(C.yaw), 0, -sin(C.yaw))
	return Vector3(C.x, C.y + 1.55, C.z) + f * 1.1 - r * 0.25

func shoot(C) -> void:
	var RS := ranged_stats()
	var tw := twin()
	var both: bool = tw and stage().get("spin", false)   # batch 49: the twin miniguns both fire every turn of the drums
	fireT += 1.0 / maxf(0.05, RS.rate * (TWIN_MINI.rate if both else 1.0))
	shot_t = C.sim_t
	shots += 1
	if tw: side_n = 0 if side_n else 1   # batch 47: left, right, left, right
	# batch 32: out of first person the shot leaves when he lets it go (a quick draw, the sling's last turn, the top of the whip)
	var d: float = C.tpa.shot_delay() if aimK <= 0.5 and C.tpa else 0.0
	if d > 0.0:
		_pend.append([C.sim_t + d, C])
		return
	_go(C)

var _pend := []
var side_n := 0           # batch 47: which gun of the pair fired last (1 = the left)
const TWIN_MINI := { rate = 1.3, dmg = 1.0 / 2.6 }
var stabT := 0.0          # the stab's cooldown
var stab_a := {}          # the thrust under way {t, hit, S, mul, bleed}
var sp_press := false
var sp_ready := false     # the spear held cocked (a hold)
var throw_charge := 0.0   # how hard the held spear goes (0..1)
var throw_buf := 0.0
var stab_buf := 0.0

## batch 35: the spear's (and the bayonet's) thrust
func stab(C, ST: Dictionary) -> void:
	var S: Dictionary = ST.stab
	var RS := ranged_stats()
	stabT = 1.0 / (float(S.rate) * RS.rate / float(ST.rate))   # level ups quicken it as they quicken the shot
	stab_a = { t = 0.0, hit = false, S = S, mul = RS.mul, bleed = ST.get("bleed", false) }
	C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, 0.6); C.combat_t = C.sim_t
	if C.tpa: C.tpa.stab_t0 = C.sim_t
	Bus.emit("sfx", "whoosh", { possessed = true, x = C.x, z = C.z })

func _stab_step(C, dt: float) -> void:
	stab_a.t += dt
	if not stab_a.hit and stab_a.t >= 0.095:
		stab_a.hit = true
		_stab_hit(C)
	if stab_a.t > 0.3: stab_a = {}

## the foes along the thrust, nearest first (a narrow lane straight ahead of him)
func stab_foes(C, S: Dictionary, mx: int) -> Array:
	var fx: float = sin(C.cam_yaw)
	var fz: float = cos(C.cam_yaw)
	var out := []
	C.for_foes(C.x, C.z, float(S.reach) + 4.0, func(e):
		if not C.ev(e, "alive", true) or C.ev(e, "untargetable", false): return
		var r: float = C.ev(e.def, "rad", 1.0) * C.ev(e, "scale", 1.0)
		var dx: float = e.x - C.x
		var dz: float = e.z - C.z
		var al := dx * fx + dz * fz
		var lat := absf(dx * fz - dz * fx)
		if al < -0.2 or al > float(S.reach) + r * 0.85 or lat > float(S.w) + r * 0.8 or float(C.ev(e, "y", 0.0)) - C.y > 3.0 + r: return
		out.append([al, e]))
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.slice(0, mx).map(func(o): return o[1])

func _stab_hit(C) -> void:
	var S: Dictionary = stab_a.S
	var list := stab_foes(C, S, int(S.get("n", 2)))
	var base: float = C.dmg_base * float(S.dmg) * float(stab_a.mul)
	var fx: float = sin(C.yaw)
	var fz: float = cos(C.yaw)
	var Cb: Node = C._n("Combat")
	for i in list.size():
		var e = list[i]
		var dmg: float = base * ([1.0, 0.8, 0.65][i] if i < 3 else 0.55)
		C._damage(e, dmg, { shred = 1.3, fxDir = Vector2(fx, fz) })
		if stab_a.bleed and C.ev(e, "alive", true) and Cb and Cb.has_method("afflict"): Cb.afflict(e, "bleed", [dmg * 0.12, 4, 5], C.src)
		if Cb and Cb.has_method("knock"): Cb.knock(e, 0.7)
		if e is Dictionary:
			e.flinch = 1.0
			if not e.get("boss", false) and str(C.ev(e.def, "size", "M")) in ["XS", "S", "M"]: e.staggerT = maxf(float(e.get("staggerT", 0.0)), 0.18)
		if i == 0: Bus.emit("sfx", "cutHit", { possessed = true, x = e.x, z = e.z, size = str(C.ev(e.def, "size", "M")) })
		if not C.ev(e, "alive", true): C.on_cut(e)
	if list.size():
		var K: Node = C._n("Cam")
		if K and K.has_method("shake"): K.shake(0.1)
		Bus.emit("fx", "stab", { x = list[0].x, y = C.y + 1.2, z = list[0].z })

## batch 47: the last form of the bow and the sling lines is a pair (a minigun / a launcher in each hand)
func twin() -> bool: return (main == "bow" or main == "sling") and stage_idx() == paths()[main].stages.size() - 1 and not is_melee()

func _go(C) -> void:
	var ST := stage()
	var tw := twin()
	var both: bool = tw and ST.get("spin", false)
	if both:
		for sd in [false, true]:
			var m := muzzle(C, sd)
			_go_from(C, ST, m, 1.0 / 2.6)
			if C.gunfx: C.gunfx.eject(m, sd)
	else:
		var m := muzzle(C, tw and side_n == 1)
		_go_from(C, ST, m, 1.0)
		if ST.get("spin", false) and C.gunfx: C.gunfx.eject(m, false)   # batch 53: the one minigun throws its cases too

func _go_from(C, ST: Dictionary, m: Vector3, dk: float) -> void:
	var RS := ranged_stats()
	var aim := aim_point(C, RS.range)
	var t: Vector3 = aim.p
	if ST.get("shell", false):
		t.y = C.ground_y(t.x, t.z)
	var n := int(ST.get("n", 1))
	var dmg: float = dk * C.dmg_base * RS.dmg * (AIM_BONUS if aimK > 0.5 else 1.0) * (1.0 + 0.45 * throw_charge if ST.get("stab") and throw_charge > 0.0 else 1.0)
	throw_charge = 0.0
	if aimK > 0.5:
		kick = minf(1.4, kick + (0.12 if ST.get("spin", false) else (0.45 if ST.get("scope", false) else 0.6)))
	var drop: Dictionary = KsData.table("drop")
	var land: Dictionary = KsData.table("drop_land")
	var kind: String = ST.get("kind", "arrow")
	var rx := Vector3(cos(C.yaw), 0, -sin(C.yaw))
	for i in n:
		var sp := (i - (n - 1) / 2.0) * 0.9
		var shot := { kind = kind, scl = ST.get("scl", 1.0), grav = 0.0 if ST.get("shell", false) or RS.pierce >= 50 else float(drop.get(kind, drop.get("g", 18))),
			land = land.get(kind), x = m.x + rx.x * sp * 0.12, y = m.y, z = m.z + rx.z * sp * 0.12, tx = t.x + rx.x * sp, ty = t.y, tz = t.z + rx.z * sp,
			speed = RS.speed, dmg = dmg, pierce = RS.pierce, range = RS.range, splash = RS.splash, shell = ST.get("shell", false), arc = ST.get("arc", 0.0),
			spread = float(ST.get("spread", 0.0)) * (1.0 - aimK * 0.6), inherit = [C.mvx, C.mvz], manual = true, crit = ST.get("crit"), wave = ST.get("wave"), src = C.src, from = "captain" }   # wave: the .50's torn air (Combat waveStep)
		var combat: Node = C._n("Combat")
		if combat and combat.has_method("fire"):
			combat.fire(shot)
		else:
			Bus.emit("captainShot", shot)
	Bus.emit("sfx", ST.get("sfx", "shot"), { x = C.x, z = C.z, possessed = true })

## the first-person weapon in front of the eye (V6.2's view model, VM_POSE) while aiming a ranged weapon
func view_model(C, on: bool, real_dt: float) -> void:
	var cam: Camera3D = C.camera
	if not on or cam == null or C.rig == null:
		if vm: vm.visible = false
		return
	if vm == null:
		vm = CapFPV.new()   # V6.2 FPV: his own forearms and hands working the weapon
		cam.add_child(vm)
	vm.visible = true
	vm.update(C, real_dt)