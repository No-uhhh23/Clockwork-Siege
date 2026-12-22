extends Node
## Autoload `Guards`: V6.2 batch 7 wall guards (game.js 44685-44810). Hired at the castle for gold, they walk the ring between the
## castle wall and the outer wall, pin the foes that reach the walls and cut them down; lost guards come back after a while.
## V6.2 batch 15 removed hiring (max() is 0), so in play the list stays empty; the logic is kept so a save or the Castle port can
## still set a count (set_count). Guards are Units (drawn and solid with the barracks troops). Ticked by Units.step.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")

const GUARD := {"type": "pike", "hp": 120, "hpStage": 10, "dmg": 10, "dmgStage": 1.6, "rate": 1.1, "reach": 2.0, "respawn": 14, "sight": 9, "block": 1}

## the post the guards belong to: looks like a tower to Unit / Units (x, y, z, possessed, fx, st.units.respawn, units, plot)
class Post extends RefCounted:
	var x := 0.0; var y := 0.0; var z := 0.0; var possessed := false; var remote := false; var fx := {}
	var st := {"kind": "guards", "units": {"respawn": 14}}; var lead_mul := 1.0; var plot := {"i": 0}; var guard := true
	var units: Array = []; var form: Variant = null; var vow: Variant = null; var cap_unit: Variant = null; var rally: Variant = null
	var auto_dead := false; var hp_scale := 1.0

## the damage source (Enemies.damage credits it; kills count for the battle)
class Src extends RefCounted:
	var dmg_scale := 1.0; var possessed := false; var over_t := 0.0; var fx: Variant = null; var st := {}
	func credit(d: float, _e: Variant = null, _dot := false) -> void:
		var B := FoeMath.sys("Battle")
		if B and B.stats is Dictionary: B.stats.dmg = float(B.stats.get("dmg", 0)) + d
	func on_kill(_e: Variant) -> void: pass

var list: Array = []
var post := Post.new()
var src := Src.new()

func _c() -> Node: return FoeMath.sys("Castle")
func _cv(m: String, args: Array = [], d: Variant = 0.0) -> Variant:
	var C := _c(); return C.callv(m, args) if C and C.has_method(m) else d

func max_n() -> int: return 0   # batch 15: wall guards removed (was 2 + castle level + halls)
func cost() -> float:
	var n := list.size(); return Tower.nice_num(60 + 45 * n + 8 * n * n)
func can() -> bool:
	var L := FoeMath.sys("Loot"); return list.size() < max_n() and L and L.gold >= cost()
func wall_r() -> float: return float(_cv("wall_r", [], 6.0))
func outer_r() -> float:
	var B := FoeMath.sys("Battle"); var c: Variant = B.castle() if B else null
	return c.outer_r() if c and c.has_method("outer_r") else 12.0
func ring_r() -> float: return (wall_r() + outer_r()) / 2 if _cv("work", ["walls"], 0) else wall_r() + 1.8

func reset() -> void:
	var U := FoeMath.sys("Units")
	for u: Unit in list:
		u.release_all()
		if U: U.list.erase(u)
	list.clear(); post.units = list

func set_count(n: int) -> void:
	reset()
	for i in n: add(true)

func add(quiet := false) -> Unit:
	var u := Unit.new(post, GUARD.type, list.size())
	var S := float(_cv("stage", [], 1))
	u.max_hp = (GUARD.hp + GUARD.hpStage * S) * float(_cv("mul", ["hp"], 1.0)); u.hp = u.max_hp
	u.tint = Vector3(1.25, 1.05, 0.75)
	var r := ring_r(); u.x = 0.0; u.z = r; u.y = KsU.ground_y(0, r); u.spawn_t = 1.0 if quiet else 0.0   # out of the gate (south)
	u.pa = home_a(list.size(), list.size() + 1); u.dir = 1.0 if list.size() % 2 else -1.0
	list.append(u)
	var U := FoeMath.sys("Units")
	if U: U.list.append(u)
	relayout()
	return u

func home_a(i: int, n: int) -> float: return PI / 2 + i * TAU / maxi(1, n)
func relayout() -> void:
	var n := list.size()
	for i in n: var u: Unit = list[i]; u.slot = i; u.home_a = home_a(i, n); u.arc = PI / maxi(1, n)

func hire() -> bool:
	var B := FoeMath.sys("Battle"); var L := FoeMath.sys("Loot")
	if not (B and B.active) or list.size() >= max_n(): return false
	if not (L and L.spend(cost())): return false
	var u := add(false)
	KsU.fx(&"ring", [u.x, u.y + 0.2, u.z, 2.4, [3, 2.4, 1.2], 0.5])
	KsU.sfx("villager")
	KsU.emit("guardHired", list.size())
	return true

func update(dt: float) -> void:
	if list.is_empty() or dt <= 0: return
	var E := FoeMath.sys("Enemies"); var B := FoeMath.sys("Battle")
	var S := float(_cv("stage", [], 1))
	var dmg := (GUARD.dmg + GUARD.dmgStage * S) * float(_cv("mul", ["hp"], 1.0)) * (1 + 0.15 * float(_cv("charm", ["blade"], 0)))
	var C := _c(); post.y = float(C.y) if C and C.get("y") != null else 0.0
	var wr := wall_r(); var r_in := wr + 0.7; var r_out := (outer_r() if _cv("work", ["walls"], 0) else wr + 3) + 3.5; var rP := ring_r()
	var det: bool = B.global_detect if B else false
	for u: Unit in list:
		u.bob += dt * 6
		if u.hurt_t > 0: u.hurt_t -= dt
		if u.lunge_t > 0: u.lunge_t = maxf(0.0, u.lunge_t - dt * 4)
		if u.knock_t > 0: u.knock_t -= dt
		if u.dead:
			if u.death_t > 0: u.death_t -= dt; continue
			u.respawn_t -= dt
			if u.respawn_t <= 0: u.dead = false; u.hp = u.max_hp; u.spawn_t = 0.0; u.x = 0.0; u.z = rP; u.y = KsU.ground_y(0, rP)
			continue
		if u.spawn_t < 1: u.spawn_t = minf(1.0, u.spawn_t + dt * 3)
		if u.held.is_empty() and u.hp < u.max_hp: u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.05 * dt)
		for i in range(u.held.size() - 1, -1, -1):
			var e: Foe = u.held[i]
			if not e.alive or e.blocker != u: u.held.remove_at(i)
		var tgt: Variant = u.held[0] if u.held.size() else (u.target if KsU.alive(u.target) else null)
		if tgt and (KsU.hyp(tgt.x, tgt.z) > r_out + 1 or KsU.hyp(tgt.x - u.x, tgt.z - u.z) > GUARD.sight + 4): tgt = null; u.target = null
		u.find_t -= dt
		if tgt == null and u.find_t <= 0:
			u.find_t = 0.25
			var best: Foe = null; var bs := 1e9
			for e: Foe in E.in_radius(u.x, u.z, GUARD.sight):
				if not e.alive or e.kite or e.untargetable or (e.smoke and e.reveal_t <= 0 and not det): continue
				if KsU.hyp(e.x, e.z) > r_out: continue
				var d := KsU.hyp(e.x - u.x, e.z - u.z) - (3.0 if e.at_wall else 0.0)
				if d < bs: bs = d; best = e
			tgt = best; u.target = best
		var gx: float; var gz: float
		if tgt:
			var dx: float = tgt.x - u.x; var dz: float = tgt.z - u.z; var l := KsU.hyp(dx, dz)
			if l == 0: l = 1.0
			var want: float = GUARD.reach * 0.75 + float(tgt.def.get("rad", 0.8)) * 0.4 * tgt.scale
			gx = tgt.x - dx / l * want; gz = tgt.z - dz / l * want
			if u.held.size() < GUARD.block and l < want + 1.2 and not tgt.blocker and tgt.hop_t <= 0 and not tgt.boss and not (tgt.charm_t > 0):
				tgt.blocker = u; tgt.block_t = 0.0; u.held.append(tgt)
		else:   # patrol this guard's stretch of the ring, turning at its ends
			u.pa = (u.home_a if is_nan(u.pa) else u.pa) + u.dir * dt * 1.6 / rP
			if u.pa > u.home_a + u.arc: u.dir = -1.0
			elif u.pa < u.home_a - u.arc: u.dir = 1.0
			gx = cos(u.pa) * rP; gz = sin(u.pa) * rP
		var r := KsU.hyp(gx, gz)
		if r == 0: r = 1.0
		var rc := clampf(r, r_in, r_out); gx *= rc / r; gz *= rc / r
		var dx := gx - u.x; var dz := gz - u.z; var d := KsU.hyp(dx, dz); var sp := (5.2 if tgt else 2.4) * (1.6 if d > 6 else 1.0)
		if d > 0.08 and u.knock_t <= 0: var k := minf(1.0, sp * dt / d); u.x += dx * k; u.z += dz * k
		r = KsU.hyp(u.x, u.z)
		if r == 0: r = 1.0
		if r < r_in: u.x *= r_in / r; u.z *= r_in / r
		var face := atan2(tgt.x - u.x, tgt.z - u.z) if tgt else (atan2(dx, dz) if d > 0.2 else u.yaw)
		u.yaw = KsU.ang_approach(u.yaw, face, dt * 10)
		u.y = KsU.ground_y(u.x, u.z)
		u.atk_cd -= dt * GUARD.rate
		if u.atk_cd <= 0:
			var v: Variant = tgt if tgt and KsU.hyp(tgt.x - u.x, tgt.z - u.z) < GUARD.reach + float(tgt.def.get("rad", 0.8)) * 0.5 * tgt.scale + 0.6 else null
			if v:
				u.atk_cd = 1.0; u.lunge_t = 1.0
				E.damage(v, dmg, "melee", src, {"dir": Vector3(sin(u.yaw), 0, cos(u.yaw))})
				if KsU.spend(2): KsU.fx(&"sparks", [v.x, v.y + 0.8, v.z, 3, 3, [3, 2.6, 2], 0.25, 0.05])
			else: u.atk_cd = 0.1
