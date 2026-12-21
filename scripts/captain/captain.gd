extends Node
## Autoload `Captain`: you (V6.2 section 28, game.js 39726-42143). Runs on the field with very smooth third-person movement,
## jumps (Tengu Hop flips), dodges, fights with keyframed sword work (the katana flurry finished by Kabuto-wari, the four-cut chains of
## the other sets, the held iai draw and dash, the falling plunge), leaps between towers in leap range, and carries ranged arms
## (CapArms) aimed in first person. The body is CapRig (the exported V6.2 rig + IK), the moves CapMoves (the exported tables).
##
## Neighbours, called by their shared-contract names when they exist (stubbed in scenes/captain/captain_test.tscn otherwise):
##   World.height(x, z) / World.groundY(x, z)    ground under him            Enemies.forRadius(x, z, r, fn), Enemies.damage(e, amt, type, src, opts)
##   Towers.list (t.x, t.y, t.z, t.form, t.topY or t.model.topY)            Combat.fire(shot)   Possess.enter(t, opts)   Cam.shake(k)
## Bus events (V6.2 names): captainControl, captainTower, captainLeap, captainHurt, captainDown, captainUp, captainCut, captainShot.
## Input: WASD move, Shift sprint, Space jump (a second jump flips), V dodge, LMB cut / shoot (hold = iai draw), RMB guard / aim,
## F leap to the tower in front (or hop out of the one he is in), Z next arms line, mouse look (captured) .

const HOP_RANGE := 32.0
const CAP_SCALE := 1.5
const FP_EYE := 1.62
const CAM_UP := 1.56
const CAP_RESPAWN := 7.0
const CAP_TIER := [null, { name = "Village Captain", armor = 0, hp = 120, dmg = 24 }, { name = "Stockade Captain", armor = 8, hp = 160, dmg = 32 },
	{ name = "Lacquered Samurai", armor = 16, hp = 210, dmg = 42 }, { name = "Castle General", armor = 24, hp = 270, dmg = 54 },
	{ name = "Horned Warlord", armor = 32, hp = 340, dmg = 68 }, { name = "Clockwork Shōgun", armor = 42, hp = 420, dmg = 84 }]
const CAP_STAGE_BASE := [0, 1, 3, 4, 6, 8, 9]
const FEEL := { cut = { stop = 0.045, shake = 0.12 }, crit = { stop = 0.07, shake = 0.12 }, cutH = { stop = 0.085, shake = 0.32 } }

## --- state (V6.2 names in snake case) ---
var rig: CapRig
var arms := CapArms.new()
var camera: Camera3D        # the view he drives while in control (default: the viewport's camera)
var x := 0.0
var y := 0.0
var z := 0.0
var yaw := 0.0
var vyaw := 0.0
var vy := 0.0
var mvx := 0.0
var mvz := 0.0
var air := false
var mode := "idle"          # idle, move, leap, tower, down
var ctl := false            # the player drives him (else he idles / runs his order)
var player_input := true    # read the keyboard and mouse (tests set false and fill `inp`)
var in_tower = null
var leap := {}
var tier := 1
var stage := 1
var hp := 120.0
var hp_max := 120.0
var armor := 0.0
var dmg_base := 24.0
var speed := 10.0
var hop_range := HOP_RANGE
var reach := 2.4
var cam_yaw := 0.0
var cam_pitch := -0.25
var act = null              # the current action: { kind: cut / iaiCharge / iaiDash / iaiZan / plunge / seq / dodge / pose, t, ... }
var combo_n := 0
var combo_t := 0.0
var buf := false
var guard := false
var guard_k := 0.0
var block_k := 0.0
var move_k := 0.0
var step_t := 0.0
var sprinting := false
var dash_cd := 0.0
var iframe_t := 0.0
var parry_t := 0.0
var hurt_t := 0.0
var down_t := 0.0
var combat_t := -9.0
var last_hurt_t := -9.0
var land_k := 0.0
var flip_t = null
var flip_k := 0.0
var flip_kind := "front"
var flip_yaw = null
var hop2 := false
var ground_t := 0.0
var jump_buf = null
var dodge_buf = null
var cut_buf_t = null
var idle_t := 0.0
var ready_k := 0.0
var hit_jolt := 0.0
var hit_dir := 0.0
var kbx := 0.0
var kbz := 0.0
var kills := 0
var _xp_frac := 0.0
var order = null            # V6.2 order {x, z, kind: move/home/fetch/tower, target, player}: where he runs when not driven
var chase := false          # running for a far tower the player picked: the view follows him
var castle_from = null      # batch 42: the side he went into the castle from (pop_out puts him back there)
var carry = null            # village walk: the keys held across a change of view keep him walking the same way
var it_castle := false      # interact_target found the castle wall nearer than any tower (F: in, R: the keep)
var cap_in := false         # inside the wall through a breach (batch 53)
var _inside := false
## V6.2 Captain.g: his model root (Keep hides him by it)
var g: Node3D:
	get: return rig.g if rig else null
var wind_step := false      # boots maxed (Armory windStep)
var magnet_r := 5.0         # loot pickup reach (Loot reads it)
var look_from_gear := true  # batch 16: his look is his armour's (gear_look); the captain test scene turns it off
var _look_key := ""
var sim_t := 0.0
var real_t := 0.0
var src := { dmgScale = 1.0, possessed = false, kind = "captain" }
var cmd = null      # the barracks whose squad he leads (Units.command sets it; V6.2 Captain.cmd)
var stomp_cd := 0.0
var pilot = null    # the automaton he drives while leading (V6.2 Captain.pilot): {grade, style, arms, st, rig, saved, t, hp, hp_max}
const CMD_DMG := 1.35
const CMD_ARMOR := 40.0
const AUTO_HP := 4.0
const PILOT_STYLE := {   # per barracks line: move set, specials, weapon trail colour, the weapon's name for the HUD
	acapSword = { set = "pilotSword", whirl = "whirl", stomp = "stomp", trail = [1.7, 1.25, 0.75], name = "Ōdachi" },
	acapSpear = { set = "pilotSpear", whirl = "whirlP", stomp = "stompP", trail = [1.35, 1.25, 1.05], name = "War Spear" },
	acapClub = { set = "pilotClub", whirl = "whirl", stomp = "stomp", trail = [1.6, 0.85, 0.4], name = "Kanabō" },
	acapMage = { set = "pilotClub", whirl = "whirl", stomp = "stomp", trail = [1.0, 2.6, 2.2], name = "Spirit Staff" },
	acapGun = { set = "pilotSpear", whirl = "whirlP", stomp = "stompP", trail = [1.6, 1.3, 0.9], name = "Bayonet Rifle" },
}
## the player's buttons this frame (filled from Input, or by a test / bot)
var inp := { move = Vector2.ZERO, sprint = false, jump_hit = false, dodge_hit = false, atk = false, atk_down = false, atk_held = 0.0,
	aim = false, aim_down = false, interact_hit = false, cycle_hit = false, look = Vector2.ZERO }

var P := CapPose.new()
var _start := CapPose.new()
var _base := CapPose.new()
var _tmp := CapPose.new()
var _ps := {}
var _ps_free := Vector3.ZERO
var _ps_on := false
var _yaw_prev = null
var _yaw_rate := 0.0
var _eye_prev := Vector3.ZERO
var _eye_ok := false
var _cam_dip := 0.0
var _atk_t0 := 0.0
var trail: CapTrail
var throws: CapThrow   # R: the throwables (cap_throw.gd)
var cloth: CapCloth   # cape, sode, scabbard, banner, tassets on springs (cap_cloth.gd)
var shadow: CapShadow   # V6.2 CapShadow: the contact blob under him
var pa: CapPA   # the ranged automata, worked (cap_pa.gd)
var gunfx: CapGunFx   # the scope, the brass, the hornets (cap_gunfx.gd)
var tpa: CapTPA   # the ranged weapon worked in third person (cap_tpa.gd)
var art: CapArt   # the hammer's and the axes' arts, the katana's waves (cap_art.gd)
var _mdx := 0.0
var _mdy := 0.0
var _root: Node3D

func _ready() -> void:
	CapMoves.load_all()
	art = CapArt.new(self)
	throws = CapThrow.new(self)
	tpa = CapTPA.new(self)
	gunfx = CapGunFx.new(self)
	pa = CapPA.new(self)
	cloth = CapCloth.new(self)
	shadow = CapShadow.new(self)
	Bus.on("waveStart", func(_a = null, _b = null, _c = null): throws.pouch_fill())
	Bus.on("castleShop", func(k = null, _lv = null, _c = null): if k == "racks": throws.pouch += 3)   # the new rack is filled at once
	Bus.on("squadCommand", func(t = null, on = null, _c = null):   # Units.command / end_command: he drives the barracks' automaton while he leads
		if on and t != null: _pilot_for(t)
		elif pilot != null: set_pilot(""))
	_actions()

## the input actions (added at run time so project.godot stays conflict-free)
func _actions() -> void:
	var keys := { cap_forward = KEY_W, cap_back = KEY_S, cap_left = KEY_A, cap_right = KEY_D, cap_sprint = KEY_SHIFT, cap_jump = KEY_SPACE,
		cap_dodge = KEY_V, cap_interact = KEY_F, cap_cycle_arms = KEY_Z, cap_throw = KEY_R }
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var ev := InputEventKey.new()
			ev.physical_keycode = keys[a]
			InputMap.action_add_event(a, ev)
	for a in { cap_attack = MOUSE_BUTTON_LEFT, cap_aim = MOUSE_BUTTON_RIGHT }:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT if a == "cap_attack" else MOUSE_BUTTON_RIGHT
			InputMap.action_add_event(a, mb)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mdx += e.relative.x
		_mdy += e.relative.y
	_village_key(e)

# ================================================================= neighbours (shared contracts, with safe fallbacks)
## a test ground can stand its own stubs in for neighbours: Captain.overrides = { Enemies = stub, Towers = stub, World = stub, ... }
var overrides := {}
func _n(name: String) -> Node: return overrides[name] if overrides.has(name) else get_node_or_null("/root/" + name)

func ground_y(px: float, pz: float) -> float:
	var W := _n("World")
	if W:
		if W.has_method("height"): return W.height(px, pz)
		if W.has_method("groundY"): return W.groundY(px, pz)
	return 0.0

func for_foes(px: float, pz: float, r: float, fn: Callable) -> void:
	var E := _n("Enemies")
	if E == null: return
	if E.has_method("for_radius"): E.for_radius(px, pz, r, fn)
	elif E.has_method("forRadius"): E.forRadius(px, pz, r, fn)

func towers() -> Array:
	var T := _n("Towers")
	return T.list if T and "list" in T else []

## read a field off an enemy / def / tower that may be a Dictionary or an Object
static func ev(o, k: String, d = null):
	if o == null: return d
	if o is Dictionary: return o.get(k, d)
	var v = o.get(k)
	return d if v == null else v

static func tower_top(t) -> float:
	var tp = ev(t, "topY")
	if tp == null and ev(t, "model") != null: tp = ev(ev(t, "model"), "topY")
	return float(tp) if tp != null else 6.0

# ================================================================= small math (V6.2 CORE)
static func damp(a: float, b: float, k: float, dt: float) -> float: return lerpf(a, b, 1.0 - exp(-k * dt))
static func ang_approach(a: float, b: float, step: float) -> float: return a + clampf(angle_difference(a, b), -step, step)
static func sat(v: float) -> float: return clampf(v, 0.0, 1.0)

## segSegDist: closest distance between segments p1-q1 and p2-q2, with the point on the first
static func seg_seg(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> Dictionary:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 1e-9 and e <= 1e-9: pass
	elif a <= 1e-9: t = sat(f / e)
	else:
		var c := d1.dot(r)
		if e <= 1e-9: s = sat(-c / a)
		else:
			var b := d1.dot(d2)
			var den := a * e - b * b
			s = sat((b * f - c * e) / den) if den != 0.0 else 0.0
			t = (b * s + f) / e
			if t < 0.0: t = 0.0; s = sat(-c / a)
			elif t > 1.0: t = 1.0; s = sat((b - c) / a)
	var p := p1 + d1 * s
	return { d = (p - (p2 + d2 * t)).length(), s = s, p = p }

# ================================================================= life
func alive() -> bool: return rig != null and mode != "down"

## Put him on the field (parent: the battle scene's 3D root). tier = the castle's level (CAP_TIER), stage = his look 1..10.
func spawn(parent: Node3D = null, at := Vector3(0, 0, 5.2), tier_ := 0, stage_ := -1) -> void:
	despawn()
	if parent == null:   # Battle.start spawns him with no parent: the battle scene (Game), else the World's root
		var G := _n("Game")
		var p: Variant = G.scene if G and G.get("scene") else (_n("World").root.get_parent() if _n("World") and _n("World").root else get_tree().current_scene)
		if not (p is Node3D):   # headless sims: no 3D scene, give him one
			p = Node3D.new(); p.name = "CaptainField"; get_tree().root.add_child(p)
		parent = p
	_root = parent
	var Ca := _n("Castle")
	tier = clampi(tier_ if tier_ > 0 else (int(Ca.level) if Ca else 1), 1, 6)
	kills = 0
	stage = stage_ if stage_ > 0 else look_stage()
	rig = CapRig.new()
	var lk := gear_look()
	_look_key = lk
	if lk != "": rig.load_look(stage, arms.weapon_id(), "looks", lk)
	else: rig.load_look(stage, arms.weapon_id())
	parent.add_child(rig.root)
	trail = CapTrail.new()
	parent.add_child(trail)
	art.wave_mesh = CapWaves.new()
	parent.add_child(art.wave_mesh)
	refresh_stats()
	hp = hp_max
	x = at.x; z = at.z; y = ground_y(x, z); yaw = 0.0; vy = 0.0; air = false; mode = "idle"; act = null; combo_n = 0
	_ps_on = false
	pose(0.0, 0.0)

func despawn() -> void:
	if pilot != null: set_pilot("")
	if rig and rig.root: rig.root.queue_free()
	if trail: trail.queue_free()
	if throws and throws.held and is_instance_valid(throws.held): throws.held.queue_free()
	if throws: throws.held = null
	if art:
		art.catch_axes(true); art.waves.clear(); art.fis.clear()
		if art.wave_mesh: art.wave_mesh.queue_free(); art.wave_mesh = null
	if arms.vm: arms.vm.queue_free(); arms.vm = null
	if gunfx: gunfx.clear()
	if shadow and shadow.d: shadow.d.visible = false
	rig = null; trail = null

## Change his look (1..10) or weapon; keeps where he stands
func set_look(stage_: int) -> void:
	if rig == null: return
	stage = stage_
	rig.load_look(stage, arms.weapon_id())
	_root.add_child(rig.root)
	_ps_on = false

## V6.2 refreshStats: the castle tier's base + his gear (Armory.power), the forge, castle flags / boons / charms, his level, the rank.
## rebuild: swap to the look his gear now gives him (only when it changed; "force" always), never while piloting.
func refresh_stats(rebuild = false) -> void:
	var T: Dictionary = CAP_TIER[tier]
	var Ar := _n("Armory")
	var Ca := _n("Castle")
	var Me := _n("Meta")
	var pw := func(k: String) -> float: return float(Ar.power(k)) if Ar and Ar.has_method("power") else 0.0
	var cs := func(f: String, k: String) -> float: return float(Ca.call(f, k)) if Ca and Ca.has_method(f) else 0.0
	var forge: float = cs.call("work", "forge")
	var old_max := hp_max
	var lv1 := lv() - 1
	var LS: Dictionary = CAP_LV_STEP
	hp_max = (float(T.hp) + pw.call("hp") + 20.0 * cs.call("flag_n", "capHp") + LS.hp * lv1 + 12.0 * cs.call("boon", "edge") + 30.0 * cs.call("boon", "e_blade")) * (1.0 + pw.call("hpPct") / 100.0)
	armor = float(T.armor) + pw.call("armor") + 10.0 * forge + LS.armor * lv1
	var rank: float = float(Me.rank_dmg()) if Me and Me.has_method("rank_dmg") else 1.0
	var bmul: float = float(Ca.mul("blade")) if Ca and Ca.has_method("mul") else 1.0
	dmg_base = float(T.dmg) * (1.0 + LS.dmg * lv1) * (1.0 + pw.call("dmg") / 100.0) * (1.0 + 0.2 * forge) * rank * bmul * (1.0 + 0.15 * cs.call("charm", "blade")) \
		* (1.0 + 0.12 * cs.call("boon", "edge")) * (1.0 + 0.25 * cs.call("boon", "e_blade"))
	speed = 10.0 * (1.0 + pw.call("speed") / 100.0)
	wind_step = pw.call("windStep") > 0.0
	magnet_r = 5.0 + pw.call("magnet") + 2.0 * cs.call("flag_n", "magnet")
	hop_range = HOP_RANGE + pw.call("leap") + 4.0 * cs.call("flag_n", "leap")
	reach = 2.4 + pw.call("reach")
	if hp > 0.0 and old_max > 0.0: hp = minf(hp_max, hp + maxf(0.0, hp_max - old_max))
	if rebuild and rig != null and pilot == null:
		var lk := gear_look()
		if lk != "" and (rebuild is String and rebuild == "force" or lk != _look_key):
			_look_key = lk
			var vis: bool = rig.g.visible
			rig.load_look(stage, arms.weapon_id(), "looks", lk)
			if _root: _root.add_child(rig.root)
			rig.g.visible = vis
			_ps_on = false

## the castle rose a level mid-battle: his base tier, a fresh look floor, full health
func on_castle_up() -> void:
	var Ca := _n("Castle")
	if Ca: tier = clampi(int(Ca.level), 1, 6)
	kills = 0
	stage = maxi(stage, look_stage())
	refresh_stats("force")
	hp = hp_max
	if rig and mode != "tower":
		Bus.emit("fx", "glow", { x = x, y = y + 2.0, z = z, r = 5.0, col = [3, 2.4, 1] })
		Bus.emit("fx", "ring", { x = x, y = y + 0.2, z = z, r = 3.0, col = [3, 2.4, 1] })

# ---------------------------------------------------------------- his level (V6.2 batch 7/14/37: SAVE.capXp, earned by his own cuts)
const CAP_LV_STEP := { dmg = 0.03, hp = 5.0, armor = 0.5 }
const CAP_XP := { XS = 1, S = 2, M = 3, L = 5, XL = 8, XXL = 12 }
const CAP_LV_MAX := 999
static func cap_lv_need(L: int) -> int: return 10 + 6 * (L - 1)
static func cap_level(xp: float) -> Dictionary:
	var L := 1
	var x := maxf(0.0, xp)
	while L < CAP_LV_MAX and x >= cap_lv_need(L):
		x -= cap_lv_need(L); L += 1
	return { lv = L, into = x, need = cap_lv_need(L), pct = 1.0 if L >= CAP_LV_MAX else x / cap_lv_need(L) }
func _save_data() -> Dictionary:
	var Sv := _n("Save")
	return Sv.data if Sv and Sv.get("data") is Dictionary else {}
func lv() -> int: return int(cap_level(float(_save_data().get("capXp", 0))).lv)
## the look: the castle's tier sets the floor, his level can carry him up to 3 looks past it
func look_stage() -> int:
	var base: int = CAP_STAGE_BASE[tier]
	return clampi(maxi(base, mini(1 + (lv() - 1) / 3, base + 3)), 1, 10)

## batch 16: in a battle his look is his armour's (assets/models/looks/t<N>: every slot at tier N; N = the armour-weighted average
## of the five slots' look tiers, as capLookSets weighs his build). "" = no Armory or look_from_gear off: the stage looks.
func gear_look() -> String:
	var Ar := _n("Armory")
	if not look_from_gear or Ar == null or not Ar.has_method("look_tier"): return ""
	var n: float = 2.0 * Ar.look_tier("armor") + Ar.look_tier("boots") + Ar.look_tier("helmet") + Ar.look_tier("weapon") + Ar.look_tier("banner")
	var t := clampi(roundi(n / 6.0), 0, 12)
	return "t%d" % t if ResourceLoader.exists(KsU.mpath("res://assets/models/looks/t%d.glb" % t)) else ""

func armor_mul() -> float: return 100.0 / (100.0 + armor + (CMD_ARMOR if cmd != null else 0.0)) * (0.5 if cmd != null else 1.0)
func S() -> float: return float(pilot.rig.meta.get("S", 2.0)) if pilot != null else CAP_SCALE
## leading a squad he hits as hard as its barracks (V6.2 dmgMul, without senjin)
func dmg_mul() -> float:
	if cmd == null: return 1.0
	var tm: float = float(cmd.call("dmg_mul")) if cmd is Object and cmd.has_method("dmg_mul") else 1.0
	var ds: float = float(ev(cmd, "dmgScale", ev(cmd, "dmg_scale", 1.0)))
	return CMD_DMG * tm / maxf(0.01, ds)
## whose blow it is: the barracks' while he leads (V6.2 strikeSrc)
func strike_src():
	return cmd if cmd != null and ev(cmd, "form", true) else src

# ================================================================= the automaton (V6.2 setPilot, batch 12/34/40)
## arms: an AUTO_ARMS id (assets/models/pilot/<arms>@<grade>.glb); "" puts him back on his own feet
func set_pilot(arms: String, grade := 3) -> void:
	if arms != "":
		grade = clampi(grade, 0, 3)
		var id := "%s@%d" % [arms, grade]
		if KsData.model("pilot", id) == null: return
		if pilot != null and pilot.id == id: return
		if pilot != null: set_pilot("")
		if rig == null: return
		var R := CapRig.new()
		R.load_look(1, "", "pilot", id)
		_root.add_child(R.root)
		var saved := rig
		saved.root.visible = false
		var st: Dictionary = PILOT_STYLE.get(R.meta.get("style", "acapSpear"), PILOT_STYLE.acapSpear).duplicate()
		var A: Dictionary = R.meta.get("arms", {})
		if A.has("name"): st.name = A.name
		var bt = cmd
		var hm := hp_max * AUTO_HP * (1.0 + 0.15 * maxf(0.0, float(ev(bt, "level", 1)) - 1.0)) * (1.0 + 0.03 * float(ev(bt, "enh", 0))) if bt != null else hp_max * AUTO_HP
		var hp0 = ev(bt, "autoHp", null) if bt != null else null
		pilot = { id = id, grade = grade, style = R.meta.get("style", ""), arms = arms, A = A, st = st, rig = R, saved = saved, t = bt, hp_max = hm, hp = minf(hm, float(hp0)) if hp0 != null else hm }
		rig = R
		pa.reset()
		saved.g.visible = true   # (Units hid his own body while no automaton rig existed; the saved rig is hidden by its root)
		act = null; combo_n = 0; _ps_on = false
		if trail: trail.clear()
	elif pilot != null:
		var P: Dictionary = pilot
		pilot = null
		if P.t != null and P.t is Object and "autoHp" in P.t: P.t.autoHp = P.hp
		P.rig.root.queue_free()
		rig = P.saved
		pa.reset()
		rig.root.visible = true; rig.g.visible = true
		act = null; _ps_on = false
		if trail: trail.clear()

## V6.2 autoGrade: the automaton grows with its barracks
static func auto_grade(t) -> int:
	if t == null or not ev(t, "form", true): return 3
	if ev(t, "godOn", false): return 3
	var lv := int(ev(t, "level", 1))
	if lv >= 4: return 3 if (int(t.call("ups")) if t is Object and t.has_method("ups") else 0) >= 6 else 2
	return 1 if lv >= 3 else 0

## the barracks' automaton type (Units' acap_<arms>[@g] on its unit, else the barracks line's warriors' arms)
func _pilot_for(t) -> void:
	var u = ev(t, "cap_unit", ev(t, "capUnit", null)) if t != null else null
	var ty: String = str(ev(u, "type", "")) if u != null else ""
	var Un := _n("Units")
	if not ty.begins_with("acap_") and Un and Un.has_method("cap_type_of"): ty = str(Un.cap_type_of(t))
	var arms := ty.trim_prefix("acap_").get_slice("@", 0) if ty.begins_with("acap_") else "spear"
	set_pilot(arms, auto_grade(t))

## batch 12: the automaton is destroyed: the captain is thrown out on foot, that barracks' automaton is out until the next wave
func wreck_auto() -> void:
	var P = pilot
	if P == null: return
	var t = P.t
	P.hp = 0.0
	if t != null and t is Object:
		if "autoDead" in t: t.autoDead = true
		if "autoHp" in t: t.autoHp = null
	Bus.emit("fx", "explosion", { x = x, y = y + 2.0, z = z, r = 4.0 })
	Bus.emit("sfx", "boomBig", { x = x, z = z })
	var K := _n("Cam")
	if K and K.has_method("shake"): K.shake(0.7)
	var Pz := _n("Possess")
	if Pz and Pz.get("active") != null and Pz.get("active") == cmd and Pz.has_method("exit"): Pz.exit("foot")
	set_pilot("")
	var u = ev(t, "cap_unit", null) if t != null else null
	if u is Object and u.has_method("die") and not ev(u, "dead", false): u.die()
	iframe_t = maxf(iframe_t, 1.5); vy = 7.0; air = true

## the Steam Charge: the automaton's dash bowls over whatever is in front of its shoulder
func ram_charge(A: Dictionary) -> void:
	var fx: float = A.dx
	var fz: float = A.dz
	var cx := x + fx * 1.4
	var cz := z + fz * 1.4
	var dmg := dmg_base * 1.3 * dmg_mul()
	var hit := [0]
	var Cb := _n("Combat")
	for_foes(cx, cz, 5.0, func(e):
		if not ev(e, "alive", true) or A.victims.has(e.get_instance_id() if e is Object else e.hash()): return
		if Vector2(e.x - cx, e.z - cz).length() > 2.3 + ev(e.def, "rad", 1.0) * ev(e, "scale", 1.0) * 0.6: return
		A.victims[e.get_instance_id() if e is Object else e.hash()] = true
		hit[0] += 1
		_damage(e, dmg, { shred = 1.5, fxDir = Vector2(fx, fz) })
		if Cb and Cb.has_method("knock"): Cb.knock(e, 0.8 if ev(e, "boss", false) else 4.0)
		if e is Dictionary:
			e.flinch = 1.0
			if not e.get("boss", false) and str(ev(e.def, "size", "M")) != "XXL": e.staggerT = maxf(float(e.get("staggerT", 0.0)), 0.8)
		if not ev(e, "alive", true): on_cut(e))
	if hit[0]:
		Bus.emit("sfx", "slam", { possessed = true, x = cx, z = cz })
		var K := _n("Cam")
		if K and K.has_method("shake"): K.shake(0.3)
func reach_extra() -> float: return reach - 2.4
func cut_reach() -> float: return 0.4 + float(rig.w.get("tip", 1.0)) * S() * 0.85 + reach_extra()
func move_set() -> Array:
	if pilot != null: return CapMoves.MOVES.get(pilot.st.set, CapMoves.MOVES.pilotSpear)
	var w := rig.w
	var k: String = w.get("kind", "katana")
	if k == "hammer": return CapMoves.MOVES.hammer
	if k == "axe": return CapMoves.MOVES.twin if w.get("twin", false) else CapMoves.MOVES.axe
	if w.get("pole", false): return CapMoves.MOVES.yari if k == "yari" else CapMoves.MOVES.naginata
	return CapMoves.MOVES.katana
func stance_pose() -> CapPose:
	var w := rig.w
	var C := CapMoves.CP
	if w.get("pole", false): return C.pGuard
	if rig.weaponL: return C.kkGuard if w.get("twinKat", false) else C.axGuard
	return C.hmGuard if w.get("heavy", false) else C.guard
func carry_pose() -> CapPose:
	var w := rig.w
	var C := CapMoves.CP
	if w.get("pole", false): return C.pCarry
	if rig.weaponL: return C.kkCarry if w.get("twinKat", false) else C.axCarry
	return C.hmCarry if w.get("heavy", false) else C.carry

func hurt(d: float, from = null) -> void:
	if not alive() or mode == "tower" or mode == "leap" or iframe_t > 0.0:
		return
	if pilot != null:   # batch 12: blows land on the automaton, not on the captain inside
		pilot.hp -= d * armor_mul() * 0.85
		last_hurt_t = sim_t; combat_t = sim_t
		Bus.emit("sfx", "plateBreak", { x = x, z = z, possessed = true })
		if pilot.hp <= 0.0: wreck_auto()
		return
	var m := armor_mul() * (0.35 if guard else 1.0)
	hp -= d * m
	last_hurt_t = sim_t; combat_t = sim_t
	if from != null:
		hit_dir = atan2(float(ev(from, "x", x)) - x, float(ev(from, "z", z)) - z)
		hit_jolt = 1.0
	if not guard and d * m > hp_max * 0.015 and (act == null or act.kind == "pose"):
		act = { kind = "pose", pose = CapMoves.CP.hurt, t = 0.0, dur = 0.28, inT = 0.05 }
	Bus.emit("captainHurt", d * m, from)
	if hp <= 0.0:
		knock_out()

func knock_out() -> void:
	hp = 0.0; mode = "down"; down_t = CAP_RESPAWN; act = null
	Bus.emit("captainDown")

func respawn() -> void:
	mode = "idle"; hp = hp_max
	x = 0.0; z = 5.2; y = ground_y(x, z)
	if rig: rig.g.visible = true
	Bus.emit("captainUp")

# ================================================================= control
func take_control(cam: Camera3D = null) -> void:
	if not alive(): return
	if mode == "tower": leave_tower(true); return
	if not ctl and _inside_wall() and _battle_on() and (mode == "idle" or mode == "move") and pop_out(): return   # batch 42: out beside the wall
	var K := _n("Cam")
	camera = cam if cam else (camera if camera else (K.camera if K and K.camera else get_viewport().get_camera_3d()))
	if K and "mode" in K: K.mode = "external"   # the captain drives the view (V6.2 Cam.mode = 'external')
	ctl = true; chase = false; order = null
	if mode == "move": mode = "idle"
	mvx = 0.0; mvz = 0.0
	cam_yaw = yaw; cam_pitch = -0.25; _eye_ok = false
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Bus.emit("captainControl", true)

func release_control(_to_map := true) -> void:
	if not ctl: return
	ctl = false
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if arms.vm: arms.vm.visible = false
	var K := _n("Cam")
	if K and "mode" in K: K.mode = "strategic"
	Bus.emit("captainControl", false)

func _read_input() -> void:
	if not player_input:
		return
	var mv := Vector2.ZERO
	if Input.is_action_pressed("cap_forward"): mv.y += 1
	if Input.is_action_pressed("cap_back"): mv.y -= 1
	if Input.is_action_pressed("cap_left"): mv.x += 1
	if Input.is_action_pressed("cap_right"): mv.x -= 1
	inp.move = mv
	inp.sprint = Input.is_action_pressed("cap_sprint")
	inp.jump_hit = Input.is_action_just_pressed("cap_jump")
	inp.jump_held = Input.is_action_pressed("cap_jump")
	inp.dodge_hit = Input.is_action_just_pressed("cap_dodge")
	inp.atk_down = Input.is_action_just_pressed("cap_attack")
	if inp.atk_down: _atk_t0 = real_t
	inp.atk = Input.is_action_pressed("cap_attack")
	inp.atk_held = real_t - _atk_t0 if inp.atk else 0.0
	inp.aim_down = Input.is_action_just_pressed("cap_aim")
	inp.aim = Input.is_action_pressed("cap_aim")
	inp.interact_hit = Input.is_action_just_pressed("cap_interact")
	inp.cycle_hit = Input.is_action_just_pressed("cap_cycle_arms")
	inp.throw_hit = Input.is_action_just_pressed("cap_throw")
	inp.look = Vector2(_mdx, _mdy)
	_mdx = 0.0; _mdy = 0.0

## Q in the village (map view, no tower selected): out over the wall (V6.2 popOut, else leapOut)
func _village_key(ev_: InputEvent) -> void:
	if not player_input or ctl or not (ev_ is InputEventKey) or not ev_.pressed or ev_.echo or ev_.physical_keycode != KEY_Q: return
	var H := _n("Hud")
	if H and H.get("sel") is Object and H.get("sel").get("form") != null: return   # a selected tower: Game's Q possesses it
	if in_village() and (pop_out() or leap_out()): get_viewport().set_input_as_handled()

## Esc in the village with the castle (or nothing) selected: straight back out beside the wall (V6.2 batch 42). UI asks first.
func esc_village() -> bool:
	if ctl or not in_village(): return false
	var H := _n("Hud")
	var sel = H.get("sel") if H else null
	if sel != null and sel != _n("Castle"): return false
	return pop_out()

## a test or bot drives him: press(name) for one frame, or set inp fields directly
func press(name: String) -> void: inp[name] = true
func _clear_hits() -> void:
	for k in ["jump_hit", "dodge_hit", "atk_down", "aim_down", "interact_hit", "cycle_hit", "throw_hit"]: inp[k] = false
	inp.look = Vector2.ZERO

# ================================================================= per frame
func _process(delta: float) -> void:
	if rig == null:
		return
	var real_dt := delta / maxf(Engine.time_scale, 1e-3)
	step(delta, real_dt)

## One frame (dt = game time, real_dt = wall time). Public so headless tests can step him at a fixed rate.
func step(dt: float, real_dt: float) -> void:
	sim_t += dt; real_t += real_dt
	_read_input()
	if hurt_t > 0.0: hurt_t -= dt
	if mode == "down":
		down_t -= dt
		rig.g.rotation.x = damp(rig.g.rotation.x, -1.45, 8, real_dt)
		if down_t <= 0.0: respawn()
		_clear_hits()
		return
	if mode == "tower":
		var t = in_tower
		x = ev(t, "x", x); z = ev(t, "z", z); y = ev(t, "y", y)
		if ctl and inp.interact_hit: leave_tower(true)
		_clear_hits()
		return
	if mode == "leap":
		update_leap(real_dt, dt)
		if ctl: update_camera(real_dt)
		_clear_hits()
		return
	if mode == "keep":   # manning the keep's weapon (Keep drives the view; he waits hidden)
		_clear_hits()
		return
	if not ctl and not village_walk(dt): update_ai(real_dt, dt)
	hp = minf(hp_max, hp + (hp_max * 0.01 if sim_t - last_hurt_t > 4.0 else 0.0) * dt)
	dash_cd -= dt
	if stomp_cd > 0.0: stomp_cd -= dt
	if parry_t > 0.0: parry_t -= dt
	if iframe_t > 0.0: iframe_t -= dt
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0 and act == null: combo_n = 0
	if ctl: update_control(real_dt, dt)
	physics(real_dt, dt)
	update_act(dt)
	art.update(real_dt, dt)
	throws.update(dt)
	gunfx.update(dt, real_dt)
	pose(real_dt, dt)
	if trail: trail.update(sim_t)
	if ctl or chase: update_camera(real_dt)
	_clear_hits()

func update_control(real_dt: float, dt: float) -> void:
	var sens := 0.0022 * (maxf(0.2, camera.fov / 60.0) if camera and arms.aimK > 0.3 and camera.fov < 50 else 1.0)
	cam_yaw -= inp.look.x * sens
	cam_pitch = clampf(cam_pitch - inp.look.y * sens, -1.0, CAM_UP)
	if dt <= 0.0: return
	var mx: float = inp.move.x
	var mz: float = inp.move.y
	var l := Vector2(mx, mz).length()
	var fx := sin(cam_yaw)
	var fz := cos(cam_yaw)
	var A = act
	var busy: bool = A != null and not (A.kind == "pose" or A.kind == "iaiCharge" or (A.kind == "cut" and A.t >= A.M.strikeEnd))
	var rng := not arms.is_melee()
	var a_ := art.art()   # 'hammer', 'axe' or ''
	guard = inp.aim and not busy and not rng and a_ != "axe" and cmd == null   # leading a squad, RMB rallies it instead (Units)
	if inp.aim_down and not rng and a_ != "axe": parry_t = 0.22; combat_t = sim_t
	if a_ == "axe" and inp.aim_down: art.throw_axes()   # the axes don't block: they fly
	if pilot != null and pa.on(): pa.update(dt, real_dt)
	else: arms.update(self, dt, real_dt)
	# moving cancels a cut's follow-through (not the strike itself)
	if l > 0.0 and A != null and A.kind == "cut" and A.t >= A.M.strikeEnd + 0.05 and not buf:
		act = null; A = null; combo_t = 0.3
	var free: bool = A == null or A.kind in ["pose", "iaiCharge", "hamCharge", "whirl"]
	var stance := guard_k > 0.6 or guard
	var charging: bool = A != null and (A.kind == "iaiCharge" or A.kind == "hamCharge")
	var whirl: bool = A != null and A.kind == "whirl"
	var sprint: bool = inp.sprint and not charging and not guard
	sprinting = sprint and free and l > 0.0
	var tv := Vector2.ZERO
	var mk_t := 0.0
	if l > 0.0 and free:
		var vx := (fx * mz + fz * mx) / l
		var vz := (fz * mz - fx * mx) / l
		var k := 0.45 if guard else (CapArt.AXE.whirl.walk if whirl else (CapArt.HAM.walk if A != null and A.kind == "hamCharge" else (0.3 if charging else (1.5 if sprint else (0.8 if stance else 1.0)))))
		var sp := speed * k
		tv = Vector2(vx * sp, vz * sp)
		if (not stance or sprint) and not charging and not whirl:
			yaw = ang_approach(yaw, atan2(vx, vz), dt * 12.5)
		mk_t = minf(k, 1.25)
	move_k = damp(move_k, mk_t, 12, dt)
	# batch 44: snappy curves; batch 43: the eased velocity integrated exactly (the same run at any refresh rate)
	var mvl := Vector2(mvx, mvz).length()
	var tvl := tv.length()
	var turn := (tv.x * mvx + tv.y * mvz) / (mvl * tvl) if mvl > 0.5 and tvl > 0.01 else 1.0
	var acc := (18.0 if turn < 0.35 else 13.5) if tvl > 0.0 else 17.0
	var ex := exp(-acc * dt)
	var ik := (1.0 - ex) / acc
	var m0x := mvx
	var m0z := mvz
	mvx = tv.x + (m0x - tv.x) * ex; mvz = tv.y + (m0z - tv.y) * ex
	x += tv.x * dt + (m0x - tv.x) * ik; z += tv.y * dt + (m0z - tv.y) * ik
	var spd := Vector2(mvx, mvz).length()
	if spd > 0.4: step_t += dt * (6.5 + spd * 0.42)
	else: step_t = damp(step_t, round(step_t / PI) * PI, 10, dt)
	if (stance and not sprinting or charging) and free and not whirl:
		yaw = ang_approach(yaw, cam_yaw, dt * 12.0)
	# dodge (V): a quick sidestep, untouchable for its first quarter-second; pressed up to 0.15 s early it still fires
	if inp.dodge_hit: dodge_buf = sim_t
	if dodge_buf != null and sim_t - dodge_buf <= 0.15 and dash_cd <= 0.0 and (A == null or A.kind in ["cut", "pose", "iaiCharge", "hamCharge", "whirl", "hamKick"]):
		dodge_buf = null
		var d := Vector2((fx * mz + fz * mx) / l, (fz * mz - fx * mx) / l) if l > 0.0 else Vector2(-fx, -fz)
		start_dodge(d.x, d.y)
	# jump: buffered 0.12 s, coyote time 0.1 s; the second jump is a flip (front, back with S, sideways with A or D alone)
	if inp.jump_hit: jump_buf = sim_t
	if not air: ground_t = sim_t
	if jump_buf != null and sim_t - jump_buf <= 0.12 and free:
		var coyote := air and vy <= 0.0 and not hop2 and sim_t - ground_t <= 0.1
		if coyote: air = false
		if not air:
			jump_buf = null; vy = 8.0; air = true; hop2 = false
			Bus.emit("sfx", "jump", { soft = true })
		elif not hop2:
			jump_buf = null; hop2 = true; vy = 7.5; flip_t = 0.0
			var kW: bool = inp.move.y > 0
			var kS: bool = inp.move.y < 0
			var kA: bool = inp.move.x > 0
			var kD: bool = inp.move.x < 0
			flip_kind = "back" if kS and not kW else (("left" if kA else "right") if kA != kD and not kW and not kS else "front")
			flip_yaw = null if flip_kind == "front" else cam_yaw
	# LMB: cut, chain, or plunge from the air; held from rest it readies an iai draw
	if inp.atk_down and not rng:
		var B = act
		if air and y - ground_y(x, z) > 0.6 and (B == null or B.kind == "pose"): start_plunge()
		elif B == null or B.kind == "pose": start_cut(true, cam_yaw)
		elif B.kind == "cut" and B.t > B.M.a * 0.4: buf = true
		elif B.kind == "cut" and B.t > 0.06: cut_buf_t = sim_t
		elif B.kind == "hamKick": buf = true
	if cut_buf_t != null:
		var B2 = act
		if B2 == null or B2.kind != "cut" or sim_t - cut_buf_t > 0.3: cut_buf_t = null
		elif B2.t > B2.M.a * 0.4: buf = true; cut_buf_t = null
	# the hold works mid-fight too: the swing in hand lands, then he winds up (the hammer) or starts to spin (the axes)
	if a_ != "" and not rng and not air and inp.atk and inp.atk_held >= CapMoves.CAP_HOLD and (a_ == "hammer" or (sim_t >= art.whirl_cd and art.fly_ax.is_empty())):
		var B3 = act
		if B3 != null and B3.kind == "cut" and not B3.fresh and B3.t < B3.M.strikeEnd: buf = false
		elif B3 == null or (B3.kind == "cut" and not B3.fresh) or B3.kind == "pose":
			if a_ == "hammer": art.start_charge()
			else: art.start_whirl()
	# R: throw (no aiming: each throwable picks its own foes)
	if inp.get("throw_hit", false) and pilot == null and not air and interact_target() == null and it_castle and _castle_ok("keep_ready"):
		leap_castle(null, true); inp.throw_hit = false   # batch 24: R at the castle wall: straight into the keep's weapon
	if inp.get("throw_hit", false):
		if pilot != null and pa.on(): pa.special()   # R with a ranged automaton: its weapon's special
		elif pilot != null:   # R while piloting: the Iron Stomp, a leaping ground-pound (cooldown)
			var B = act
			if stomp_cd > 0.0: Bus.emit("sfx", "deny", {}); Bus.emit("toast", "Iron Stomp ready in %d s" % ceili(stomp_cd))
			elif B == null or B.kind == "pose" or (B.kind == "cut" and B.t >= B.M.strikeEnd): stomp_cd = 6.0; start_pilot_move(pilot.st.stomp, cam_yaw)
		else: throws.throw_it()
	# F: leap to the tower in front within leap range
	if inp.interact_hit:
		var t = interact_target()
		if t != null: start_leap(t, true)
		elif it_castle: (leap_castle(null, false) if not air else false)   # batch 7/48b: over the wall into the courtyard
		elif not (_n("Game") and _n("Game").foot_interact()): Bus.emit("sfx", "deny", {})

func interact_target():
	var best = null
	var bs := 1e9
	var fx := sin(cam_yaw)
	var fz := cos(cam_yaw)
	for t in towers():
		if not ev(t, "form", true) or (cmd != null and t == cmd): continue   # leading a barracks: F looks past it to the next tower
		var dx: float = ev(t, "x") - x
		var dz: float = ev(t, "z") - z
		var d := Vector2(dx, dz).length()
		if d > hop_range: continue
		var facing := (dx * fx + dz * fz) / maxf(d, 0.01)
		if facing < 0.5 and d > 7.5: continue
		var s := d - facing * 3.0 - (facing * 20.0 if d > 7.5 else 0.0)
		if s < bs: bs = s; best = t
	# the castle is entered like a tower: walk up to the wall and press F (R: the keep's weapon)
	it_castle = false
	var Ca := _n("Castle")
	if cmd == null and Ca and _battle_on():
		var r := Vector2(x, z).length()
		var wr0: float = Ca.wall_r()
		if r < wr0 + 3.6:
			var s2 := (r - wr0) - (-x * fx - z * fz) / maxf(r, 1.0) * 3.0 - 1.0
			if s2 < bs: it_castle = true; return null
	return best

# ================================================================= the sword
func pick_target(fyaw: float, cone: float, r: float):
	var best := [null, 1e9]
	var f := Vector2(sin(fyaw), cos(fyaw))
	var cc := cos(cone)
	for_foes(x, z, r, func(e):
		if ev(e, "untargetable", false) or not ev(e, "alive", true): return
		var dv := Vector2(e.x - x, e.z - z)
		var d := maxf(dv.length(), 0.01)
		var c := dv.dot(f) / d
		if c < cc: return
		var s := d * (1.35 - 0.35 * c)
		if s < best[1]: best[0] = e; best[1] = s)
	return best[0]

## the automaton's specials (MOVES.pilotSpecial: the Steam Whirl, the Iron Stomp)
func start_pilot_move(id: String, aim_yaw = null) -> void:
	var M: Dictionary = {}
	for m in CapMoves.MOVES.get("pilotSpecial", []):
		if m.id == id: M = m
	if M.is_empty(): return
	if aim_yaw != null: yaw = aim_yaw
	_start.copy_from(P)
	act = { kind = "cut", M = M, idx = 0, last = true, t = 0.0, hits = {}, first = true, player = true, tgt = null, step = float(M.get("step", 0.0)), quaked = false, fresh = false, sfx = false, bonus = 0.0, flN = 0, echoed = false }
	buf = false; combat_t = sim_t; combo_n = 0
	Bus.emit("sfx", "chargeStart" if M.get("turn") else "whoosh", { possessed = true })
	Bus.emit("fx", "ring", { x = x, y = y + 0.2, z = z, r = 3.0 })

func start_cut(player: bool, aim_yaw = null, fin := false) -> void:
	var set_ := move_set()
	if combo_t <= 0.0 and (act == null or act.kind != "cut"): combo_n = 0
	# batch 47/48: the double flurry (axes, twin axes) and the twin katanas write each cut on the spot
	var dual: bool = rig.weaponL != null or set_ == CapMoves.MOVES.axe
	var flurry: bool = set_ == CapMoves.MOVES.katana and not dual
	var dmode := 2 if set_ == CapMoves.MOVES.katana else (1 if set_ == CapMoves.MOVES.twin else 0)
	var r := cut_reach()
	var tgt = pick_target(aim_yaw if aim_yaw != null else yaw, 1.3 if player else 3.2, r + 4.5)
	var idx: int
	var M: Dictionary
	var low_t := false
	if tgt != null and not ev(tgt, "boss", false):
		low_t = float(ev(ev(tgt, "def"), "center", 0.6)) * float(ev(tgt, "scale", 1.0)) < 0.75
	if dual:
		idx = 0 if fin else combo_n
		M = CapDual.twin_next(idx == 0 and not fin, low_t, fin, set_) if dmode == 2 else CapDual.next(idx == 0 and not fin, low_t, dmode, fin, P, air)
		combo_n = 0 if fin else idx + 1
	elif flurry:
		idx = 0 if fin else combo_n
		var low := false
		if tgt != null and not ev(tgt, "boss", false):
			low = float(ev(ev(tgt, "def"), "center", 0.6)) * float(ev(tgt, "scale", 1.0)) < 0.75
		M = set_[3] if fin else CapMoves.flurry_next(idx == 0, low)
		combo_n = 0 if fin else idx + 1
	else:
		idx = combo_n % set_.size()
		M = set_[idx]
		combo_n = idx + 1
	if tgt != null: yaw = ang_approach(aim_yaw if aim_yaw != null else yaw, atan2(tgt.x - x, tgt.z - z), 1.4 if player else 3.2)
	elif aim_yaw != null: yaw = aim_yaw
	var stp: float = M.step * 0.45
	if tgt != null:
		var dd := Vector2(tgt.x - x, tgt.z - z).length() - float(ev(ev(tgt, "def"), "rad", 1.0)) * float(ev(tgt, "scale", 1.0)) * 0.55 - r * 0.72
		stp = clampf(dd, 0.0, M.step * 1.8)
	_start.copy_from(P)
	var bonus := 2.2 if art.riposte_t > 0.0 else 0.0
	art.riposte_t = 0.0
	act = { kind = "cut", M = M, idx = idx, last = fin if flurry or dual else (false if set_ == CapMoves.MOVES.hammer else idx == set_.size() - 1), t = 0.0, hits = {}, first = true, player = player,
		tgt = tgt, step = stp, quaked = false, fresh = player and idx == 0 and not fin and M.get("id", "") != "hrip", sfx = false, flN = (idx + 1) if (flurry or (dual and dmode == 2)) and not fin else 0, echoed = false, bonus = bonus }
	buf = false; combat_t = sim_t
	Bus.emit("captainCut", M.get("id", ""), idx)

func start_iai() -> void:
	_start.copy_from(P)
	act = { kind = "iaiCharge", t = 0.0, charge = 0.0, ready = false, player = true }
	combo_n = 0; buf = false

func release_iai(A: Dictionary) -> void:
	var ch: float = A.charge
	if ctl: yaw = cam_yaw
	_start.copy_from(P)
	var SP := CapMoves.SPECIAL
	var M: Dictionary = SP.poleDash if rig.w.get("pole", false) else (SP.kkDash if rig.w.get("twinKat", false) and rig.weaponL else SP.iai)
	act = { kind = "iaiDash", M = M, t = 0.0, dur = 0.11, dist = 2.6 + 5.2 * ch + reach_extra(), ch = ch, last = 0.0, victims = {}, player = ctl, popped = false, hits = {} }
	iframe_t = 0.4
	Bus.emit("sfx", "iai", { possessed = true })

func start_plunge() -> void:
	_start.copy_from(P)
	act = { kind = "plunge", t = 0.0, player = ctl, y0 = y - ground_y(x, z) }
	vy = minf(vy, -20.0)

func plunge_land() -> void:
	var a_ := art.art()
	if a_ != "":
		art.art_land(act, a_); return
	_start.copy_from(P)
	quake(3.6, 2.6)
	act = { kind = "seq", M = CapMoves.SPECIAL.plungeLand, t = 0.0, player = true }

func start_dodge(dx: float, dz: float) -> void:
	_start.copy_from(P)
	if pilot != null:   # the automaton doesn't sidestep: it charges, shoulder first
		yaw = atan2(dx, dz)
		act = { kind = "dodge", t = 0.0, dur = 0.42, dx = dx, dz = dz, dist = 8.0, last = 0.0, ram = true, victims = {} }
		iframe_t = 0.3; dash_cd = 1.2; buf = false
		Bus.emit("sfx", "dash", { possessed = true })
		return
	act = { kind = "dodge", t = 0.0, dur = 0.3, dx = dx, dz = dz, dist = 5.4, last = 0.0 }
	iframe_t = 0.26; dash_cd = 0.5; buf = false
	Bus.emit("sfx", "dodge", { possessed = true })

## a ring of force where he lands (Kabuto-wari's quake, the plunge)
func quake(r: float, dmg_k: float) -> void:
	var dmg := dmg_base * dmg_k
	for_foes(x, z, r, func(e):
		if ev(e, "alive", true): _damage(e, dmg * 0.6, null))
	var K := _n("Cam")
	if K and K.has_method("shake"): K.shake(0.55)

func update_act(dt: float) -> void:
	var A = act
	if A == null or dt <= 0.0: return
	var t_prev: float = A.t
	A.t += dt * (spd_mul() if A.kind == "cut" else 1.0)
	var fx := sin(yaw)
	var fz := cos(yaw)
	match A.kind:
		"cut":
			var M: Dictionary = A.M
			# holding the button through the first cut's wind-up readies the iai draw instead (decided in real time, CAP_HOLD)
			if A.fresh and t_prev < M.a * 0.95 and A.t >= M.a * 0.95 and inp.atk and ctl and not air:
				if inp.atk_held >= CapMoves.CAP_HOLD:
					var a_ := art.art()
					if pilot != null: start_pilot_move(pilot.st.whirl)   # the automaton's Steam Whirl
					elif a_ == "hammer": art.start_charge()
					elif a_ == "axe" and sim_t >= art.whirl_cd: art.start_whirl()
					elif a_ == "axe": A.fresh = false; return
					else: start_iai()
					return
				A.t = M.a * 0.95 - 1e-4
				return
			# the whole body turns through the strike (the steam whirl)
			if M.get("turn", 0.0) and A.t > M.hitT0 and t_prev < M.hitT1:
				var a0 := clampf(t_prev, M.hitT0, M.hitT1)
				var a1 := clampf(A.t, M.hitT0, M.hitT1)
				yaw += float(M.turn) * (a1 - a0) / (M.hitT1 - M.hitT0); vyaw = yaw
				fx = sin(yaw); fz = cos(yaw)
			if A.t <= M.strikeEnd + 0.02:
				var k0 := CapMoves.e_io(sat(t_prev / M.strikeEnd))
				var k1 := CapMoves.e_io(sat(A.t / M.strikeEnd))
				var d: float = (k1 - k0) * A.step
				x += fx * d; z += fz * d
			if A.tgt != null and ev(A.tgt, "alive", true) and A.t < M.hitT0:
				yaw = ang_approach(yaw, atan2(A.tgt.x - x, A.tgt.z - z), dt * 6.0)
			if not A.sfx and A.t >= M.hitT0 - 0.04:
				A.sfx = true
				Bus.emit("sfx", "whoosh", { possessed = A.player, heavy = M.get("heavy", 0) })
			if A.t > M.hitT0 - 0.005 and t_prev < M.hitT1:
				sweep(A, maxf(t_prev, M.hitT0 - 0.005), minf(A.t, M.hitT1))
			if A.t > M.a * 0.5 and t_prev < M.strikeEnd + 0.05:
				trail_samples(A, t_prev, A.t)
			if not A.echoed and A.t >= M.hitT1 + 0.03:
				A.echoed = true; art.echo(A)   # the katana's white slashes fly out
			if M.get("hopUp") and not A.get("hopped", false) and A.t >= M.a * 0.6 and not air:
				A.hopped = true; vy = float(M.hopUp); air = true
			if M.get("slam") and not A.quaked and A.t >= M.hitT1:
				A.quaked = true; art.ham_slam(0, 1.5)
			if M.get("quake") and not A.quaked:
				var qa: int = int(M.quake.at)
				if A.t >= M.segT[qa] + M.segs[qa].d:
					A.quaked = true
					quake(float(M.quake.r), float(M.quake.dmg))
			if M.get("kick") and A.t >= M.strikeEnd and not air:
				art.start_kick(A); return
			var chain_at: float = M.strikeEnd + M.r * 0.6 if A.last else M.strikeEnd
			if buf and A.t >= chain_at:
				start_cut(A.player, cam_yaw if ctl else null); return
			if A.flN >= CapMoves.FLURRY.minFin and not buf and A.t >= M.strikeEnd + CapMoves.FLURRY.grace:
				start_cut(A.player, cam_yaw if ctl else null, true); return
			if A.t >= M.dur:
				act = null; combo_t = 0.32
				if A.last: combo_n = 0
		"iaiCharge":
			A.charge = sat(A.t / 0.7)
			if A.charge >= 1.0 and not A.ready:
				A.ready = true
				Bus.emit("sfx", "iaiReady", { possessed = true })
			if not ctl or not inp.atk or A.t > 3.0: release_iai(A)
		"iaiDash":
			var k := CapMoves.ease_k(CapMoves.Ez.OUT, sat(A.t / A.dur))
			var d2: float = (k - A.last) * A.dist
			A.last = k
			var o := Vector2(x, z)
			x += fx * d2; z += fz * d2
			# everything along the line is marked; the cut lands a heartbeat later
			for_foes((o.x + x) / 2, (o.y + z) / 2, d2 / 2 + 4.0, func(e):
				if A.victims.has(e): return
				var rr: float = 1.4 + float(ev(ev(e, "def"), "rad", 1.0)) * float(ev(e, "scale", 1.0)) * 0.6
				var h := seg_seg(Vector3(o.x, 0, o.y), Vector3(x, 0, z), Vector3(e.x, 0, e.z), Vector3(e.x, 0, e.z))
				if h.d < rr: A.victims[e] = true)
			trail_samples(A, t_prev, A.t)
			if A.t >= A.dur: A.kind = "iaiZan"
		"iaiZan":
			if A.t < A.M.strikeEnd + 0.02: trail_samples(A, t_prev, A.t)
			if not A.popped and A.t >= 0.34:
				A.popped = true
				var dmg: float = dmg_base * (2.2 + 2.6 * A.ch)
				for e in A.victims.keys():
					if ev(e, "alive", true): _damage(e, dmg, null)
			if A.t >= A.M.dur: act = null
		"hamCharge": art.charge_step(A, dt)
		"hamLeap": art.leap_step(A, t_prev)
		"hamKick": art.kick_step(A, t_prev, dt)
		"whirl": art.whirl_step(A, dt)
		"plunge":
			if not rig.w.get("twinKat", false) and (rig.weaponL or rig.w.get("kind", "") == "axe"):   # the axes spin him down
				yaw += dt * 17.0; vyaw = yaw
				var bt := blade_at(A, A.t)
				if trail: trail.push(bt[0].lerp(bt[1], 0.4), bt[1], sim_t)
			if not air: plunge_land()
		"seq":
			if A.t >= A.M.dur: act = null
		"dodge":
			var k2 := CapMoves.ease_k(CapMoves.Ez.OUT, sat(A.t / A.dur))
			var d3: float = (k2 - A.last) * A.dist
			A.last = k2
			x += A.dx * d3; z += A.dz * d3
			if A.get("ram", false): ram_charge(A)
			if A.t >= A.dur: act = null
		"pose":
			if A.t >= A.dur: act = null

func sample_pose(A: Dictionary, t: float, out: CapPose) -> CapPose:
	var C := CapMoves.CP
	match A.kind:
		"cut", "seq", "iaiDash", "iaiZan": return CapMoves.sample(A.M, t, _start, _base, out)
		"iaiCharge": return out.lerp_from(_start, C.y0 if rig.w.get("pole", false) else (C.kkHold if rig.w.get("twinKat", false) and rig.weaponL else C.iaiHold), CapMoves.e_io(sat(t / 0.16)))
		"plunge":
			var k_: String = rig.w.get("kind", "")
			return out.lerp_from(_start, C.hk1 if k_ == "hammer" else (C.kkPlunge0 if rig.w.get("twinKat", false) and rig.weaponL else (C.sp1 if rig.weaponL else (C.sw1 if k_ == "axe" else C.plunge0))), CapMoves.e_io(sat(t / 0.1)))
		"hamCharge":
			out.lerp_from(_start, C.hCharge, CapMoves.e_io(sat(t / 0.2)))
			var j := 0.006 + 0.012 * float(A.get("lv", 0))
			out.h.x += sin(t * 61.0) * j; out.h.y += sin(t * 47.0 + 1.0) * j
			return out
		"hamLeap":
			if t < A.dur * 0.62: return out.lerp_from(_start, C.hLeap, CapMoves.ease_k(CapMoves.Ez.OUT, sat(t / (A.dur * 0.4))))
			return out.lerp_from(C.hLeap, C.hk2, CapMoves.ease_k(CapMoves.Ez.IN, sat((t - A.dur * 0.62) / (A.dur * 0.36))))
		"hamKick": return _kick_pose(A, t, out)
		"whirl": return out.lerp_from(_start, C.sp1 if rig.weaponL else C.sw1, CapMoves.ease_k(CapMoves.Ez.OUT, sat(t / 0.12)))
		"pose":
			var env := minf(1.0, t / float(A.get("inT", 0.06))) * (1.0 - sat((t - (A.dur - 0.14)) / 0.14))
			return out.lerp_from(_base, A.pose, CapMoves.e_io(env))
	return out.copy_from(_base)

## over the hammer: knees up, both feet drive out, he lands low; the hammer's head stays where it bit and the haft swings over with his hand
func _kick_pose(A: Dictionary, t: float, out: CapPose) -> CapPose:
	var C := CapMoves.CP
	var k := sat(t / A.dur)
	if k < 0.34: out.lerp_from(_start, C.hVault, CapMoves.e_io(k / 0.34))
	elif k < 0.5: out.lerp_from(C.hVault, C.hKick, CapMoves.ease_k(CapMoves.Ez.IN, (k - 0.34) / 0.16))
	elif k < 0.66: out.copy_from(C.hKick)
	else: out.lerp_from(C.hKick, C.hLand, CapMoves.e_io((k - 0.66) / 0.34))
	var Sc := S()
	var c := cos(yaw); var s := sin(yaw)
	var dx: float = A.hx - x; var dz: float = A.hz - z
	var b := Vector3((dx * c - dz * s) / Sc - out.h.x, (A.hy - y) / Sc - out.h.y, (dx * s + dz * c) / Sc - out.h.z).normalized()
	var q := CapPose.quat(b, Vector3(0.2, 0.5, 0.8 if b.z > 0.0 else -0.8))
	out.q = (_start.q.slerp(q, CapMoves.e_io(k / 0.12)) if k < 0.12 else q)
	if k > 0.74: out.q = out.q.slerp(C.hLand.q, CapMoves.e_io((k - 0.74) / 0.26))
	out.bdW = 1.0
	return out

func spd_mul() -> float:
	return (1.0 + (stage - 1) * 0.012) * float(art.melee_k().get("rate", 1.0)) * art.fury_rate()

## the blade's base and tip in the world at time t of an action (left = the left hand's weapon)
func blade_at(A: Dictionary, t: float, left := false) -> Array:
	var Q := sample_pose(A, t, _tmp)
	var w := rig.w
	var ex := reach_extra() / S() + 0.06
	var pq := Q.qL if left else Q.q
	var ph := Q.free if left else Q.h
	var b := pq * Vector3(0, float(w.get("base", 0.07)), 0) + ph
	var tp := pq * Vector3(0, float(w.get("tip", 1.0)) + ex, 0) + ph
	var c := cos(yaw)
	var s := sin(yaw)
	var Sc := S()
	return [Vector3(x + (b.x * c + b.z * s) * Sc, y + b.y * Sc, z + (-b.x * s + b.z * c) * Sc),
		Vector3(x + (tp.x * c + tp.z * s) * Sc, y + tp.y * Sc, z + (-tp.x * s + tp.z * c) * Sc)]

func trail_samples(A: Dictionary, t0: float, t1: float) -> void:
	if trail == null: return
	var M = A.get("M")
	var n := 9 if (A.kind == "cut" and t1 > M.hitT0 - 0.04 and t0 < M.hitT1 + 0.03) or A.kind == "iaiDash" else 3
	for i in range(1, n + 1):
		var t := t0 + (t1 - t0) * i / n
		var bt := blade_at(A, t)
		var k := 0.62 if rig.w.get("pole", false) else 0.5
		trail.push(bt[0].lerp(bt[1], k), bt[1], sim_t - (t1 - t))
		if A.kind == "cut" and t >= M.hitT0 - 0.04 and t <= M.hitT1 + 0.03:   # the arc the echoes are cut from
			if not A.has("tipP"): A.tipP = []
			A.tipP.append(bt[1])
			if rig.weaponL and rig.w.get("twinKat", false):
				if not A.has("tipPL"): A.tipPL = []
				A.tipPL.append(blade_at(A, t, true)[1])

func sweep(A: Dictionary, t0: float, t1: float) -> void:
	var M: Dictionary = A.M
	if M.get("multi"):   # a move with several strikes in it may cut the same foe again
		if not A.has("mult"): A.mult = {}
		for si in M.multi:
			if t1 >= M.segT[int(si)] and not A.mult.has(si):
				A.mult[si] = true; A.hits.clear(); A.first = true
				Bus.emit("sfx", "whoosh", { possessed = A.player })
	var n := maxi(2, ceili((t1 - t0) / 0.01))
	var sides := 2 if rig.weaponL else 1
	for side in sides:
		var pt = null
		for i in n + 1:
			var bt := blade_at(A, t0 + (t1 - t0) * i / n, side == 1)
			if pt != null: cut_test(A, bt[0], bt[1], pt)
			pt = bt[1]

func cut_test(A: Dictionary, b: Vector3, tp: Vector3, pt_prev: Vector3) -> void:
	var c := (b + tp) / 2
	for_foes(c.x, c.z, Vector2(tp.x - b.x, tp.z - b.z).length() / 2 + 3.0, func(e):
		if not ev(e, "alive", true) or A.hits.has(e): return
		var def = ev(e, "def", {})
		var sc: float = ev(e, "scale", 1.0)
		var ctr: float = float(ev(def, "center", 0.6)) * sc
		var sz: String = str(ev(def, "size", "M"))
		var small: bool = not ev(e, "boss", false) and (sz == "XS" or sz == "S" or ctr < 0.7)
		var kite: bool = ev(e, "kite", false)
		var rr: float = float(ev(def, "rad", 1.0)) * sc * 0.78 + 0.2 + (0.35 if small else 0.0) + (0.45 if kite else 0.0)
		var a0 := Vector3(e.x, ground_y(e.x, e.z) + 0.2, e.z) if kite else Vector3(e.x, e.y + 0.1, e.z)
		var a1 := Vector3(e.x, e.y + float(ev(def, "rad", 1.0)) * sc * 0.6, e.z) if kite else Vector3(e.x, maxf(e.y + ctr * 1.8 + 0.25, e.y + 2.3) if small else e.y + ctr * 1.8 + 0.25, e.z)
		var h := seg_seg(b, tp, a0, a1)
		if h.d > rr:
			var h2 := seg_seg(pt_prev, tp, a0, a1)
			if h2.d > rr: return
			h = h2
		A.hits[e] = true
		cut_hit(A, e, h, tp, pt_prev))

func cut_hit(A: Dictionary, e, h: Dictionary, tp: Vector3, pp: Vector3) -> void:
	var M: Dictionary = A.M
	var mv := (tp - pp).normalized()
	var crit: float = float(A.get("bonus", 0.0))
	var mine: bool = A.player
	var MK: Dictionary = art.melee_k() if mine else { dmg = 1.0 }
	var ML := art.art() if mine else ""
	var dmg: float = dmg_base * float(M.get("dmg", 1.0)) * dmg_mul() * (float(MK.get("dmg", 1.0)) * art.fury_dmg() if mine and pilot == null and cmd == null else 1.0)
	var px: float = h.p.x; var pz: float = h.p.z
	# the hammer sends foes flying (out from him and along the swing); a blow that would break a small one hits it out of the field
	var flown := false
	var fl := []
	if ML == "hammer" or (mine and M.get("fling")):
		var F: Dictionary = M.get("fling", { d = 3.0, h = 1.2 })
		var o := Vector2(e.x - x, e.z - z)
		o = o / (o.length() if o.length() > 0.0 else 1.0)
		var u := (o + Vector2(mv.x, mv.z).normalized() * (0.75 if M.get("wide") else 0.15)).normalized()
		if ML == "hammer" and art._hp(e) <= dmg * maxf(1.0, crit) * 0.9 and art.home_run(e, u.x, u.y, dmg): flown = true
		else: fl = [u.x, u.y, float(F.d), float(F.h), dmg * 0.3]
	if not flown: _damage(e, dmg, { shred = 1.6, crit = crit, fxDir = Vector2(mv.x, mv.z).normalized(), at = h.p })
	if fl.size() and ev(e, "alive", true) and not flown: art.fling(e, fl[0], fl[1], fl[2], fl[3], { dmg = fl[4], src = src })
	if ML == "axe": art.axe_bite(e, dmg)
	if mine and MK.get("aoe") and A.first and not M.get("slam"): art.hammer_ring(px, pz, dmg * float(MK.get("aoeK", 0.5)), float(MK.aoe), e)
	if A.first:
		A.first = false
		var F: Dictionary = FEEL.cutH if M.get("heavy", 0) else (FEEL.crit if crit > 0.0 else FEEL.cut)
		var K := _n("Cam")
		if K and K.has_method("shake"): K.shake(F.shake)
		Bus.emit("sfx", "slashBig" if M.get("heavy", 0) else "slash", { possessed = A.player })
	if not ev(e, "alive", true): on_cut(e)

## a foe falls to his hand (blade, wave, slam or thrown axe)
## rams cut down by his own hand earn captain XP (bigger rams more; hordes by their lean share); levels and looks follow
func on_cut(e) -> void:
	kills += 1
	Bus.emit("captainKill", e)
	var B := _n("Battle")
	if B and B.get("attract"): return
	var D := _save_data()
	if D.is_empty(): return
	var L0 := lv()
	var st0 := stage
	var gain := 0
	if ev(e, "boss", false): gain = 60
	elif ev(e, "warlord", false): gain = 25
	elif ev(e, "brute", false): gain = 12
	else:
		var HD: Dictionary = KsData.table("horde")
		var W := _n("Waves")
		var rw: float = float(W.siege.reward("xp")) if W and W.get("siege") else 1.0
		_xp_frac += float(CAP_XP.get(str(ev(e, "size", "M")), 2)) * float(HD.get("xp", 1.0)) / maxf(0.01, float(ev(e, "lk", 1.0))) * rw
		gain = floori(_xp_frac); _xp_frac -= gain
		if gain <= 0: return
	D.capXp = float(D.get("capXp", 0)) + gain
	if B and B.get("stats") is Dictionary: B.stats.capXp = float(B.stats.get("capXp", 0)) + gain
	var L1 := lv()
	if L1 > L0:
		stage = look_stage()
		refresh_stats(stage != st0)
		hp = minf(hp_max, hp + hp_max * 0.35)
		Bus.emit("fx", "glow", { x = x, y = y + 2.0, z = z, r = 4.0, col = [2.4, 2.2, 1.2] })
		Bus.emit("fx", "ring", { x = x, y = y + 0.2, z = z, r = 3.0, col = [3, 2.4, 1] })
		Bus.emit("sfx", "levelUp", {})
		Bus.emit("captainLevel", L1, stage != st0)
	if stage != st0:
		Bus.emit("captainPromoted", stage)

func _damage_kind(e, dmg: float, kind: String) -> void:
	var E := _n("Enemies")
	if E and E.has_method("damage"): E.damage(e, dmg, kind, strike_src(), {})
	else: Bus.emit("captainStrike", e, dmg, {})
	if not ev(e, "alive", true): on_cut(e)

func _damage(e, dmg: float, opts) -> void:
	var E := _n("Enemies")
	if E and E.has_method("damage"): E.damage(e, dmg, "melee", strike_src(), opts if opts else {})
	else: Bus.emit("captainStrike", e, dmg, opts)

# ================================================================= towers: hop in, hop out
func start_leap(t, player := false) -> void:
	if t == null or not ev(t, "form", true): return
	var br: String = str(ev(t, "branch", ""))
	if br == "A" and ev(t, "auto_dead", false):
		Bus.emit("sfx", "deny", {}); Bus.emit("toast", "The automaton is wrecked · back next wave"); return
	var Pz := _n("Possess")
	if player and _battle_on() and t is Object and Pz and Pz.has_method("enter"):
		# batch 34/37 (Noah): taking a tower is seamless: no leap to wait through. A barracks: the view glides into its automaton's
		# shoes (Possess.enter); any other tower: a streak of light and he is in the gunner's seat at once.
		var cu = ev(t, "cap_unit", null)
		if br == "A" and cu != null and not ev(cu, "dead", false):
			order = null; chase = false; leap = {}
			if mode == "tower" and in_tower != t: leave_tower(false, true)
			mode = "idle"
			var pa_ = Pz.get("active")
			if pa_ != null and pa_ != t: Pz.exit(true)
			Pz.enter(t, { preserveView = true })
			return
		if br != "A" and not ev(t, "broken", false):
			if mode == "tower" and in_tower != t: leave_tower(false, true)
			order = null; chase = false; leap = {}
			KsU.call_sys("FX", &"streak", [x, y + 1.2, z, float(ev(t, "x")), float(ev(t, "y", 0.0)) + tower_top(t) * 0.75, float(ev(t, "z")), [1, 1, 1]])
			Bus.emit("sfx", "leap", { x = x, z = z })
			x = float(ev(t, "x")); z = float(ev(t, "z")); y = float(ev(t, "y", 0.0))
			enter_tower(t, true)
			return
	var from_tower = in_tower if mode == "tower" else null
	var ay := y + (tower_top(from_tower) * 0.6 if from_tower != null else 0.0)
	if from_tower != null: leave_tower(false, true)
	var bx: float = ev(t, "x"); var bz: float = ev(t, "z")
	var top: float = float(ev(t, "y", 0.0)) + minf(9.0, tower_top(t) * 0.6)
	var d := Vector2(bx - x, bz - z).length()
	leap = { t = t, ax = x, ay = ay, az = z, bx = bx, by = top, bz = bz, k = 0.0, dur = clampf(0.28 + d * 0.016, 0.3, 0.7), h = 2.5 + d * 0.12, player = player }
	mode = "leap"; act = null
	rig.g.visible = true
	yaw = atan2(bx - x, bz - z)
	if trail: trail.clear()
	Bus.emit("captainLeap", t)
	Bus.emit("sfx", "leap", { x = x, z = z })

func update_leap(real_dt: float, dt: float) -> void:
	var L := leap
	L.k = minf(1.0, L.k + (dt if dt > 0.0 else real_dt * 0.5) / L.dur)
	var k: float = L.k * L.k * 2.0 if L.k < 0.5 else 1.0 - pow(-2.0 * L.k + 2.0, 2.0) / 2.0   # Ease.inOutQuad
	x = lerpf(L.ax, L.bx, k); z = lerpf(L.az, L.bz, k)
	y = lerpf(L.ay, L.by, k) + sin(L.k * PI) * L.h
	P.copy_from(CapMoves.CP.axLeap if rig.weaponL else CapMoves.CP.leap)
	rig.apply(P, Vector3(x, y, z), yaw, sin(L.k * PI) * -0.5)
	if L.k >= 1.0:
		rig.g.rotation.x = 0.0
		if L.get("castle", false): land_castle(L)
		elif L.get("out", false): land_out(L)
		else: enter_tower(L.t, L.player)

func enter_tower(t, player := false) -> void:
	mode = "tower"; in_tower = t; leap = {}
	if t is Dictionary: t.captainIn = true
	elif t is Object and "captainIn" in t: t.captainIn = true
	rig.g.visible = false
	var Pz := _n("Possess")
	if player and Pz and Pz.has_method("enter") and t is Object:   # (the test ground's stand-in towers are plain dictionaries)
		Pz.enter(t, { preserveView = true })
	Bus.emit("captainTower", t)

## the castle wall is solid on foot (F at the wall to go in). Batch 53: a breach (Walls: a segment holed) is a way in on foot;
## inside, the courtyard is his (the keep stays solid) and the wall is solid from inside too except at a breach; with no breach
## left he can step out anywhere (he is never shut in).
func _wall_solid() -> void:
	cap_in = false
	var Ca := _n("Castle")
	var B := _n("Battle")
	if Ca == null or B == null or not B.get("active") or not ctl or (cmd != null and pilot == null): _inside = false; return
	var rr := Vector2(x, z).length()
	var wr: float = float(Ca.wall_r()) + (1.4 if pilot != null else 0.7)
	if rr < wr:
		var Wl := _n("Walls")
		var foot: bool = pilot == null and Wl != null and Wl.get("segs") != null and not Wl.segs.is_empty()
		var holes: Array = Wl.holes() if foot else []
		var ang := atan2(z, x)
		var gap := false
		for sg in holes:
			if absf(angle_difference(ang, float(sg.a))) < 0.27: gap = true
		var Ri: float = float(Wl.wall_r()) - 0.9 if foot else 0.0
		if foot and (gap or _inside):
			cap_in = true
			if not gap and rr > Ri and holes.size():
				var k := Ri / maxf(rr, 0.01); x *= k; z *= k; mvx *= 0.3; mvz *= 0.3
			var kr: float = float(Wl.keep_r()) + 0.8
			var r2 := Vector2(x, z).length()
			if r2 < kr:
				var k2 := kr / maxf(r2, 0.01)
				x = (x if r2 > 0.0 else 0.01) * k2; z *= k2
			if not _inside and gap: Bus.emit("note", "[b]Through the breach[/b] · drive them out of the castle")
		else:
			var k3 := wr / maxf(rr, 0.01)
			x = (x if rr > 0.0 else 0.01) * k3; z *= k3; mvx *= 0.3; mvz *= 0.3
	var Wl2 := _n("Walls")
	_inside = cap_in and Vector2(x, z).length() < (float(Wl2.wall_r()) - 0.5 if Wl2 else 0.0)

# ================================================================= orders (strategic right-click, hotkeys) and his own wits (V6.2 updateAI)
func move_to(px: float, pz: float, kind := "move", target = null) -> bool:
	if not alive(): return false
	if mode == "tower": leave_tower(false)
	if mode == "leap": return false
	order = { x = px, z = pz, kind = kind, target = target, player = false }
	mode = "move"
	return true
func go_home() -> bool: return move_to(0.0, 5.2, "home")
func fetch(item) -> bool: return move_to(float(ev(item, "x")), float(ev(item, "z")), "fetch", item)

## the heart of hopping: close towers by a quick leap, far ones by running (the view follows when the player asked)
func request_tower(t, opts := {}) -> bool:
	if t == null or not ev(t, "form", true) or rig == null: return false
	if mode == "down": Bus.emit("sfx", "deny", {}); return false
	var Pz := _n("Possess")
	if in_tower == t and mode == "tower":
		if opts.get("player", false) and Pz and t is Object: Pz.enter(t, { preserveView = true })
		return true
	if cmd == t: return true
	var fx_: float = float(ev(in_tower, "x")) if mode == "tower" and in_tower != null else x
	var fz_: float = float(ev(in_tower, "z")) if mode == "tower" and in_tower != null else z
	if Vector2(float(ev(t, "x")) - fx_, float(ev(t, "z")) - fz_).length() <= hop_range:
		start_leap(t, opts.get("player", false)); return true
	if Pz and Pz.get("active") and not Pz.get("remote"): Pz.exit(true)
	if mode == "tower": leave_tower(false)
	order = { x = float(ev(t, "x")), z = float(ev(t, "z")), kind = "tower", target = t, player = opts.get("player", false) }
	mode = "move"
	if opts.get("player", false):
		if ctl: release_control(false)
		set_chase(true)
	return true
func set_chase(on: bool) -> void:
	chase = on
	if on:
		cam_yaw = atan2(order.x - x, order.z - z) if order != null else 0.0
		cam_pitch = -0.3
		var K := _n("Cam")
		if K and "mode" in K: K.mode = "external"
		var H := _n("Hud")
		if H and H.has_method("select"): H.select(null)

## not driven: run his order (leap for the tower once near), else self-defence only out on the field
func update_ai(_real_dt: float, dt: float) -> void:
	if dt <= 0.0 or (mode != "idle" and mode != "move"): return
	var o = order
	var busy: bool = act != null and act.kind != "pose"
	var mx := 0.0; var mz := 0.0; var run := false
	if o != null:
		if o.kind == "tower" and (o.target == null or not ev(o.target, "form", true)):
			order = null; mode = "idle"
			if chase: chase = false; release_control(true)
			return
		var Lt := _n("Loot")
		if o.kind == "fetch" and Lt and not (o.target in Lt.relics or o.target in Lt.gears): order = null; mode = "idle"; return
		var tx: float = float(ev(o.target, "x")) if o.kind == "tower" else o.x
		var tz: float = float(ev(o.target, "z")) if o.kind == "tower" else o.z
		var dv := Vector2(tx - x, tz - z)
		var d := dv.length()
		if o.kind == "tower" and d < 7.0 and not busy:
			var pl: bool = o.player or chase
			chase = false; order = null
			start_leap(o.target, pl); return
		if d < 0.8: order = null; mode = "idle"
		else: mx = dv.x / d; mz = dv.y / d; run = true
	elif Vector2(x, z).length() > 8.6:
		var e = nearest_foe(cut_reach() + 0.8)   # self-defence: turn and cut at a ram already on him
		if e != null:
			combat_t = sim_t
			if not busy: yaw = ang_approach(yaw, atan2(e.x - x, e.z - z), dt * 10.0)
			var A = act
			if A == null or A.kind == "pose": start_cut(false)
			elif A.kind == "cut" and A.t > A.M.a: buf = true
	if (mx != 0.0 or mz != 0.0) and not busy:
		var sp := speed * (1.15 if run else 0.7)
		x += mx * sp * dt; z += mz * sp * dt
		yaw = ang_approach(yaw, atan2(mx, mz), dt * 12.0)
		step_t += dt * (11.0 if run else 8.0)
		move_k = 1.0 if run else 0.7
		if chase: cam_yaw = ang_approach(cam_yaw, yaw, dt * 3.0)
	else:
		move_k = 0.0
		step_t = damp(step_t, roundf(step_t / PI) * PI, 10, dt)

# ================================================================= the castle and the village (V6.2 batch 7/9/37/42/53)
func _battle_on() -> bool:
	var B := _n("Battle")
	return B != null and bool(B.get("active")) and not bool(B.get("attract"))
func _castle_ok(m: String) -> bool:
	var Ca := _n("Castle")
	return Ca != null and Ca.has_method(m) and bool(Ca.call(m))
func in_village() -> bool:
	var Ca := _n("Castle")
	return Ca != null and mode != "keep" and Vector2(x, z).length() < float(Ca.village_out())
func _inside_wall() -> bool:
	var Ca := _n("Castle")
	return Ca != null and mode != "keep" and Vector2(x, z).length() < float(Ca.wall_r())
func _out_r() -> float:
	var Ca := _n("Castle")
	if Ca == null: return 12.0
	return (float(Ca.outer_r()) + 2.4) if int(Ca.work("walls")) > 0 else float(Ca.wall_r()) + 2.6

## F at the wall: over it into the courtyard (the castle panel opens); R (want_keep): straight into the keep's weapon.
## Works on foot or from a tower in leap range. Seamless (batch 37): he is over at once, a streak of light marks the leap.
func leap_castle(from_t = null, want_keep := false) -> bool:
	var B := _n("Battle")
	var Ca := _n("Castle")
	if B == null or not B.get("active") or rig == null or mode == "leap" or mode == "down" or cmd != null or Ca == null: return false
	if B.get("state") in ["victory", "defeat"]: return false
	if want_keep and not Ca.keep_ready():
		Bus.emit("sfx", "deny", {})
		Bus.emit("toast", "Choose the keep’s weapon first (F, then the castle panel)" if Ca.keep_tier() >= 1 else "The keep has no weapon yet")
		return false
	var K := _n("Keep")
	if want_keep and K and K.pending().size() and not Ca.bot():
		K.offer_picks(); return false
	var keep := want_keep
	var ax := x; var ay := y; var az := z
	var t = from_t if from_t != null else (in_tower if mode == "tower" else null)
	if t != null:
		ax = float(ev(t, "x")); az = float(ev(t, "z")); ay = float(ev(t, "y", 0.0)) + minf(9.0, tower_top(t) * 0.6)
		if in_tower == t: leave_tower(false, true)
	if Vector2(ax, az).length() > 1.0: castle_from = atan2(ax, az)
	var S: float = float(Ca._S)
	var bx := 0.0 if keep else 0.0
	var bz := 0.0 if keep else 5.2 * S
	var by: float = (float(Ca.y) + float(Ca.top) * 0.7) if keep else ground_y(0.0, 5.2 * S)
	KsU.call_sys("FX", &"streak", [ax, ay + 1.2, az, bx, by + 1.2, bz, [3, 2.4, 1.2]])   # V6.2 capStreak
	Bus.emit("sfx", "leap", { x = ax, z = az })
	if ctl: release_control(false)
	act = null; x = bx; y = by; z = bz
	land_castle({ castle = true, keep = keep, bx = bx, by = by, bz = bz, seamless = true })
	Bus.emit("castleLeap", keep)
	return true

func land_castle(L: Dictionary) -> void:
	leap = {}; mode = "idle"; vy = 0.0; air = false; in_tower = null
	Bus.emit("fx", "ring", { x = L.bx, y = L.by + 0.2, z = L.bz, r = 3.4, col = [3, 2.4, 1.2] })
	KsU.shake(0.12 if L.get("seamless", false) else 0.25)
	var K := _n("Keep")
	if L.get("keep", false) and K and K.enter(): return
	# the courtyard: the village view, with an obvious way back out (Q, or Tab / C)
	var Ca := _n("Castle")
	x = 0.0; z = 5.2 * (float(Ca._S) if Ca else 1.0); y = ground_y(x, z)
	rig.g.visible = true
	if ctl: release_control(true)
	var Cm := _n("Cam")
	if Cm and Cm.has_method("focus"): Cm.focus(x, z)
	Bus.emit("sfx", "select", {})
	var H := _n("Hud")
	if H and H.has_method("select") and Ca: H.select(Ca)
	Bus.emit("villageIn")

## batch 42 (Noah #13): out of the castle at once, just outside the wall on the side he came in from, facing out, in control
func pop_out() -> bool:
	var Pz := _n("Possess"); var K := _n("Keep")
	if not _battle_on() or not alive() or ctl or (Pz and Pz.get("active")) or (K and K.get("active")) or cmd != null: return false
	if mode == "leap" or mode == "down" or mode == "tower": return false
	if _n("Battle").get("state") in ["victory", "defeat"]: return false
	var a = castle_from
	if a == null: a = cam_yaw
	var r := _out_r()
	var bx := sin(a) * r; var bz := cos(a) * r
	var W := _n("World")
	for i in 9:   # clear ground near that side (a tower may stand right there)
		var aa: float = a + (0.0 if i == 0 else (1.0 if i % 2 else -1.0) * ceili(i / 2.0) * 0.12)
		var px := sin(aa) * r; var pz := cos(aa) * r
		var ok := true
		for t in towers():
			if Vector2(float(ev(t, "x")) - px, float(ev(t, "z")) - pz).length() < 3.2: ok = false; break
		if ok: bx = px; bz = pz; break
	x = bx; z = bz; y = ground_y(bx, bz); vy = 0.0; air = false
	mode = "idle"; leap = {}; in_tower = null; act = null
	yaw = a; vyaw = a
	rig.g.visible = true
	var H := _n("Hud")
	if H and H.has_method("select"): H.select(null)
	ctl = false
	_take(); cam_yaw = a
	Bus.emit("villageOut")
	return true
func _take() -> void:   # take_control without the village pop-out
	var K := _n("Cam")
	camera = camera if camera else (K.camera if K and K.get("camera") else get_viewport().get_camera_3d())
	if K and "mode" in K: K.mode = "external"
	ctl = true; cam_yaw = yaw; cam_pitch = -0.25; _eye_ok = false
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Bus.emit("captainControl", true)

## out of the courtyard over the wall toward the fight (the ram nearest the castle), else the way the view faces
func leap_out() -> bool:
	var Pz := _n("Possess"); var K := _n("Keep")
	if not _battle_on() or not alive() or (mode != "idle" and mode != "move") or ctl or (Pz and Pz.get("active")) or (K and K.get("active")): return false
	var a = null
	var bd := 1e9
	var E := _n("Enemies")
	for e in (E.list if E and E.get("list") != null else []):
		if not ev(e, "alive", true): continue
		var d := Vector2(e.x, e.z).length()
		if d < bd: bd = d; a = atan2(e.x, e.z)
	if a == null: a = cam_yaw
	var r := _out_r()
	var bx := sin(a) * r; var bz := cos(a) * r; var by := ground_y(bx, bz)
	var Ca := _n("Castle")
	var wall_top: float = (float(Ca.y) + float(Ca.wall_h) * float(Ca._k) + 2.5) if Ca else 4.0
	leap = { out = true, t = null, player = true, ax = x, ay = y, az = z, bx = bx, by = by, bz = bz, k = 0.0, dur = 0.75, h = maxf(4.0, wall_top - by + 2.0) }
	mode = "leap"; act = null; yaw = atan2(bx - x, bz - z)
	rig.g.visible = true
	Bus.emit("sfx", "leap", { x = x, z = z })
	var H := _n("Hud")
	if H and H.has_method("select"): H.select(null)
	return true
func land_out(L: Dictionary) -> void:
	leap = {}; mode = "idle"; y = L.by; vy = 0.0; air = false
	Bus.emit("fx", "ring", { x = x, y = y + 0.2, z = z, r = 3.0, col = [3, 2.4, 1.2] })
	_take()
	Bus.emit("villageOut")

## the village: WASD walks him about the castle in the map view; past the wall the view follows him out
func village_walk(dt: float) -> bool:
	if dt <= 0.0 or not _battle_on() or (mode != "idle" and mode != "move"): return false
	var Pz := _n("Possess"); var K := _n("Keep")
	if (Pz and Pz.get("active")) or (K and K.get("active")): return false
	var Cm := _n("Cam")
	if Cm and Cm.get("mode") != null and Cm.mode != "strategic": return false
	var mv: Vector2 = inp.move
	var mask := (1 if mv.y > 0 else 0) | (2 if mv.y < 0 else 0) | (4 if mv.x > 0 else 0) | (8 if mv.x < 0 else 0)
	if carry != null and carry.mask != mask: carry = null
	if mask == 0: return false
	if not in_village(): take_control(); return true   # out on the field: the keys hand him straight back
	var vx: float; var vz: float
	if carry != null: vx = carry.x; vz = carry.z
	else:
		var cy: float = Cm.get("yaw") if Cm and Cm.get("yaw") != null else cam_yaw
		var f := Vector2(sin(cy), cos(cy)); var rt := Vector2(-cos(cy), sin(cy))
		var d := (f * mv.y + rt * mv.x).normalized()
		vx = d.x; vz = d.y
	x += vx * speed * dt; z += vz * speed * dt
	y = ground_y(x, z)
	yaw = ang_approach(yaw, atan2(vx, vz), dt * 14.0)
	step_t += dt * 10.5; move_k = 1.0
	var Ca := _n("Castle")
	if Vector2(x, z).length() > float(Ca.village_out()):
		var k0: float = (float(Ca.wall_r()) + 0.8) / Vector2(x, z).length()
		x *= k0; z *= k0; y = ground_y(x, z)
		carry = { mask = mask, x = vx, z = vz }
		yaw = atan2(vx, vz); vyaw = yaw
		_take()
		Bus.emit("villageOut")
	pose(dt, dt)
	return true

## hop down beside the tower (toward the castle), straight into running when control is true
func leave_tower(control: bool, quiet := false) -> void:
	var t = in_tower
	if t != null:
		if t is Dictionary: t.captainIn = false
		var a := atan2(-float(ev(t, "z")), -float(ev(t, "x"))) + randf_range(-0.3, 0.3)
		x = float(ev(t, "x")) + cos(a) * 3.6; z = float(ev(t, "z")) + sin(a) * 3.6
		y = ground_y(x, z) + minf(6.0, tower_top(t) * 0.5)
		vy = 2.0; air = true
		yaw = atan2(cos(a), sin(a))
	in_tower = null; mode = "idle"
	rig.g.visible = true
	if not quiet: Bus.emit("sfx", "leap", { x = x, z = z, soft = true })
	if control and not ctl: take_control()
	cam_yaw = yaw

# ================================================================= physics
func physics(real_dt: float, dt: float) -> void:
	if dt <= 0.0: return
	# rams are heavy: shoulder past them (the iai passes straight through)
	if act == null or act.kind != "iaiDash":
		for_foes(x, z, 3.0, func(e):
			if ev(e, "kite", false): return
			var rr: float = float(ev(ev(e, "def"), "rad", 1.0)) * 0.55 * float(ev(e, "scale", 1.0)) + 0.35
			var dv := Vector2(x - e.x, z - e.z)
			var d := dv.length()
			if d < rr and d > 0.01:
				x = e.x + dv.x / d * rr; z = e.z + dv.y / d * rr)
	for t in towers():   # a tower is solid on foot
		if not ev(t, "form", true): continue
		var dv := Vector2(x - float(ev(t, "x")), z - float(ev(t, "z")))
		var d := dv.length()
		if d < 3.0 and d > 0.01:
			x = float(ev(t, "x")) + dv.x / d * 3.0; z = float(ev(t, "z")) + dv.y / d * 3.0
	_wall_solid()
	if kbx != 0.0 or kbz != 0.0:
		var k := exp(-9.0 * dt)
		x += kbx * dt; z += kbz * dt; kbx *= k; kbz *= k
		if absf(kbx) + absf(kbz) < 0.05: kbx = 0.0; kbz = 0.0
	if hit_jolt > 0.0: hit_jolt = maxf(0.0, hit_jolt - dt * 4.5)
	var gy := ground_y(x, z)
	if air or y > gy + 0.05:
		var vy_in := vy
		y += vy * dt - 12.0 * dt * dt; vy -= 24.0 * dt   # exact under gravity: the same jump at any refresh rate
		if y <= gy:
			y = gy; vy = 0.0
			if air:
				land_k = maxf(land_k, clampf(-vy_in / 11.0, 0.35, 1.0)); flip_t = null; air = false
				if act != null and act.kind == "plunge": plunge_land()
	else:
		y = gy

# ================================================================= the body
func pose(real_dt: float, dt: float) -> void:
	var R := rig
	if R == null: return
	cloth.step(dt)
	var near := sim_t - combat_t < 3.0 or nearest_foe(9.0) != null
	guard_k = damp(guard_k, 1.0 if near or guard or act != null else 0.0, 6, real_dt)
	block_k = damp(block_k, 1.0 if guard and (act == null or act.kind == "pose") else 0.0, 16, real_dt)
	_base.lerp_from(carry_pose(), stance_pose(), guard_k)
	var rng := not arms.is_melee()
	if rng and pilot != null:   # batch 34: the automaton WORKS its gun, bow, stars or spells (PA)
		var rdy: bool = pa.aimK > 0.05 or (ctl and inp.atk) or sim_t - pa.relT < 0.6 or nearest_foe(12.0) != null
		ready_k = damp(ready_k, 1.0 if rdy else 0.0, 12.0 if rdy else 3.0, real_dt)
		pa.pose()
		_base.lerp_from(pa.cy, pa.tp, ready_k)
		tpa.hide()
	elif rng:
		var ready: bool = arms.aimK > 0.05 or (ctl and inp.atk) or arms.fireT > 0.05 or arms.stabT > 0.02 or arms.sp_ready or nearest_foe(12.0) != null
		ready_k = damp(ready_k, 1.0 if ready else 0.0, 12.0 if ready else 3.0, real_dt)
		tpa.update(dt, real_dt)   # batch 32: the weapon is WORKED, not held still (draw, whirl, recoil, reload)
		_base.lerp_from(tpa.cy, tpa.tp, ready_k)
	else:
		ready_k = 0.0
		tpa.hide()
	if block_k > 0.01 and not R.w.get("pole", false) and not rng:
		_base.lerp_from(_base, CapMoves.CP.axBlock if R.weaponL else CapMoves.CP.block, block_k)
	var A = act
	if A != null: sample_pose(A, A.t, P)
	else: P.copy_from(_base)
	# the legs walk under whatever the arms are doing
	var mk := move_k
	var s := sin(step_t)
	var c := cos(step_t)
	flip_k = 0.0
	if flip_t != null:
		flip_t += dt
		var fk := sat(flip_t / 0.58)
		flip_k = fk if fk < 1.0 else 0.0
		if fk >= 1.0: flip_t = null
	var free_a: bool = A == null or A.kind == "pose" or A.kind == "cut"
	if air and free_a:
		var up := clampf(vy / 8.0, -1.0, 1.0)
		var rise := maxf(0.0, up)
		var fall := maxf(0.0, -up)
		P.lt += 0.85 * rise + 0.3 * fall + 0.15; P.lk += 1.1 * rise + 0.3 * fall + 0.25
		P.rt -= 0.3 * rise - 0.12 * fall; P.rk += 0.85 * rise + 0.2 * fall + 0.15
		P.spPitch += 0.14 * rise - 0.06 * fall; P.headPitch -= 0.08 * rise
		P.lf += 0.3 + 0.15 * rise - 0.2 * fall; P.rf += 0.22 + 0.1 * rise - 0.18 * fall
		P.free += Vector3(0.12 * fall, 0.22 * rise + 0.1 * fall, 0.1 * rise)
		if flip_k > 0.0:
			var tk := sin(PI * flip_k)
			P.lt += 1.35 * tk; P.rt += 1.45 * tk; P.lk += 1.7 * tk; P.rk += 1.8 * tk; P.spPitch += 0.55 * tk; P.headPitch += 0.35 * tk
			P.free += Vector3(0, -0.35 * tk, 0.3 * tk)
	elif mk > 0.02 and (A == null or A.kind == "pose" or A.kind == "iaiCharge"):
		# batch 26/42/43: the run: smooth curves, the thigh drives through faster than it recovers, the knee folds as the thigh swings forward
		var spr := 1.0 if sprinting else 0.0
		var amp := (0.64 + 0.16 * spr) * minf(1.0, mk)
		var sw := s + 0.12 * sin(2.0 * step_t)
		P.lt += sw * amp; P.rt -= sw * amp
		var cL := cos(step_t + 0.35)
		var fk0 := 0.98 + 0.38 * spr
		P.lk += (_pos(cL) * fk0 + 0.08) * mk; P.rk += (_pos(-cL) * fk0 + 0.08) * mk
		var fa := (0.5 + 0.22 * spr) * minf(1.0, mk)
		P.lf += (_pos(-s) - 0.24 * _pos(s)) * fa; P.rf += (_pos(s) - 0.24 * _pos(-s)) * fa
		P.hipY -= (_sab(c) - 0.1) * (0.05 + 0.025 * spr) * mk; P.hipYaw += s * 0.07 * mk
		P.spYaw -= s * 0.06 * mk; P.spRoll += c * 0.01 * mk; P.spPitch += (0.1 + 0.16 * spr) * mk; P.headPitch -= (0.05 + 0.1 * spr) * mk
		P.spRoll += clampf(-_yaw_rate * 0.035, -0.16, 0.16) * minf(1.0, mk)
		var fkk := 1.0 - ready_k if rng and tpa.left_held else 1.0
		P.free += Vector3(0, _sab(s) * 0.07 * mk * fkk, -s * (0.26 + 0.1 * spr) * mk * fkk)
		if not rng:
			var tw: bool = R.w.get("twinKat", false)
			P.h += Vector3(0, _sab(c) * 0.03 * mk, s * (0.07 if tw else (0.2 if R.weaponL else (0.02 if R.w.get("heavy", false) else 0.06))) * mk)
			if tw: P.free.z += s * (0.19 + 0.1 * spr) * mk
	elif A == null or A.kind == "pose":
		# standing: a slow breath, then a living idle (weight drifts, he looks over the field, a fidget every few seconds)
		var br := sin(sim_t * 1.9)
		P.spPitch += br * 0.016; P.hipY += br * 0.007; P.free.y += br * 0.012
		idle_t += real_dt
		var ik := smoothstep(0.6, 2.2, idle_t) * (1.0 - 0.6 * ready_k)
		var t := idle_t
		if ik > 0.001:
			var ws := sin(t * 0.42)
			var look := sin(t * 0.27) + 0.35 * sin(t * 0.61 + 1.3)
			P.spRoll += ws * 0.035 * ik; P.hipYaw += ws * 0.04 * ik; P.hipY -= absf(ws) * 0.012 * ik
			P.lk += maxf(0.0, ws) * 0.12 * ik; P.rk += maxf(0.0, -ws) * 0.12 * ik; P.lt += maxf(0.0, ws) * 0.05 * ik; P.rt += maxf(0.0, -ws) * 0.05 * ik
			P.spYaw += look * 0.12 * ik; P.headPitch += sin(t * 0.37 + 0.6) * 0.05 * ik
			P.free += Vector3(ws * 0.02 * ik, 0, sin(t * 0.5) * 0.02 * ik)
			var cyc := fmod(t + 3.0, 7.5)
			var f := sin(PI * cyc / 1.4) if cyc < 1.4 else 0.0
			if f > 0.0:
				if int(floor((t + 3.0) / 7.5)) % 2 == 1:
					P.spPitch -= 0.09 * f * ik; P.headPitch -= 0.2 * f * ik; P.free.y += 0.06 * f * ik; P.spRoll += 0.05 * f * ik
				else:
					P.spYaw += 0.38 * f * ik; P.hipYaw += 0.1 * f * ik; P.headPitch += 0.05 * f * ik
	if A != null or mk > 0.02 or air: idle_t = 0.0
	if land_k > 0.0:
		var Lk := land_k
		land_k = maxf(0.0, Lk - dt * 4.5)
		if not air:
			P.hipY -= 0.13 * Lk; P.lt += 0.32 * Lk; P.rt += 0.32 * Lk; P.lk += 0.62 * Lk; P.rk += 0.62 * Lk; P.spPitch += 0.16 * Lk
	if A != null and A.kind == "dodge":
		var env := sin(PI * sat(A.t / A.dur))
		var lz: float = A.dx * sin(yaw) + A.dz * cos(yaw)
		var lx: float = A.dx * cos(yaw) - A.dz * sin(yaw)
		P.spPitch += lz * 0.35 * env; P.spRoll -= lx * 0.3 * env; P.hipY -= 0.16 * env; P.lk += 0.4 * env; P.rk += 0.4 * env
	throws.throw_pose(P)   # the ninja throw: the free hand throws, the chest winds into it
	smooth_body(P, dt)
	var flip := { k = flip_k, kind = flip_kind, yaw = flip_yaw if flip_yaw != null else vyaw } if flip_k > 0.0 else {}
	R.apply(P, Vector3(x, y, z), vyaw, 0.0, flip, not rng, hit_jolt, angle_difference(vyaw, hit_dir), tpa.extras() if rng else {})
	if rng and pilot == null: tpa.post()
	elif rng: pa.post()
	cloth.apply(dt)
	shadow.update()

static func _pos(v: float) -> float: return 0.5 * (v + sqrt(v * v + 0.03))
static func _sab(v: float) -> float: return sqrt(v * v + 0.012)

## batch 26: the legs, hips, spine and head ease toward the pose (~45 ms), the facing eases too; the sword hand is not filtered
func smooth_body(Q: CapPose, dt: float) -> void:
	if dt <= 0.0:
		vyaw = yaw
		return
	var prev: float = yaw if _yaw_prev == null else _yaw_prev
	_yaw_rate = damp(_yaw_rate, angle_difference(prev, yaw) / maxf(1e-3, dt), 10, dt)
	_yaw_prev = yaw
	vyaw = lerp_angle(vyaw, yaw, 1.0 - exp(-dt * 20.0))
	if not _ps_on:
		for k in CapPose.SMOOTH: _ps[k] = Q.get(k)
		_ps_free = Q.free; _ps_on = true
		return
	var k1 := 1.0 - exp(-dt * 22.0)
	for k in CapPose.SMOOTH:
		_ps[k] += (Q.get(k) - _ps[k]) * k1
		Q.set(k, _ps[k])
	if rig.weaponL: _ps_free = Q.free
	else:
		_ps_free = _ps_free.lerp(Q.free, 1.0 - exp(-dt * 18.0)); Q.free = _ps_free

func nearest_foe(r: float):
	var best := [null, r * r]
	for_foes(x, z, r, func(e):
		if not ev(e, "alive", true): return
		var d := Vector2(e.x - x, e.z - z).length_squared()
		if d < best[1]: best[0] = e; best[1] = d)
	return best[0]

# ================================================================= the third-person camera (and first person while aiming)
func cam_eye() -> Vector3:
	var pe := minf(cam_pitch, 0.6)
	var cp := cos(pe)
	var back := 6.6
	var sh := 0.14
	var dx := -sin(cam_yaw) * cp - cos(cam_yaw) * sh
	var dz := -cos(cam_yaw) * cp + sin(cam_yaw) * sh
	var hx := x
	var hz := z
	var hy := y + 2.6
	for t in towers():   # keep the camera out of tower frames: pull it in front of anything solid behind him
		var tx: float = ev(t, "x"); var tz: float = ev(t, "z")
		if absf(tx - hx) > 12.0 or absf(tz - hz) > 12.0: continue
		var top: float = float(ev(t, "y", 0.0)) + tower_top(t) + 1.5
		var k0 := 0.6
		while k0 <= back:
			var px := hx + dx * k0
			var pz := hz + dz * k0
			var py := hy + (3.0 - sin(pe) * 0.8 * k0) * (k0 / back)
			if (px - tx) * (px - tx) + (pz - tz) * (pz - tz) < 2.9 * 2.9 and py < top:
				back = maxf(1.6, k0 - 0.5)
				break
			k0 += 0.3
	var up := 3.0 * minf(1.0, back / 6.6) + 0.4
	var o := Vector3(hx + dx * back, y + up - sin(pe) * back * 0.8, hz + dz * back)
	var gy := ground_y(o.x, o.z) + 0.8
	if o.y < gy: o.y = gy
	return o

func update_camera(real_dt: float) -> void:
	if camera == null: return
	var eye := cam_eye()
	var lt := Vector3(x + sin(cam_yaw) * 5.0, y + 2.2 + sin(cam_pitch) * 5.0, z + cos(cam_yaw) * 5.0)
	if cam_pitch > 0.45:   # looking up past the old limit tilts the view itself, up to straight overhead
		var vk := smoothstep(0.45, 1.05, cam_pitch)
		var vc := cos(cam_pitch)
		lt = lt.lerp(eye + Vector3(sin(cam_yaw) * vc * 12.0, sin(cam_pitch) * 12.0, cos(cam_yaw) * vc * 12.0), vk)
	var fp := smoothstep(0.0, 1.0, arms.aimK) if not arms.is_melee() else 0.0
	if fp > 0.001:   # aiming a ranged weapon: first person, at his eye
		var cp := cos(cam_pitch)
		var fe := Vector3(x + sin(cam_yaw) * 0.3, y + FP_EYE * S(), z + cos(cam_yaw) * 0.3)
		fe.y = maxf(fe.y, ground_y(fe.x, fe.z) + 0.6)
		eye = eye.lerp(fe, fp)
		lt = lt.lerp(fe + Vector3(sin(cam_yaw) * cp * 10.0, sin(cam_pitch) * 10.0, cos(cam_yaw) * cp * 10.0), fp)
	_cam_dip = damp(_cam_dip, -0.26 * land_k * (1.0 - fp), 16, real_dt)
	if _cam_dip < -0.001:
		eye.y += _cam_dip; lt.y += _cam_dip * 0.55
	# batch 43: the eye follows with an exact critically-smoothed lag (no jitter at any frame rate); snaps in first person
	var c := camera.global_position
	if fp > 0.6: c = eye
	else:
		var rate := 16.0 + 120.0 * fp
		var k := exp(-rate * real_dt)
		var d := eye - _eye_prev
		if not _eye_ok or real_dt < 1e-5 or d.length_squared() > 2.25: c = c.lerp(eye, 1.0 - k)
		else:
			var m := (1.0 - k) / (rate * real_dt)
			c = eye + k * (c - _eye_prev) - d * m
	_eye_prev = eye; _eye_ok = true
	camera.global_position = c
	if not c.is_equal_approx(lt): camera.look_at(lt)
	var hide := fp > 0.55
	rig.g.visible = not hide
	arms.view_model(self, hide, real_dt)
	var sprk := 1.0 if sprinting and Vector2(mvx, mvz).length() > 7.0 else 0.0
	var f0 := 71.0 + 6.0 * sprk * (1.0 - arms.aimK)
	var zst = arms.stage() if not arms.is_melee() else {}
	camera.fov = damp(camera.fov, lerpf(f0, float(zst.zoom), arms.aimK) if zst.has("zoom") else f0 - arms.aimK * 16.0 - (pa.aimK * float(pa.A.get("zoom", 14)) if pilot != null and pa.on() else 0.0), 6, real_dt)   # batch 35: the long gun's sights and the scope zoom further
