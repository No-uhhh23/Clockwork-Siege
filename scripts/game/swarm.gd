extends RefCounted
## The swarm and the hunt (Dec 30, 2026, Noah: "swarms of enemies sometimes that almost overwhelm you and make you pull out the best tower's overcharge";
## HANDOFF "The swarm and the hunt"). Game.swarm.
## THE SWARM: in waves 9, 14, 19 ... (from wave 4 in later realms) a horn sounds in mid-wave and one dense mass of quick foes runs at the castle. It is sized by
## what his defence has really been killing a second, so it stays more than towers and blade can hold alone, however strong he is; an overdrive breaks it. If
## its front melts before it gets near, more follow at once. What it learned (`k`) goes into the next one and is saved with the run. The siege director
## leaves its foes out of its count (Foe.swarm), and half of what it broke is mended once it is broken: it frightens, the next wave is still fair.
## THE HUNT: some foes leave the road and come for him, on foot or at the tower he sits in (the swarm's). Off the road a foe stands where `em_x / em_z` say
## (the place a split child bursts from), so neither the C++ passes nor the grid know the difference; its place on the road waits for it.
## Not in Rival Castles, Trials, the title or a battle the bot builds; with two captains the swarm comes (the host sends it), the hunt does not.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const EVERY := 5          # waves 4, 9, 14 ...: the one before a warlord's (19 and 24 are the Dread's: there it is 22)
const FIRST := 9          # in the first realm
const WARN := 3.0         # s between the horn and the first of them
const HOLD := 105.0       # s of his own killing power that one swarm's life is worth, at k = 1
const MOST := 560         # foes on the field, about
const N := [150, 480, 12.0]   # one swarm: in wave 9, and from wave 40 on; a realm further counts as so many waves. His power sets their life, never their number
const AS := 0.55          # they are worth (gold, XP, blows at the wall) what so big a part of them was before Dec 31, when Noah asked for more: the rest is only number
const ALONE := 0.25        # crowd() of the better towers that strike one foe a shot
const CROWD := [0.07, 0.1]   # crowd(): for each m of blast squared, for each foe a chain leaps to
const SPEED := 5.2        # m/s
const WINDOW := 5.0       # s from its first foe to its last
const FRONTS := 3         # how often more may follow when the front melts
const NEAR := 12.0        # m from the outer wall: they are "at the gates"
const OD_SOFT := 2.5     # so much more harm the swarm takes, from all he has, while an overdrive runs: that is what breaks it
const OD_SOFT_1 := 7.0   # the first swarms: his towers are small yet, and this is where he learns it
const MEND := 0.5
const PAY_MIN := 40
const PAY := 0.25         # of the last wave's gold, for breaking it
const RES := 70.0         # how full the strongest tower's overdrive is when the horn sounds

const HUNT_R := 26.0      # m: from how far they come for him
const HUNT_R2 := 34.0     # the swarm's
const HUNT_LOSE := 44.0
const HUNT_T := 14.0      # s before one gives up
const CLAW_T := 7.0       # s one claws at his tower: close under the gun most can't point at it, so then it runs on to the castle, for good
const TIRE := [28.0, 1.3, 2.0]   # a leader this old, or at the wall, takes so much more harm each half second, up to so much
const TIRE_ALL := [40.0, 1.12, 15.0]   # and so does every one of the swarm in time: a rush that has not won by then breaks, no siege of minutes
const HUNT_V := 4.6       # m/s at least
const HUNT_V2 := 8.0      # the swarm's
const RUSH := [18.0, 13.0, 1.3, 4.0]   # a leader within so many m rears, then throws itself at him: m/s, s, s between
const RING := [11.0, 9.5, 4.5, 0.35]   # first the leaders run round him, so many m off, at m/s, for s at most, to cut him off from the castle and both sides; then they rush one after another, s apart
const LEAD := 350.0       # life of a leader in his own bare blows (Captain.dmg_base): some 5 s of his fire; they come for him and nothing else
const LEAD_SC := 1.55
const BLOW := 0.045         # of his health, before his armour: what a blow of the swarm's is worth at least
const RAM := 0.18         # and of a leader that runs into him
const TOWER_K := 0.035    # of a tower's life a second, with a crowd clawing at it

var on := true            # tests compare battles without it
var hunt_on := true
var ask := false          # tests: also in a battle the bot builds
var k := 1.0
var up := false           # one is under way
var front := 0
var sent := 0
var left := 0
var at_gates := 0         # of them that came near
var lost: float:          # of the castle's life, by them
	get: return Waves.siege.swarm_lost
var log_ := []            # tests: what each one did
var _due := -1.0
var _due_h := -1.0        # the hunters
var _wave := 0
var _killed := 0.0        # life taken this second
var _sec := 0.0
var _ring: Array[float] = []
var _best := 0.0          # the most a second over 6 s, in this wave and (a little less) the ones before
var _tick := 0.0
var _od := false          # an overdrive ran against this one
var _tire := 0.0
var od_friend := 0.0      # Battle.total_time until which the other captain's overdrive runs
var _soft := {}           # Foe: true, while an overdrive runs
var _gold0 := 0.0
var _earned := 0.0
var _fell := 0
var hunters := {}         # Foe: {s, t, stuck, cd}
var _cool := {}           # Foe: when it may hunt again
var _behind := 0.0
var _scan := 0.0
var _claw := 0.0
var _beacon := 0.0

func _green() -> bool: return Battle.wave < (20 if Battle.map_idx == 0 else 10)   # his first swarms, and a realm's first
func _init() -> void:
	Bus.on("battleStart", func(_a = null, _b = null, _c = null): _clear(); _best = 0.0; _earned = 0.0; _gold0 = _gold())
	Bus.on("waveStart", func(w = null, _b = null, _c = null):
		_clear(); _best *= 0.85; _gold0 = _gold(); _wave = int(w) if (w is int or w is float) else 0
		_due_h = randf_range(12.0, 24.0) if _live() and _wave >= (6 if Battle.map_idx == 0 else 3) and not at(Battle.map_idx, _wave) and not Waves.is_boss_wave(Battle.map_idx, _wave) and not Waves.siege.is_surge(Battle.map_idx, _wave) else -1.0   # (a surge is enough by itself)
		_due = 13.0 if _live() and at(Battle.map_idx, _wave) else -1.0)
	Bus.on("waveClear", func(_a = null, _b = null, _c = null):
		if up: _broken()
		_earned = _gold() - _gold0; _clear())
	Bus.on("overdrive", func(_t = null, _k = null, _c = null): if KsNet.co: KsNet.co.ask("od", [Possess.od_t]))   # (a friend's breaks it too)
	Bus.on("foeDeath", func(e = null, _s = null, _c = null): if e is Foe: _died(e))

func _clear() -> void:
	hunters.clear(); _cool.clear(); _behind = 0.0; od_friend = 0.0; _soft.clear(); up = false; front = 0; sent = 0; left = 0; at_gates = 0; _due = -1.0; _due_h = -1.0; _ring.clear(); _killed = 0.0; _sec = 0.0

func _gold() -> float: return float(Battle.stats.get("gold", 0.0))
func _live() -> bool: return on and Battle.active and not Battle.attract and KsNet.rival == null and not KsNet.mirror() and (Battle.sword_start or ask)

## does a swarm come in that wave?
static func at(mi: int, w: int) -> bool:
	if (w % EVERY != EVERY - 1 and w != 22) or w < (FIRST if mi == 0 else EVERY - 1): return false
	return not Waves.is_boss_wave(mi, w) and Waves.mid_boss(mi, w) == null and not Waves.dread.is_wave(mi, w) and not (w <= Waves.waves_of(mi) and (Waves.GIANT.waves.has(float(w)) or Waves.TITAN.waves.has(float(w))))
func comes(mi: int, w: int) -> bool: return _live() and at(mi, w)

# ------------------------------------------------------------------------------------------------- the swarm
func _died(e: Foe) -> void:
	hunters.erase(e); _cool.erase(e); _soft.erase(e)
	if e.swarm: left -= 1
	if not (e.boss or e.warlord or e.brute) and Possess.od_t <= 0.0: _killed += e.max_hp + e.plate_max

## a tower's paper strength counts one foe a shot; in a swarm its blast, chain or field reaches many
static func crowd(t: Object) -> float:
	var st: Dictionary = t.st; var f := 1.0; var r := float(st.get("splash", 0.0))
	for x in [["zone", "r"], ["bloom", "r"], ["orbit", "burst"]]:
		if st.get(x[0]) is Dictionary: r = maxf(r, float(st[x[0]].get(x[1], 0.0)))
	f += minf(3.0, CROWD[0] * r * r)
	var c: Variant = st.get("chain")
	if c is float or c is int: f += CROWD[1] * c
	if st.get("orbit") is Dictionary: f *= maxf(1.0, float(st.orbit.get("n", 4.0)) / 4.0)
	if st.get("aura") is Dictionary: f *= 2.0
	if st.get("cluster"): f *= 1.3
	if f <= 1.0 and int(KsData.table("towers")[t.form].get("tier", 1)) > 1: return ALONE   # arrows and guns: a strong shot is wasted on one small foe
	return f

## what he and his towers can kill a second
func power() -> float:
	var s := 0.0
	for t in Towers.list: if t.form and not t.broken: s += t.god_dps() * crowd(t)
	return maxf(maxf(_best, s * 0.8), 25.0)

func _measure(dt: float) -> void:
	_sec += dt
	if _sec < 1.0: return
	_sec -= 1.0; _ring.append(_killed); _killed = 0.0
	if _ring.size() > 6: _ring.pop_front()
	if _ring.size() == 6: _best = maxf(_best, _ring.reduce(func(a, b): return a + b) / 6.0)

## before the foes' step: those off the road stand where the crowd pushed them
func pre() -> void:
	for e: Foe in hunters: e.em_x = e.x; e.em_z = e.z

## once a battle step, after the foes'
func step(dt: float) -> void:
	if Battle.state != "wave":
		if hunters.size(): _call_off()
		return
	_measure(dt)
	if _due > 0.0:
		_due -= dt
		if _due <= 0.0: _due = 1.0 if _early() else -1.0; if _due < 0.0: call_in()
	if _due_h > 0.0:
		_due_h -= dt
		if _due_h <= 0.0: _hunters()
	if up: _press(dt)
	_soften()
	_tire -= dt
	if _tire <= 0.0 and _soft.is_empty():
		_tire = 0.5
		for e: Foe in Enemies.list:
			if e.lead and (e.at_wall or e.age > TIRE[0]): e.dmg_taken_mul = maxf(e.dmg_taken_mul, minf(TIRE[2], e.dmg_taken_mul * TIRE[1]))
			if e.swarm and e.age > TIRE_ALL[0]: e.dmg_taken_mul = minf(TIRE_ALL[2], e.dmg_taken_mul * TIRE_ALL[1])
	_hunt(dt)

func _early() -> bool:   # most of the wave is out and thinned, or it has gone on for long enough
	if Battle.wave_time > 40.0: return false
	var n := 0
	for s in Battle.spawners: n += int(s.left)
	return n > Waves.siege.sent * 0.2 or Enemies.list.size() > maxf(30.0, Waves.siege.sent * 0.4)

## the horn: the first front, or one more behind it
func call_in() -> void:
	var g := _fronts(); var n := _send(g)
	if n <= 0: return
	if not up: _fell = int(Battle.stats.falls); _od = false
	up = true; front += 1
	Bus.emit("swarm", n, front, g)
	if KsNet.co and KsNet.co.live: KsNet.co.link.say("swarm", [n, front])
	if front > 1: return
	Battle.od_left = maxi(Battle.od_left, 1)
	var t: Variant = strongest()
	if t != null:
		if Possess.active == t: Possess.res = maxf(Possess.res, RES)
		else: t.res = maxf(t.res, RES)

## the tower whose overdrive does most (never a barracks)
func strongest() -> Variant:
	var b: Variant = null
	for t in Towers.list: if t.form and not t.broken and t.branch != "A" and (b == null or t.god_dps() > b.god_dps()): b = t
	return b

func _fronts() -> Array:   # the side he stands on, and more as it grows
	var g: Array = Battle.wave_data.get("gates", [0]).duplicate()
	if g.is_empty(): g = [0]
	g.shuffle()
	var near := {}
	for i in g:
		near[i] = INF
		for p in Battle.gate_routes[int(i) % Battle.gate_routes.size()]: near[i] = minf(near[i], Battle.paths[int(p)].nearest(Captain.x, Captain.z).d)
	if front == 0: g.sort_custom(func(a, b): return near[a] < near[b])
	return g.slice(0, clampi((1 if Battle.wave + Battle.map_idx * N[2] < 14 else 2) + int(k * 0.5 * front), 1, 3))   # (from two sides once he has seen the first)

## the quick ground beasts he has met, the biggest first
func _beasts() -> Array:
	var met: Dictionary = Waves.foe_allowed(Battle.map_idx, Battle.wave)
	var L: Array = Waves.ENEMY_DEFS.filter(func(d): return met.has(d.id) and d.size in ["XS", "S", "M"] and not Waves.is_air_or_smoke(d) and float(d.speed) >= 2.5 and not Enemies.TRAIN_MOBS.has(d.model))
	L.sort_custom(func(a, b): return a.totalHp > b.totalHp)
	return L

func _send(gates: Array) -> int:
	var mi: int = Battle.map_idx; var w: int = Battle.wave; var wd: Dictionary = Battle.wave_data; var hpm := float(wd.get("hp_mul", 1.0))
	var pool: float = power() * HOLD * k * (0.1 if _green() else 1.0) * (1.0 + 0.3 * front)
	var lk: float = Waves.lean_k()
	var most := clampi(MOST - Enemies.list.size(), 90, N[1])
	var n := mini(most, roundi(lerpf(N[0], N[1], clampf((w + mi * N[2] - 9.0) / 31.0, 0.0, 1.0))))
	if front: n = roundi(n * 0.7)
	# quick ground beasts he has met: the biggest kinds of which so many still are no more than he can be asked to kill
	var L: Array = _beasts(); if L.is_empty(): return 0
	var fit := L.filter(func(d): return d.totalHp * hpm * n * 0.45 <= pool)
	var picks: Array = (fit if fit.size() else L.slice(-1)).slice(0, 3)
	var mean := 0.0
	for d in picks: mean += float(d.totalHp) * hpm / picks.size()
	var hp_k := clampf(pool / (n * mean), 0.25, 12.0)
	var out := 0
	n = maxi(20, roundi(n * lk)); hp_k /= lk; lk /= AS
	var per := maxi(1, roundi(n / float(gates.size() * picks.size())))
	for g in gates.size():
		for q in picks.size():
			var d: Dictionary = picks[q]
			Battle.spawners.append({"id": d.id, "left": per, "gap": WINDOW / per, "t": (WARN if front == 0 else 0.6) + q * 0.35 + g * 0.8, "gate": gates[g], "hp_mul": hpm * hp_k,
				"spd_mul": clampf(SPEED / float(d.speed), 1.0, 2.4), "wave": w, "charge": true, "swarm": true, "lk": lk})
			out += per
	# its leaders
	out += _leaders(picks[0], 2 + mini(4, int(w / 11.0)) + (1 if front else 0), gates[0], (WARN if front == 0 else 0.6) + 0.5, true)
	sent += out; left += out
	return out

## big ones that come for him and nothing else; `n` of them
func _leaders(d: Dictionary, n: int, gate: int, t: float, sw: bool) -> int:
	var hpm := float(Battle.wave_data.get("hp_mul", 1.0))
	Battle.spawners.append({"id": d.id, "left": n, "gap": 0.7, "t": t, "gate": gate, "hp_mul": hpm * 2.0,
		"tough": minf(1.0, hpm * 2.0 * float(d.hp) / (float(Captain.dmg_base) * LEAD * (1.0 + Battle.wave / 25.0) * (1.0 if sw else 0.5))),   # (less harm taken, not more life: a foe's blows grow with its life)
		"spd_mul": clampf(SPEED * 1.1 / float(d.speed), 1.0, 2.6), "wave": Battle.wave, "charge": true, "swarm": sw, "lead": true, "scale": LEAD_SC, "lk": 1.0})
	return n

## while an overdrive runs the swarm breaks under everything he has
func _soften() -> void:
	var run: bool = up and (Possess.od_t > 0.0 or Battle.total_time < od_friend or (_green() and _soft.size() > 0));   # (the first ones never get over it)
	var k_od := OD_SOFT_1 if _green() else OD_SOFT * (1.6 if Battle.map_idx == 0 and Battle.wave < 30 else 1.0)
	if run:
		_od = true
		for e: Foe in Enemies.list: if e.swarm and not _soft.has(e): _soft[e] = true; e.dmg_taken_mul *= k_od
	elif _soft.size():
		for e: Foe in _soft: e.dmg_taken_mul /= k_od
		_soft.clear()

## in the waves between, one to three such hunters come alone, in mid-wave
func _hunters() -> void:
	var L: Array = _beasts(); if L.is_empty(): return
	_leaders(L[randi() % mini(3, L.size())], 1 + mini(2, int((Battle.wave + Battle.map_idx * 4) / 14.0)), int(_fronts()[0]), 0.5, false)
	if KsNet.co == null: Bus.emit("hunters")

func _press(dt: float) -> void:
	_tick -= dt
	if _tick > 0.0: return
	_tick = 0.25
	var oR: float = Castle.outer_r(); var now := 0
	for e: Foe in Enemies.in_radius(0, 0, oR + NEAR):
		if not e.swarm: continue
		now += 1
		if not (e.sg & 8): e.sg |= 8; at_gates += 1
	_dust()
	_beacon -= 0.25
	if _beacon <= 0.0:   # the tower to get into
		_beacon = 1.2; var t: Variant = strongest()
		if t != null and Possess.active == null and Battle.od_left > 0: KsU.fx(&"ring", [t.x, t.y + 0.4, t.z, 6.0, [0.9, 2.6, 3.8], 0.9]); KsU.fx(&"glow", [t.x, t.y + t._top(), t.z, 3.0, [0.6, 1.8, 2.8], 0.5])
	if left <= 0 and not Battle.spawners.any(func(s): return s.get("swarm")): _broken(); return
	# its front melted and never came near: that was only the front
	if front < (2 if _green() else FRONTS) and at_gates < sent * 0.12 and left < sent * 0.3 and Battle.gate > Battle.gate_max * 0.6 and not Battle.spawners.any(func(s): return s.get("swarm")):
		k = minf(k * 1.25, 40.0); call_in()

## the ground shakes and dust stands over them as they come
func _dust() -> void:
	var L: Array = Enemies.list
	if L.is_empty() or KsU.node("FX") == null: return
	var n := 0; var C := Captain
	for i in mini(5, L.size()):
		var e: Foe = L[randi() % L.size()]
		if not e.swarm or not e.alive: continue
		n += 1
		KsU.fx(&"smoke", [e.x, e.y + 0.3, e.z, 1, 1.5, [0.52, 0.45, 0.36], 0.3, 1.5, 0.7])
		KsU.shake(0.05 + 0.1 * clampf(left / 200.0, 0.0, 1.0), e.x, e.z)
	if n and C.mode == "down": return

## the castle groans but does not fall to one swarm alone: the more of it they broke, the slower they break the rest
func spare() -> float:
	var full := 0.15 if _green() else 0.25
	return clampf(1.0 - (lost - full) / 0.28, 0.02, 1.0) * clampf(Battle.gate / maxf(1.0, Battle.gate_max) / 0.6, 0.05, 1.0) * (1.0 if _soft.is_empty() else 0.2 if _green() else 0.7)   # (under an overdrive they falter)

func _broken() -> void:
	up = false
	var reach := at_gates / maxf(1.0, sent); var fell := int(Battle.stats.falls) > _fell
	log_.append({"w": Battle.wave, "n": sent, "k": k, "front": front, "reach": reach, "lost": lost, "fell": fell})
	# the next one: he should lose about a quarter to a half of the castle if he leaves it to the towers, and little if he meets it well
	k = clampf(k * (0.8 if lost > 0.5 or fell else 0.95 if lost > 0.35 else 1.05 if lost > 0.12 or _od else 1.35 if lost > 0.04 else 1.6), 0.5, 40.0)   # (one that an overdrive broke did what it is for)
	if Battle.state in ["breach", "defeat"]: return
	if lost > 0.0: Battle.gate = minf(Battle.gate_max, Battle.gate + Battle.gate_max * lost * MEND)
	var g := maxi(PAY_MIN, roundi(_earned * PAY))
	if g > 0: Loot.add_gold(g, 0, 0, true)
	Bus.emit("swarmBroken", sent, g)
	if KsNet.co and KsNet.co.live: KsNet.co.link.say("swarmBroken", [sent, g])

# ------------------------------------------------------------------------------------------------- the hunt
## what a foe's blow at him does (CapBlock): a swarm's small beasts would else be scratches to a grown captain
func blow(e: Object, dmg: float) -> float:
	if not (e is Foe and (e.swarm or e.lead)): return dmg
	var b: float = Captain.hp_max * BLOW * (1.7 if e.lead else 1.0) / (1.0 + Captain.block.held.size() / 17.0)   # (held by many he still has some seconds to break out)
	return clampf(dmg, b, b * 2.0)

func _want() -> Variant:   # where he can be come at: [x, z, how near they get, the tower]
	if not hunt_on or not _live() or KsNet.co != null or Captain.mode in ["down", "leap", "keep"]: return null
	if Possess.active != null and not Possess.remote:
		var t: Object = Possess.active
		if t.branch != "A": return [t.x, t.z, 2.9, t]
	if not Captain.alive() or Captain.mode == "tower" or Vector2(Captain.x, Captain.z).length() < Castle.outer_r() + 1.0: return null
	return [Captain.x, Captain.z, 1.0, null]

func _hunt(dt: float) -> void:
	var W: Variant = _want()
	if W == null:
		if hunters.size(): _call_off()
		return
	var heat: float = Captain.block.heat()
	_scan -= dt
	if _scan <= 0.0 and (Battle.wave > 3 or Battle.map_idx > 0):
		_scan = 0.3
		var cap := (4 if W[3] else roundi(4.0 + 7.0 * heat)) + ((18 if W[3] else roundi(18.0 + 10.0 * heat)) if up else 0)
		if hunters.size() < cap:
			for e: Foe in Enemies.in_radius(W[0], W[1], HUNT_R2):
				if hunters.size() >= cap: break
				if e.hunt_r > (0.55 if e.swarm else 0.0 if W[3] else 0.14 + 0.16 * heat) or not _fits(e): continue
				if not e.swarm and not e.lead and Vector2(e.x - W[0], e.z - W[1]).length() > HUNT_R: continue
				hunters[e] = {"s": e.s, "t": 0.0, "stuck": 0.0}; e.em_x = e.x; e.em_y = e.y; e.em_z = e.z; e.em_h = 0.0; e.em_t = 0.0; e.em_d = 1e6
	var oR: float = Castle.outer_r(); var claw := 0
	for e: Foe in hunters.keys():
		if not hunters.has(e): continue   # (one before it killed him, or fell on his thorns: the list is another by now)
		var h: Dictionary = hunters[e]
		if not e.alive: hunters.erase(e); continue
		h.t += dt
		var dx: float = W[0] - e.x; var dz: float = W[1] - e.z; var d := maxf(1e-4, sqrt(dx * dx + dz * dz))
		if e.fl_t > 0.0 or e.charm_t > 0.0 or d > HUNT_LOSE or h.stuck > 1.2 or (h.t > HUNT_T and e.blocker == null and d > 5.0): _back(e); continue
		if h.t > HUNT_T * 3.0: _back(e); _cool[e] = INF; continue   # (whatever holds it there: a wave must end)
		e.s = h.s
		var r: float = W[2] + e._rad * e.scale * 0.7
		dx /= d; dz /= d
		var ring := (fmod(e.hunt_r * 37.0, 1.0) * 2.0 - 1.0) * 1.35 * clampf((d - 5.0) / 9.0, 0.0, 1.0)   # they come round him from both sides, not in a file
		var tx := dx * cos(ring) - dz * sin(ring); dz = dx * sin(ring) + dz * cos(ring); dx = tx
		if e.blocker == null and e._sp > 0.05 and d > r:
			var v: float = maxf(e._sp, (HUNT_V2 if e.swarm or e.lead else HUNT_V) * e.slow_mul); var ok := false; h.v = Vector2.ZERO
			if e.lead and not W[3]:
				var go: Variant = _circle(e, h, d, dt)
				if go is Vector2: v = maxf(v, RING[1] * e.slow_mul); dx = go.x; dz = go.y
				else:
					v = _rush(e, h, d, v, dt)
					if v > HUNT_V2 * 1.2: dx = W[0] - e.x; dz = W[1] - e.z; var l0 := maxf(1e-4, sqrt(dx * dx + dz * dz)); dx /= l0; dz /= l0   # (a rush goes straight)
			e.dist += maxf(0.0, v - e._sp) * dt; v *= dt   # (the legs keep up)
			for a: float in [0.0, 0.6, -0.6, 1.2, -1.2]:   # round what stands in the way
				var b: float = a if e.hunt_r * 100.0 - floorf(e.hunt_r * 100.0) < 0.5 else -a
				var ux := dx * cos(b) - dz * sin(b); var uz := dx * sin(b) + dz * cos(b)
				if Nav.is_blocked(e.x + ux * 0.9, e.z + uz * 0.9) and not Nav.is_blocked(e.x, e.z) and d > (7.0 if W[3] else 4.0): continue
				if Vector2(e.x + ux * v, e.z + uz * v).length() < oR + 0.4: continue
				e.x += ux * v; e.z += uz * v; h.v = Vector2(ux, uz) * (v / maxf(1e-4, dt)); h.d = d - r; dx = ux; dz = uz; ok = true; break
			h.stuck = 0.0 if ok else h.stuck + dt
			if not ok and h.has("ct"): h.ct = INF; h.stuck = 0.0   # (no way round: then from here)
		else:
			h.v = Vector2.ZERO
			if W[3] and d <= r + 0.6: claw += 1
		if W[3] and d < r + 2.5:
			h.claw = h.get("claw", 0.0) + dt
			if h.claw > CLAW_T + e.hunt_r * 4.0: _back(e); _cool[e] = INF; continue
		if h.get("rush", 0.0) > RUSH[3] and d < r + 0.9:   # it runs into him: the blow a dodge, a parry or the guard can answer
			h.rush = RUSH[3]; e.thrust_t = 1.0; Enemies.attack_move(e); Captain.block.blow_lands(e, Captain.hp_max * RAM)
		e.y = KsU.ground_y(e.x, e.z)
		e.em_x = e.x; e.em_y = e.y; e.em_z = e.z; e.em_t = 0.0
		e.yaw = FoeMath.ang_approach(h.get("yaw", e.yaw), atan2(dx, dz), 7.0 * dt); h.yaw = e.yaw; e.hmx = 0.0; e.hmz = 0.0; e.bend = 0.0
	# they claw at the tower he sits in
	_claw -= dt
	if claw and _claw <= 0.0:
		_claw = 0.5
		W[3].damage_tower(W[3].dur_max * TOWER_K * _claw * minf(1.0, claw / 8.0))
		for e: Foe in hunters:
			if e.alive and randf() < 0.4 and Vector2(e.x - W[0], e.z - W[1]).length() < W[2] + e._rad * e.scale * 0.7 + 0.6: Enemies.attack_move(e)

## a leader's place in the ring round him, and the way there (null: it stands there, or has taken long enough). The first of them comes between him and the
## castle, the next to either side, so that whoever backs away backs into one
func _circle(e: Foe, h: Dictionary, d: float, dt: float) -> Variant:
	if h.get("rush", 0.0) > 0.0 or h.has("rear") or d > HUNT_R: return null
	if not h.has("ct"):
		h.ct = 0.0; var used := {}
		for o: Foe in hunters: if o.lead and hunters[o].has("slot"): used[hunters[o].slot] = true
		h.slot = 0
		while used.has(h.slot): h.slot += 1
	h.ct += dt
	if h.ct > RING[2]: return null
	var a := atan2(e.x - Captain.x, e.z - Captain.z)
	var want: float = atan2(-Captain.x, -Captain.z) + ceilf(h.slot * 0.5) * (1.1 if h.slot % 2 else -1.1)
	var off := wrapf(want - a, -PI, PI)
	if absf(off) < 0.4 and d < RING[0] + 4.0:
		h.ct = INF; h.hold = RING[3] * (h.slot % 5); return null
	a += clampf(off, -0.7, 0.7); var R: float = maxf(RING[0], d - 5.0) if absf(off) > 0.5 else RING[0]
	return Vector2(Captain.x + sin(a) * R - e.x, Captain.z + cos(a) * R - e.z).normalized()

## a leader's rush: it rears for half a second (that is his to see and dodge), then comes faster than he can back away
func _rush(e: Foe, h: Dictionary, d: float, v: float, dt: float) -> float:
	var q: float = h.get("rush", 0.0) - dt
	h.rush = q
	if q > RUSH[3]: return RUSH[1] * e.slow_mul   # under way
	if q > 0.0: return v
	if q > -0.5:
		if d > RUSH[0]: h.rush = 0.0; return v
		if not h.has("rear"):
			h.rear = true; KsU.sfx("tele", {"x": e.x, "z": e.z, "possessed": true}); KsU.fx(&"glow", [e.x, e.y + 1.6, e.z, 2.4, [4, 2.2, 0.8], 0.3])
			if KsNet.co == null and Vector2(e.x - Captain.x, e.z - Captain.z).normalized().dot(Vector2(sin(Captain.cam_yaw), cos(Captain.cam_yaw))) < 0.1 and Battle.total_time > _behind: _behind = Battle.total_time + 9.0; Bus.emit("behind")
		if h.get("hold", 0.0) > 0.0: h.hold -= dt; h.rush = -0.001   # (they come one after another: each can be dodged)
		e.rear_t = maxf(e.rear_t, 0.9); return 0.0
	h.erase("rear"); h.erase("ct"); h.erase("slot"); h.rush = RUSH[2] + RUSH[3]
	return RUSH[1] * e.slow_mul

func _fits(e: Foe) -> bool:
	return e.alive and not (e.boss or e.warlord or e.brute or e.kite or e.train or e.at_wall or e.ignore_block or e.smoke) and e.size in ["XS", "S", "M"] and e.blocker == null \
		and e.em_t >= e.em_d and e.fl_t <= 0.0 and e.hop_t <= 0.0 and e.id != Enemies.GOLD and not hunters.has(e) and e.s > e.path.ext_s and e.s < e.path.L - 4.0 and float(_cool.get(e, 0.0)) < e.age

## how far a hunter runs on in t seconds: shots at it are led (Combat.lead)
func drift(e: Foe, t: float) -> Vector2:
	var h: Dictionary = hunters.get(e, {}); var v: Vector2 = h.get("v", Vector2.ZERO)
	return (v * t * 0.95).limit_length(maxf(0.0, h.get("d", 0.0)))

func _call_off() -> void:
	for e: Foe in hunters.keys(): _back(e)

## back to the road, at the place nearest to where it stands
func _back(e: Foe) -> void:
	hunters.erase(e); _cool[e] = e.age + 4.0
	if e.blocker == Captain.block: Captain.block.release(e)
	var P: GamePath = e.path; var q: Dictionary = P.nearest(e.x, e.z)
	e.s = clampf(q.s, P.ext_s, P.L - 3.0); e.sep = 0.0; e.flank = 0.0
	e.em_x = e.x; e.em_y = e.y; e.em_z = e.z; e.em_h = 0.0; e.em_t = 0.0
	e.em_d = clampf(float(q.d) / 4.5, 0.4, 6.0)
