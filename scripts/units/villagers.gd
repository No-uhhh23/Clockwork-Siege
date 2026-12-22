extends Node
## Autoload `Villagers`: V6.2 section 29 VILLAGERS (game.js 44668-44916). The castle's villagers (2 + 2 a castle level + the
## Longhouse + crowns) come out by themselves as it grows; each free one takes the tower that needs an engineer most (damaged
## first, then the strongest, then the nearest). An engineer at his post repairs the tower (ENG_REPAIR of its durability a second,
## + Armory 'engRepair'%) and gives it +12% rate / +8% range (Tower.compute_stats reads t.engineer.state == "eng"), and scouts:
## big foes heading into his tower's sector are called out (Bus "scout"(tower, foe)). Batch 53: the crews are never drawn.
## Ticked by Units.step (V6.2's SIM_SYS 'villagers').

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const ENG_RATE := 0.12
const ENG_RANGE := 0.08
const ENG_REPAIR := 0.035
const ENG_SCOUT_R := 34.0

class Villager extends RefCounted:
	var id := 0; var state := "idle"; var tower: Variant = null
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var t := 0.0
	var wx := 0.0; var wz := 0.0; var work_t := 0.0

var total := 1
var list: Array = []
var alerted := {}
var scout_t := 0.0
var auto_t := 0.0
var _wired := false

func _castle() -> Node: return FoeMath.sys("Castle")
func _battle() -> Node: return FoeMath.sys("Battle")
func _towers() -> Array:
	var T := FoeMath.sys("Towers"); return T.list if T else []

func reset() -> void:
	clear()
	total = 0
	alerted = {}
	grant(1)
	if not _wired:
		_wired = true
		KsU.node("Bus").on("castleUp", func(_a = null, _b = null, _c = null):   # batch 38: the castle grew: its new villagers come out
			var B := _battle()
			if B and B.active: sync(true))

func clear() -> void: list.clear()
func set_total(n: int) -> void: clear(); total = 0; grant(maxi(1, n))

func grant(n: int) -> void:
	for i in n:
		total += 1
		var a := randf() * TAU; var r := 4.6 + randf() * 2
		var v := Villager.new(); v.id = total; v.x = cos(a) * r; v.z = sin(a) * r; v.yaw = randf() * TAU; v.t = randf() * 10
		list.append(v)

func idle() -> Array: return list.filter(func(v): return v.state == "idle" or v.state == "home")

func max_total() -> int:
	var C := _castle()
	if C == null: return 2
	var lv := int(C.level) if C.get("level") != null else 0
	var hall := int(C.work("hall")) if C.has_method("work") else 0
	var fl := int(C.flag_n("villager")) if C.has_method("flag_n") else 0
	return 2 + lv * 2 + 2 * hall + fl

func train_cost() -> int: return roundi(45 + 35 * maxi(0, total - 1) + 10 * pow(maxi(0, total - 4), 2))
func can_train() -> bool: return false
func train() -> bool: sync(true); return false

func sync(_loud := false) -> void:
	var n := max_total() - total
	if n <= 0: return
	grant(n)
	KsU.emit("villagerTrained", total)

func need_score(t: Variant) -> float:
	return (100.0 * (1.0 - t.dur / maxf(1, t.dur_max)) + 40 if t.dur < t.dur_max else 0.0) + maxi(1, t.level) * 6 + t.enh * 2 - KsU.hyp(t.x, t.z) * 0.05

func auto_assign() -> void:
	var B := _battle()
	if not (B and B.active) or idle().is_empty(): return
	var need := _towers().filter(func(t): return t.form and t.engineer == null and not KsU.g(t, &"no_eng", false))
	need.sort_custom(func(a, b): return need_score(a) > need_score(b))
	for t in need:
		if not assign(t, true): break   # batch 53: at once (no one walks out)

## send the free villager nearest a tower out to man it
func assign(t: Variant, instant := false) -> bool:
	if t == null or not t.form or t.engineer != null: return false
	var v: Villager = null; var bd := 1e9
	for c: Villager in idle():
		var d := KsU.hyp(c.x - t.x, c.z - t.z)
		if d < bd: bd = d; v = c
	if v == null: return false
	v.tower = t; t.engineer = v
	var a := atan2(-t.z, -t.x) + 0.7
	v.wx = t.x + cos(a) * 2.6; v.wz = t.z + sin(a) * 2.6
	v.state = "eng" if instant else "walk"
	if instant: v.x = v.wx; v.z = v.wz
	t.compute_stats()
	KsU.emit("engineer", t, true)
	return true

func unassign(t: Variant) -> void:
	var v: Villager = t.engineer
	if v == null: return
	t.engineer = null; v.tower = null; v.state = "home"
	var a := randf() * TAU; var r := 4.6 + randf() * 2
	v.wx = cos(a) * r; v.wz = sin(a) * r
	t.compute_stats()
	KsU.emit("engineer", t, false)

func on_tower_gone(t: Variant) -> void: if t.engineer != null: unassign(t)
func working(t: Variant) -> bool: return t.engineer != null and t.engineer.state == "eng"

func update(dt: float) -> void:
	if list.is_empty(): return
	auto_t -= dt
	if auto_t <= 0: auto_t = 0.5; sync(false); auto_assign()   # batch 38
	var B := _battle(); var towers := _towers()
	var AR := FoeMath.sys("Armory")
	for v: Villager in list:
		v.t += dt
		if v.tower != null and (not v.tower.form or not towers.has(v.tower)):
			var t: Variant = v.tower; v.tower = null
			if t: t.engineer = null
			v.state = "home"
		if v.state == "walk" or v.state == "home":
			var dx := v.wx - v.x; var dz := v.wz - v.z; var d := KsU.hyp(dx, dz); var sp := 6.5 * dt
			if d <= sp:
				v.x = v.wx; v.z = v.wz; v.state = "eng" if v.state == "walk" else "idle"
				if v.state == "eng" and v.tower:
					var t: Variant = v.tower; t.compute_stats()
					KsU.fx(&"ring", [v.x, KsU.ground_y(v.x, v.z) + 0.2, v.z, 1.6, [2.4, 2, 1.2], 0.4])
					KsU.fx(&"ring", [t.x, KsU.ground_y(t.x, t.z) + 0.3, t.z, 3.2, [3, 2.4, 1.1], 0.5])
					KsU.fx(&"sparks", [t.x, KsU.ground_y(t.x, t.z) + 1.4, t.z, 10, 5, [3.4, 2.6, 1.2], 0.45, 0.05])
					if not B.attract: KsU.sfx("repair", {"x": t.x, "z": t.z})
			else: v.x += dx / d * sp; v.z += dz / d * sp; v.yaw = atan2(dx, dz)
		elif v.state == "eng" and v.tower:
			var t: Variant = v.tower
			v.yaw = atan2(t.x - v.x, t.z - v.z)
			if t.dur < t.dur_max and B and B.active:   # repairs, in battle and between waves
				var k: float = 1.0 + (AR.power("engRepair") if AR and AR.has_method("power") else 0.0) / 100.0
				t.repair(t.dur_max * ENG_REPAIR * k * dt)
				v.work_t -= dt
				if v.work_t <= 0: v.work_t = 0.45
		elif v.state == "idle":
			if randf() < dt * 0.25:
				var a := randf() * TAU; var r := 4.4 + randf() * 2.4; v.wx = cos(a) * r; v.wz = sin(a) * r; v.state = "home"
		v.y = KsU.ground_y(v.x, v.z)
	# scouts: engineers call out elites, warlords and great engines heading for their sector
	scout_t -= dt
	if scout_t <= 0 and B and B.state == "wave":
		scout_t = 0.5
		var E := FoeMath.sys("Enemies")
		for t in towers:
			if not working(t): continue
			for e: Foe in E.in_radius(t.x, t.z, ENG_SCOUT_R):
				if alerted.has(e.uid): continue
				var big := e.boss or e.warlord or e.size == "XL" or e.size == "XXL" or (e.size == "L" and e.age < 30)
				if not big: continue
				alerted[e.uid] = true
				KsU.emit("scout", t, e)
		if alerted.size() > 400:
			var keys := alerted.keys().slice(-200); alerted = {}
			for k in keys: alerted[k] = true
