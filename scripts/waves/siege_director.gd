class_name SiegeDirector
extends RefCounted
## V6.2's Siege (game.js 22985-23185): the siege director. After every wave it measures how deep the horde got (close / near /
## reach / depth) and sizes the next one (P multiplies the wave budget). Also surge waves, gate charges, the last stand, mercy
## and the walls' bounded battering rate. Reached as `Waves.siege`. Real campaign battles only (Battle.attract off, or force).

const SIEGE_MIN := 0.6
const SIEGE_MAX := 1000.0
const SIEGE_UP := 1.55
const SIEGE_NEAR := 12.0
const SIEGE_CLOSE := 26.0

var W: Node   # Waves
var P := 1.0
var ceil_ := SIEGE_MAX
var hurt := 0.0
var reached := 0
var near := 0
var close := 0
var sent := 0
var force := false
var lvl := 0
var relief := false
var scan_t := 0.0
var hold := 0
var stand := 0.0
var stood := false
var calm := 0
var charges := 0
var charge_t := 0.0
var wd: Dictionary = {}
var gate0 := 1.0
var dep_s := 0.0
var dep_n := 0
var last_dep := 0.0
var swarm_lost := 0.0   # of the castle's life, by this wave's swarm
var bucket := -1.0
var bucket_t := -1.0
var T_SIEGE: Dictionary
var SURGE: Dictionary
var CHARGE: Dictionary
var STAND: Dictionary
var BATTER: Dictionary

func _init(waves: Node) -> void:
	W = waves
	T_SIEGE = KsData.table("siege_t"); SURGE = KsData.table("surge"); CHARGE = KsData.table("charge")
	STAND = KsData.table("stand"); BATTER = KsData.table("batter")

func _b() -> Node:
	return FoeMath.sys("Battle")

func stand_k() -> float: return STAND.k if stand > 0.0 else 1.0
func stand_fire() -> float: return STAND.fire if stand > 0.0 else 1.0

func on() -> bool:
	var b := _b()
	return b != null and b.active and not b.free and (force or not b.attract)

func real() -> bool:
	var b := _b()
	return b != null and b.active and (force or not b.attract)

func mul() -> float:
	if on(): return P
	var b := _b()
	if b and b.active and b.free and (force or not b.attract): return maxf(1.0, sqrt(P))
	return 1.0

func floor_at(mi: int, w: int) -> float:
	var Wv: int = W.waves_of(mi)
	return 0.75 + 0.75 * clampf((w - 1) / float(maxi(1, Wv - 1)), 0.0, 1.0)

func is_surge(mi: int, w: int) -> bool:
	if not on() or w < SURGE.from or w % int(SURGE.every) != 0 or _swarm_comes(mi, w): return false
	return w < W.waves_of(mi) and not W.is_boss_wave(mi, w) and W.mid_boss(mi, w) == null and not W.dread.is_wave(mi, w)

func _swarm() -> Variant:
	var G := FoeMath.sys("Game")
	return G.get("swarm") if G else null
func _swarm_comes(mi: int, w: int) -> bool:   # Game.swarm: that wave has its own great rush
	var S: Variant = _swarm()
	return S != null and S.comes(mi, w)

func wave_k(mi: int, w: int) -> float: return surge_k() if is_surge(mi, w) else 1.0
func surge_k() -> float: return clampf(SURGE.k - 0.25 * log(maxf(1.0, P / 8.0)) / log(2.0), 1.25, SURGE.k)

## Per-foe reward factor: gold P^-0.85, XP and drops P^-0.5.
func reward(kind: String) -> float:
	var p := minf(mul(), W.HORDE.numCap)
	return pow(p, -0.85) if kind == "gold" else pow(p, -0.5)

func target() -> Dictionary:
	var sv := FoeMath.sys("Save")
	var k := "siege"
	if sv and sv.get("data") is Dictionary and sv.data.get("settings") is Dictionary:
		k = str(sv.data.settings.get("siege", "siege"))
	return T_SIEGE.get(k, T_SIEGE.siege)

func reset(p: float = 1.0, _c: Variant = null) -> void:
	P = clampf(p if p else 1.0, SIEGE_MIN, SIEGE_MAX); ceil_ = SIEGE_MAX; calm = 0; hurt = 0.0
	reached = 0; near = 0; close = 0; sent = 0; hold = 0; lvl = level()

## V6.2 killSwell: how much the director's swell divides each foe's kill points (Towers / Captain killPts).
func kill_swell() -> float:
	var b := _b()
	if not on() or b == null: return 1.0
	var key := Vector3(P, b.map_idx, b.wave)
	if key != _ks_key:   # (asked for every kill; the same all through a step)
		var K: Dictionary = KsData.table("kill_k")
		_ks = pow(clampf(P * wave_k(b.map_idx, maxi(1, b.wave)), 1.0, K.swellCap), K.swellPow); _ks_key = key
	return _ks
var _ks := 1.0; var _ks_key := Vector3(-1, -1, -1)

func level() -> int: return roundi(log(P) / log(1.5))

func start_wave(d: Dictionary) -> void:
	hurt = 0.0; reached = 0; near = 0; close = 0; relief = false; charges = 0; charge_t = 0.0; wd = d; stood = false; stand = 0.0; dep_s = 0.0; dep_n = 0; swarm_lost = 0.0
	sent = 0
	for g in d.get("groups", []): sent += int(g.count)
	var b := _b()
	gate0 = b.gate / b.gate_max if b and b.gate_max > 0 else 1.0
	if d.get("surge", false): charge_t = 9.0 + randf() * 5.0

## How deep foes get before they fall (0 = edge of the field, 1 = the outer wall).
func on_death(e: Foe) -> void:
	var b := _b()
	if not on() or e.boss or e.warlord or e.brute or e.swarm or e.lead or b.state != "wave": return
	var oR: float = b.castle().outer_r()
	var r := Vector2(e.x, e.z).length()
	var play_r: float = KsData.table("play").r
	dep_s += clampf(1.0 - (r - oR) / maxf(5.0, play_r - oR), 0.0, 1.0); dep_n += 1

## How much of a blow the walls take (the rest is shrugged off this second).
func take_batter(dmg: float) -> float:
	var b := _b()
	if not real() or not (b.gate_max > 0): return dmg
	var B: float = b.gate_max
	var cap: float = B * BATTER.burst
	var now: float = b.total_time
	if bucket_t != now:
		var dt := maxf(0.0, minf(1.0, now - maxf(0.0, bucket_t)))
		bucket = minf(cap, (cap if bucket < 0.0 else bucket) + B * BATTER.rate * dt); bucket_t = now
	var take := minf(dmg, maxf(0.0, bucket))
	bucket -= take
	return take

func update(dt: float) -> void:
	if stand > 0.0: stand = maxf(0.0, stand - dt)
	var b := _b()
	if not on() or b.state != "wave": return
	charge_check(dt)
	scan_t -= dt
	if scan_t > 0.0: return
	scan_t = 0.3
	var oR: float = b.castle().outer_r()
	for e: Foe in Enemies.in_radius(0, 0, oR + SIEGE_CLOSE):
		if e.boss or e.warlord: continue
		if not (e.sg & 4): e.sg |= 4; close += 1
		if not (e.sg & 2) and Vector2(e.x, e.z).length() < oR + SIEGE_NEAR: e.sg |= 2; near += 1

func hit(e: Foe, dmg: float) -> void:
	if not on(): return
	var b := _b()
	if not stood and b.gate < b.gate_max * STAND.at and b.state == "wave":
		stood = true; stand = STAND.t
		Bus.emit("lastStand")
	if b.gate_max > 0: hurt += dmg / b.gate_max
	if not (e.sg & 1) and not e.boss and not e.warlord: e.sg |= 1; reached += 1
	# mercy: the castle under 42% in a wave halves the rest of this wave's horde, the next one smaller
	if not relief and b.gate < b.gate_max * 0.42:
		relief = true
		for sp in b.spawners:
			if not sp.get("boss") and not sp.get("warlord") and sp.left > 1: sp.left = ceili(sp.left * 0.5)
		if b.gate + swarm_lost * b.gate_max < b.gate_max * 0.42: P = clampf(P * 0.8, SIEGE_MIN, SIEGE_MAX); hold = 2   # (what a swarm broke is not held against him)

func charge_check(dt: float) -> void:
	var b := _b()
	if wd.is_empty() or wd.get("boss") != null or b.wave < CHARGE.fromWave or b.free or _swarm_comes(b.map_idx, b.wave): return
	var max_n := 2 if (P >= CHARGE.twoAt or wd.get("surge", false)) else 1
	if charges >= max_n: return
	charge_t -= dt
	if charge_t > 0.0: return
	charge_t = 0.5
	if wd.get("surge", false) and charges == 0 and b.gate > b.gate_max * 0.5:
		launch_charge(maxi(1, sent) * SURGE.chargeK); return
	var snt := maxi(1, sent)
	var left := 0
	for sp in b.spawners:
		if not (sp.get("boss") or sp.get("warlord")): left += sp.left
	var alive: int = Enemies.list.size()
	var g: float = b.gate / maxf(1.0, b.gate_max)
	if left > snt * 0.3 or alive > maxf(8.0, snt * 0.28) or g < 0.75 or alive > CHARGE.aliveMax: return
	if near / float(snt) > target().near * 1.2: return
	launch_charge(snt)

func launch_charge(snt: float) -> void:
	var b := _b()
	var mi: int = b.map_idx
	var w: int = b.wave
	var lk: float = W.lean_k()
	var n := roundi(clampf(snt * CHARGE.share * pow(maxf(1.0, P), 0.3) * (1.0 + 0.4 * charges), CHARGE.min * W.HORDE.thin * lk, CHARGE.max * W.HORDE.thin * lk))
	var Dd: float = W.D(mi, mini(w, W.waves_of(mi)))
	var pool: Array = W.roster(Dd).filter(func(d): return d.size in ["XS", "S", "M"] and not FoeWaves.truthy(W.trait_of(d, "kite")))
	if pool.is_empty(): pool = W.roster(Dd)
	pool.sort_custom(func(a, c): return a.minD > c.minD)
	var picks := pool.slice(0, mini(3, pool.size()))
	var gates: Array = wd.get("gates", [0])
	# the charge comes from the bottom of the realm's size window, same hit points
	var win: Dictionary = W.size_win(mi, w)
	var in_w := func(d): return W.sz_i(d) >= win.lo and W.sz_i(d) <= mini(win.hi, win.lo + 1) and not FoeWaves.truthy(W.trait_of(d, "kite")) and not d.get("boss", false)
	var p2: Array = W.roster(Dd).filter(in_w)
	p2.sort_custom(func(a, c): return a.minD > c.minD)
	p2 = p2.slice(0, 3)
	if p2.is_empty():
		p2 = W.ENEMY_DEFS.filter(in_w)
		p2.sort_custom(func(a, c): return a.minD < c.minD)
		p2 = p2.slice(0, 3)
	if p2.size() and picks.size():
		var hp := func(a: Array) -> float:
			var s := 0.0
			for d in a: s += d.totalHp
			return s / a.size()
		var k: float = hp.call(picks) / hp.call(p2)
		picks = p2
		if k < 1.0: n = maxi(mini(n, 6), roundi(n * k))
	if picks.is_empty(): return
	var g0 := randi() % gates.size()
	var nG := mini(gates.size(), 3 if n > 120 else (2 if n > 50 else 1))
	var per := ceili(n / float(nG * picks.size()))
	for k in nG:
		for q in picks.size():
			b.spawners.append({"id": picks[q].id, "left": per, "gap": CHARGE.window / per, "t": q * 0.6 + k * 0.3, "gate": gates[(g0 + k) % gates.size()],
				"hp_mul": wd.hp_mul, "spd_mul": wd.get("spd_mul", 1.0) * CHARGE.speed, "wave": w, "charge": true, "lk": LEAN_K() if lk < 1.0 else 1.0})
	sent += per * nG * picks.size()
	charges += 1
	Bus.emit("hordeCharge", per * nG * picks.size(), charges)

func LEAN_K() -> float: return W.LEAN_K

## A wave was cleared: size the next one (proportional control on close / near / reach / depth and the castle's health).
func end_wave(bossy: bool) -> void:
	if not on():
		hurt = 0.0; return
	var b := _b()
	var T := target()
	var n := maxf(8.0, sent)
	var r := reached / n
	var z := near / n
	var c := close / n
	var g: float = minf(1.0, b.gate / maxf(1.0, b.gate_max) + swarm_lost)
	var lost := maxf(0.0, gate0 - g)
	var surge: bool = wd.get("surge", false)
	hurt = 0.0; reached = 0; near = 0; close = 0
	var dmp := 1.0 / pow(maxf(1.0, P / 6.0), 0.3)
	var dep := dep_s / dep_n if dep_n > 8 else 0.0
	last_dep = dep
	var pr: float = 0.15 * c / T.close + 0.15 * z / T.near + 0.4 * r / T.reach + 0.3 * dep / T.depth
	var f := 1.0
	if g < 0.3 or lost > 0.4: f = 0.72
	elif surge: f = 0.88 if (lost > 0.25 or g < 0.45) else (1.6 if pr < 0.1 else (1.15 if pr < 0.35 else 1.0))
	elif g < 0.45 or r > T.reach * 2.2 or lost > 0.2: f = 0.84
	elif pr > 1.5: f = 0.92
	elif pr > 1.15: f = 0.98
	elif pr < 0.1: f = 1.85
	elif pr < 0.25: f = 1.0 + (SIEGE_UP - 1.0) * dmp
	elif pr < 0.6: f = 1.0 + 0.26 * dmp
	else: f = 1.0 + 0.07 * dmp
	if bossy and f > 1.0: f = 1.0 + (f - 1.0) * 0.4
	calm = calm + 1 if pr < 0.15 else 0
	if f > 1.0:
		var lim := 1.2 if P >= 100 else ((1.32 if P >= 15 else (1.5 if P >= 6 else 2.0)) * (1.0 + 0.12 * mini(4, maxi(0, calm - 1))))
		f = minf(f, lim)
	if hold > 0:
		hold -= 1
		if f > 1.0: f = 1.0
	if f < 0.9: hold = maxi(hold, 1)
	P = clampf(maxf(P * f, floor_at(b.map_idx, b.wave + 1)), SIEGE_MIN, SIEGE_MAX)
	var L := level()
	if L != lvl: Bus.emit("siegeLevel", P, L > lvl)
	lvl = L
