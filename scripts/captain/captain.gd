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

@warning_ignore("shadowed_global_identifier") const CapMoves := preload("res://scripts/captain/cap_moves.gd")
@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")
@warning_ignore("shadowed_global_identifier") const CapSnd := preload("res://scripts/captain/cap_snd.gd")

const HOP_RANGE := 32.0    # a leap from a tower (or the castle) to a tower
const FOOT_REACH := 6.5    # on foot he must stand next to a tower to get in (its centre; its walls are ~3 m out)
const CAP_SCALE := 1.5
const FP_EYE := 1.62
const CAM_UP := 1.56
const CAP_RESPAWN := 7.0
const CAP_TIER := [null, { name = "Village Captain", armor = 0, hp = 120, dmg = 24 }, { name = "Stockade Captain", armor = 8, hp = 160, dmg = 32 },
	{ name = "Lacquered Samurai", armor = 16, hp = 210, dmg = 42 }, { name = "Castle General", armor = 24, hp = 270, dmg = 54 },
	{ name = "Horned Warlord", armor = 32, hp = 340, dmg = 68 }, { name = "Clockwork Shōgun", armor = 42, hp = 420, dmg = 84 }]
const CAP_STAGE_BASE := [0, 1, 3, 4, 6, 8, 9]
const FEEL := {   # push = the camera knocked that many metres the way the blow goes (Cam.push); bite = s the blade sticks in the first foe it meets
	stick = { stop = 0.035, shake = 0.09, push = 0.025 }, bokken = { stop = 0.05, shake = 0.14, push = 0.04 },
	evo = { stop = 0.05, shake = 0.15, push = 0.045 }, stab = { stop = 0.045, shake = 0.12, push = 0.06 },
	cut = { stop = 0.045, shake = 0.12, push = 0.03 }, crit = { stop = 0.07, shake = 0.12, push = 0.06 }, cutH = { stop = 0.085, shake = 0.32, push = 0.1 },
	axe = { stop = 0.03, bite = 0.05, shake = 0.2, push = 0.07, flash = 1.2, col = [2.2, 1.3, 0.7] }, axeH = { stop = 0.06, bite = 0.07, shake = 0.4, push = 0.13, flash = 2.2, col = [3, 0.9, 0.4] },
	hammer = { stop = 0.055, shake = 0.4, push = 0.14, flash = 2.6, col = [3, 2.3, 1.2] }, slam = { stop = 0.07, shake = 0.6, push = 0.18, flash = 3.6, col = [3.4, 2.4, 1.1] },
	hurt = { push = 0.1 }, parry = { stop = 0.07, shake = 0.22, push = 0.08 }, quake = { shake = 0.55, push = 0.16 }, iai = { push = 0.14 } }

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
var stance_mk := 0.0   # the stance walk, eased (see update_control)
var block_k := 0.0
var move_k := 0.0
var step_t := 0.0
var sprinting := false
var dash_cd := 0.0
var iframe_t := 0.0
var parry_t := 0.0
var hurt_t := 0.0
var down_t := 0.0
var rescue: CapRescue       # what is seen of it: his fall, the village dragging him home (cap_rescue.gd)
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
var buf_dodge := false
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
var it_castle := false      # interact_target found the castle wall nearer than any tower (F: in, R: the keep)
var cap_in := false         # inside the wall through a breach (batch 53)
var _inside := false
var _breach_t := -99.0
## V6.2 Captain.g: his model root (Keep hides him by it)
var g: Node3D:
	get: return rig.g if rig else null
var wind_step := false      # boots maxed (Armory windStep)
var magnet_r := 5.0         # loot pickup reach (Loot reads it)
var look_from_gear := true  # batch 16: his look is his armour's (gear_look); the captain test scene turns it off
var _look_key := ""
var sim_t := 0.0
var real_t := 0.0
var src := CapSrc.new()   # (an Object: Combat.Proj.src is typed)
var cmd = null      # the barracks whose squad he leads (Units.command sets it; V6.2 Captain.cmd)
var stomp_cd := 0.0
var _g_leap := false        # a leap ended this step (GearFX.land: Featherfall)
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
	aim = false, aim_down = false, interact_hit = false, cycle_hit = false, war_hit = false, look = Vector2.ZERO }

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
var trail_l: CapTrail         # the left axe's
var throws: CapThrow   # R: the throwables (cap_throw.gd)
var cloth: CapCloth   # cape, sode, scabbard, banner, tassets on springs (cap_cloth.gd)
var move := CapMove.new(self)   # his body against the world: what stops him, what he stands on (cap_move.gd)
var body := CapBody.new(self)   # his feet, knees, hips and stride (cap_body.gd); the piloted automaton's too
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
	var sp: Node = preload("res://scripts/render/see_past.gd").new(); sp.name = "SeePast"; add_child(sp)   # (what stands before him dissolves)
	art = CapArt.new(self)
	throws = CapThrow.new(self)
	tpa = CapTPA.new(self)
	gunfx = CapGunFx.new(self)
	pa = CapPA.new(self)
	cloth = CapCloth.new(self)
	shadow = CapShadow.new(self)
	block = CapBlock.new(self)
	Bus.on("waveStart", func(_a = null, _b = null, _c = null):
		throws.pouch_fill()
		var Tw := _n("Towers")   # a wrecked automaton is back, a damaged one mended (V6.2 batch 12)
		for t in (Tw.list if Tw else []):
			if t.auto_dead:
				t.auto_dead = false
				if t.cap_unit: t.cap_unit.respawn_t = minf(t.cap_unit.respawn_t, 1.0)
			t.auto_hp = null
		if pilot != null: pilot.hp = pilot.hp_max)
	Bus.on("victory", func(_a = null, _b = null, _c = null): if rescue: rescue.last = false)   # won in the second of his last fall: he rises again (a guest hears of it here too)
	Bus.on("castleShop", func(k = null, _lv = null, _c = null): if k == "racks": throws.pouch += 3)   # the new rack is filled at once
	Bus.on("squadCommand", func(t = null, on = null, _c = null):   # Units.command / end_command: he drives the barracks' automaton while he leads
		if on and t != null: _pilot_for(t)
		elif pilot != null: set_pilot(""))
	_actions()

## the input actions (added at run time so project.godot stays conflict-free)
func _actions() -> void:
	var keys := { cap_forward = KEY_W, cap_back = KEY_S, cap_left = KEY_A, cap_right = KEY_D, cap_sprint = KEY_SHIFT, cap_jump = KEY_SPACE,
		cap_dodge = KEY_V, cap_interact = KEY_F, cap_cycle_arms = KEY_Z, cap_throw = KEY_R, cap_war_call = KEY_B, cap_storm = KEY_C }
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var ev := InputEventKey.new()
			ev.physical_keycode = keys[a]
			InputMap.action_add_event(a, ev)
	if InputMap.action_get_events("cap_interact").size() == 1:   # E is the key that is shown; F, the old one, still does the same
		var e2 := InputEventKey.new(); e2.physical_keycode = KEY_E
		InputMap.action_add_event("cap_interact", e2)
	for a in { cap_attack = MOUSE_BUTTON_LEFT, cap_aim = MOUSE_BUTTON_RIGHT }:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT if a == "cap_attack" else MOUSE_BUTTON_RIGHT
			InputMap.action_add_event(a, mb)

## the rifle he looks down now, for the wheel (KsScope): [key, its own fov, KsScope limits], or [] for any other weapon
func scope_of() -> Array:
	if pilot != null: return ["auto_" + str(pa.A.id), float(opts_().get("fov", 75.0)) - 4.0 - float(pa.A.zoom), KsScope.SIGHTS] if pa.on() and pa.A.has("zoom") else []
	if arms.is_melee(): return []
	var ST: Dictionary = arms.stage()
	return [str(ST.name), float(ST.zoom), KsScope.limits(ST)] if ST.has("zoom") else []
func scope_k() -> float: return pa.aimK if pilot != null else arms.aimK

func _input(e: InputEvent) -> void:   # (before any panel under the hidden mouse can take the wheel)
	if not ctl or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
	var n := KsScope.notches(e)
	if n == 0.0 or scope_k() < 0.5: return
	var z := scope_of()
	if z.size(): KsScope.turn(z[0], n, z[1], z[2])

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mdx += e.relative.x
		_mdy += e.relative.y
	_village_key(e)

# ================================================================= neighbours (shared contracts, with safe fallbacks)
## a test ground can stand its own stubs in for neighbours: Captain.overrides = { Enemies = stub, Towers = stub, World = stub, ... }
var overrides := {}
## the player's settings, read live (mouse sensitivity, invert Y, field of view)
func opts_() -> Dictionary:
	var Sv := _n("Save")
	return Sv.settings() if Sv and Sv.has_method("settings") else {}
func _n(name: String) -> Node: return overrides[name] if overrides.has(name) else get_node_or_null("/root/" + name)

## sound + FX with V6.2's names (Sfx.play / FX.<call> / FX.<pool>.add); quiet when the autoload is absent (bare tests)
func snd(name: String, o: Dictionary = {}) -> void:
	var S := _n("Sfx")
	if S and S.has_method("play"): S.play(name, o)
func toast(t: String) -> void:
	var H := _n("Hud")
	if H and H.has_method("tell"): H.tell(t)   # (his own moves: he is out in the field)
	else: Bus.emit("toast", t)
func note(t: String, col: Variant = "#ffd27a") -> void:
	var H := _n("Hud")
	if H and H.has_method("note"): H.note(t, col)
func fx(m: StringName, args: Array) -> void:
	var F := _n("FX")
	if F and F.has_method(m): F.callv(m, args)
func fxa(pool: StringName, args: Array) -> void:   # FX.add.add / FX.alpha.add / FX.chunks.add / FX.rib.add ...
	var F := _n("FX")
	var P = F.get(pool) if F else null
	if P is Object and P.has_method("add"): P.callv("add", args)
func fx_after(t: float, fn: Callable) -> void:   # FX.after: on the FX clock, or now when there is no FX
	var F := _n("FX")
	if F and F.has_method("after"): F.after(t, fn)
	else: fn.call()
## co-op: what his friend's copy draws of it (KsMateShow)
func tell(what: int, a: Array) -> void:
	if KsNet.co: KsNet.co.show(what, a)
func fx_spend(n: float) -> bool:
	var F := _n("FX")
	return F.spend(n) if F and F.has_method("spend") else true
func fx_k() -> float:
	var F := _n("FX")
	return float(F.k) if F and "k" in F else 1.0
## V6.2 FX.withPri: his own blows always read
func with_pri(fn: Callable) -> void:
	var F := _n("FX")
	if F and "pri" in F: F.pri += 1
	fn.call()
	if F and "pri" in F: F.pri -= 1
func cam_shake(k: float) -> void:
	var K := _n("Cam")
	if K and K.has_method("shake"): K.shake(k)
func cam_shake_at(k: float, px: float, pz: float) -> void:
	var K := _n("Cam")
	if K and "camera" in K and K.get("camera") == null: return
	if K and K.has_method("shake_at"): K.shake_at(k, px, pz)
	elif K and K.has_method("shake"): K.shake(k * 0.5)
func ground_splash(px: float, pz: float, r: float) -> bool:   # V6.2 Ground.splash: true when the spot is wet (water took the hit)
	var G := _n("Ground")
	return bool(G.splash(px, pz, r)) if G and G.has_method("splash") else false
func world_wet(px: float, pz: float) -> float:
	var W := _n("World")
	if W and W.has_method("wet_k"): return float(W.wet_k(px, pz))
	return 0.0
func world_built() -> bool:
	var W := _n("World")
	return W != null and W.get("built_ok") == true
## V6.2 woodFoe: lanterns, umbrellas and scrap kites sound like wood
func wood_foe(e) -> bool:
	if e == null or ev(e, "boss", false): return false
	return str(ev(ev(e, "def"), "model", "")) in ["lantern", "umbrella", "scrapkite"]
func foe_sz(e) -> String: return "BOSS" if ev(e, "boss", false) else str(ev(ev(e, "def"), "size", "M"))
func cut_snd(e, o: Dictionary = {}) -> void:   # V6.2 Sfx.play('cutHit', {...size, plate, wood})
	var d := { possessed = true, x = e.x, z = e.z, size = foe_sz(e), plate = int(ev(e, "plates", 0)) > 0, wood = wood_foe(e) }
	d.merge(o, true); snd("cutHit", d)

func ground_y(px: float, pz: float) -> float:
	var W := _n("World")
	if W:
		if W.has_method("ground_y"): return W.ground_y(px, pz)   # land, the water's surface or a bridge's deck (V6.2 World.groundY)
		if W.has_method("height"): return W.height(px, pz)
	return 0.0
## where his own feet find the ground there: river beds, decks, pads, boulders
func floor_at(px: float, pz: float) -> float: return move.floor_at(px, pz, y)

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
	_measure(tier_, stage_)
	rig = CapRig.new()
	if _look_key != "": rig.load_look(stage, arms.weapon_id(), "looks", _look_key)
	else: rig.load_look(stage, arms.weapon_id())
	parent.add_child(rig.root)
	trail = CapTrail.new()
	parent.add_child(trail)
	trail_l = CapTrail.new(); parent.add_child(trail_l)
	art.wave_mesh = CapWaves.new()
	parent.add_child(art.wave_mesh)
	tip_line = CapTipLine.new(); parent.add_child(tip_line)
	tip_line_l = CapTipLine.new(); parent.add_child(tip_line_l)
	speed_lines = CapTipLine.new(); parent.add_child(speed_lines)
	speed_lines.form = -1; speed_lines.life = 0.26; speed_lines.w = 0.02; speed_lines.power = 0.6; speed_lines.peel = 0.0
	rocks = CapRocks.new(self); parent.add_child(rocks)
	refresh_stats()
	hp = hp_max; will_t = 0.0; war_t = 0.0; throws.pouch_fill()   # rested: nothing of the last battle's waits or empty pouch
	x = at.x; z = at.z; y = ground_y(x, z); yaw = 0.0; vy = 0.0; air = false; mode = "idle"; act = null; combo_n = 0
	_ps_on = false
	pose(0.0, 0.0)

## his castle tier, the look his gear gives him and his blade
func _measure(tier_ := 0, stage_ := -1) -> void:
	var Ca := _n("Castle")
	tier = clampi(tier_ if tier_ > 0 else (int(Ca.level) if Ca else 1), 1, 6)
	kills = 0
	stage = stage_ if stage_ > 0 else look_stage()
	_look_key = gear_look()
	sync_blade()

## the title: nobody sees him, but the menus over it show his numbers and his picture. Everything spawn sets but his body
func stay_home() -> void:
	despawn()
	_measure()
	refresh_stats()
	hp = hp_max; mode = "idle"

func despawn() -> void:
	if rescue: rescue.clear()
	if pilot != null: set_pilot("")
	if rig and rig.root: rig.root.queue_free()
	if trail: trail.queue_free()
	if trail_l: trail_l.queue_free()
	for n_ in [tip_line, tip_line_l, speed_lines, rocks]:
		if n_ and is_instance_valid(n_): n_.queue_free()
	tip_line = null; tip_line_l = null; speed_lines = null; rocks = null
	if block: block.release_all()
	if throws and throws.held and is_instance_valid(throws.held): throws.held.queue_free()
	if throws: throws.held = null
	if art:
		art.storm.clear(); art.catch_axes(true); art.clear_waves(); art.clear_slashes(); art.fis.clear()
		if art.wave_mesh: art.wave_mesh.queue_free(); art.wave_mesh = null
		if art.jets: art.jets.queue_free(); art.jets = null
	if arms.vm: arms.vm.queue_free(); arms.vm = null
	if gunfx: gunfx.clear()
	if shadow: shadow._hide()
	rig = null; trail = null; trail_l = null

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
	hp_max = (float(T.hp) + pw.call("hp") + 20.0 * cs.call("flag_n", "capHp") + LS.hp * lv1 + 12.0 * cs.call("boon", "edge") + 30.0 * cs.call("boon", "e_blade")) * (1.0 + pw.call("hpPct") / 100.0) * (1.0 + 0.1 * mark_n(3))
	armor = float(T.armor) + pw.call("armor") + 10.0 * forge + LS.armor * lv1
	var rank: float = float(Me.rank_dmg()) if Me and Me.has_method("rank_dmg") else 1.0
	var bmul: float = float(Ca.mul("blade")) if Ca and Ca.has_method("mul") else 1.0
	dmg_base = float(T.dmg) * (1.0 + LS.dmg * lv1) * pow(CAP_MARK_DMG, lv() / CAP_MARK) * (1.0 + pw.call("dmg") / 100.0) * (1.0 + 0.2 * forge) * rank * bmul * (1.0 + 0.15 * cs.call("charm", "blade")) \
		* (1.0 + 0.12 * cs.call("boon", "edge")) * (1.0 + 0.25 * cs.call("boon", "e_blade"))
	speed = 10.0 * (1.0 + pw.call("speed") / 100.0 + 0.04 * minf(5.0, mark_n(0)))
	wind_step = pw.call("windStep") > 0.0
	magnet_r = 5.0 + pw.call("magnet") + 2.0 * cs.call("flag_n", "magnet")
	hop_range = HOP_RANGE + pw.call("leap") + 4.0 * cs.call("flag_n", "leap")
	reach = 2.4 + pw.call("reach") + 0.2 * minf(5.0, mark_n(2))
	if hp > 0.0 and old_max > 0.0: hp = minf(hp_max, hp + maxf(0.0, hp_max - old_max))
	if sync_blade() and rig != null and pilot == null and arms.main == "blade" and arms.stage_idx("blade") == 0: rig.set_weapon(arms.weapon_id())
	if rebuild and rig != null and pilot == null:
		var lk := gear_look()
		if lk != "" and (rebuild is String and rebuild == "force" or lk != _look_key):
			_look_key = lk
			var vis: bool = rig.g.visible
			rig.load_look(stage, arms.weapon_id(), "looks", lk)
			if _root: _root.add_child(rig.root)
			rig.g.visible = vis
			_ps_on = false
			var Gm := _n("Game")
			if Gm and Gm.get("warm"): Gm.warm.captain()   # the looks one step on from this one, before he buys them

## the castle rose a level mid-battle: his base tier, a fresh look floor, full health
func on_castle_up() -> void:
	var Ca := _n("Castle")
	if Ca: tier = clampi(int(Ca.level), 1, 6)
	kills = 0
	stage = maxi(stage, look_stage())
	refresh_stats("force")
	hp = hp_max
	if rig and mode != "tower":
		fx(&"glow", [x, y + 2.0, z, 5, [3, 2.4, 1], 0.5]); fx(&"ring", [x, y + 0.2, z, 3, [3, 2.4, 1], 0.6])

# ---------------------------------------------------------------- his level (V6.2 batch 7/14/37: SAVE.capXp, earned by his own cuts)
const CAP_LV_STEP := { dmg = 0.03, hp = 5.0, armor = 0.5 }
const CAP_XP := { XS = 1, S = 2, M = 3, L = 5, XL = 8, XXL = 12 }
const CAP_LV_MAX := 999
## Dec 22: +3% of the base is little by level 100, so every 10th level is a landmark: all his damage x1.05 and one of these in turn
const CAP_MARK := 10
const CAP_MARK_DMG := 1.05
const CAP_MARKS := [{ name = "Quick Feet", ico = "g_boots", desc = "+4% running speed" }, { name = "Deep Pouch", ico = "a_multi", desc = "+2 throwables a wave" },
	{ name = "Long Arm", ico = "b_blade", desc = "+0.2 m reach" }, { name = "Iron Body", ico = "m_heart", desc = "+10% health" }]
## what level L adds to his damage, in %, landmarks included
static func lv_dmg_pct(L: int) -> int: return roundi(((1.0 + CAP_LV_STEP.dmg * (L - 1)) * pow(CAP_MARK_DMG, L / CAP_MARK) - 1.0) * 100.0)
## the landmark at level L (a multiple of 10)
static func mark_at(L: int) -> Dictionary: return CAP_MARKS[(L / CAP_MARK - 1) % CAP_MARKS.size()]
## how many times he has landmark i (0-3)
func mark_n(i: int) -> int: return (lv() / CAP_MARK + CAP_MARKS.size() - 1 - i) / CAP_MARKS.size()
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

## the weapon in his hand follows his sword gear (Armory.sword_look: staff, plain sword, katanas). True when it changed
func sync_blade() -> bool:
	var Ar := _n("Armory")
	if not look_from_gear or Ar == null or not Ar.has_method("sword_look"): return false
	var t: int = Ar.sword_look()
	if t == arms.blade_tier: return false
	arms.blade_tier = t
	return true

## batch 16: in a battle his look is his gear's, slot by slot: "t3" (every slot at tier 3) or "t<armour>-<helmet>-<boots>-<banner>" (CapRig
## puts it together from assets/models/looks). "" = no Armory or look_from_gear off: the stage looks.
func gear_look() -> String:
	var Ar := _n("Armory")
	if not look_from_gear or Ar == null or not Ar.has_method("shown_tier"): return ""
	return CapRig.look_id([Ar.shown_tier("armor"), Ar.shown_tier("helmet"), Ar.shown_tier("boots"), Ar.shown_tier("banner")])

func armor_mul() -> float: return 100.0 / (100.0 + armor + (CMD_ARMOR if cmd != null else 0.0)) * (0.5 if cmd != null else 1.0)
func S() -> float: return float(pilot.rig.meta.get("S", 2.0)) if pilot != null else CAP_SCALE
## leading a squad he hits as hard as its barracks (V6.2 dmgMul, without senjin)
func dmg_mul() -> float:
	if cmd == null: return 1.0
	var tm: float = float(cmd.call("dmg_mul")) if cmd is Object and cmd.has_method("dmg_mul") else 1.0
	var ds: float = float(ev(cmd, "dmgScale", ev(cmd, "dmg_scale", 1.0)))
	return CMD_DMG * tm / maxf(0.01, ds) * auto_power()
## a machine is worth climbing into at any point of the game: it grows with his best weapon line as his own weapons do, and its barracks' upgrades
## add to that (before, V6.2's fixed numbers: by weapon level 40 his sword did fifteen times what the finest automaton did, and a barracks'
## upgrades did nothing at all for the ones with blades). Never less than the barracks' own rate gives.
const AUTO_BUILT := 0.8     # what the barracks' rate (1.1 an upgrade) adds: x (1 + 0.8 ln rate)
func auto_power() -> float:
	if pilot == null: return 1.0
	var r: float = pa.rk()
	return maxf(r, arms.best_mul() * (1.0 + AUTO_BUILT * maxf(0.0, log(r)))) * float(AUTO_K.get(pilot.arms, 1.0))
const AUTO_K := { spear = 1.5, odachi = 1.3, nodachi = 1.3, rocket = 1.4, bow = 1.3, shuriken = 1.2, minigun = 1.4, rail = 1.25, spirit = 1.5, fire = 1.25, storm = 1.5 }   # tests/arms_power.gd -- --autos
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
		var hp0 = ev(bt, "auto_hp", null) if bt != null else null
		pilot = { id = id, grade = grade, style = R.meta.get("style", ""), arms = arms, A = A, st = st, rig = R, saved = saved, t = bt, hp_max = hm, hp = minf(hm, float(hp0)) if hp0 != null else hm }
		rig = R
		pa.reset()
		saved.g.visible = true   # (Units hid his own body while no automaton rig existed; the saved rig is hidden by its root)
		act = null; combo_n = 0; _ps_on = false; body.reset()
		if trail: trail.clear(); trail_l.clear()
	elif pilot != null:
		var P: Dictionary = pilot
		pilot = null
		if P.t != null and P.t is Object and "auto_hp" in P.t: P.t.auto_hp = P.hp
		P.rig.root.queue_free()
		rig = P.saved
		if self.arms.weapon_id() != rig.weapon_id: rig.set_weapon(self.arms.weapon_id())   # another weapon came to hand while he drove
		pa.reset()
		rig.root.visible = true; rig.g.visible = true
		act = null; _ps_on = false; body.reset()
		if trail: trail.clear(); trail_l.clear()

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
		if "auto_dead" in t: t.auto_dead = true
		if "auto_hp" in t: t.auto_hp = null
		Bus.emit("autoWrecked", t)
	fx(&"explosion", [x, y + 2.0, z, 4, "blast"])
	fx(&"sparks", [x, y + 3.0, z, 30, 10, [4, 2.2, 0.8], 0.9, 0.14, 1.2])
	fxa(&"chunks", [x, y + 3.0, z, 3, 6, 2, 0.4, [0.3, 0.1, 0.08], 2, 14]); fxa(&"chunks", [x, y + 3.0, z, -3, 6, -2, 0.4, [0.25, 0.24, 0.24], 2, 14])
	fx(&"smoke", [x, y + 2.0, z, 12, 2.4, [0.25, 0.23, 0.22], 0.6, 2.2, 1.6])
	cam_shake(0.7); snd("boomBig", { x = x, z = z }); snd("capDown", { x = x, z = z })
	var Pz := _n("Possess")
	if Pz and Pz.get("active") != null and Pz.get("active") == cmd and Pz.has_method("exit"): Pz.exit("foot")
	set_pilot("")
	var u = ev(t, "cap_unit", null) if t != null else null
	if u is Object and u.has_method("die") and not ev(u, "dead", false): u.die()
	iframe_t = maxf(iframe_t, 1.5); vy = 7.0; air = true
	toast("Automaton destroyed · back next wave")

## Enemies.update calls this when a foe he flung comes down (V6.2 Captain.flungLand)
func flung_land(e) -> void: art.flung_land(e)

## the automaton's footfall: a thud and a puff of dust under the foot that lands
func pilot_step() -> void:
	var sd := 0.35 if cos(step_t + 0.7) > 0.0 else -0.35
	body.thud()
	var fx_ := x + sin(yaw + PI / 2.0) * sd
	var fz_ := z + cos(yaw + PI / 2.0) * sd
	fx(&"ring", [fx_, ground_y(fx_, fz_) + 0.1, fz_, 1.3, [0.7, 0.62, 0.52], 0.3])
	snd("slam", { x = fx_, z = fz_, soft = true })
	cam_shake(0.04)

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
		if e is Object:
			e.flinch = 1.0
			if not ev(e, "boss", false) and foe_sz(e) != "XXL": e.stagger_t = maxf(e.stagger_t, 0.8)
		if not ev(e, "alive", true): on_cut(e))
	if hit[0]:
		snd("capHitAuto", { possessed = true, x = cx, z = cz }); _game(&"hit_stop", [0.05]); cam_shake(0.3); view_kick(-0.6, 0.0, 0.0, 1.5)
		var Pz := _n("Possess")
		if Pz and Pz.has_method("hit_marker"): Pz.hit_marker()
		fx(&"sparks", [cx, y + 2.2, cz, 14, 8, [4, 2.6, 1.2], 0.4, 0.08])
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
	if w.get("kind", "") == "axe": return CapAxe.guard()
	return C.hmGuard if w.get("heavy", false) else C.guard
func carry_pose() -> CapPose:
	var w := rig.w
	var C := CapMoves.CP
	if w.get("pole", false): return C.pCarry
	if rig.weaponL: return C.kkCarry if w.get("twinKat", false) else C.axCarry
	return C.hmCarry if w.get("heavy", false) else C.carry

const CAP_HURT := { hard = 0.07, heavy = 0.22, low = 0.35, beat = 0.3 }   # batch 52: a blow's weight by its share of his health
var hurt_sev := 0
var heavy_t := -9.0
var will_t := 0.0
var war_t := 0.0
var beat_t := 0.0
var perfect_t := 0.0
var tip_line: CapTipLine     # batch 36: the katana tip's white line (and the left katana's)
var tip_line_l: CapTipLine
var speed_lines: CapTipLine  # the dash's lines of speed
var rocks: CapRocks          # batch 46: the hammer's rock spikes and ground cracks
var block: CapBlock   # foes pinned on him strike in telegraphed blows (V6.2 Captain.block / updateBlock)
var blow = null   # batch 47: the blow in progress (FX.ram_death reads it when it kills): {src, dx, dz, pw, cut}
func set_blow(s_, dx: float, dz: float, pw := 1.0, cut = null) -> void: blow = { src = s_, dx = dx, dz = dz, pw = pw, cut = cut }

func _pw(k: String) -> float:
	var Ar := _n("Armory")
	return float(Ar.power(k)) if Ar and Ar.has_method("power") else 0.0
func _reduce_flash() -> bool:
	var Sv := _n("Save")
	return bool(Sv.settings().get("reduceFlash", false)) if Sv and Sv.has_method("settings") else false
func _hurt_flash(v: float) -> void:   # V6.2 R.uni.uHurt
	var F := _n("FX")
	var L = F.get("look") if F else null
	if L is Object and "hurt" in L: L.hurt = maxf(float(L.hurt), v)
func _game(m: StringName, args: Array) -> void:   # Game.hitStop / slowMo
	var G := _n("Game")
	if G and G.has_method(m): G.callv(m, args)
## the view's own kick (a gun's recoil, a heavy blow): degrees up / left / roll and of FOV. A spring brings it back; it never moves
## his aim (aim_point reads the view without it). Follows the camera-shake setting, off with reduced motion
const KICK_W := 21.0   # peaks 1 / W s after the kick, all but gone by 0.3 s
var _vk := Vector4.ZERO
var _vkv := Vector4.ZERO
var _vk_fov := 0.0          # the FOV kick inside camera.fov now
var aim_dir := Vector3.ZERO   # where the view points without the kick
func view_kick(up: float, left: float, roll: float, fov_: float) -> void:
	if not ctl: return
	var K := _n("Cam")
	var k: float = clampf(float(K.get("shake_setting")) if K and K.get("shake_setting") != null else 1.0, 0.0, 1.5)
	var Sv := _n("Save")
	if Sv and Sv.has_method("settings") and str(Sv.settings().get("reduceFlash", "")) == "motion": k = 0.0
	_vkv += Vector4(up, left, roll, fov_) * (k * KICK_W * 2.718)
	if _vkv.length() > 420.0: _vkv = _vkv.normalized() * 420.0

func _view_kick_step(real_dt: float) -> void:
	aim_dir = -camera.global_basis.z
	if _vk == Vector4.ZERO and _vkv == Vector4.ZERO: return
	var h := minf(real_dt, 0.1)
	var q := _vkv + _vk * KICK_W
	var ex := exp(-KICK_W * h)
	_vk = (_vk + q * h) * ex
	_vkv = (_vkv - q * (KICK_W * h)) * ex
	if _vk.length_squared() < 1e-6 and _vkv.length_squared() < 1e-3: _vk = Vector4.ZERO; _vkv = Vector4.ZERO
	var z := deg_to_rad(clampf(camera.fov / 71.0, KsScope.slow(0.2, camera.fov), 1.0))   # through a scope the same kick would throw the view off the field
	camera.rotate_object_local(Vector3.RIGHT, _vk.x * z)
	camera.rotate_object_local(Vector3.UP, _vk.y * z)
	camera.rotate_object_local(Vector3.BACK, _vk.z * z)
	_vk_fov = _vk.w * z / deg_to_rad(1.0)
	camera.fov += _vk_fov

func cam_push(dx: float, dy: float, dz: float, a: float) -> void:
	var K := _n("Cam")
	if K and K.has_method("push"): K.push(dx, dy, dz, a)

func hurt(d: float, from = null) -> void:
	if not alive() or mode == "tower" or mode == "leap" or mode == "keep" or iframe_t > 0.0:
		return
	var Dv := _n("DevMode")
	if Dv and Dv.get("on") and (Dv.get("opts") is Dictionary) and Dv.opts.get("god", false): return   # batch 49
	if pilot != null:   # batch 12: blows land on the automaton, not on the captain inside
		pilot.hp -= d * armor_mul() * 0.85
		last_hurt_t = sim_t; combat_t = sim_t
		if hurt_t <= 0.0:
			hurt_t = 0.3
			if ctl: _hurt_flash(0.08 if _reduce_flash() else 0.18)
			fx(&"sparks", [x, y + 3.0, z, 8, 5, [3, 2, 1], 0.4, 0.08])
			snd("plateBreak", { x = x, z = z, possessed = true })
		if pilot.hp <= 0.0: wreck_auto()
		return
	var m := armor_mul() * ((0.2 if _pw("ironGuard") > 0.0 else 0.35) if guard else 1.0)
	if act != null and (act.kind == "hamCharge" or act.kind == "whirl"): m *= 0.6   # batch 46: winding up / whirling, he shrugs off part
	var GF := _n("GearFX")
	if GF: m *= GF.hurt(self, d, from)   # batch 15: gear abilities (thorns, retort blast, aegis...)
	if m <= 0.0: last_hurt_t = sim_t; combat_t = sim_t; return
	hp -= d * m
	if from is Foe:
		var Ba := _n("Battle")
		if Ba: Ba.hurt_by("captain", from, d * m)
	if ctl and from != null and ev(from, "x") != null and d * m > hp_max * 0.01:
		cam_push(x - float(from.x), 0.12, z - float(from.z), FEEL.hurt.push * clampf(d * m / (hp_max * 0.08), 0.35, 1.6))   # batch 46
	# batch 12: armour maxed: near death, 3 s untouchable (once a minute; Last Bastion: 35 s, back to 40%)
	if hp < hp_max * 0.25 and _pw("lastStand") > 0.0 and sim_t >= will_t:
		var bas := _pw("bastion") > 0.0
		will_t = sim_t + (35.0 if bas else 60.0); hp = maxf(hp, hp_max * (0.4 if bas else 0.12)); iframe_t = 3.0
		fx(&"glow", [x, y + 1.5, z, 6, [4, 3.2, 1.2], 0.5]); fx(&"ring", [x, y + 0.3, z, 4, [4, 3, 1], 0.6, 1.4])
		snd("godMode", { x = x, z = z }); toast("Iron Will · 3 s untouchable")
	last_hurt_t = sim_t; combat_t = sim_t
	if from != null:
		hit_dir = atan2(float(ev(from, "x", x)) - x, float(ev(from, "z", z)) - z)
		hit_jolt = 1.0
	if not guard and _pw("unbreakable") <= 0.0 and d * m > hp_max * 0.015 and (act == null or act.kind == "pose"):
		act = { kind = "pose", pose = CapMoves.CP.hurt, t = 0.0, dur = 0.28, inT = 0.05 }
	# batch 52: the blow's weight is its share of his health (a hard blow when he is low counts as heavy); a heavier one always sounds
	var share := d * m / maxf(1.0, hp_max)
	var sev := 2 if share >= CAP_HURT.heavy or (share >= CAP_HURT.hard and hp < hp_max * CAP_HURT.low) else (1 if share >= CAP_HURT.hard else 0)
	if hurt_t <= 0.0 or sev > hurt_sev:
		hurt_t = 0.25; hurt_sev = sev
		if ctl:
			_hurt_flash((0.15 if _reduce_flash() else 0.35) * [1.0, 1.5, 2.3][sev])
			if sev:
				cam_shake(0.75 if sev == 2 else 0.3)
				if sev == 2:
					var S := _n("Sfx")
					if S and S.has_method("duck"): S.duck(1.4, 0.4)
					heavy_t = sim_t
		snd("capHurt", { x = x, z = z, armor = armor, possessed = ctl, sev = sev })
		fx(&"sparks", [x, y + 1.6, z, 4 + sev * 4, 4 + sev * 2, [3, 2.6, 2], 0.3, 0.06])
	Bus.emit("captainHurt", d * m, from)
	if hp <= 0.0:
		knock_out()

## B (Armory warCall): every soldier on the field rushes to him for a while (Units.royal follows him)
func war_call() -> void:
	var left := war_t - sim_t
	if left > 0.0: snd("deny"); toast("War Call ready in %d s" % ceili(left)); return
	var any := false
	for t in towers():
		var st_ = ev(t, "st")
		if ev(t, "form", null) and st_ != null and str(ev(st_, "kind", "")) == "units": any = true; break
	if not any: snd("deny"); toast("No soldiers on the field yet"); return
	var rk := _pw("ranks") > 0.0
	war_t = sim_t + (45.0 if rk else 75.0)
	var U := _n("Units")
	if U and "royal" in U: U.royal = { x = x, z = z, t = 22.0 if rk else 15.0, mul = 2.5 if _pw("warGod") > 0.0 else 1.5, r = 12.0, follow = true }
	fx(&"ring", [x, y + 0.3, z, 8, [3.4, 2.6, 0.9], 0.8, 1.4]); fx(&"glow", [x, y + 2.0, z, 6, [3.4, 2.6, 0.9], 0.5])
	snd("standCall"); snd("rally", { possessed = true })   # batch 50: the war call is drums, not the horn
	note("[b]War Call[/b] · every soldier rushes to you")

func knock_out() -> void:
	var Pz := _n("Possess")
	if cmd != null and Pz and Pz.get("active") == cmd and Pz.has_method("exit"): Pz.exit("foot")   # batch 8: the automaton sheds its pilot
	# batch 31: hearts per map: every fall costs one; the last gone, the map starts over
	var B := _n("Battle")
	var Bt := _n("Bot")
	var counts: bool = B and B.get("active") and not B.get("attract") and not (Bt and Bt.get("on")) and str(B.get("state")) != "victory" and str(B.get("state")) != "defeat"
	var watched := ctl and counts   # someone sees him fall
	var hearts_here := counts and (KsNet.rival == null or KsNet.rival is KsBossRun or KsNet.rival is KsTrial)
	var left := 3
	if counts:
		var h0: int = int(B.hearts)
		B.lose_heart()
		left = maxi(0, h0 - 1) if KsNet.mirror() else int(B.hearts)   # (the host counts, and tells a guest a moment later)
		if not hearts_here:   # (Rival Castles: a fall costs time, not hearts)
			snd("heartSting"); toast("Down! Back on your feet soon")
		else:
			var H := _n("Hud")
			var V = H.get("vitals") if H else null
			if V is Object and V.has_method("heart_lost"): V.heart_lost()
			if left <= 0:
				if not watched: snd("defeatSting")   # batch 45: the battle is lost
				toast("Your last heart is gone · " + str(B.last_heart_words()))
			else:
				if not watched: snd("heartSting")
				toast("A heart is lost · LAST HEART" if left == 1 else "A heart is lost · %d left" % left)
	hp = 0.0; mode = "down"; down_t = CAP_RESPAWN; act = null; order = null
	if block: block.release_all()
	if rescue == null: rescue = CapRescue.new(self); add_child(rescue)
	rescue.begin(watched, hearts_here, left)
	Bus.emit("captainDown")

func respawn() -> void:
	mode = "idle"; hp = hp_max
	_ps_on = false; iframe_t = maxf(iframe_t, 1.0)   # (a moment to find his feet)
	var Ca := _n("Castle")
	var seen: bool = rescue != null and rescue.on
	if rescue: rescue.stop(true)
	var at := out_spot(0.0) if Ca and _battle_on() else Vector2(0, 5.2)   # before the gate (V6.2 put him inside the wall, and he was thrown out a frame later)
	x = at.x; z = at.y
	y = floor_at(x, z); yaw = 0.0; vyaw = 0.0; vy = 0.0; air = false; move._p_t = -1.0
	if ctl: cam_yaw = 0.0; cam_pitch = -0.25; _eye_ok = false
	if rig: rig.g.visible = true
	if not seen: fx(&"ring", [x, y + 0.2, z, 3, [3, 2.4, 1], 0.6]); fx(&"glow", [x, y + 2.0, z, 4, [3, 2.4, 1], 0.3])
	Bus.emit("captainUp")

# ================================================================= control
func take_control(cam: Camera3D = null) -> void:
	if not alive(): return
	if mode == "tower": leave_tower(true); return
	if not ctl and (_inside_wall() or in_castle()) and _battle_on() and (mode == "idle" or mode == "move") and pop_out(): return   # batch 42: out beside the wall
	var K := _n("Cam")
	camera = cam if cam else (camera if camera else (K.camera if K and K.camera else get_viewport().get_camera_3d()))
	if K and "mode" in K: K.mode = "external"   # the captain drives the view (V6.2 Cam.mode = 'external')
	ctl = true; chase = false; order = null
	if mode == "move": mode = "idle"
	mvx = 0.0; mvz = 0.0
	cam_yaw = yaw; cam_pitch = -0.25; _eye_ok = false
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	snd("possessIn", { soft = true })
	Bus.emit("captainControl", true)

func release_control(_to_map := true) -> void:
	if not ctl: return
	ctl = false
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if arms.vm: arms.vm.visible = false
	var K := _n("Cam")   # in a battle the view stays where it is until someone takes it (there is no map view to fall back to)
	if K and "mode" in K: K.mode = "external" if _battle_on() and not (_n("Battle").get("state") in ["victory", "defeat", "breach"]) else "strategic"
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
	inp.interact_hit = Input.is_action_just_pressed("cap_interact") and Engine.get_process_frames() != _e_used
	inp.cycle_hit = Input.is_action_just_pressed("cap_cycle_arms")
	inp.throw_hit = Input.is_action_just_pressed("cap_throw")
	inp.war_hit = Input.is_action_just_pressed("cap_war_call")
	inp.storm_hit = Input.is_action_just_pressed("cap_storm")
	inp.look = Vector2(_mdx, _mdy)
	_mdx = 0.0; _mdy = 0.0

## out of the castle menu: E, Q, F or Esc (Esc through UI, which asks esc_village first). With a tower picked there, E goes to it.
var _e_used := -1   # the frame an E press was already spent in: the same press must not also climb into the tower outside
func _village_key(ev_: InputEvent) -> void:
	if not player_input or ctl or not (ev_ is InputEventKey) or not ev_.pressed or ev_.echo or not in_castle(): return
	if not (ev_.physical_keycode in [KEY_E, KEY_F, KEY_Q]): return
	var U := _n("UI")
	if U and (U.mode != "none" or U.choice_open): return
	var H := _n("Hud")
	var s = H.get("sel") if H else null
	_e_used = Engine.get_process_frames()
	if ev_.physical_keycode != KEY_Q and s is Object and s.get("form"): request_tower(s, { player = true })
	else: pop_out()
	get_viewport().set_input_as_handled()

func esc_village() -> bool: return not ctl and in_castle() and pop_out()

## a test or bot drives him: press(name) for one frame, or set inp fields directly
func press(name: String) -> void: inp[name] = true
func _clear_hits() -> void:
	for k in ["jump_hit", "dodge_hit", "atk_down", "aim_down", "interact_hit", "cycle_hit", "throw_hit", "storm_hit"]: inp[k] = false
	inp.look = Vector2.ZERO

# ================================================================= per frame
func _process(delta: float) -> void:
	if rig == null:
		return
	var real_dt := delta / maxf(Engine.time_scale, 1e-3)
	var Gm := _n("Game")
	if Gm and Gm.get("up_hold"): return   # time stands still while a tower rebuilds itself
	if KsNet.co: KsNet.co.mine = true
	step(delta, real_dt)
	if _hushed: inp.atk = true   # (the button is still down: only this step did not see it)
	if KsNet.co: KsNet.co.mine = false

## while the view is away at a tower or the castle (Cam.view_off) he doesn't shoot: the trigger counts as let go, and a spear drawn back is
## lowered, not thrown. Aiming goes on, so the sights are where they were; if the button is still down when the view is back, he fires again
var view_off := false
var _hushed := false
func _hush() -> void:
	var K := _n("Cam")
	view_off = K != null and K.has_method("view_off") and K.view_off()
	_hushed = false
	if not view_off or not ctl or (arms.is_melee() if pilot == null else not pa.on()): return
	_hushed = inp.atk
	inp.atk = false; inp.atk_down = false
	arms.tap_t = -9.0; arms.sp_press = false; arms.sp_ready = false; arms.throw_buf = 0.0; arms.stab_buf = 0.0

## the close-up of a tower or a foe is k of the way there: his hands and gun hang on the camera and would come along, so they sink out of view
## and his body stands there again (an automaton gets its head back). Runs after his own update_camera, and in a pause
var fp_on := false   # the last step looked through his eyes, or down the automaton's sights
func view_away(k: float) -> void:
	if not fp_on or not ctl or rig == null: return
	var far := k > 0.4
	if pilot != null:
		if rig.bi.has("neck"): rig.skel.set_bone_pose_scale(rig.bi.neck, Vector3.ONE * (1.0 if far else 0.001))
		return
	rig.g.visible = far
	if arms.vm:
		arms.vm.visible = arms.vm.W != null and k < 0.3
		arms.vm.position = arms.vm.home + Vector3.DOWN * smoothstep(0.0, 0.3, k) * 1.1

## One frame (dt = game time, real_dt = wall time). Public so headless tests can step him at a fixed rate.
var staged := Callable()
func step(dt: float, real_dt: float) -> void:
	sim_t += dt; real_t += real_dt
	_see_past(real_dt)   # (before anything returns: up in a tower or in the castle, what had dissolved comes back)
	_read_input()
	_hush()
	fp_on = false
	if hurt_t > 0.0: hurt_t -= dt
	else: hurt_sev = 0
	# batch 52: low on health, on foot and in control, his heart pounds (faster the lower he is)
	if ctl and pilot == null and alive() and mode != "tower" and _battle_on() and hp < hp_max * CAP_HURT.beat and real_dt > 0.0:
		beat_t -= real_dt
		if beat_t <= 0.0:
			beat_t = 0.55 + 0.5 * clampf(hp / (hp_max * CAP_HURT.beat), 0.0, 1.0); snd("capBeat", { possessed = true })
	else: beat_t = 0.0
	art.storm.watch(dt)
	if mode == "down":
		if art.jets: art.jets.clear()   # (he may fall in mid-swing)
		down_t -= dt
		if down_t <= 0.0 and not rescue.last: respawn()   # (the last heart: he stays where he fell)
		else: rescue.step(dt, real_dt)
		_clear_hits()
		return
	if staged.is_valid():   # a scene has him (KsTriumph)
		if art.jets: art.jets.clear()
		staged.call(dt); _clear_hits(); return
	if rescue: rescue.after(dt)
	art.step_slashes(dt)   # (it flies on though he hops into a tower)
	if mode == "tower":
		var t = in_tower
		x = ev(t, "x", x); z = ev(t, "z", z); y = ev(t, "y", y)
		var Pz := _n("Possess")   # (in a tower he aims, Possess reads the keys: E there hops on or out)
		if ctl and inp.interact_hit and not (Pz and Pz.get("active")): leave_tower(true)
		_clear_hits()
		return
	if mode == "leap":
		_g_leap = true
		update_leap(real_dt, dt)
		if ctl: update_camera(real_dt)
		_clear_hits()
		return
	var GF := _n("GearFX")   # batch 15: gear abilities (Featherfall on landing, then the per-step ones)
	if GF:
		if _g_leap: _g_leap = false; GF.land(self)
		GF.update(self, dt)
	if mode == "keep":   # manning the keep's weapon (Keep drives the view; he waits hidden)
		_clear_hits()
		return
	if chase and inp.move != Vector2.ZERO: take_control()   # running to a far tower by himself: any step of yours takes him back
	if not ctl: update_ai(real_dt, dt)
	# he heals fast at home, slowly after 4 s without a blow; armour with regeneration heals everywhere
	hp = minf(hp_max, hp + (_pw("regen") + (hp_max * 0.06 if in_village() else hp_max * 0.01 if sim_t - last_hurt_t > 4.0 else 0.0)) * dt)
	dash_cd -= dt * (1.0 if pilot != null else (2.0 if wind_step else 1.0) * (1.4 if _pw("quickStep") > 0.0 else 1.0))   # Wind Step, Quick Step
	if stomp_cd > 0.0: stomp_cd -= dt
	if parry_t > 0.0: parry_t -= dt
	if iframe_t > 0.0: iframe_t -= dt
	if perfect_t > 0.0: perfect_t -= dt
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0 and act == null: combo_n = 0
	if ctl: update_control(real_dt, dt)
	if mode == "tower" or mode == "keep" or in_castle():   # E took him inside in this very step: his body and his camera are done here
		_clear_hits(); return
	physics(real_dt, dt)
	block.update(dt)
	update_act(dt)
	art.update(real_dt, dt)
	move.settle(dt)   # a cut's step or a dash has moved him since: it stops at what stands there in this same frame
	throws.update(dt)
	gunfx.update(dt, real_dt)
	pose(real_dt, dt)
	if trail: trail.update(sim_t); trail_l.update(sim_t)
	art.ham_burn(dt, _cam_pos())
	art.storm.show(dt)
	if tip_line: tip_line.update(sim_t); tip_line_l.update(sim_t); speed_lines.update(sim_t)
	if rocks: rocks.update(dt)
	if ctl or chase: update_camera(real_dt)
	if ctl: CapSnd.watch(self)
	if ctl or chase or mode == "leap":   # V6.2 Sfx.listener: on foot the ears are his
		var Sx := _n("Sfx")
		if Sx and Sx.has_method("set_listener"): Sx.set_listener(Vector3(x, y, z), Vector3(-cos(cam_yaw), 0, sin(cam_yaw)))   # the camera looks along (sin, cos)
	_clear_hits()

func update_control(real_dt: float, dt: float) -> void:
	var So := opts_()
	var sens := 0.0022 * float(So.get("sens", 1.0)) * (maxf(KsScope.slow(0.2, camera.fov), camera.fov / 60.0) if camera and maxf(arms.aimK, scope_k()) > 0.3 and camera.fov < 50 else 1.0)
	cam_yaw -= inp.look.x * sens
	cam_pitch = clampf(cam_pitch - inp.look.y * sens * (-1.0 if So.get("invertY") else 1.0), -1.0, CAM_UP)
	if dt <= 0.0: return
	var mx: float = inp.move.x
	var mz: float = inp.move.y
	var l := Vector2(mx, mz).length()
	var fx := sin(cam_yaw)
	var fz := cos(cam_yaw)
	if inp.get("storm_hit", false): art.storm.call_it()
	var A = act
	if A != null and A.kind == "storm": art.storm.steer(dt, mx, mz, fx, fz); return
	var busy: bool = A != null and not (A.kind == "pose" or A.kind == "iaiCharge" or (A.kind == "cut" and A.t >= A.M.strikeEnd))
	var rng := not arms.is_melee()
	var a_ := art.art()   # 'hammer', 'axe' or ''
	guard = inp.aim and not busy and not rng and a_ != "axe" and cmd == null   # leading a squad, RMB rallies it instead (Units)
	if inp.aim_down and not rng and a_ != "axe": parry_t = 0.22; combat_t = sim_t
	if a_ == "axe" and inp.aim_down: art.throw_axes()   # the axes don't block: they fly
	if inp.get("war_hit", false) and _pw("warCall") > 0.0: war_call()
	if cmd != null and inp.aim_down and not (pilot != null and pa.on()):   # barracks command: RMB rallies the squad
		fx(&"ring", [x, y + 0.2, z, 3, [2.6, 1.8, 0.8], 0.4]); snd("rally", { possessed = true })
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
	# the stance walk (0.8) eases in and out: V6.2 switched it the frame guardK crossed 0.6, a 2 m/s kick in the stride
	stance_mk = damp(stance_mk, 1.0 if stance and not sprint else 0.0, 8.0, dt)
	sprinting = sprint and free and l > 0.0
	var tv := Vector2.ZERO
	var mk_t := 0.0
	if l > 0.0 and free:
		var vx := (fx * mz + fz * mx) / l
		var vz := (fz * mz - fx * mx) / l
		var k := 0.45 if guard else (CapArt.AXE.whirl.walk if whirl else (CapArt.HAM.walk if A != null and A.kind == "hamCharge" else (0.3 if charging else ((1.72 if wind_step and pilot == null else 1.5) * (1.35 if float(get_meta("surge_t", 0.0)) > sim_t and pilot == null else 1.0) if sprint else lerpf(1.0, 0.8, stance_mk)))))
		if sprint and wind_step and pilot == null and randf() < dt * 30.0:   # Wind Step: the air streams off him
			fxa(&"add", [x - vx * 0.6, y + 0.3 + randf() * 1.2, z - vz * 0.6, -vx * 2.0, 0.5, -vz * 2.0, 0.35, 0.25, 0.05, [1.6, 2.4, 2.6], 0.6])
		var od := cmd != null and float(_n("Possess").get("od_t")) > 0.0   # leading a squad in its overdrive: faster; the automaton is a little slower
		var sp := speed * k * wade_mul() * (1.3 if od else 1.0) * (0.95 if pilot != null else 1.0)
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
	if pilot != null and not air and tvl > 1.0 and _n("World").get("fell"): _n("World").fell.lean(x, z, move.rad(), tv / tvl, mvl, dt)   # its weight against a trunk
	var spd := Vector2(mvx, mvz).length()
	if spd > 0.4:
		var st0 := step_t
		step_t += dt * ((6.5 + spd * 0.42) * 0.8 * sqrt(2.3 / S()) if pilot != null else 6.5 + spd * 0.55)   # the bigger the automaton, the slower it strides
		if pilot != null and floori(st0 / PI + 0.22) != floori(step_t / PI + 0.22): pilot_step()   # as the foot lands (CapBody)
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
			jump_buf = null; vy = 9.5 if pilot != null else 8.0; air = true; hop2 = false
			if pilot != null: snd("jump", { soft = false })
			else: snd("capJump", { possessed = true })
			if pilot != null: fx(&"smoke", [x, y + 0.2, z, 6, 1.2, [0.6, 0.56, 0.5], 0.5, 1.4, 1.2])
		elif not hop2 and (pilot != null or _pw("tenguHop") > 0.0):   # batch 19: Tengu Hop, a second jump in mid-air
			jump_buf = null; hop2 = true; vy = 7.5; flip_t = 0.0
			if pilot != null: snd("jump", { soft = true })
			else: snd("capJump", { possessed = true, gainK = 1.15 })
			fx(&"ring", [x, y + 0.1, z, 1.6, [2.4, 2.4, 2.2], 0.25, 1]); fx(&"sparks", [x, y + 0.2, z, 10, 3, [2.6, 2.6, 2.4], 0.3, 0.06])
			var kW: bool = inp.move.y > 0
			var kS: bool = inp.move.y < 0
			var kA: bool = inp.move.x > 0
			var kD: bool = inp.move.x < 0
			flip_kind = "back" if kS and not kW else (("left" if kA else "right") if kA != kD and not kW and not kS else "front")
			flip_yaw = null if flip_kind == "front" else cam_yaw
	# LMB: cut, chain, or plunge from the air; held from rest it readies an iai draw
	if inp.atk_down and not rng and a_ == "axe" and not art.fly_ax.is_empty(): art.fly_buf = sim_t   # batch 46: his hands are empty: the cut waits for the axes
	elif inp.atk_down and not rng:
		var B = act
		if air and y - ground_y(x, z) > 0.6 and (B == null or B.kind == "pose"): start_plunge()
		elif B == null or B.kind == "pose": start_cut(true, cam_yaw)
		elif B.kind == "cut" and B.t > B.M.a * 0.4: buf = true
		elif B.kind == "cut" and B.t > 0.06: cut_buf_t = sim_t
		elif B.kind == "dodge": buf_dodge = true   # a cut clicked during the dodge comes out of it
		elif B.kind == "hamKick": buf = true
	if buf_dodge and (act == null or act.kind != "dodge"):
		buf_dodge = false
		if act == null and not rng and not air: start_cut(true, cam_yaw)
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
	if inp.get("throw_hit", false) and pilot == null and not air and interact_target() == null and it_castle and r_keep():
		leap_castle(null, true); inp.throw_hit = false   # batch 24: R at the castle wall: straight into the keep's weapon
	if inp.get("throw_hit", false):
		if pilot != null and pa.on(): pa.special()   # R with a ranged automaton: its weapon's special
		elif pilot != null:   # R while piloting: the Iron Stomp, a leaping ground-pound (cooldown)
			var B = act
			if stomp_cd > 0.0: snd("deny", {}); toast("Iron Stomp ready in %d s" % ceili(stomp_cd))
			elif B == null or B.kind == "pose" or (B.kind == "cut" and B.t >= B.M.strikeEnd): stomp_cd = 6.0; start_pilot_move(pilot.st.stomp, cam_yaw)
		else: throws.throw_it()
	if inp.interact_hit: interact()

const R_FIGHT := 9.0
## at the castle wall R mans the keep, unless foes are upon him and he has something to throw: then it throws, as everywhere else
## (a throw in the thick of it used to pull him out of the fight and up to the cannon). The prompt asks here too.
func r_keep() -> bool:
	if not _castle_ok("keep_ready"): return false
	var E := _n("Enemies")
	return throws.pouch < 1 or E == null or E.in_radius(x, z, R_FIGHT).is_empty()

## what E does where he stands: {kind: "build" (pl), "tower" (t), "castle", "out" (leading a squad: step out), ""}. The prompt under
## the crosshair reads it too, so it always tells the truth.
func interact_what() -> Dictionary:
	var G := _n("Game")
	var t = interact_target()
	var pl = G.near_plot() if G and G.has_method("near_plot") else null
	if pl != null and (t == null or Vector2(ev(t, "x") - x, ev(t, "z") - z).length() > Vector2(pl.x - x, pl.z - z).length()): return { kind = "build", pl = pl }
	if t != null: return { kind = "tower", t = t }
	if it_castle: return { kind = "castle" }
	return { kind = "out" if cmd != null else "" }

func interact() -> void:
	var w := interact_what()
	match w.kind:
		"build": _n("Game").offer_build(w.pl)
		"tower": start_leap(w.t, true)
		"castle": leap_castle(null, false)
		"out": _n("Possess").exit("foot")
		_: snd("deny", {})

## how near a tower's centre he must be to get in: on foot (alone or leading a squad) next to it, from another tower a leap
func foot_reach() -> float: return FOOT_REACH + (0.6 if pilot != null else 0.0)   # (the automaton's bulk keeps it further out)
func enter_reach() -> float: return hop_range if (mode == "tower" and in_tower != null) or in_castle() else foot_reach()

## the tower he faces or stands beside, within r (0: near enough to get in; the upgrade and repair keys reach further)
func interact_target(r_ := 0.0):
	var reach_ := r_ if r_ > 0.0 else foot_reach()
	var best = null
	var bs := 1e9
	var fx := sin(cam_yaw)
	var fz := cos(cam_yaw)
	for t in towers():
		if not ev(t, "form", true) or (cmd != null and t == cmd): continue   # leading a barracks: F looks past it to the next tower
		var dx: float = ev(t, "x") - x
		var dz: float = ev(t, "z") - z
		var d := Vector2(dx, dz).length()
		if d > reach_: continue
		var facing := (dx * fx + dz * fz) / maxf(d, 0.01)
		if facing < 0.5 and d > 7.5: continue
		var s := d - facing * 3.0 - (facing * 20.0 if d > 7.5 else 0.0)
		if s < bs: bs = s; best = t
	# the castle is entered like a tower: walk up to the wall and press F (R: the keep's weapon)
	it_castle = false
	var Ca := _n("Castle")
	if Ca and _battle_on():
		var r := Vector2(x, z).length()
		var wr0: float = Ca.wall_r()
		if r < wr0 + 6.0 and -x * fx - z * fz > 0.6 * r: it_castle = true; return null   # near the wall and looking at it: the castle, whatever stands behind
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
	if M.get("turn"): snd("chargeStart", { possessed = true })
	CapSnd.swing(self, true)
	if M.get("turn"): pa.vent(3)
	else: fx(&"ring", [x, y + 0.2, z, 3, [3, 2, 1], 0.35])

func start_cut(player: bool, aim_yaw = null, fin := false, torn := false) -> void:   # torn: out of the hammer's vault (CapHam)
	var set_ := move_set()
	if combo_t <= 0.0 and (act == null or act.kind != "cut"): combo_n = 0
	# the axes' own chains (CapAxe); batch 47/48: the twin katanas write each cut on the spot
	var axes: bool = set_ == CapMoves.MOVES.axe or set_ == CapMoves.MOVES.twin
	var dual: bool = rig.weaponL != null and not axes
	var flurry: bool = set_ == CapMoves.MOVES.katana and not dual
	var r := cut_reach()
	var tgt = pick_target(aim_yaw if aim_yaw != null else yaw, 1.3 if player else 3.2, r + 4.5)
	var idx: int
	var M: Dictionary
	var low_t := false
	if tgt != null and not ev(tgt, "boss", false):
		low_t = float(ev(ev(tgt, "def"), "center", 0.6)) * float(ev(tgt, "scale", 1.0)) < 0.75
	if axes:
		idx = combo_n
		M = CapAxe.next(idx == 0, idx, rig.weaponL != null, player and idx == 0 and sprinting and not air)
		combo_n = 0 if M.has("end") else idx + 1
		if player and M.has("heave"): snd("capHeave", { possessed = true, x = x, z = z, gainK = 0.55 * float(M.heave) })
		if player and M.has("end"): view_kick(0.5, 0.0, 0.0, -2.0)   # the view draws in as he leaps
	elif dual:
		idx = 0 if fin else combo_n
		M = CapDual.twin_next(idx == 0 and not fin, low_t, fin, set_)
		combo_n = 0 if fin else idx + 1
	elif flurry:
		idx = 0 if fin else combo_n
		var low := false
		if tgt != null and not ev(tgt, "boss", false):
			low = float(ev(ev(tgt, "def"), "center", 0.6)) * float(ev(tgt, "scale", 1.0)) < 0.75
		M = set_[3] if fin else CapMoves.flurry_next(idx == 0, low)
		combo_n = 0 if fin else idx + 1
	else:
		idx = combo_n % (3 if set_ == CapMoves.MOVES.hammer else set_.size())
		M = CapHam.next(idx, torn) if set_ == CapMoves.MOVES.hammer else set_[idx]
		combo_n = idx + 1
		if player and M.has("heave"): snd("capHeave", { possessed = true, x = x, z = z, gainK = 0.55 * float(M.heave) })
	if tgt != null: yaw = ang_approach(aim_yaw if aim_yaw != null else yaw, atan2(tgt.x - x, tgt.z - z), 1.4 if player else 3.2)
	elif aim_yaw != null: yaw = aim_yaw
	var stp: float = M.step * 0.45
	if tgt != null:
		var dd := Vector2(tgt.x - x, tgt.z - z).length() - float(ev(ev(tgt, "def"), "rad", 1.0)) * float(ev(tgt, "scale", 1.0)) * 0.55 - r * 0.72
		stp = clampf(dd, 0.0, M.step * 1.8)
	_start.copy_from(P)
	var bonus := 2.2 if art.riposte_t > 0.0 else (1.6 if perfect_t > 0.0 else 0.0)
	if player and pilot == null and bonus > 0.0: snd("capRiposte", { possessed = true })
	art.riposte_t = 0.0; perfect_t = 0.0
	act = { kind = "cut", M = M, idx = idx, last = M.has("end") if axes else fin if flurry or dual else (false if set_ == CapMoves.MOVES.hammer else idx == set_.size() - 1), t = 0.0, hits = {}, first = true, player = player,
		tgt = tgt, step = stp, quaked = false, fresh = player and idx == 0 and not fin and M.get("id", "") != "hrip", sfx = false, flN = (idx + 1) if (flurry or dual) and not fin else 0, echoed = false, bonus = bonus }
	buf = false; combat_t = sim_t
	var GF := _n("GearFX")
	if player and GF: GF.swing(self, float(aim_yaw) if aim_yaw != null else yaw)   # batch 15: Shockcut
	if player and pilot == null: _fire_wave()
	Bus.emit("captainCut", M.get("id", ""), idx)

## batch 12/24: the gear's Fire Wave: every 2nd swing sets the foes near him on fire (Twin Waves = wider, Dragon's Breath = hotter)
var _fw_t := -9.0
var _fw_n := 0
func _fire_wave() -> void:
	if _pw("fireWave") <= 0.0 or sim_t - _fw_t <= 0.25: return
	_fw_n += 1
	if _fw_n % 2: return
	_fw_t = sim_t
	fx_after(0.12, func():
		var src_ = strike_src()
		var twin := _pw("twinWave") > 0.0
		var hot := _pw("dragonBreath") > 0.0
		var r := 7.0 if twin else 5.2
		var dps := dmg_base * (0.95 if hot else 0.65)
		var dur := 4.0 if hot else 3.0
		var n := [0]
		var Cb := _n("Combat")
		for_foes(x, z, r, func(e):
			if n[0] >= 10 or not ev(e, "alive", true) or ev(e, "kite", false): return
			n[0] += 1
			if Cb and Cb.has_method("burn"): Cb.burn(e, dps, dur, src_)
			var h: float = float(ev(e.def, "center", 0.8)) * float(ev(e, "scale", 1.0))
			fx(&"fire", [e.x, float(ev(e, "y", 0.0)) + h * 0.5, e.z, 3, 0.55 + 0.25 * float(ev(e, "scale", 1.0)), 0.45]))
		if n[0]: snd("fireball", { x = x, z = z, possessed = true }))

func start_iai() -> void:
	_start.copy_from(P)
	act = { kind = "iaiCharge", t = 0.0, charge = 0.0, ready = false, player = true }
	combo_n = 0; buf = false
	snd("capIaiHold", { possessed = true })

func release_iai(A: Dictionary) -> void:
	var ch: float = A.charge
	if ctl: yaw = cam_yaw
	if ctl and pilot == null and cmd == null and ch >= 0.25: arms.swing_slash(self, yaw, ch)   # batch 20: the flying slash rides the charged dash
	_start.copy_from(P)
	var SP := CapMoves.SPECIAL
	var M: Dictionary = SP.poleDash if rig.w.get("pole", false) else (SP.kkDash if rig.w.get("twinKat", false) and rig.weaponL else SP.iai)
	act = { kind = "iaiDash", M = M, t = 0.0, dur = 0.11, dist = 2.6 + 5.2 * ch + reach_extra(), ch = ch, last = 0.0, victims = {}, player = ctl, popped = false, hits = {} }
	iframe_t = 0.4
	snd("capIaiGo", { possessed = true, x = x, z = z, gainK = 0.7 + 0.3 * ch })
	view_kick(0.0, 0.0, 0.0, 2.0 + 5.0 * ch)
	fx(&"ring", [x, y + 0.15, z, 2.4, [3, 2.6, 2], 0.3])

func start_plunge() -> void:
	_start.copy_from(P)
	act = { kind = "plunge", t = 0.0, player = ctl, y0 = y - ground_y(x, z) }
	vy = minf(vy, -20.0)
	snd("capPlunge", { possessed = true, x = x, z = z })

func plunge_land() -> void:
	var a_ := art.art()
	if a_ != "":
		art.art_land(act, a_); return
	_start.copy_from(P)
	quake(act, { r = 3.6, dmg = 2.6 }, 0.6)
	act = { kind = "seq", M = CapMoves.SPECIAL.plungeLand, t = 0.0, player = act.get("player", true) }

func start_dodge(dx: float, dz: float) -> void:
	_start.copy_from(P)
	if pilot != null:   # the automaton doesn't sidestep: it charges, shoulder first
		yaw = atan2(dx, dz)
		act = { kind = "dodge", t = 0.0, dur = 0.42, dx = dx, dz = dz, dist = 8.0, last = 0.0, ram = true, victims = {} }
		iframe_t = 0.3; dash_cd = 1.2; buf = false
		snd("dash", { possessed = true }); snd("whoosh", { possessed = true, heavy = true, x = x, z = z })
		fx(&"steam", [x, y + 3.0, z, 3])
		return
	act = { kind = "dodge", t = 0.0, dur = 0.3, dx = dx, dz = dz, dist = 5.4, last = 0.0 }
	iframe_t = 0.26; dash_cd = 0.5; buf = false

	snd("capDodge", { possessed = true, x = x, z = z })
	var GF := _n("GearFX")
	if GF: GF.dodge(self, x, z)   # batch 15: Thunder Dash

## the finisher's (and the plunge's) shockwave: a ring of force where he lands
func quake(A, Q: Dictionary, off: float) -> void:
	var fx_ := sin(yaw)
	var fz_ := cos(yaw)
	var cx := x + fx_ * off
	var cz := z + fz_ * off
	var gy := ground_y(cx, cz)
	var dmg: float = dmg_base * float(Q.dmg) * dmg_mul() * (arms.own_edge(self) if A != null and A.get("player", false) else 1.0)   # Dec 22: his own quakes grow with the weapon
	var qr: float = float(Q.r)
	var axe_: bool = A != null and A.has("M") and A.M.has("crack")
	var Cb := _n("Combat")
	for_foes(cx, cz, qr + 2.0, func(e):
		if ev(e, "kite", false) or not ev(e, "alive", true) or (axe_ and A.hits.has(e)): return   # (the axe itself has had them)
		var d := Vector2(e.x - cx, e.z - cz).length()
		if d > qr + float(ev(ev(e, "def"), "rad", 1.0)) * 0.5: return
		var l := d if d > 0.0 else 1.0
		cap_dmg(e, dmg * (1.0 - 0.4 * sat(d / qr)), "blast", strike_src(), { fxDir = Vector2((e.x - cx) / l, (e.z - cz) / l) })
		if Cb and Cb.has_method("knock"): Cb.knock(e, 2.6)
		var sz := foe_sz(e)
		if e is Object:
			if sz != "BOSS" and sz != "XL" and sz != "XXL": e.stagger_t = maxf(e.stagger_t, 0.45)
			e.flinch = 1.0
		if not ev(e, "alive", true): on_cut(e))
	if pilot != null and A != null and A.get("player", false): pa.landed(cx, gy, cz, qr)
	elif axe_: fx(&"ring", [cx, gy + 0.15, cz, qr * 0.5, [1.1, 0.85, 0.5], 0.24, 0.8])   # small and gone at once: the axe in the ground is the picture
	else:
		fx(&"ring", [cx, gy + 0.15, cz, qr, [3, 2.4, 1.4], 0.45, 1.6])
		fx(&"ring", [cx, gy + 0.2, cz, qr * 0.55, [3.4, 3, 2.4], 0.28])
	var wet := ground_splash(cx, cz, 1.4)
	if not wet and not (pilot != null and A != null and A.get("player", false)):
		for i in 14:
			var a := i / 14.0 * TAU
			fxa(&"alpha", [cx + cos(a) * qr * 0.45, gy + 0.3, cz + sin(a) * qr * 0.45, cos(a) * 5.0, 1.2, sin(a) * 5.0, 0.9, 0.6, 2.2, [0.62, 0.56, 0.48], 0.45, null, -0.3, 2.5, 0.0, randf() * 6.0, 0.4])
		for i in 8:
			fxa(&"chunks", [cx + (randf() - 0.5) * 2.0, gy + 0.2, cz + (randf() - 0.5) * 2.0, (randf() - 0.5) * 6.0, 5.0 + randf() * 4.0, (randf() - 0.5) * 6.0, 0.1 + randf() * 0.15, [0.4, 0.33, 0.25], 1.2, 10])
		if world_built(): fxa(&"ink_flat", [cx, gy + 0.06, cz, 0, 0, 0, 1.6, qr * 0.5, qr * 0.8, [0.03, 0.022, 0.04], 0.35, [0.03, 0.022, 0.04], 0, 0, 0, randf() * TAU, 0, 0])
	var pl: bool = A != null and A.get("player", false)
	snd("quake", { x = cx, z = cz, possessed = pl, gainK = 0.7 if pl else 1.0 })   # the deep end; the captain's slam carries the crack
	if pl:
		snd("capSlam1", { x = cx, z = cz, possessed = true })
		view_kick(-1.3, 0.0, 0.0, 2.5)
		cam_shake(FEEL.quake.shake)
		if ctl: cam_push(0, -1, 0, FEEL.quake.push)
		_game(&"slow_mo", [0.26, 0.35])

## the iai lands: every ram the draw passed through is cut at once
func iai_pop(A: Dictionary) -> void:
	A.popped = true
	var s_ = strike_src()
	var dmg: float = dmg_base * (2.6 + 3.4 * A.ch) * dmg_mul() * (arms.own_edge(self) if A.get("player", false) else 1.0)   # Dec 22: the dash grows with the weapon
	var dx := sin(yaw)
	var dz := cos(yaw)
	var n := 0
	var Cb := _n("Combat")
	for e in A.victims.keys():
		if not ev(e, "alive", true): continue
		n += 1
		set_blow(s_, dx * 1.5, dz * 1.5, 1.0, { x = 0.35 * dz, y = 1.0, z = -0.35 * dx })
		cap_dmg(e, dmg, "melee", s_, { shred = 2.0, crit = 1.0 + 0.5 * A.ch, fxDir = Vector2(dx, dz) }); blow = null
		if Cb and Cb.has_method("knock"): Cb.knock(e, 1.2)
		if e is Object:
			e.flinch = 1.0; e.flinch_dir = 1.0
			if not ev(e, "boss", false): e.stagger_t = maxf(e.stagger_t, 0.3 + 0.4 * A.ch)
		var ey: float = e.y + float(ev(ev(e, "def"), "center", 0.6)) * float(ev(e, "scale", 1.0))
		var r: float = float(ev(ev(e, "def"), "rad", 1.0)) * float(ev(e, "scale", 1.0)) + 0.6
		# a long white cut through the body, tilted like the draw
		fxa(&"rib", [[e.x - dz * r, ey + 0.35, e.z + dx * r, e.x, ey, e.z, e.x + dz * r, ey - 0.35, e.z - dx * r], 0.055, [2.8, 2.6, 2.3], 0.2, 2])
		fx(&"ink_splat", [e.x, ey, e.z, -dz, dx, clampf(0.8 + r * 0.4, 0.8, 2.6)])
		if not ev(e, "alive", true): on_cut(e)
	if n: snd("capIaiCut", { possessed = true, x = x, z = z })
	if A.get("player", false) and n:
		_game(&"hit_stop", [0.1]); _game(&"slow_mo", [0.4, 0.3]); cam_shake(0.3 + minf(0.3, n * 0.06))
		if ctl: cam_push(dx, 0, dz, FEEL.iai.push); view_kick(0.0, 0.7, 0.9, 2.5)
		_foot_hit()

func _foot_hit(head := false, kill := false) -> void:
	var H := _n("Hud")
	var FH = H.get("foot") if H else null
	if FH is Object and FH.has_method("hit"): FH.hit(head, kill)

## one of his shots or throwables met a foe (Combat.hit_enemy): the hit marker, and its end when it dies of it is heard there too
func shot_hit(e, head: bool) -> void:
	_foot_hit(head, not ev(e, "alive", true))
	var H := _n("Hud")
	if H and e is Foe: H.cap_struck(e)

## the automaton's own blow while he leads its barracks without its rig: everything in a wide arc in front takes the hit
func automaton_strike(A: Dictionary) -> void:
	var M: Dictionary = A.M
	var style := "acapSword"
	var Pz := _n("Possess")
	var u = KsU.g(Pz, &"captain_unit") if Pz else null
	if u != null:
		var UT: Dictionary = KsData.table("unit_types")
		var AA: Dictionary = KsData.table("auto_arms")
		var ut = UT.get(str(ev(u, "type", "")), {})
		var ua = AA.get(str(ut.get("arms", "")), null) if ut is Dictionary else null
		style = { spear = "acapSpear", club = "acapClub" }.get(str(ua.get("look", "")), "acapSword") if ua is Dictionary else str(ev(u, "type", "acapSword"))
	var rch := 5.6 if style == "acapSpear" else (4.4 if style == "acapClub" else 4.8)
	var arc := 1.35 if M.get("wide") else (0.45 if style == "acapSpear" else 0.95)
	var fx_ := sin(yaw)
	var fz_ := cos(yaw)
	var dmg: float = dmg_base * float(M.get("dmg", 1.0)) * dmg_mul() * 1.15
	var hit := [0]
	var Cb := _n("Combat")
	for_foes(x, z, rch + 3.0, func(e):
		if not ev(e, "alive", true) or A.hits.has(e): return
		var dx: float = e.x - x
		var dz: float = e.z - z
		var hl := maxf(1e-6, Vector2(dx, dz).length())
		if hl - float(ev(ev(e, "def"), "rad", 1.0)) * float(ev(e, "scale", 1.0)) * 0.6 > rch: return
		if (dx * fx_ + dz * fz_) / hl < cos(arc): return
		A.hits[e] = true; hit[0] += 1
		cap_dmg(e, dmg, "melee", strike_src(), { shred = 1.8, fxDir = Vector2(fx_, fz_) })
		if Cb and Cb.has_method("knock"): Cb.knock(e, 3.2 if style == "acapClub" else 1.6)
		if e is Object:
			e.flinch = 1.0
			var sz := foe_sz(e)
			if sz != "BOSS" and sz != "XL" and sz != "XXL": e.stagger_t = maxf(e.stagger_t, 0.35)
		if not ev(e, "alive", true): on_cut(e))
	var tx := x + fx_ * rch * 0.7
	var tz := z + fz_ * rch * 0.7
	fx(&"ring", [tx, ground_y(tx, tz) + 0.2, tz, rch * 0.55, [3.2, 2.4, 1.2], 0.3])
	if hit[0]:
		snd("capHitAuto", { possessed = true, x = tx, z = tz, big = bool(M.get("heavy", 0)) })
		view_kick(-0.5, 0.0, 0.0, 1.2)
		_game(&"hit_stop", [0.08 if M.get("heavy") else 0.05]); cam_shake(0.35 if M.get("heavy") else 0.18)
		if Pz and Pz.get("active") and Pz.has_method("hit_marker"): Pz.hit_marker()

func update_act(dt: float) -> void:
	var A = act
	if A == null or dt <= 0.0: return
	var t_prev: float = A.t
	var adv := dt
	if A.get("bite", 0.0) > 0.0:   # the axe is stuck in what it bit: for a moment only his weight moves
		var held := minf(dt, A.bite); A.bite -= held; adv -= held * 0.92
	A.t += adv * (spd_mul() if A.kind == "cut" else 1.0)
	var fx := sin(yaw)
	var fz := cos(yaw)
	_from = Vector3(x, y, z)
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
				if M.has("soft"): yaw += float(M.turn) * (CapMoves.e_io((a1 - M.hitT0) / (M.hitT1 - M.hitT0)) - CapMoves.e_io((a0 - M.hitT0) / (M.hitT1 - M.hitT0)))   # the weight gathers speed
				else: yaw += float(M.turn) * (a1 - a0) / (M.hitT1 - M.hitT0)
				if pilot != null:
					if randf() < 0.5: pa.vent(1)
				else: vyaw = yaw
				fx = sin(yaw); fz = cos(yaw)
			if A.t <= M.strikeEnd + 0.02:
				var k0 := CapMoves.e_io(sat(t_prev / M.strikeEnd))
				var k1 := CapMoves.e_io(sat(A.t / M.strikeEnd))
				var d: float = (k1 - k0) * A.step
				if M.id == "hammer" and M.get("turn", 0.0):   # the gyre carries him the way he set out, not the way he faces as he spins
					if not A.has("way"): A.way = yaw
					fx = sin(A.way); fz = cos(A.way)
				x += fx * d; z += fz * d
			if A.tgt != null and ev(A.tgt, "alive", true) and A.t < M.hitT0:
				yaw = ang_approach(yaw, atan2(A.tgt.x - x, A.tgt.z - z), dt * 6.0)
			if not A.sfx and A.t >= M.hitT0 - CapSnd.SWING_LEAD and not (A.fresh and ctl and inp.atk and A.t < M.a * 0.95):   # (held: it may become the draw)
				A.sfx = true
				if A.player: CapSnd.swing(self, bool(M.get("heavy", 0)))
				if A.player and pilot != null and M.get("heavy", 0) and not M.get("turn", 0.0): pa.vent(2)
				if not A.player: snd("whoosh", { x = x, z = z, heavy = bool(M.get("heavy", 0)) })
			if A.t > M.hitT0 - 0.005 and t_prev < M.hitT1:
				sweep(A, maxf(t_prev, M.hitT0 - 0.005), minf(A.t, M.hitT1))
			if cmd != null and pilot == null and not A.get("autoHit", false) and A.t >= M.hitT0: A.autoHit = true; automaton_strike(A)
			if A.t > (M.hitT0 - 0.02 if M.has("soft") else M.a * 0.5) and t_prev < (M.hitT1 + 0.05 if M.has("soft") else M.strikeEnd + 0.05):
				trail_samples(A, t_prev, A.t)
			if not A.echoed and A.t >= M.hitT1 + 0.03: art.echo(A)   # the katana's white slashes fly out
			if M.get("hopUp") and not A.get("hopped", false) and A.t >= M.a * 0.6 and not air:
				A.hopped = true; vy = float(M.hopUp); air = true
			if M.get("slam") and not A.quaked and A.t >= M.hitT1:
				A.quaked = true; art.ham_slam(0, 2.0)
			if M.get("quake") and not A.quaked:
				var qa: int = int(M.quake.at)
				if A.t >= M.segT[qa] + M.segs[qa].d:
					A.quaked = true
					quake(A, M.quake, 1.9)
					if M.has("crack"): art.axe_buried(M)
			if M.get("kick") and A.t >= M.strikeEnd and not air:
				art.start_kick(A); return
			var chain_at: float = M.strikeEnd + M.r * (0.3 if M.id == "axe" else 0.6) if A.last else M.strikeEnd
			if buf and A.t >= chain_at:
				if not A.echoed and A.has("tipP"): art.echo(A)   # (the next click cuts this one short: until Jan 1 its slashes never flew)
				start_cut(A.player, cam_yaw if ctl else null); return
			if A.flN >= CapMoves.FLURRY.minFin and not buf and A.t >= M.strikeEnd + CapMoves.FLURRY.grace:
				start_cut(A.player, cam_yaw if ctl else null, true); return
			if A.t >= M.dur:
				act = null; combo_t = 0.32
				if A.last: combo_n = 0
		"iaiCharge":
			A.charge = sat(A.t / 0.7)
			# a gathering glow at the scabbard mouth
			var hx := x + cos(yaw) * 0.2 * S() + fx * 0.2
			var hz := z - sin(yaw) * 0.2 * S() + fz * 0.2
			var c0: Color = trail.col if trail else Color(1, 0.97, 0.9)
			var ck: float = 0.15 + A.charge * 0.3
			fx(&"imm_add", [hx, y + 1.35, hz, 0.25 + A.charge * 0.5, [c0.r * ck, c0.g * ck, c0.b * ck], 0.4 + A.charge * 0.4])
			if A.charge >= 1.0 and not A.ready:
				A.ready = true
				snd("capIaiReady", { possessed = true })
				fx(&"sparks", [hx, y + 1.35, hz, 6, 3, [4, 3.4, 2.2], 0.3, 0.06])
			if not ctl or not inp.atk or A.t > 3.0: release_iai(A)
		"iaiDash":
			var k := CapMoves.ease_k(CapMoves.Ez.OUT, sat(A.t / A.dur))
			var d2: float = (k - A.last) * A.dist; var k_was: float = A.last
			A.last = k
			var o := Vector2(x, z)
			x += fx * d2; z += fz * d2
			# everything along the line is marked; the cut lands a heartbeat later
			for_foes((o.x + x) / 2, (o.y + z) / 2, d2 / 2 + 4.0, func(e):
				if A.victims.has(e): return
				var rr: float = 1.4 + float(ev(ev(e, "def"), "rad", 1.0)) * float(ev(e, "scale", 1.0)) * 0.6
				var h := seg_seg(Vector3(o.x, 0, o.y), Vector3(x, 0, z), Vector3(e.x, 0, e.z), Vector3(e.x, 0, e.z))
				if h.d < rr: A.victims[e] = true)
			var rx := cos(yaw)
			var rz := -sin(yaw)
			if speed_lines:   # batch 47: lines of speed, each one long stroke to a point at both ends
				for i in 4:
					var sh: Vector2 = [Vector2(-0.5, 0.7), Vector2(0.42, 1.25), Vector2(-0.2, 1.9), Vector2(0.6, 2.3)][i]
					if k_was <= 0.0: speed_lines.push(Vector3(o.x + rx * sh.x, _from.y + sh.y, o.y + rz * sh.x), sim_t - dt, Vector3.ZERO, i)
					for q: float in [0.34, 0.67, 1.0]: speed_lines.push(Vector3(lerpf(o.x, x, q) + rx * sh.x, lerpf(_from.y, y, q) + sh.y, lerpf(o.y, z, q) + rz * sh.x), sim_t, Vector3.ZERO, i)
			trail_samples(A, t_prev, A.t)
			if A.t >= A.dur: A.kind = "iaiZan"
		"iaiZan":
			if A.t < A.M.strikeEnd + 0.02: trail_samples(A, t_prev, A.t)
			if not A.popped and A.t >= 0.34: iai_pop(A)
			if A.t >= A.M.dur: act = null
		"hamCharge": art.charge_step(A, dt)
		"hamLeap": art.leap_step(A, t_prev)
		"hamKick": art.kick_step(A, t_prev, dt)
		"whirl": art.whirl_step(A, dt)
		"storm": art.storm.step(A, dt)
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
			if A.t < A.dur * 0.7: fxa(&"rib", [[x - A.dx * 1.4, y + 1.5, z - A.dz * 1.4, x, y + 1.5, z], 0.45, [0.5, 0.5, 0.55], 0.12, true])
			if A.get("ram", false): ram_charge(A)
			if A.t >= A.dur: act = null
		"pose":
			if A.t >= A.dur: act = null

func sample_pose(A: Dictionary, t: float, out: CapPose) -> CapPose:
	var C := CapMoves.CP
	match A.kind:
		"cut", "seq", "iaiDash", "iaiZan":
			CapMoves.sample(A.M, t, _start, _base, out)
			return _reach_down(A, t, out) if pilot != null else out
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
		"storm": return art.storm.pose(A, out)
		"whirl": return out.lerp_from(_start, C.sp1 if rig.weaponL else C.sw1, CapMoves.ease_k(CapMoves.Ez.OUT, sat(t / 0.12)))
		"pose":
			if A.has("M"): return CapMoves.sample(A.M, t, _start, _base, out)   # the axes thrown, awaited and caught
			var env := minf(1.0, t / float(A.get("inT", 0.06))) * (1.0 - sat((t - (A.dur - 0.14)) / 0.14))
			return out.lerp_from(_base, A.pose, CapMoves.e_io(env))
	return out.copy_from(_base)

## a machine three times a man's height swings over the heads of small foes: through the strike its blade dips to the one it is meant for
func _reach_down(A: Dictionary, t: float, out: CapPose) -> CapPose:
	var M: Dictionary = A.M
	if not M.has("hitT0"): return out
	var w := minf(CapMoves.e_io(sat((t - M.hitT0 + 0.1) / 0.1)), 1.0 - CapMoves.e_io(sat((t - M.hitT1) / 0.2)))
	if w <= 0.0: return out
	var d: Vector3 = out.q * Vector3.UP
	var flat := Vector2(d.x, d.z).length()
	if flat < 0.2: return out
	var l := float(rig.w.get("tip", 1.0)) * S()
	var e = A.get("tgt")
	var to := 0.7
	if e != null and ev(e, "alive", true): to = clampf(float(ev(e, "y", y)) - y + float(ev(ev(e, "def"), "center", 0.6)) * float(ev(e, "scale", 1.0)), 0.5, 6.0)
	var a := clampf(atan2((out.h.y + d.y * float(rig.w.get("tip", 1.0))) * S() - to, flat * l), 0.0, 0.5) * w * sat((flat - 0.2) / 0.5)
	if a > 0.001: out.q = Quaternion(d.cross(Vector3.DOWN).normalized(), a) * out.q
	return out

## head over heels across the planted hammer and out of it with both boots (CapHam.vault): its head stays where it bit
func _kick_pose(A: Dictionary, t: float, out: CapPose) -> CapPose:
	var Sc := S()
	var c := cos(yaw); var s := sin(yaw)
	var dx: float = A.hx - x; var dz: float = A.hz - z
	return CapHam.vault(_start, t, Vector3((dx * c - dz * s) / Sc, (A.hy - y) / Sc, (dx * s + dz * c) / Sc), float(rig.w.get("tip", 1.0)) - 0.2, Sc, out)

func spd_mul() -> float:
	return (1.0 + (stage - 1) * 0.012) * float(art.melee_k().get("rate", 1.0)) * art.fury_rate()

## the blade's base and tip in the world at time t of an action (left = the left hand's weapon)
func blade_at(A: Dictionary, t: float, left := false) -> Array:
	var Q := sample_pose(A, t, _tmp)
	var w := rig.w
	var ex := reach_extra() / S() + 0.06
	var pq := Q.qL if left else Q.q
	var ph := Q.free if left else Q.h
	var b := pq * Vector3(0, minf(float(w.get("base", 0.07)), 0.5 if pilot != null else 9.0), 0) + ph   # (a machine's shaft bowls over whoever got past the point)
	var tp := pq * Vector3(0, float(w.get("tip", 1.0)) + ex, 0) + ph
	var c := cos(yaw)
	var s := sin(yaw)
	var Sc := S()
	return [Vector3(x + (b.x * c + b.z * s) * Sc, y + b.y * Sc, z + (-b.x * s + b.z * c) * Sc),
		Vector3(x + (tp.x * c + tp.z * s) * Sc, y + tp.y * Sc, z + (-tp.x * s + tp.z * c) * Sc)]

func _cam_pos() -> Vector3:
	var c: Camera3D = camera if camera and is_instance_valid(camera) else (get_viewport().get_camera_3d() if is_inside_tree() else null)
	return c.global_position if c else Vector3(x, y + 6.0, z + 10.0)

## where he stood as this step of his move began: the blade's path between two frames runs along the way he went (Dec 30: all of a frame's
## points stood where he ended up, so a dash of a metre a frame drew its white line as a zigzag)
var _from := Vector3.ZERO
var _tr_y := 0.0; var _tr_t := -9.0   # the height the last points were laid at, and when: the ground moves him between two steps, and on a slope the line was a stair
func trail_samples(A: Dictionary, t0: float, t1: float) -> void:
	if trail == null: return
	var M = A.get("M")
	var n := 9 if (A.kind == "cut" and t1 > M.hitT0 - 0.04 and t0 < M.hitT1 + 0.03) or A.kind == "iaiDash" else 3
	var sp := spd_mul() if A.kind == "cut" else 1.0
	# batch 36: the katana's tip leaves its white line (longer, brighter and wider with a better blade)
	var kk := art.katana_k() if pilot == null and cmd == null else -1.0
	var TL: CapTipLine = tip_line if kk >= 0.0 else null
	var heavy: bool = A.kind == "cut" and M.get("heavy", 0)
	if TL:
		TL.life = 0.32 + 0.2 * kk + (0.06 if heavy else 0.0); TL.w = (0.05 + 0.032 * kk) * (1.2 if heavy else 1.0)
		TL.form = clampi(arms.stage_idx("blade"), 0, 4); TL.peel = 0.15 + 0.4 * kk
		tip_line_l.life = TL.life; tip_line_l.w = TL.w; tip_line_l.form = TL.form; tip_line_l.peel = TL.peel
	elif pilot != null and A.kind == "cut":
		TL = tip_line; pa.line(TL, heavy)
	var axe: bool = A.kind == "cut" and M.has("soft")   # (the axes and the hammer: a broad smear)
	if axe:
		n = maxi(n, 10)
		if M.id == "hammer": art.ham_trail()
		else: art.axe_trail()
	var way := _from - Vector3(x, y, z)
	if sim_t - _tr_t < 0.07: way.y = _tr_y - y
	_tr_y = y; _tr_t = sim_t
	if way.length_squared() > 16.0: way = Vector3.ZERO
	var y1 := yaw; var round_: bool = (axe or pilot != null) and A.kind == "cut" and M.get("turn", 0.0) != 0.0
	for i in range(1, n + 1):
		var t := t0 + (t1 - t0) * i / n
		if round_: yaw = y1 + _turn_back(M, t, t1)
		var bt := blade_at(A, t); var off := way * (1.0 - float(i) / n); bt[0] += off; bt[1] += off
		var k := -0.35 if axe else (0.62 if rig.w.get("pole", false) else 0.5)
		var at := sim_t - (t1 - t) / sp
		var sk := smoothstep(M.hitT0 - 0.02, M.hitT0 + 0.035, t) * (1.0 - smoothstep(M.hitT1 - 0.03, M.hitT1 + 0.05, t)) if axe else 1.0
		if TL == null: trail.push(bt[0].lerp(bt[1], k), bt[1], at, sk)   # (the line and its hairs are the whole of a fine katana's trail: no grey smear behind them)
		if axe and rig.weaponL and trail_l:
			var bl := blade_at(A, t, true); bl[0] += off; bl[1] += off; trail_l.push(bl[0].lerp(bl[1], k), bl[1], at, sk)
		if TL:
			# a cut's line is the stroke itself, one clean arc: not the blade being brought round for it
			if pilot != null and bt[1].y < ground_y(bt[1].x, bt[1].z) - 0.1: continue   # (a machine's blade goes into the earth: its line ends there)
			if A.kind != "cut" or t >= M.hitT0 - 0.02:
				TL.push(_over_ground(bt[1]), at, (bt[0] - bt[1]).normalized(), A.M)
				if rig.weaponL: var b2 := blade_at(A, t, true); tip_line_l.push(_over_ground(b2[1] + off), at, (b2[0] - b2[1]).normalized(), A.M)
		if A.kind == "cut" and t >= M.hitT0 - 0.04 and t <= M.hitT1 + 0.03:   # the arc the echoes are cut from
			if not A.has("tipP"): A.tipP = []
			A.tipP.append(bt[1])
			if rig.weaponL and rig.w.get("twinKat", false):
				if not A.has("tipPL"): A.tipPL = []
				A.tipPL.append(blade_at(A, t, true)[1] + off)
	yaw = y1

## how far short of t1's his turn still is at time t of a blow that spins him: the path of the blade between two frames runs round with him
func _turn_back(M: Dictionary, t: float, t1: float) -> float:
	var w: float = M.hitT1 - M.hitT0
	if not M.has("soft"): return float(M.turn) * (sat((t - M.hitT0) / w) - sat((t1 - M.hitT0) / w))   # (the automaton's whirl)
	return float(M.turn) * (CapMoves.e_io(sat((t - M.hitT0) / w)) - CapMoves.e_io(sat((t1 - M.hitT0) / w)))

## where a long blade dips into the field its line skims over the grass: run into the ground it was cut off short
func _over_ground(p: Vector3) -> Vector3: return Vector3(p.x, maxf(p.y, ground_y(p.x, p.z) + 0.3), p.z)

func sweep(A: Dictionary, t0: float, t1: float) -> void:
	var M: Dictionary = A.M
	var y1 := yaw; var round_: bool = (M.has("soft") or pilot != null) and M.get("turn", 0.0) != 0.0
	if M.get("multi"):   # a move with several strikes in it may cut the same foe again
		if not A.has("mult"): A.mult = {}
		for si in M.multi:
			if t1 >= M.segT[int(si)] and not A.mult.has(si):
				A.mult[si] = true; A.hits.clear(); A.first = true
				if A.has("hitsL"): A.hitsL.clear()
				if A.player: CapSnd.swing(self, false, 0.85)
				else: snd("whoosh", { x = x, z = z })
	var n := maxi(2, ceili((t1 - t0) / 0.01))
	var sides := 2 if rig.weaponL and pilot == null else 1
	for side in sides:
		var pt = null
		for i in n + 1:
			var t := t0 + (t1 - t0) * i / n
			if round_: yaw = y1 + _turn_back(M, t, t1)
			var bt := blade_at(A, t, side == 1)
			yaw = y1
			if pt != null: cut_test(A, bt[0], bt[1], pt, side == 1)
			pt = bt[1]

## trees in the way of his blade (KsFell): two strokes at first, one later on; a hammer and a machine's blade take any
func _cut_tree(A: Dictionary, b: Vector3, tp: Vector3, from: Vector3) -> void:
	var F: KsFell = _n("World").get("fell")
	if F == null: return
	if not A.has("trees"): A.trees = {}
	F.cut(b, tp, Vector2(tp.x - from.x, tp.z - from.z), 9.0 if pilot != null else 1.0 + lv() * 0.05, A.trees)

const IRON_SENT := 8         # how many of the small ones one swing of a machine sends flying out of the field
var _hit_l := false   # this cut is the left weapon's (the twin axe's share, V6.2 _hitL)
func cut_test(A: Dictionary, b: Vector3, tp: Vector3, pt_prev: Vector3, left := false) -> void:
	var c := (b + tp) / 2
	if left and not A.has("hitsL"): A.hitsL = {}
	if A.get("player", false) or pilot != null: _cut_tree(A, b, tp, pt_prev)
	var wide: float = arms.sweep_wide() if A.get("player", false) and pilot == null and cmd == null else 0.0
	var hits: Dictionary = A.hitsL if left else A.hits   # batch 46: each axe cuts a foe once
	for_foes(c.x, c.z, Vector2(tp.x - b.x, tp.z - b.z).length() / 2 + 3.0, func(e):
		if not ev(e, "alive", true) or hits.has(e): return
		var def = ev(e, "def", {})
		var sc: float = ev(e, "scale", 1.0)
		var ctr: float = float(ev(def, "center", 0.6)) * sc
		var sz: String = str(ev(def, "size", "M"))
		var small: bool = not ev(e, "boss", false) and (sz == "XS" or sz == "S" or ctr < 0.7)
		var kite: bool = ev(e, "kite", false)
		var rr: float = float(ev(def, "rad", 1.0)) * sc * 0.78 + 0.2 + wide + (0.35 if small else 0.0) + (0.45 if kite else 0.0)
		var a0 := Vector3(e.x, ground_y(e.x, e.z) + 0.2, e.z) if kite else Vector3(e.x, e.y + 0.1, e.z)
		var a1 := Vector3(e.x, e.y + float(ev(def, "rad", 1.0)) * sc * 0.6, e.z) if kite else Vector3(e.x, maxf(e.y + ctr * 1.8 + 0.25, e.y + 2.3) if small else e.y + ctr * 1.8 + 0.25, e.z)
		var h := seg_seg(b, tp, a0, a1)
		if h.d > rr:
			var h2 := seg_seg(pt_prev, tp, a0, a1)
			if h2.d > rr: return
			h = h2
		if left and A.M.has("two") and hits.is_empty(): A.first = true   # the second axe lands a blow of its own
		hits[e] = true; _hit_l = left
		cut_hit(A, e, h, tp, pt_prev); _hit_l = false)

func cut_hit(A: Dictionary, e, h: Dictionary, tp: Vector3, pp: Vector3) -> void:
	if A.player: with_pri(func(): _cut_hit0(A, e, h, tp, pp))   # batch 44: his own blows always read
	else: _cut_hit0(A, e, h, tp, pp)

func _cut_hit0(A: Dictionary, e, h: Dictionary, tp: Vector3, pp: Vector3) -> void:
	var M: Dictionary = A.M
	var mv := tp - pp
	if mv.length() < 1e-6: mv = Vector3(sin(yaw), 0, cos(yaw))
	mv = mv.normalized()
	var mx := mv.x
	var my := mv.y
	var mz := mv.z
	var hl := maxf(1e-6, Vector2(mx, mz).length())
	# the contact point, pulled onto the ram's hide
	var def = ev(e, "def", {})
	var r: float = float(ev(def, "rad", 1.0)) * float(ev(e, "scale", 1.0))
	var q := Vector2(h.p.x - e.x, h.p.z - e.z)
	if q.length() > r * 0.9: q = q * (r * 0.9 / q.length())
	var px: float = e.x + q.x
	var pz: float = e.z + q.y
	var py: float = e.y if ev(e, "kite", false) else clampf(h.p.y, e.y + 0.2, e.y + float(ev(def, "center", 0.6)) * 2.0)
	var crit := 0.0
	var E := _n("Enemies")
	if e is Foe and E and E.has_method("key_world"):   # the weak spot (the key on its back)
		var kw: Vector3 = E.key_world(e)
		if kw.distance_to(Vector3(px, py, pz)) < 0.55 + r * 0.12:
			var Me := _n("Meta")
			crit = (float(Me.weak_mul()) if Me and Me.has_method("weak_mul") else 2.0) + _pw("weak")
	crit = maxf(crit, float(A.get("bonus", 0.0)))
	var mine: bool = A.player and pilot == null and cmd == null
	var MK: Dictionary = art.melee_k() if mine else { dmg = 1.0 }
	var ML := art.art() if mine else ""
	if ML == "": ML = "blade"
	# batch 15: Soul Reap; batch 20/39: the katana's edge (Arms.edgeMul) sharpens every cut of his own
	var GF := _n("GearFX")
	var dmg: float = dmg_base * float(M.get("dmg", 1.0)) * dmg_mul() * (GF.dmg_mul() if GF and pilot == null else 1.0) * (arms.edge_mul() * float(MK.get("dmg", 1.0)) * (float(MK.get("twin", 1.0)) if _hit_l and MK.get("twin") else 1.0) * art.fury_dmg() if mine else 1.0)
	var s_ = strike_src()
	# the hammer sends foes flying (out from him and along the swing); a blow that would break a small one hits it out of the field
	var flown := false
	var fl := []
	var iron: bool = pilot != null and A.player and M.get("heavy", 0) and foe_sz(e) in ["XS", "S", "M"]   # a machine's swing bowls the small ones over
	if ML == "hammer" or (mine and M.get("fling")) or iron:
		var F: Dictionary = M.get("fling", { d = 3.0, h = 1.2 })
		var o := Vector2(e.x - x, e.z - z)
		o = o / (o.length() if o.length() > 0.0 else 1.0)
		var u := (o + Vector2(mx, mz) / hl * (0.75 if M.get("wide") else 0.15)).normalized()
		if iron: A.sent = int(A.get("sent", 0)) + 1
		if (ML == "hammer" or (iron and A.sent <= IRON_SENT)) and art._hp(e) <= dmg * maxf(1.0, crit) * 0.9 and art.home_run(e, u.x, u.y, dmg): flown = true
		else: fl = [u.x, u.y, float(F.d), float(F.h), dmg * (0.1 if iron else 0.3)]
	# batch 47: a blade goes clean through (the plane of the swing); axes often; a hammer sends it flying
	var rx: float = px - x
	var ry: float = py - (y + 1.25 * S())
	var rz: float = pz - z
	var nn := Vector3(ry * mz - rz * my, rz * mx - rx * mz, rx * my - ry * mx)
	nn = nn / maxf(1e-6, nn.length())
	var ol := maxf(1e-6, Vector2(rx, rz).length())
	var kb := 3.4 if ML == "hammer" else (2.0 if ML == "axe" else 1.3)
	set_blow(s_, (mx / hl * 0.7 + rx / ol * 0.7) * kb, (mz / hl * 0.7 + rz / ol * 0.7) * kb, 1.8 if ML == "hammer" else (1.25 if ML == "axe" else 1.0),
		{ x = nn.x, y = nn.y, z = nn.z } if pilot == null and (ML == "blade" or (ML == "axe" and randf() < 0.6)) else null)
	if not flown: cap_dmg(e, dmg, "melee", s_, { shred = 1.6, crit = crit, fxDir = Vector2(mx / hl, mz / hl), at = Vector3(px, py, pz) })
	if ev(e, "alive", true): blow = null
	if fl.size() and ev(e, "alive", true) and not flown: art.fling(e, fl[0], fl[1], fl[2], fl[3], { dmg = fl[4], src = s_ })
	if ML == "axe": art.axe_bite(e, dmg)
	var Cb := _n("Combat")
	if mine and MK.get("bleed") and ev(e, "alive", true) and Cb and Cb.has_method("afflict"): Cb.afflict(e, "bleed", [dmg * float(MK.bleed), 3.5, 6], s_)
	if mine and MK.get("aoe") and A.first and not M.get("slam"): art.hammer_ring(px, pz, dmg * float(MK.get("aoeK", 0.5)), float(MK.aoe), e)
	if _pw("burn") > 0.0 and ev(e, "alive", true) and Cb and Cb.has_method("burn"): Cb.burn(e, dmg * 0.3, 3, s_)
	var sz := foe_sz(e)
	if A.player:
		CapSnd.hit(self, e, bool(M.get("heavy", 0)), crit > 0.0, 1.0 if A.first else 0.55)   # the first foe takes the whole sound
		if not ev(e, "alive", true): CapSnd.kill(self, e)   # batch 30
	if e is Object:
		if not (float(ev(e, "fl_t", 0.0)) > 0.0) and Cb and Cb.has_method("knock"): Cb.knock(e, 2.4 if M.get("heavy") else 0.9)
		e.flinch = 1.0; e.flinch_dir = 1.0 if (mx * cos(yaw) - mz * sin(yaw)) > 0.0 else -1.0
		if sz == "XS" or sz == "S" or sz == "M": e.stagger_t = maxf(e.stagger_t, 0.5 if M.get("heavy") else 0.15)
	# a bright line across the hide where the steel bit
	var L := 1.1 if M.get("heavy") else 0.8
	fxa(&"rib", [[px - mx * L, py - my * L, pz - mz * L, px, py, pz, px + mx * L, py + my * L, pz + mz * L], 0.06 if M.get("heavy") else 0.04, [0.75, 0.6, 0.35] if crit > 0.0 else [0.5, 0.48, 0.45], 0.1, true])
	# batch 16: a flyer is cut by a rising crescent of wind off the blade's tip
	if ev(e, "kite", false):
		var mxp: float = (tp.x + px) / 2 + mx * 0.6
		var myp: float = (tp.y + py) / 2 + 0.5
		var mzp: float = (tp.z + pz) / 2 + mz * 0.6
		fxa(&"rib", [[tp.x, tp.y, tp.z, mxp, myp, mzp, px, py + 0.3, pz], 0.1, [0.5, 0.5, 0.55], 0.18, true])
		fx(&"dir_sparks", [px, py, pz, 0, 1, 0, 8, 6, [3.6, 3.2, 2.2], 0.3, 0.06])
		if e is Object and "dive_t" in e: e.dive_t = 0.0
	if A.player and GF: GF.hit(self, e, dmg, crit > 0.0, A)   # batch 15: gear abilities
	if not ev(e, "alive", true):
		on_cut(e)
	if A.first:
		A.first = false
		if _pw("chain") > 0.0 and Cb and Cb.has_method("chain"): Cb.chain(s_, e, 4, dmg * 0.6, 8, 0.85, "magic", {}, {}, false)   # batch 12: helmet maxed
		if not A.player: snd("slashBig" if M.get("heavy", 0) else "slash", { x = e.x, z = e.z })
		if pilot != null: snd("plateBreak", { possessed = A.player, x = e.x, z = e.z })
		if A.player:
			var fk := ("slam" if M.get("slam") else "hammer") if ML == "hammer" else (("axeH" if M.get("heavy") else "axe") if ML == "axe" else ("cutH" if M.get("heavy", 0) else ("crit" if crit > 0.0 else str({ Stick = "stick", Bok = "bokken", Evo = "evo" }.get(CapSnd.voice(self), "cut")))))
			var F: Dictionary = FEEL[fk]
			var felled: bool = not ev(e, "alive", true)
			if ML == "axe":
				A.bite = float(F.bite) * (0.6 if felled and sz in ["XS", "S"] else 1.0)
				art.axe_spray(px, py, pz, mv, bool(M.get("heavy", 0)))
			_game(&"hit_stop", [minf(0.12, F.stop + (0.035 if felled and not (sz in ["XS", "S", "M"]) else (0.01 if felled else 0.0)))]); cam_shake(F.shake)
			if ctl:
				cam_push(mx, my * 0.5, mz, F.push)
				var sd := mx * cos(cam_yaw) - mz * sin(cam_yaw)   # the view leans the way the blow goes
				var vk: float = 0.35 + 8.0 * float(F.push)
				view_kick(my * vk, sd * vk, sd * vk * 0.7, 3.0 * vk if M.get("heavy", 0) or ML == "hammer" else 0.0)
			if ML == "blade" and pilot == null and fx_spend(1): fx(&"glow", [px, py, pz, 1.0 if M.get("heavy", 0) else 0.7, [2.6, 1.9, 1.0] if crit > 0.0 else [1.7, 1.6, 1.4], 0.07])
			if F.has("flash"): fx(&"glow", [px, py, pz, F.flash, F.col, 0.12])
			var Pz := _n("Possess")
			if Pz and Pz.get("active") and Pz.has_method("hit_marker"): Pz.hit_marker()
			else: _foot_hit()

## a foe falls to his hand (blade, wave, slam or thrown axe)
## rams cut down by his own hand earn captain XP (bigger rams more; hordes by their lean share); levels and looks follow
## a kill by one of his arts (hammer, axes, waves): it counts as his cut and feeds the gear (on_cut calls GearFX.kill, once a kill)
func art_kill(e) -> void:
	on_cut(e)
func gear_dmg_mul() -> float:
	var GF := _n("GearFX")
	return GF.dmg_mul() if GF and pilot == null else 1.0

func on_cut(e) -> void:
	var GF := _n("GearFX")
	if GF: GF.kill(self, e)
	credit_kill(e)

## his experience for a kill, once a foe: his blows ask for it (on_cut) and so does his damage source (CapSrc.on_kill: shots, throws, fires),
## which was left empty in the port, so his bow, guns and throwables earned him nothing (V6.2 Arms.src's onKill)
func credit_kill(e) -> void:
	if e is Object:
		if e.has_meta(&"cap_kill"): return
		e.set_meta(&"cap_kill", true)
	kills += 1
	Bus.emit("captainKill", e)
	var B := _n("Battle")
	if B and B.get("attract"): return
	var D := _save_data()
	if D.is_empty() or KsNet.rival is KsBossRun or KsNet.rival is KsTrial: return   # (a level won in a Boss Run could not be kept)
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
		if rig: fx(&"glow", [x, y + 2.0, z, 4, [2.4, 2.2, 1.2], 0.45]); fx(&"ring", [x, y + 0.2, z, 3, [3, 2.4, 1], 0.55])
		snd("levelUp", {})
		Bus.emit("captainLevel", L1, stage != st0, L0)
	if stage != st0:
		if rig:
			fx(&"glow", [x, y + 2.2, z, 6, [3, 2.4, 1.2], 0.6]); fx(&"ring", [x, y + 0.2, z, 4, [3, 2.4, 1], 0.7])
			for i in 40:
				var a := randf() * TAU
				fxa(&"add", [x + cos(a) * 0.8, y + randf() * 3.0, z + sin(a) * 0.8, cos(a) * 2.0, 3.0 + randf() * 4.0, sin(a) * 2.0, 1.1, 0.25, 0.05, [3, 2.3, 1], 1.0, null, 2.0, 0.6])
		Bus.emit("captainPromoted", stage)

func _damage_kind(e, dmg: float, kind: String) -> void:
	var E := _n("Enemies")
	if E and E.has_method("damage"): E.damage(e, dmg, kind, strike_src(), {})
	else: Bus.emit("captainStrike", e, dmg, {})
	if not ev(e, "alive", true): on_cut(e)

## his blade / slam blows (V6.2 Bosses.capDmg: the boss seal and Hud's target bar see them); opts.dtype picks the damage type
func _damage(e, dmg: float, opts) -> void:
	var o: Dictionary = opts if opts else {}
	var dt: String = str(o.get("dtype", "melee"))
	if dt in ["melee", "blast"]: cap_dmg(e, dmg, dt, strike_src(), o); return
	var E := _n("Enemies")
	if E and E.has_method("damage"): E.damage(e, dmg, dt, strike_src(), _dopts(o))
	else: Bus.emit("captainStrike", e, dmg, o)

## V6.2 option names -> the Enemies port's (fxDir -> fx_dir, at as [x, y, z])
func _dopts(o: Dictionary) -> Dictionary:
	if not (o.has("fxDir") or o.get("at") is Vector3 or o.has("dtype")): return o
	var r := o.duplicate()
	if r.has("fxDir"): var d = r.fxDir; r.erase("fxDir"); r.fx_dir = { x = d.x, z = d.y if d is Vector2 else d.z } if (d is Vector2 or d is Vector3) else d
	if r.get("at") is Vector3: r.at = [r.at.x, r.at.y, r.at.z]
	r.erase("dtype")
	return r

func cap_dmg(e, a: float, dtype: String, src, opts: Dictionary = {}) -> float:
	opts = _dopts(opts)
	var Bo := _n("Bosses")
	var r = null
	var E := _n("Enemies")
	if Bo and Bo.has_method("cap_dmg") and e is Foe: r = Bo.cap_dmg(e, a, dtype, src, opts)
	elif E and E.has_method("damage"): r = E.damage(e, a, dtype, src, opts)
	else: Bus.emit("captainStrike", e, a, opts)
	return float(r) if (r is float or r is int) else 0.0


# ================================================================= towers: hop in, hop out
func start_leap(t, player := false) -> void:
	if t == null or not ev(t, "form", true): return
	var br: String = str(ev(t, "branch", ""))
	if br == "A" and ev(t, "auto_dead", false):
		snd("deny", {}); toast("The automaton is wrecked · back next wave"); return
	var Pz := _n("Possess")
	if player and _battle_on() and t is Object and Pz and Pz.has_method("enter"):
		# batch 34/37 (Noah): taking a tower is seamless: no leap to wait through. A barracks: the view glides into its automaton's
		# shoes (Possess.enter); any other tower: a streak of light and he is in the gunner's seat at once.
		var cu = ev(t, "cap_unit", null)
		var pa_ = Pz.get("active")
		if pa_ != null and pa_ != t: Pz.exit("hop")   # (a squad he led is handed back before he goes)
		_drive()
		if br == "A" and cu != null and not ev(cu, "dead", false):
			order = null; chase = false; leap = {}
			if mode == "tower" and in_tower != t: leave_tower(false, true)
			mode = "idle"
			Pz.enter(t, { preserveView = true })
			return
		if br != "A" and not ev(t, "broken", false):
			if mode == "tower" and in_tower != t: leave_tower(false, true)
			order = null; chase = false; leap = {}
			cap_streak(x, y + 1.2, z, float(ev(t, "x")), float(ev(t, "y", 0.0)) + tower_top(t) * 0.75, float(ev(t, "z")), _tower_glow(t))
			snd("leap", { x = x, z = z })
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
	if trail: trail.clear(); trail_l.clear()
	Bus.emit("captainLeap", t)
	snd("leap", { x = x, z = z })
	fx(&"ring", [x, ground_y(x, z) + 0.2, z, 2.2, [2.6, 2.2, 1.4], 0.4])

func update_leap(real_dt: float, dt: float) -> void:
	var L := leap
	L.k = minf(1.0, L.k + (dt if dt > 0.0 else real_dt * 0.5) / L.dur)
	var k: float = L.k * L.k * 2.0 if L.k < 0.5 else 1.0 - pow(-2.0 * L.k + 2.0, 2.0) / 2.0   # Ease.inOutQuad
	x = lerpf(L.ax, L.bx, k); z = lerpf(L.az, L.bz, k)
	y = lerpf(L.ay, L.by, k) + sin(L.k * PI) * L.h
	if randf() < 0.6 * fx_k(): fxa(&"add", [x, y + 1.2, z, 0, 0, 0, 0.3, 0.5, 0.05, [2.4, 2.0, 1.2], 0.5])
	body.reset()
	P.copy_from(CapMoves.CP.axLeap if rig.weaponL else CapMoves.CP.leap)
	rig.apply(P, Vector3(x, y, z), yaw, sin(L.k * PI) * -0.5)
	if L.k >= 1.0:
		rig.g.rotation.x = 0.0
		if L.get("castle", false): land_castle(L)
		else: enter_tower(L.t, L.player)

func enter_tower(t, player := false) -> void:
	mode = "tower"; in_tower = t; leap = {}
	if t is Dictionary: t.captainIn = true
	elif t is Object and "captainIn" in t: t.captainIn = true
	rig.g.visible = false
	if block: block.release_all()
	var tx: float = float(ev(t, "x", x)); var tz: float = float(ev(t, "z", z)); var ty: float = float(ev(t, "y", y))
	fx(&"ring", [tx, ty + 0.3, tz, 3.4, [3, 2.4, 1.2], 0.5]); fx(&"glow", [tx, ty + 4.0, tz, 4, [3, 2.4, 1.2], 0.25])
	var Pz := _n("Possess")
	if player and Pz and Pz.has_method("enter") and t is Object:   # (the test ground's stand-in towers are plain dictionaries)
		Pz.enter(t, { preserveView = true })
	Bus.emit("captainTower", t)

## V6.2 capStreak (batch 37): a streak of spirit light from where he stood to where he went (seamless tower / castle / keep entries)
func cap_streak(ax: float, ay: float, az: float, bx: float, by: float, bz: float, g: Array) -> void:
	var col := [0.6 + float(g[0]), 1.4 + float(g[1]), 2.6 + float(g[2])]
	var d := Vector2(bx - ax, bz - az).length()
	if d < 0.8: return
	var n := mini(30, 8 + roundi(d * 1.1))
	for i in n:
		var k := float(i) / (n - 1)
		fxa(&"add", [ax + (bx - ax) * k, ay + (by - ay) * k + sin(k * PI) * minf(4.0, 1.0 + d * 0.08), az + (bz - az) * k, 0, 0.4, 0, 0.32 + 0.2 * sin(k * PI), 0.42, 0.05, col, 0.9])
	fx(&"ring", [bx, by - 0.6, bz, 2.6, col, 0.4])
func _tower_glow(t) -> Array:   # lin(t.model.palette.glow)
	var m = ev(t, "model")
	var pal = ev(m, "palette") if m != null else null
	var gl = ev(pal, "glow") if pal != null else null
	if gl is String: var c := Color(gl).srgb_to_linear(); return [c.r, c.g, c.b]
	if gl is Array: return gl
	return [1, 1, 1]

## the castle wall is solid on foot (F at the wall to go in). Batch 53: a breach (Walls: a segment holed) is a way in on foot;
## inside, the courtyard is his (the keep stays solid) and the wall is solid from inside too except at a breach; with no breach
## left he can step out anywhere (he is never shut in).
var _in_t := -9.0   # when he last stood in a breach or the courtyard: if it mends round him he is eased out, however deep
var _gap_a := -9.0   # and which one (its angle)
func _wall_solid(most_out := INF) -> void:   # most_out: how far it may move him at once (m)
	cap_in = false
	var Ca := _n("Castle")
	var B := _n("Battle")
	if Ca == null or B == null or not B.get("active") or not ctl: _inside = false; return
	var rr := Vector2(x, z).length()
	var wr: float = float(Ca.wall_r()) + (1.4 if pilot != null or cmd != null else 0.7)
	if rr < wr:
		var Wl := _n("Walls")
		var foot: bool = pilot == null and cmd == null and Wl != null and Wl.get("segs") != null and not Wl.segs.is_empty()
		var holes: Array = Wl.holes() if foot else []
		var ang := atan2(z, x)
		var gap := false
		for sg in holes:
			if absf(angle_difference(ang, float(sg.a))) < 0.27: gap = true; _gap_a = float(sg.a)
			elif not _inside and _gap_a == float(sg.a) and sim_t - _in_t < 0.1 and wr - rr > 0.5:   # sideways into the breach's cheek: it stops him (it used to shove him out through the stone)
				ang = _gap_a + clampf(angle_difference(_gap_a, ang), -0.265, 0.265); gap = true
				x = cos(ang) * rr; z = sin(ang) * rr
				var tx := -sin(ang); var tz := cos(ang); var kt := mvx * tx + mvz * tz
				if kt * angle_difference(_gap_a, ang) > 0.0: mvx -= tx * kt; mvz -= tz * kt
			if gap: break
		var Ri: float = float(Wl.wall_r()) - 0.9 if foot else 0.0
		if foot and (gap or _inside):
			cap_in = true; _in_t = sim_t
			if not gap and rr > Ri and holes.size():
				var k := Ri / maxf(rr, 0.01); x *= k; z *= k; mvx *= 0.3; mvz *= 0.3
			var kr: float = float(Wl.keep_r()) + 0.8
			var r2 := Vector2(x, z).length()
			if r2 < kr:
				var k2 := kr / maxf(r2, 0.01)
				x = (x if r2 > 0.0 else 0.01) * k2; z *= k2
			if not _inside and gap and sim_t - _breach_t > 6.0: note("[b]Through the breach[/b] · drive them out of the castle", "#ff6a4a")
			if gap: _breach_t = sim_t
		else:
			var k3 := (minf(wr, rr + most_out) if wr - rr < 2.0 or sim_t - _in_t < 1.0 else wr) / maxf(rr, 0.01)
			x = (x if rr > 0.0 else 0.01) * k3; z *= k3
			var inw := (mvx * x + mvz * z) / (wr * wr)   # only the push into the stone is lost: along the wall he runs at full speed
			if inw < 0.0: mvx -= x * inw; mvz -= z * inw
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

## the heart of hopping: from a tower or the castle a leap, on foot only the tower beside him; any other by running there (the view
## follows when the player asked)
func request_tower(t, opts := {}) -> bool:
	if t == null or not ev(t, "form", true) or rig == null: return false
	if mode == "down": snd("deny", {}); return false
	var Pz := _n("Possess")
	if in_tower == t and mode == "tower":
		if opts.get("player", false) and Pz and t is Object: Pz.enter(t, { preserveView = true })
		return true
	if cmd == t: return true
	var fx_: float = float(ev(in_tower, "x")) if mode == "tower" and in_tower != null else x
	var fz_: float = float(ev(in_tower, "z")) if mode == "tower" and in_tower != null else z
	var reach_ := enter_reach()
	if in_castle(): pop_out()   # from the castle menu he starts at the wall
	if Vector2(float(ev(t, "x")) - fx_, float(ev(t, "z")) - fz_).length() <= reach_:
		start_leap(t, opts.get("player", false)); return true
	if Pz and Pz.get("active") and not Pz.get("remote"): Pz.exit("hop")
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
		if o.kind == "tower" and d < foot_reach() and not busy:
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
	return float(Ca.wall_r()) + 9.0   # (room for the camera behind him, clear of the gatehouse and the outer ring)

## in the castle menu? (Cam frames the castle, the mouse is free, the panel is open)
func in_castle() -> bool:
	var K := _n("Cam")
	return K != null and K.get("mode") == "castle"

## the view eases from where it is into whatever comes next (0.3 s; the controls are his at once)
func glide(dur := 0.3) -> void:
	var K := _n("Cam")
	var c: Camera3D = K.camera if K and K.get("camera") else null
	if c and c.is_inside_tree() and _battle_on(): K.glide_from(c.global_position, c.global_position - c.global_basis.z * 10.0, dur)

## he has the view and the mouse, whoever had them before
func _drive() -> void:
	var K := _n("Cam")
	if K and "mode" in K: K.mode = "external"
	camera = camera if camera else (K.camera if K and K.get("camera") else get_viewport().get_camera_3d())
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if ctl: return
	ctl = true; chase = false; order = null
	Bus.emit("captainControl", true)

## E at the wall: over it into the castle menu; R (want_keep): straight into the keep's weapon.
## Works on foot or from a tower in leap range. Seamless (batch 37): he is over at once, a streak of light marks the leap.
func leap_castle(from_t = null, want_keep := false) -> bool:
	var B := _n("Battle")
	var Ca := _n("Castle")
	if B == null or not B.get("active") or rig == null or mode == "leap" or mode == "down" or Ca == null: return false
	if B.get("state") in ["victory", "defeat"]: return false
	if want_keep and not Ca.keep_ready():
		snd("deny", {})
		toast("Choose the keep’s weapon first, inside the castle" if Ca.keep_tier() >= 1 else "The keep has no weapon yet")
		return false
	var K := _n("Keep")
	if want_keep and K and K.pending().size() and not Ca.bot():
		K.offer_picks(); return false
	var Pz := _n("Possess")
	if Pz and Pz.get("active"): Pz.exit("hop")   # from a tower, or at the head of a squad
	glide(0.45)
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
	cap_streak(ax, ay + 1.2, az, bx, by + 1.2, bz, [3, 2.4, 1.2])
	snd("leap", { x = ax, z = az })
	if ctl: release_control(false)
	act = null; x = bx; y = by; z = bz
	land_castle({ castle = true, keep = keep, bx = bx, by = by, bz = bz, seamless = true })
	Bus.emit("castleLeap", keep)
	return true

func land_castle(L: Dictionary) -> void:
	leap = {}; mode = "idle"; vy = 0.0; air = false; in_tower = null
	fx(&"ring", [L.bx, L.by + 0.2, L.bz, 3.4, [3, 2.4, 1.2], 0.55]); fx(&"glow", [L.bx, L.by + 1.5, L.bz, 4, [3, 2.4, 1.2], 0.3])
	KsU.shake(0.12 if L.get("seamless", false) else 0.25)
	var K := _n("Keep")
	if L.get("keep", false) and K and K.enter(): return
	# the castle menu: the view on the castle, the mouse free, the panel open; E, Q or Esc: straight back out (pop_out)
	var Ca := _n("Castle")
	x = 0.0; z = 5.2 * (float(Ca._S) if Ca else 1.0); y = ground_y(x, z)
	rig.g.visible = true
	if ctl: release_control(true)
	if player_input: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var Cm := _n("Cam")
	if Cm and Cm.has_method("castle_view"): Cm.castle_view(castle_from if castle_from != null else yaw)
	var H := _n("Hud")
	if H and H.has_method("setField"): H.setField(false)
	if H and H.has_method("select") and Ca: H.select("castle")
	Bus.emit("villageIn")

## clear ground outside the castle on side a, far enough from the wall that the eye fits behind him (a tower may stand right there)
func out_spot(a: float) -> Vector2:
	var r := _out_r()
	for i in 9:
		var aa: float = a + (0.0 if i == 0 else (1.0 if i % 2 else -1.0) * ceili(i / 2.0) * 0.12)
		var p := Vector2(sin(aa), cos(aa)) * r
		if not towers().any(func(t): return Vector2(float(ev(t, "x")) - p.x, float(ev(t, "z")) - p.y).length() < 3.2): return p
	return Vector2(sin(a), cos(a)) * r

## batch 42 (Noah #13): out of the castle at once, just outside the wall on the side he came in from, facing out, in control
func pop_out() -> bool:
	var Pz := _n("Possess"); var K := _n("Keep")
	if not _battle_on() or not alive() or ctl or (Pz and Pz.get("active")) or (K and K.get("active")) or cmd != null: return false
	if mode == "leap" or mode == "down" or mode == "tower": return false
	if _n("Battle").get("state") in ["victory", "defeat"]: return false
	var a = castle_from
	if a == null: a = cam_yaw
	var at := out_spot(a)
	glide(0.35)
	x = at.x; z = at.y; y = floor_at(x, z); vy = 0.0; air = false
	mode = "idle"; leap = {}; in_tower = null; act = null
	yaw = a; vyaw = a
	rig.g.visible = true
	snd("leap", { x = x, z = z, soft = true })
	_e_used = Engine.get_process_frames()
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

## hop down beside the tower, straight into running when control is true: he lands ahead and to the right of it, facing the way he was
## looking (look = [yaw, pitch], else away from the castle), so the tower stands neither in his way nor in the camera's
func leave_tower(control: bool, quiet := false, look = null) -> void:
	var t = in_tower
	var a: float = cam_yaw if look == null else float(look[0])
	if t != null:
		if t is Dictionary: t.captainIn = false
		if look == null: a = atan2(float(ev(t, "x")), float(ev(t, "z")))
		if not quiet and control: glide(0.3)
		var s := a - 1.0
		x = float(ev(t, "x")) + sin(s) * 3.8; z = float(ev(t, "z")) + cos(s) * 3.8
		y = ground_y(x, z) + minf(2.6, tower_top(t) * 0.4)
		vy = 1.0; air = true
		mvx = 0.0; mvz = 0.0
		yaw = a
	in_tower = null; mode = "idle"
	rig.g.visible = true
	if not quiet: snd("leap", { x = x, z = z, soft = true })
	if not control: return
	if ctl: _drive()
	else: take_control()
	cam_yaw = a
	cam_pitch = clampf(float(look[1]), -0.6, 0.35) if look != null else -0.25
	_eye_ok = false

# ================================================================= physics
func physics(real_dt: float, dt: float) -> void:
	if dt <= 0.0: return
	if kbx != 0.0 or kbz != 0.0:
		var k := exp(-9.0 * dt)
		x += kbx * dt; z += kbz * dt; kbx *= k; kbz *= k
		if absf(kbx) + absf(kbz) < 0.05: kbx = 0.0; kbz = 0.0
	if hit_jolt > 0.0: hit_jolt = maxf(0.0, hit_jolt - dt * 4.5)
	move.step(dt)
	var down := move.height(dt)
	if down > 0.0:
		land_k = maxf(land_k, clampf(down / 11.0, 0.35, 1.0)); flip_t = null; air = false
		_vy_in = -down
		if not in_water(): fxa(&"alpha", [x, y + 0.2, z, 0, 0.4, 0, 0.5, 0.5, 1.4, [0.6, 0.56, 0.5], 0.35, null, 0, 1, 0, randf() * 6.0, 0.3])
		if act != null and act.kind == "plunge": plunge_land()
	# batch 47: wading: a splash as he goes in (the harder he comes down, the bigger), then rings and a kick of spray at every stride
	var wd := wade()
	var in0 := _wd
	var kB := 1.5 if pilot != null else 1.0
	_wd = wd
	if wd > 0.25 and dt > 0.0:
		if in0 <= 0.25: ground_splash(x, z, kB * (0.5 + clampf(-_vy_in / 10.0, 0.0, 1.0))); _wd_t = 0.3; _vy_in = 0.0
		else:
			_wd_t -= dt * (1.0 if move_k > 0.0 or (act != null and act.kind == "dodge") else 0.12)
			if _wd_t <= 0.0:
				_wd_t = 0.26 + randf() * 0.08
				var sd := 0.3 if sin(step_t) > 0.0 else -0.3
				if move_k > 0.0: ground_splash(x + cos(yaw) * sd, z - sin(yaw) * sd, 0.32 * kB)
				else:
					var G := _n("Ground")
					var W := _n("World")
					var lava: bool = W != null and W.region.get("lava", false)
					if G and G.has_method("ripple"): G.ripple(x, W.water_at(x, z) + 0.03, z, 0.35, 1.3 * kB, 1.5, [4, 1.1, 0.25] if lava else [0.78, 0.9, 1], 0.3)
	if dt > 0.0 and in_water():
		var W2 := _n("World")
		if W2 and W2.region.get("lava", false): hurt(40.0 * dt)

var _wd := 0.0
var _wd_t := 0.0
var _vy_in := 0.0
## batch 47: how deep he stands in the water (0 = dry land, a bridge, ice, or in the air over it)
func wade() -> float:
	var W := _n("World")
	if W == null or not ("water_y" in W) or W.water_y < -50.0 or W.region.is_empty() or W.region.get("ice", false): return 0.0
	var w: float = W.water_at(x, z)
	return maxf(0.0, w - y) if w > -50.0 else 0.0
func in_water() -> bool: return wade() > 0.3
func wade_mul() -> float:   # batch 17/47: slower the deeper (Shift still sprints in the shallows)
	var d := wade()
	if d < 0.25: return 1.0
	return lerpf(1.0, 0.9 if pilot != null or (inp.sprint and ctl) else 0.74, sat(d / 1.1))

# ================================================================= the body
## a gun, a bow or a spear stays up and on the crosshair while he stands, walks and runs; only a sprint takes it down (a sling or chistera has
## nothing to point: it hangs at his side until he fights)
func gun_up() -> bool: return ctl and not sprinting and mode in ["idle", "move"]
func pose(real_dt: float, dt: float) -> void:
	var R := rig
	if R == null: return
	cloth.step(dt)
	var near := sim_t - combat_t < 3.0 or nearest_foe(9.0) != null
	guard_k = damp(guard_k, 1.0 if near or guard or act != null else 0.0, 6, real_dt)
	block_k = damp(block_k, 1.0 if guard and (act == null or act.kind == "pose") else 0.0, 16, real_dt)
	_base.lerp_from(carry_pose(), stance_pose(), guard_k * (1.0 - body.run_k))
	var rng := not arms.is_melee()
	if rng and pilot != null:   # batch 34: the automaton WORKS its gun, bow, stars or spells (PA)
		var rdy: bool = pa.aimK > 0.05 or (ctl and inp.atk) or sim_t - pa.relT < 0.6 or nearest_foe(12.0) != null or (gun_up() and pa.A.get("fam", "gun") in ["gun", "mini", "rocket", "bow"])
		ready_k = damp(ready_k, 1.0 if rdy else 0.0, 12.0 if rdy else 3.0, real_dt)
		pa.pose(real_dt)
		_base.lerp_from(pa.cy, pa.tp, ready_k)
		tpa.hide()
	elif rng:
		var ready: bool = arms.aimK > 0.05 or (ctl and inp.atk) or arms.fireT > 0.05 or arms.stabT > 0.02 or arms.sp_ready or nearest_foe(12.0) != null or (gun_up() and not tpa.wkey() in ["sling", "chistera"])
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
	elif body.mode == CapBody.RUN: pass   # CapBody runs him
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
	body.step(P, dt)
	var flip := { k = flip_k, kind = flip_kind, yaw = flip_yaw if flip_yaw != null else vyaw } if flip_k > 0.0 else {}
	R.apply(P, Vector3(x, y, z), vyaw, 0.0, flip, not rng, hit_jolt, angle_difference(vyaw, hit_dir), tpa.extras() if rng else {})
	if rng and pilot == null: tpa.post()
	elif rng: pa.post()
	cloth.apply(dt)
	shadow.update()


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
	# an automaton is a head taller: the eye rides at its height, over its right shoulder, and closes in as it aims (V6.2 camEye)
	var pk: float = pa.aimK if pilot != null else 0.0
	var hk := 1.45 - 0.12 * pk if pilot != null else 1.0
	var back := 6.0 - 2.0 * pk if pilot != null else 6.6 + 3.4 * art.storm.cam
	var sh := 0.26 + 0.34 * pk if pilot != null else 0.14
	var back0 := back
	var dx := -sin(cam_yaw) * cp - cos(cam_yaw) * sh
	var dz := -cos(cam_yaw) * cp + sin(cam_yaw) * sh
	var hx := x
	var hz := z
	var hy := y + 2.6 * hk
	for t in towers() if pilot == null else []:   # keep the camera out of tower frames: pull it in front of anything solid behind him (a squad is led from
		# the building's own doorstep: there the building gives way instead, _see_past)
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
	# and out of the castle: outside its wall, the eye stays in front of the wall
	var Ca := _n("Castle")
	var walled := false
	if Ca and Ca.has_method("wall_r") and mode != "keep":
		var wr: float = Ca.wall_r() + 0.9
		if int(Ca.work("walls")) > 0 and hx * hx + hz * hz > pow(Ca.outer_r() + 0.6, 2.0): wr = Ca.outer_r() + 0.6   # the outer ring too
		wr = minf(wr, sqrt(hx * hx + hz * hz) - 0.15) if hx * hx + hz * hz > pow(Ca.wall_r() + 0.2, 2.0) else wr   # right up against it
		if hx * hx + hz * hz > wr * wr and hx * hx + hz * hz < (wr + back + 1.0) * (wr + back + 1.0):
			var wt: float = float(Ca.y) + float(Ca.wall_h) + 1.0
			var k1 := 0.1
			while k1 <= back:
				var qx := hx + dx * k1
				var qz := hz + dz * k1
				if qx * qx + qz * qz < wr * wr and hy + (3.0 - sin(pe) * 0.8 * k1) * (k1 / back) < wt:
					back = maxf(0.1, k1 - 0.2); walled = true
					break
				k1 += 0.2
	var Wd := _n("World")
	if Wd and Wd.get("solids") != null: back = Wd.solids.cam_back(hx, hy, hz, dx, dz, back, 0.35 - sin(pe) * 0.5)   # and out of houses, ruins and boulders
	var up := 3.0 * hk * (1.0 if walled else minf(1.0, back / back0)) + 0.4 + 1.7 * art.storm.cam   # with his back to the wall the view looks over his head (the wall leans away)
	if not walled and back < back0: up = maxf(up, lerpf(3.0, 2.25, clampf(back - 0.3, 0.0, 1.0)) * hk)   # right up against a house or a ruin: over his shoulder, not at his hips; closer still, over his head
	var o := Vector3(hx + dx * back, y + up - sin(pe) * back * 0.8, hz + dz * back)
	var gy := ground_y(o.x, o.z) + 0.8
	if Wd and Wd.get("bridges"):
		var b: Variant = Wd.bridge_at(x, z, 0.6)
		if b != null and y < Wd.deck_y(b, x, z) - 1.2:   # he is down by the river: the eye stays low with him, not over the deck that hides him
			if Wd.bridge_at(o.x, o.z, 0.8) != null: gy = maxf(Wd.height(o.x, o.z), Wd.water_at(o.x, o.z)) + 0.3
			o.y = minf(o.y, Wd.deck_y(b, x, z) - 0.7)
	if o.y < gy: o.y = gy
	return o

var _ghosts := {}   # towers standing between the eye and him: how far each is dissolved
## A tower he stands beside never hides him: whatever of it lies between the eye and him dissolves (its shadow stays), and comes back when the view is clear
func _see_past(real_dt: float) -> void:
	var on: bool = (ctl or chase) and camera != null and mode != "tower" and mode != "keep"
	var c := camera.global_position if camera else Vector3.ZERO
	var Wd := _n("World")
	if Wd and Wd.has_method("open_bridge"): Wd.open_bridge(Wd.bridge_over(Vector3(x, y, z), c) if on else -1, real_dt)
	if not on and _ghosts.is_empty(): return
	var h := Vector2(x, z); var e := Vector2(c.x, c.z)
	for t in towers():
		if not (t is Tower) or t.model.is_empty() or not t.model.get("mat"): continue
		var want := 0.0; var k: float = _ghosts.get(t, 0.0)
		var p := Vector2(t.x, t.z)
		if on and h.distance_squared_to(p) < 200.0:
			var near := Geometry2D.get_closest_point_to_segment(p, h.lerp(e, 0.12), e)   # (from just behind him to the eye)
			if near.distance_to(p) < t.reach() + (0.8 if k > 0.0 else 0.4) and (p - h).dot(e - h) > 0.0 and h.distance_to(e) > 0.8: want = 1.0
		if want == 0.0 and k == 0.0: continue
		k = damp(k, want, 12.0, real_dt)
		if t.possessed and t.branch != "A": _ghosts.erase(t); t.ghost(-1.0); continue   # (Possess sees through it in its own way)
		if want == 0.0 and k < 0.03: _ghosts.erase(t); t.ghost(0.0); continue
		_ghosts[t] = k; t.ghost(k)
	for t in _ghosts.keys(): if not is_instance_valid(t) or not t in towers(): _ghosts.erase(t)

func update_camera(real_dt: float) -> void:
	if camera == null: return
	var eye := cam_eye()
	var lt := Vector3(x + sin(cam_yaw) * 5.0, y + (3.4 if pilot != null else 2.2) + sin(cam_pitch) * 5.0, z + cos(cam_yaw) * 5.0)
	lt.y -= 2.5 * art.storm.cam   # (in the storm's air he looks down on the field)
	if cam_pitch > 0.45:   # looking up past the old limit tilts the view itself, up to straight overhead
		var vk := smoothstep(0.45, 1.05, cam_pitch)
		var vc := cos(cam_pitch)
		lt = lt.lerp(eye + Vector3(sin(cam_yaw) * vc * 12.0, sin(cam_pitch) * 12.0, cos(cam_yaw) * vc * 12.0), vk)
	var fp := smoothstep(0.0, 1.0, arms.aimK) if pilot == null and not arms.is_melee() else 0.0
	if fp > 0.001:   # aiming a ranged weapon: first person, at his eye
		var cp := cos(cam_pitch)
		var fe := Vector3(x + sin(cam_yaw) * 0.3, y + FP_EYE * S(), z + cos(cam_yaw) * 0.3)
		fe.y = maxf(fe.y, ground_y(fe.x, fe.z) + 0.6)
		eye = eye.lerp(fe, fp)
		lt = lt.lerp(fe + Vector3(sin(cam_yaw) * cp * 10.0, sin(cam_pitch) * 10.0, cos(cam_yaw) * cp * 10.0), fp)
	if pilot != null:   # aiming the automaton's weapon: down its sights, the way he aims his own
		fp = smoothstep(0.05, 1.0, pa.aimK) if pa.on() else 0.0
		var pe: Vector3 = pa.sight(real_dt)
		if fp > 0.001:
			var pc := cos(cam_pitch)
			eye = eye.lerp(pe, fp)
			lt = lt.lerp(pe + Vector3(sin(cam_yaw) * pc * 12.0, sin(cam_pitch) * 12.0, cos(cam_yaw) * pc * 12.0), fp)
	_cam_dip = damp(_cam_dip, -0.26 * land_k * (1.0 - fp), 16, real_dt)
	if _cam_dip < -0.001:
		eye.y += _cam_dip; lt.y += _cam_dip * 0.55
	# batch 43: the eye follows with an exact critically-smoothed lag (no jitter at any frame rate); snaps in first person
	var c := camera.global_position
	var Kc := _n("Cam")
	if fp > 0.6 or (Kc and Kc.get("glide") != null): c = eye   # (a glide reads the pose it is heading for)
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
	var hide := fp > 0.55 and pilot == null
	if pilot != null and rig.bi.has("neck"): rig.skel.set_bone_pose_scale(rig.bi.neck, Vector3.ONE * (0.001 if fp > 0.55 else 1.0))   # its head never blocks the view
	rig.g.visible = not hide
	arms.view_model(self, hide, real_dt)
	fp_on = fp > 0.55
	var sprk := 1.0 if sprinting and Vector2(mvx, mvz).length() > 7.0 else 0.0
	var f0 := float(opts_().get("fov", 75.0)) - 4.0 + 6.0 * sprk * (1.0 - arms.aimK)
	var zs := scope_of(); var zk := scope_k()
	if _vk_fov != 0.0: camera.fov -= _vk_fov; _vk_fov = 0.0
	camera.fov = damp(camera.fov, lerpf(f0, KsScope.fov(zs[0], zs[1], zs[2], real_dt), zk) if zs.size() else f0 - arms.aimK * 16.0 - (pa.aimK * float(pa.A.get("zoom", 14)) if pilot != null and pa.on() else 0.0), 18.0 if zs.size() and zk > 0.97 else 6.0, real_dt)   # batch 35: the long gun's sights and the scope zoom further
	_view_kick_step(real_dt)
