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
var blade_tier := 3   # the sword's look before its first form: 0 a stick, 1 a plain sword, 3-12 katanas (2, a wooden sword: not used), kept by Captain.sync_blade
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
## the blade line before its first form, by what is in his hand (Armory.sword_look)
static func first_blade(t: int) -> Dictionary:
	var S0: Dictionary = KsData.table("arms_paths").blade.stages[0]
	if t >= 2: return S0
	var o := S0.duplicate()
	if t == 0: o.merge({ name = "Staff", ico = "a_staff", desc = "A farmer's staff. It will do until you find a sword. Hold LMB and release to dash straight through your foes." }, true)
	else: o.merge({ name = "Plain Sword", ico = "a_sword", desc = "Your first sword. Upgrades sharpen every cut. Hold LMB and release to dash straight through your foes." }, true)
	return o
## Dec 23 (Noah: "fire explosion arrows should be something you work up to"): the bow starts with plain arrows; fire, then the blast,
## are won with its Weapon Upgrades. `at` = the level as shown; pierce = foes an arrow goes through; burn = share of the hit a second;
## boom = the blast's radius, boom_k its share of the hit. Before, every arrow blew up from level 0
const BOW_STEPS := [{ at = 0, name = "Hankyu Bow", pierce = 3, desc = "A short bow. Quick, light arrows that can go through three foes. RMB draws and aims down the arrow." },
	{ at = 4, name = "Fire Arrows", pierce = 3, burn = 0.05, desc = "The arrows burn: whoever they hit catches fire." },
	{ at = 7, name = "Exploding Arrows", pierce = 1, burn = 0.05, boom = 3.0, boom_k = 1.0, desc = "The burning arrows burst where they land and set everyone near on fire." }]
static func bow_step(l: int) -> int: return 2 if l >= int(BOW_STEPS[2].at) else (1 if l >= int(BOW_STEPS[1].at) else 0)
## the bow line's first form at (shown) level l
static func first_bow(l: int) -> Dictionary:
	var o: Dictionary = KsData.table("arms_paths").bow.stages[0].duplicate()
	o.merge(BOW_STEPS[bow_step(l)], true)
	return o
func is_melee(k: String = main) -> bool:
	if Captain.pilot != null: return not (Captain.pa and Captain.pa.on())   # the automaton fights with its own weapon
	return k in MELEE
func stage_idx(k: String = main) -> int: return int(si.get(k, 0))
func stage(k: String = main) -> Dictionary:
	if k == "blade" and stage_idx(k) == 0: return first_blade(blade_tier)
	if k == "bow" and stage_idx(k) == 0: return first_bow(roundi(lv_e(k) * 2.0))
	return paths()[k].stages[clampi(stage_idx(k), 0, paths()[k].stages.size() - 1)]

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
	_pend.clear()   # shots of a burst still to come belong to the weapon he put away
	if form >= 0:
		si[k] = clampi(form, 0, paths()[k].stages.size() - 1)
	if C.rig and C.pilot == null:   # (the automaton keeps its own: his is in his hands again as he climbs out)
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

# ---------------------------------------------------------------- the katana's edge and its flying slash (V6.2 42500-42598)
const ARMS_LV_G := 1.1
## Dec 22 (Noah: "every weapon is as powerful as it should be when it should be"): ONE growth curve for all six lines, at the old
## scale's level e (0-24, half the shown level): x2.71 at 0, x29.6 at 24 as before, +4% a shown level and a clear step at each new
## form (V6.2's curve came from the bow, sling and spear tables: a new form could make the sword weaker). What sets the lines and
## forms apart is LINE_POWER / the hammer's and axes' own "m" numbers, tuned from tests/arms_power.gd (HANDOFF "Levelling and weapon power").
const GROW0 := 2.71
const GROW24 := 29.6
const FORM_STEP := 1.12   # what reaching a new form adds on top, all at once
## ranged damage of each form at growth 1; a form carried after a newer one is won keeps up by itself (same growth)
const RANGED_POWER := { bow = [15.0, 5.6, 4.0, 2.5, 4.1], sling = [16.0, 9.0, 5.8, 4.6, 3.0], spear = [2.9, 5.5, 4.8, 2.2, 1.35] }
const STAB_POWER := 2.2
const BLADE_POWER := [1.0, 1.15, 1.3, 1.5]
const TWIN_KAT := { dmg = 1.25, rate = 1.06, twin = 0.8 }   # V6.2 MELEE_TWINKAT: the two great katanas, per blade (V6.2 dmg 1.9: x3 in one level here)

## batch 42: the melee line in his hand (the katana when a ranged line is carried)
func melee_line() -> String: return main if is_melee() else "blade"
func lv_e(k: String) -> float: return float(lv.get(k, 0))
## the newest form level l has won (the carried one, si, can be older)
func top_form(k: String) -> int: return clampi(int(floor(minf(lv_e(k), 24.0) / 5.0 + 1e-9)), 0, paths()[k].stages.size() - 1)

static func growth(l: float) -> float:
	var L := clampf(l, 0.0, 24.0)
	var f := minf(4.0, floorf(L / 5.0 + 1e-9))
	return GROW0 * pow(GROW24 / GROW0 / pow(FORM_STEP, 4.0), L / 24.0) * pow(FORM_STEP, f)

## past level 48 (e 24) every level keeps adding (V6.2 Arms.prestige, ARMS_PLUS)
static func prestige(l: float) -> Dictionary:
	var x := maxf(0.0, l - 24.0)
	if x <= 0.0: return { dmg = 1.0, rate = 1.0, range = 1.0, splash = 1.0, speed = 1.0, pierce = 0 }
	var P: Dictionary = KsData.table("arms_plus")
	var g := func(a: Array) -> float: return 1.0 + minf(float(a[1]), float(a[0]) * x)
	return { dmg = pow(ARMS_LV_G, x), rate = g.call(P.rate), range = g.call(P.range), splash = g.call(P.splash), speed = g.call(P.speed), pierce = int(floorf(x / float(P.pierceEvery))) }

## the melee edge: every cut, slam and chop of his own is multiplied by it
func edge_mul(k: String = melee_line()) -> float:
	var l := lv_e(k)
	var P := prestige(l)
	return growth(l) * float(P.dmg) * float(P.rate)

## how far his best line has grown since level 0 (x1): what the automatons he drives go by (Captain.auto_power)
func best_mul() -> float:
	var m := 1.0
	for k in paths(): m = maxf(m, edge_mul(k) / GROW0)
	return m

## Dec 22: before the white slashes the short early blades catch a little more than they touch, so he still clears a crowd (without this the
## sword's first forms earned a third fewer kills than when they threw slashes)
const SWEEP_WIDE := [0.75, 0.6, 0.35]
func sweep_wide() -> float:
	var s := stage_idx("blade")
	return SWEEP_WIDE[s] if main == "blade" and s < SWEEP_WIDE.size() else 0.0

## the edge on blows that aren't cuts (the dash, the plunge, the quake): his own only, not an automaton's or a squad's
func own_edge(C) -> float: return edge_mul() if C.pilot == null and C.cmd == null else 1.0

## What one ordinary hit of the weapon in his hand does: the weakest plain cut of its chain, one arrow, one round of a minigun. No luck, no aiming
## bonus, no charge, and not the automaton's or a squad's. Hud hides the life bar of foes that one such hit kills (Hud.one_hit).
## plate: what it does to armour plates, as Enemies.damage has it.
func plain_hit(C) -> Dictionary:
	if main in MELEE:   # (not is_melee(), twin() or melee_line(): while he leads an automaton those speak of ITS weapon)
		var MK: Dictionary = TWIN_KAT if main == "blade" and stage_idx() >= 4 else C.art.melee_k() if C.art else {}
		var pair: bool = MK.has("twin")
		var k: float = CapMoves.FLURRY.dmg
		if main == "hammer": k = 1.75   # CapHam "sweep", its weakest
		elif main == "axe": k = 0.88 if pair else 1.35   # CapAxe "onetwo" / "hew"
		elif pair: k *= minf(CapDual.TWIN.solo, CapDual.TWIN.both)
		if pair: k *= minf(1.0, float(MK.twin))   # the left one is the lighter, and now and then lands first
		return { dmg = C.dmg_base * k * edge_mul(main) * float(MK.get("dmg", 1.0)), dtype = "melee", plate = 1.25 * 1.6 }
	var ST := stage()
	var dt: String = ST.get("dtype", "blast" if ST.get("splash") else "pierce")
	var k := 1.0 / 2.6 if stage_idx() >= 3 and ST.get("spin", false) else (0.4 if ST.get("shell", false) else 1.0)   # (_go: a pair of miniguns; Combat.splash: a blast at its rim, a big foe's middle a little outside)
	return { dmg = C.dmg_base * ranged_stats().dmg * k, dtype = dt, plate = (0.3 if dt == "pierce" else (1.25 if dt == "blast" else 1.0)) * float(ST.get("shred", 1.0)) }

## w = half its width, m
func slash_of(l: float) -> Dictionary:
	var L := minf(l, 24.0)
	var x := maxf(0.0, l - 24.0)
	var P := pow(1.06, x) if x > 0.0 else 1.0
	return { w = (3.4 + L * 0.16) * (1.0 + minf(0.5, 0.008 * x)), range = (9.0 + L * 0.85) * (1.0 + minf(0.6, 0.01 * x)), pierce = 60 if L >= 20 else int(1.5 * (2.0 + floorf(L))),
		dmg = (0.45 + L * 0.035) * P }

## batch 20: thrown only by the charged iai dash (ch = charge 0..1): a wide crescent flying low along the ground (CapSlash: flight, cuts and look).
## Dec 22 (Noah: the slashes come later): a plain sword throws nothing; the dash's slash is won with the Wind Edge (level 10).
## Dec 30 (Noah: "wider"): 8.4 m from tip to tip at level 10, 13.2 m at 40 (it was 3.4 and 8.9, and cut only 3 m of that)
const Slash := preload("res://scripts/captain/cap_slash.gd")
func swing_slash(C, yaw_: float, ch := 1.0) -> void:
	var l := lv_e(melee_line())
	if main != "blade" or stage_idx("blade") < 1 or C.pilot != null or C.cmd != null: return
	var L := slash_of(l)
	C.fx_after(0.05, func():
		if C.rig == null or C.art == null: return
		var Cb: Node = C._n("Combat")
		var p: Object = Cb.new_proj() if Cb and Cb.has_method("new_proj") else null
		if p:   # what it hits with: a Combat shot that never flies itself
			p.kind = "slash"; p.dtype = "pierce"; p.src = C.src; p.speed = 24.0 + l * 0.5; p.vx = sin(yaw_) * p.speed; p.vz = cos(yaw_) * p.speed; p.alive = true
		var o := { x = C.x + sin(yaw_), z = C.z + cos(yaw_), dx = sin(yaw_), dz = cos(yaw_), w = L.w * (0.8 + 0.2 * ch), range = L.range, speed = 24.0 + l * 0.5, form = stage_idx("blade"),
			dmg = C.dmg_base * 0.6 * edge_mul() * (1.2 + 1.8 * ch), full = L.pierce, shot = p, skew = 0.12 if stage_idx("blade") < 4 else 0.3, pair = stage_idx("blade") >= 4, cuts = p != null }   # batch 39: the dash slash follows the sword's power
		C.art.fly_slash(o)
		if stage_idx("blade") >= 4: o = o.duplicate(); o.skew = -o.skew; o.lift = 0.62; o.cuts = false; C.art.fly_slash(o)   # the pair: two, crossed
		C.snd("capWave", { x = C.x, z = C.z, possessed = true, big = l >= 10 }))

## Arms.rangedStats at level lv: the shared growth x the form's own power; levels inside a form quicken the hands a little (3% each,
## taken back out of the damage, so a new form never hits for less a second than the last level of the old one)
func ranged_stats(k: String = main) -> Dictionary:
	var ST := stage(k)
	var l := lv_e(k)
	var P := prestige(l)
	var si_ := stage_idx(k)
	var quick := 1.0 + 0.03 * maxf(0.0, minf(l, 24.0) - top_form(k) * 5.0)
	var RP: Array = RANGED_POWER.get(k, [1.0])
	var mul: float = growth(l) / GROW0 * float(P.dmg)
	return { mul = mul, dmg = float(ST.dmg) * mul * float(RP[mini(si_, RP.size() - 1)]) / quick, rate = float(ST.rate) * quick * float(P.rate), range = float(ST.get("range", 50)) * float(P.range),
		splash = float(ST.get("splash", 0.0)) * float(P.splash), speed = float(ST.get("speed", 60)) * float(P.speed), pierce = mini(999, int(ST.get("pierce", 1)) + int(P.pierce)) }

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
			mortar = _mk({ h = [-0.08, 1.2, 0.24], b = [0.05, 0.7, 0.7], e = [0, -1, 0], gl = 0.25 }),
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
	# the time a frame overshoots the next shot by is kept while the trigger is held: every gun fires at its own rate at any speed
	fireT = maxf(-minf(dt, 0.2) if _firing else 0.0, fireT - dt)
	_firing = false
	while not C.view_off and not _pend.is_empty() and C.sim_t >= _pend[0][0]:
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
	if C.inp.atk_down: tap_t = C.real_t
	# a click that comes a moment before the gun is ready (or in a dodge) fires as soon as it can
	var want: bool = (C.inp.atk or (C.real_t - tap_t < TAP_KEEP and not ST.get("spin", false))) and not (C.act and C.act.kind == "dodge")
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
	spinV = Captain.damp(spinV, 1.0 if want and ST.get("spin", false) else 0.0, float(ST.get("wind", 2.2)) if want else 1.4, dt)
	if ST.get("spin", false):   # batch 35: the real minigun voice
		var S: Node = C._n("Sfx")
		if S and S.has_method("mini_drive"): S.mini_drive("cap", spinV, want and spinV > 0.55, real_dt, false, ST.get("guns", 0) == 4)
	else:   # batch 37: the reload's sounds, on the clock of the hands you see
		var tp = C.tpa
		var rate: float = maxf(0.3, ranged_stats().rate)
		var k: String = tp.wkey() if tp else main
		if aimK > 0.5: reload_tick(C, k, shots, clampf(1.0 - fireT * rate, 0.0, 1.0), 1.0 / rate, true)
		elif tp and not _pend.is_empty():   # firing without a pause, the last steps (nock, draw) happen while the next shot is on its way
			reload_tick(C, k, shots - 1, lerpf(_pend_q, 0.999, clampf((C.sim_t - shot_t) / maxf(0.02, _pend[0][0] - shot_t), 0.0, 1.0)), tp.cy_span, false)
		elif tp and tp.cy_r >= shot_t - 1e-6: reload_tick(C, k, shots, tp.cy_q, tp.cy_span, false)
	spinA = fmod(spinA + spinV * 40.0 * dt, TAU)
	if want or aimK > 0.5:
		C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, dt * (30.0 if aimK > 0.5 else 14.0))
		if want:
			C.combat_t = C.sim_t
	else: face_aim(C, C.tpa.track.off if C.tpa else 0.0, dt)
	_firing = want and C.inp.atk
	var n := 0
	while n < 4 and want and fireT <= 0.0 and (not ST.get("spin", false) or spinV > 0.55):
		shoot(C); n += 1; tap_t = -9.0
	if ST.get("rocket", false) and want and twin() and C.gunfx: C.gunfx.trigger()   # batch 47: the nest on his back

## standing in a fight without firing, he turns with the view once it has gone further aside than his arms follow
static func face_aim(C, off: float, dt: float) -> void:
	if absf(off) > 0.45 and C.inp.move == Vector2.ZERO and C.act == null and C.ready_k > 0.5 and (C.sim_t - C.combat_t < 4.0 or C.nearest_foe(20.0) != null):
		C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, dt * 8.0)

## batch 37 RELOAD_SFX: [sound, at (first person: the shot clock), at (third person: TPA's reload q), lead s]
const RELOAD_SFX := {
	bow = [["rlQuiver", 0.16, 0.26], ["rlNock", 0.4, 0.66], ["rlDraw", 0.48, 0.7]],
	musket = [["rlPowder", 0.12, 0.1], ["rlRam", 0.38, 0.365, 0.17], ["rlRam", 0.58, 0.615, 0.17], ["rlCock", 0.88, 0.88]],
	volley = [["rlTurn", 0.08, 0.05]],
	sling = [["rlPouch", 0.28, 0.2]], slingshot = [["rlPouch", 0.2, 0.26], ["rlBand", 0.45, 0.7]], chistera = [["rlBall", 0.62, 0.4]],
	mortar = [["rlPouch", 0.385, 0.26], ["rlPot", 0.6, 0.6]], rocket = [["rlTurn", 0.3, 0.3]],
	spear = [["rlSpear", 0.4, 0.42]], sniper = [["rlBolt", 0.3, 0.3], ["rlBoltIn", 0.56, 0.56]], rail50 = [["rlVent", 0.12, 0.12], ["rlCell", 0.52, 0.52]],
}
const RELOAD_ALIAS := { yumi = "bow", arquebus = "musket", longgun = "musket", javelin = "spear" }
var _rl := { n = -1, k = "", done = 0 }

## ReloadSfx.tick: each step of the reload plays once per shot, lead seconds before its move
func reload_tick(C, k: String, n: int, p: float, span: float, fp: bool) -> void:
	var L: Array = RELOAD_SFX.get(RELOAD_ALIAS.get(k, k), [])
	if L.is_empty() or not (p >= 0.0) or p >= 1.0: return
	if n != _rl.n or k != _rl.k: _rl = { n = n, k = k, done = 0 }
	for i in L.size():
		if _rl.done & (1 << i): continue
		var e: Array = L[i]
		var lead: float = e[3] if e.size() > 3 else 0.0
		if p >= float(e[1] if fp else e[2]) - lead / maxf(0.05, span):
			_rl.done |= 1 << i
			C.snd(e[0], { possessed = true })

## Arms.aimPoint(range, 0, exact): the view ray stops at the first foe whose body it meets (or the ground) - no aim assist (batch 51)
func aim_point(C, rng: float) -> Dictionary:
	var cam: Camera3D = C.camera
	var o: Vector3 = cam.global_position if cam else Vector3(C.x, C.y + 2.2, C.z)
	var d: Vector3 = (C.aim_dir if C.aim_dir != Vector3.ZERO and C.ctl else -cam.global_basis.z) if cam else Vector3(sin(C.cam_yaw), 0, cos(C.cam_yaw))
	var tg := rng
	var s := 2.0
	while s <= rng:
		var p := o + d * s
		if p.y < C.ground_y(p.x, p.z):
			tg = s
			break
		s += 1.5
	# nothing between his back and the camera counts: the shot starts at him
	var from := maxf(0.5, (Vector3(C.x, o.y, C.z) - o).dot(d))
	var K: Node = C._n("Combat")
	if K == null or not K.has_method("sight"): return { p = o + d * tg, hit = null }
	var S: Array = K.sight(o, d, from, tg)
	return { p = o + d * float(S[1]), hit = S[0] }

## sh: the gun over that shoulder (the four miniguns) instead of the one in that hand
func muzzle(C, left := false, sh := false) -> Vector3:
	if aimK > 0.5 and vm and vm.is_inside_tree() and vm.visible:
		return vm.muzzle_world(left, sh)   # (the left gun of a pair fires from its own barrels)
	var tp = C.tpa
	if tp and tp.root and is_instance_valid(tp.root) and tp.root.visible and C.sim_t - tp.mz_t < 0.3:   # where the weapon you see is (TPA.mzW)
		var lag := clampf(C.sim_t - tp.mz_t, 0.0, 0.1)
		return (tp.mz_s[int(left)] if sh else tp.mz_wl if left else tp.mz_w) + Vector3(C.mvx, 0, C.mvz) * lag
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
		_pend_q = C.tpa.cy_q
		_pend.append([C.sim_t + d, C])
		return
	_go(C)

const TAP_KEEP := 0.3     # s of real time
var tap_t := -9.0         # the last click not yet answered
var _firing := false
# (V6.2 added his own running speed to his shots: 4 m wide of the crosshair at 30 m. They go where he aims now.)
var _pend := []
var _pend_q := 0.0        # how far the reload had come when that shot was called
var side_n := 0           # batch 47: which gun of the pair fired last (1 = the left)
const RANGED_BURST := { r = 1.6, frac = 0.5 }   # V6.2: half damage within 1.6 m so a shot thins a crowd
const TWIN_MINI := { rate = 1.3, dmg = 1.0 / 2.6 }
## Dec 31 (Noah: "2 more miniguns that go over your shoulders. You should feel like you are melting enemies"): four guns, two of them at every
## turn of the drums: his right hand with the left shoulder, then the other two. So there are no more rounds in the air than the pair's.
func quad() -> bool: return main == "bow" and stage().get("guns", 0) == 4 and not is_melee()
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
	stab_a = { t = 0.0, hit = false, S = S, mul = RS.mul * STAB_POWER, bleed = ST.get("bleed", false) }
	C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, 0.6); C.combat_t = C.sim_t
	if C.tpa: C.tpa.stab_t0 = C.sim_t
	C.snd("capSwSpear", { possessed = true, x = C.x, z = C.z })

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
		var sc: float = C.ev(e, "scale", 1.0)
		var r: float = C.ev(e.def, "rad", 1.0) * sc
		var hy: float = C.ev(e, "y", C.y) + C.ev(e.def, "center", 0.6) * sc
		C._damage(e, dmg, { dtype = "melee", shred = 1.3, fxDir = Vector2(fx, fz) })
		if stab_a.bleed and C.ev(e, "alive", true) and Cb and Cb.has_method("afflict"): Cb.afflict(e, "bleed", [dmg * 0.12, 4, 5], C.src)
		if Cb and Cb.has_method("knock"): Cb.knock(e, 0.7)
		var small: bool = not C.ev(e, "boss", false) and str(C.ev(e.def, "size", "M")) in ["XS", "S", "M"]
		if e is Foe:
			e.flinch = 1.0
			if small: e.stagger_t = maxf(e.stagger_t, 0.18)
		elif e is Dictionary:
			e.flinch = 1.0
			if small: e.staggerT = maxf(float(e.get("staggerT", 0.0)), 0.18)
		C.fx("dir_sparks", [e.x - fx * r * 0.7, hy, e.z - fz * r * 0.7, -fx, 0.3, -fz, 7, 5.0, [2.8, 2.3, 1.6], 0.25, 0.08])
		C.snd("capHitSpear", { possessed = true, x = e.x, z = e.z, big = not small, gainK = 1.0 if i == 0 else 0.55 })
		if not C.ev(e, "alive", true): CapSnd.kill(C, e); C.on_cut(e)
	if list.size():
		var F: Dictionary = Captain.FEEL.stab
		C._game("hit_stop", [F.stop])
		C.cam_shake(F.shake); C.cam_push(fx, 0.0, fz, F.push); C.view_kick(-0.3, 0.0, 0.0, 1.5)
		C._foot_hit()

## batch 47: the last forms of the bow and the sling lines are pairs (a minigun / a launcher in each hand; the four miniguns too)
func twin() -> bool: return ((main == "bow" and stage_idx() >= 3) or (main == "sling" and stage_idx() >= 4)) and not is_melee()

func _go(C) -> void:
	var ST := stage()
	var tw := twin()
	var both: bool = tw and ST.get("spin", false)
	if both:
		var aim := aim_point(C, ranged_stats().range)
		var q := quad()
		for sd in [false, true]:
			var sh: bool = q and sd != (side_n == 1)
			var m := muzzle(C, sd, sh)
			_go_from(C, ST, m, 1.0 / 2.6, aim)
			if C.gunfx and not (sh and aimK > 0.5): C.gunfx.eject(m, sd, sh)   # (aimed, the shoulders' cases fall behind his eye)
	else:
		var m := muzzle(C, tw and side_n == 1)
		_go_from(C, ST, m, 1.0)
		if ST.get("spin", false) and C.gunfx: C.gunfx.eject(m, false)   # batch 53: the one minigun throws its cases too

func _go_from(C, ST: Dictionary, m: Vector3, dk: float, aim := {}) -> void:
	var RS := ranged_stats()
	if aim.is_empty(): aim = aim_point(C, RS.range)
	var t: Vector3 = aim.p
	if ST.get("shell", false) and not (ST.get("rocket", false) and aim.hit != null):   # (a rocket goes for the body itself)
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
	var st := {}
	if ST.get("knock"): st.knock = ST.knock
	if ST.get("burn"): st.burn = [dmg * (float(ST.burn) if ST.burn is float else 0.25), 3]
	if ST.get("bleed"): st.bleed = [dmg * 0.12, 4, 5]
	if ST.get("shred"): st.shred = float(ST.shred)
	for i in n:
		var sp := (i - (n - 1) / 2.0) * 0.9 * (1.0 - 0.8 * aimK)   # (aimed, a pair of javelins closes on the crosshair)
		var shot := { kind = kind, scl = ST.get("scl", 1.0), grav = 0.0 if ST.get("shell", false) or RS.pierce >= 50 else float(drop.get(kind, drop.get("g", 18))),
			land = land.get(kind), x = m.x + rx.x * sp * 0.12, y = m.y, z = m.z + rx.z * sp * 0.12, tx = t.x + rx.x * sp, ty = t.y, tz = t.z + rx.z * sp,
			speed = RS.speed, dmg = dmg, pierce = RS.pierce, range = RS.range, splash = RS.splash, shell = ST.get("shell", false), arc = ST.get("arc", 0.0),
			spread = float(ST.get("spread", 0.0)) * (1.0 - aimK * 0.6), manual = true, crit = ST.get("crit"), wave = ST.get("wave"), src = C.src, from = "captain",   # wave: the .50's torn air (Combat waveStep)
			dtype = ST.get("dtype", "blast" if ST.get("splash") else "pierce"), splash_frac = 1.0 if ST.get("splash") else (0.35 if ST.get("spin") else RANGED_BURST.frac),
			tracer = ([0.5, 2.4, 3.2] if ST.get("cyber") else [4, 3, 1.6] if ST.get("scope") else [3, 2.2, 1]) if kind == "bullet" else null,
			trail = "krocket" if ST.get("rocket") else ("fire" if kind == "bomb" else null), fx = { rocketBoom = true } if ST.get("rocket") else {}, st = st }
		if not RS.splash: shot.splash = float(ST.get("burst", 0.0)) if ST.get("spin") else (float(ST.get("boom", 0.0)) if kind == "arrow" else RANGED_BURST.r)
		if ST.get("wave"): shot.splash = 0.0   # the .50 strikes all within a metre of its line itself (Combat.fire)
		if ST.get("boom"): shot.fx = { fireBoom = true }; shot.splash_frac = float(ST.boom_k)
		elif kind == "stone" or (shot.splash > 0.0 and not ST.get("splash")): shot.fx = { quiet = true }   # a ball, a stone, a spear, a minigun's round: it thins the crowd as before, without a fireball
		if ST.get("burn") and kind == "arrow": shot.trail = "fire"
		shot.range = float(RS.range) + 6.0
		var combat: Node = C._n("Combat")
		if combat and combat.has_method("fire"):
			var pr: Object = combat.fire(shot)
			if pr and aimK > 0.5 and kind in ["krocket", "bomb", "bigshell", "shell"] and combat.has_method("leave_small"): combat.leave_small(pr, m)
		else:
			Bus.emit("captainShot", shot)
	# the muzzle's flash, smoke and kick (V6.2 Arms.shoot's go)
	var tp: bool = aimK <= 0.5   # out of first person the flash is at the real muzzle
	var fx: float = sin(C.yaw)
	var fz: float = cos(C.yaw)
	var mo := 0.12 if tp else 0.6
	var fy: float = (t.y - m.y) / maxf(1.0, Vector2(t.x - m.x, t.z - m.z).length()) if tp else 0.0   # the flash leaves the way the barrel points
	if tp and C.tpa and ST.get("shell", false) and not ST.get("rocket", false): fy = tan(C.tpa.lob_pitch(RS, float(ST.get("arc", 1.0))))
	if kind == "bullet" and not ST.get("wave"):
		C.fx("muzzle", [m.x + fx * mo, m.y + fy * mo, m.z + fz * mo, fx, fy, fz, (0.8 if ST.get("spin") else 2.0 if ST.get("scope") else 1.5) * (1.0 if tp else 0.45)])
		if ST.get("smoke"): C.fx("smoke", [m.x + fx * (mo + 0.2), m.y, m.z + fz * (mo + 0.2), 3, 0.8, [0.6, 0.58, 0.55], 0.4, 1.2, 0.6])
	if ST.get("wave"): blast50(C, m, fx, fz, mo, tp, fy); C.tell(KsShow.SHOT, [m.x, m.y, m.z, t.x, t.y, t.z])
	if ST.get("rocket"):
		C.fx("smoke", [m.x - fx * 2.0, m.y, m.z - fz * 2.0, 2, 0.6, [0.55, 0.52, 0.5], 0.35, 0.7, 0.8])
		C.fx("muzzle", [m.x, m.y, m.z, fx, fy, fz, 1.7 if tp else 0.7])
		if tp: C.fx("muzzle", [m.x - fx * 1.75, m.y, m.z - fz * 1.75, -fx, 0.05, -fz, 1.2])
	CapSnd.shot(C, "storm" if ST.get("guns") else ST.get("sfx", "shot"), ST.get("spin", false))   # batch 35: the minigun's voice is MiniRoar's

## batch 50: the Siegebreaker's report: white-cyan flash, the brake's side blasts, a shock ring, dust round him, a hard kick, then steam
func blast50(C, m: Vector3, fx: float, fz: float, mo: float, tp: bool, fy := 0.0) -> void:
	var x := m.x + fx * mo
	var z := m.z + fz * mo
	var y := m.y + fy * mo
	var gy: float = C.ground_y(x, z)
	if not tp:
		C.fx("muzzle", [x, y, z, fx, 0.0, fz, 0.7, [1.2, 3.2, 4.4]])
	else:
		C.fx("muzzle", [x, y, z, fx, fy, fz, 1.5, [1.2, 3.2, 4.4]])
		for s in [-1.0, 1.0]:
			C.fx("muzzle", [x - fx * 0.1, y, z - fz * 0.1, fz * s * 0.92 + fx * 0.38, 0.04, -fx * s * 0.92 + fz * 0.38, 0.9, [1.0, 2.6, 3.4]])
		C.fx("beam_ring", [x, y, z, x + fx * 3.0, y + fy * 3.0, z + fz * 3.0, 0.2, [0.35, 1.7, 2.3], { speed = 16.0, grow = 3.5, w = 0.032 }])
	if y - gy < 3.0 and C.fx_spend(3):
		C.fx("ring", [C.x, C.ground_y(C.x, C.z) + 0.1, C.z, 2.4, [1.0, 0.95, 0.85], 0.32, 1.1])
		C.fx("smoke", [x, gy + 0.25, z, 5, 1.1, [0.6, 0.56, 0.5], 0.4, 1.0, 0.5])
	kick = minf(1.6, kick + 0.35)
	C.fx_after(0.34, func():
		if aimK > 0.5 or C.tpa == null: return
		var v := muzzle(C)
		var vx := v.x - fx * 1.05
		var vz := v.z - fz * 1.05
		for s in [-1.0, 1.0]: C.fx("steam", [vx + fz * s * 0.06, v.y + 0.02, vz - fx * s * 0.06, 0.32]))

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
	vm.wear(CapRig.look_tiers(C._look_key)[0] if C._look_key != "" else CapRig.STAGE_LOOK[clampi(C.stage, 0, 10)])
	vm.update(C, real_dt)