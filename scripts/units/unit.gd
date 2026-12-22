class_name Unit
extends RefCounted
## One barracks warrior / automaton / hound / wall guard (V6.2 section 17 `class Unit`, game.js 21914-21957), V6.2 names in
## snake_case. A foe's `blocker` is one of these: Enemies.update reads alive / holds / hurt / knock / release.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

var tower: Variant          # the Tower (or Guards' post dictionary-like object)
var type := ""
var slot := 0
var x := 0.0
var y := 0.0
var z := 0.0
var yaw := 0.0
var alive := true
var hp := 1.0
var max_hp := 1.0
var respawn_t := 0.0
var held: Array = []
var atk_cd := 0.0
var lunge_t := 0.0
var hurt_t := 0.0
var stand_t := 0.0
var used_stand := false
var target: Variant = null
var home_x := 0.0
var home_z := 0.0
var home_yaw: Variant = null
var spawn_t := 0.0
var attacks := 0
var dash_cd := 0.0
var dash_t := 0.0
var leap_t := 0.0
var bob := 0.0
var knock_t := 0.0
var ranged_cd := 0.0
var dead := false
var death_t := 0.0
var trail_t := 0.0
var cap := false
var tint := Vector3.ONE
# steering / patrol / formation
var vx := 0.0
var vz := 0.0
var pace := -1.0
var pat_t := 0.0
var pat_x := NAN
var pat_z := NAN
var prowl := false
var fol: Dictionary = {}
var body_e: Variant = null
var body_a := 0.0
var wet_t := 0.0
var dry: Dictionary = {}
var vault_y := 0.0
var vaulting := false
var spin_k := 0.0
var fire_t := 0.0
var hand_n := 0
var shot_n := 0
var sfx_n := 0
var r := 0.0                # body radius (Units.rad)
var t_spd := 0.0            # its type's speed and scale, and (automatons) whether it carries a gun (Units._new_type)
var t_scl := 1.0
var t_arms := false
# guards
var pa := NAN
var dir := 1.0
var home_a := 0.0
var arc := 0.0
var find_t := 0.0
# drawing (gait)
var gv := 0.0
var gw := 0.0
var gd := 0.0
var wd := 0.0
var ph := -1.0
var lod := 0                 # distance mesh drawn last frame (0 full, 1, 2)
var _gt := NAN
var _gx := NAN
var _gz := NAN
var _lx := NAN
var _lz := NAN

func _init(t: Variant = null, p_type := "", p_slot := 0) -> void:
	tower = t; type = p_type; slot = p_slot
	if t != null:
		x = float(KsU.g(t, &"x", 0.0)); z = float(KsU.g(t, &"z", 0.0)); y = float(KsU.g(t, &"y", 0.0))
	home_x = x; home_z = z
	atk_cd = randf() * 0.5; bob = randf() * 6.0; ranged_cd = randf()

func holds(e: Variant) -> bool: return held.has(e)

func release(e: Variant) -> void:
	held.erase(e)
	if e and e.blocker == self: e.blocker = null

func release_all() -> void:
	for e in held:
		if e and e.blocker == self: e.blocker = null
	held.clear()

func _tfx() -> Dictionary:
	var f: Variant = KsU.g(tower, &"fx", {})
	return f if f is Dictionary else {}

func hurt(d: float, e: Variant = null) -> void:
	if not alive or dead or stand_t > 0.0: return
	var T: Variant = tower
	var fx := _tfx()
	hp -= d * (0.6 if KsU.g(T, &"possessed", false) else 1.0) * (0.7 if fx.get("flameAura") else 1.0)
	if hurt_t <= 0.0 and randf() < 0.5:
		KsU.fx(&"dir_sparks", [x, y + 1.0, z, (e.x - x if e else 0.0) * -0.3, 0.5, (e.z - z if e else 0.0) * -0.3, 3, 4, [3.6, 2.6, 1.4], 0.25, 0.06])
	hurt_t = 0.15
	if hp <= 0.0:
		if fx.get("standingDeath") and not used_stand:
			used_stand = true; stand_t = float(fx.standingDeath); hp = 1.0
			KsU.fx(&"glow", [x, y + 1.4, z, 3, [4, 1.4, 0.4], 0.5])
			return
		die()

func knock(e: Variant) -> void:
	release(e)
	knock_t = 0.35
	var dx: float = x - e.x; var dz: float = z - e.z; var l := KsU.hyp(dx, dz)
	if l == 0.0: l = 1.0
	x += dx / l * 1.2; z += dz / l * 1.2
	hurt(max_hp * 0.15, e)

func die() -> void:
	release_all()
	dead = true; death_t = 0.6
	var T: Variant = tower
	var st: Variant = KsU.g(T, &"st", {})
	var U: Variant = st.get("units", {}) if st is Dictionary else {}
	var rs: float = float(U.get("respawn", 7.0)) if U is Dictionary else 7.0
	respawn_t = rs * (0.5 if KsU.g(T, &"possessed", false) else 1.0) * (1.6 if cap else (0.85 if KsU.f(T, &"lead_mul", 1.0) > 1.0 else 1.0))
	KsU.fx(&"sparks", [x, y + 1, z, 10, 5, [3, 2, 1], 0.4, 0.07])
	KsU.fx(&"chunks", [x, y + 1, z, (randf() - 0.5) * 4, 4, (randf() - 0.5) * 4, 0.25, [0.5, 0.12, 0.08], 1.6, 10])
	KsU.sfx("unitDie", {"x": x, "z": z})
