class_name FoeWaves
extends Node
## Autoload `Waves` (V6.2 section 18, game.js 22914-23708): budgeted procedural waves. Realm 1's authored openers, the organic
## wave characters (swarm / army / invasion / heavy) over each realm's size window, foe introductions (FOE_INTRO), warlords,
## the warband's brutes, the Long Shadow giants, titans, heart wardens, the Dread, the spider cap, freeplay (endless) scaling,
## per-map trims. Also holds the SIEGE DIRECTOR (`Waves.siege`, V6.2's global Siege) and THE DREAD (`Waves.dread`).
## Tables come from data/*.json (horde, map_tune, b6_hp, size_ladder, wave_chars, band, giant, titan, dread...); the small
## constants V6.2 never exposed on window.__ks are below. Make a wave: Waves.make(map_idx, w) -> Dictionary (V6.2 field names
## in snake_case: groups [{id, count, gap, delay, gate, lk, hp_k}], boss, boss_k, warlord, heart, brutes, giants, titans, dread,
## dread_join, boss_gate, gates, hp_mul, boss_hp, spd_mul, w, surge, theme).

const MAP_DIFF := [0.8, 0.85, 0.95, 1, 1, 1, 1, 1, 1, 1, 1, 1]
const THEMES := ["mixed", "swarm", "heavy", "fast", "air", "stealth", "mixed", "elite"]
const SPIDERS := ["ne", "saru", "tsukiusagi", "hihi", "scuttlegrinder", "scrapbeetle", "kuroushi"]
const SPIDER_CAP := 0.3
const SZ_GAP := [0.12, 0.16, 0.4, 0.9, 1.5, 2.1]
const WAVE_SHAPES := ["swarm", "army", "invasion", "army", "swarm", "heavy", "army", "invasion", "swarm", "army"]
const WAVE_BIG_REACH := 5
const SZ_ORD := ["XS", "S", "M", "L", "XL", "XXL"]
const WARLORD_EVERY := 5
const MID_BOSS_K := 0.45
## The realm's own boss at its last wave carries at least this share of the wave's hit points (less what the giants beside him carry), as the
## giants do with GIANT.share. Without it his strength ignored how far the siege had grown: realm 3's boss had 20k at wave 50, its giant at
## wave 38 had 270k. His escort is already cut to 40% of a normal wave. Not in V6.2.
const BOSS_SHARE := [0.6, 0.42]   # alone, at least beside giants
const FOE_FRESH := 10
const EARLY_SHARE := 0.12
const HEART_EVERY := 10
const ENDLESS_HP := 1.012
const ENDLESS_CAPK := 4.0
const ENDLESS_MAX := 520
const ENDLESS_GOLD := 0.75
const BIG_HP := {"pow": 2.2, "max": 40.0, "shareMax": 0.5, "grow": 2.0, "minScale": 1.6, "minK": 3.0}
const LEAN_K := 0.5
const FOE_INTRO := {
	"kohitsuji": [0, 1], "ne": [0, 2], "kamekozo": [0, 3], "inu": [0, 4], "usagi": [0, 9], "tori": [0, 14], "scrapbeetle": [0, 19], "saru": [0, 24],
	"hitsuji": [0, 26], "uma": [0, 31], "tora": [0, 37], "komainu": [0, 43],
	"ne_kage": [1, 5], "ankylet": [1, 15], "hebi": [1, 28], "inoshishi": [1, 40],
	"tinder": [2, 8], "scrapkite": [2, 14], "ohitsuji": [2, 20], "tsukiusagi": [2, 28], "ushi": [2, 38],
	"maruroller": [3, 6], "lantern": [3, 16], "tengudako": [3, 28], "hihi": [3, 40],
	"byakko": [4, 8], "senzanko": [4, 18], "kirin": [4, 30], "kuroushi": [4, 44],
	"tatsu": [5, 6], "stalker": [5, 14], "oinoshishi": [5, 26], "uwabami": [5, 38],
	"marauder": [6, 8], "menlantern": [6, 18], "scuttlegrinder": [6, 28], "kenryu": [6, 40],
	"aerosentinel": [7, 8], "octo": [7, 16], "snapper": [7, 26], "gyuki": [7, 38],
	"wyrm": [8, 10], "golem": [8, 22], "ryu": [8, 36],
	"bellglider": [9, 10], "ironmace": [9, 22], "genbu": [9, 36],
	"skybreaker": [10, 14], "tessotrain": [10, 30],
	"gianocto": [11, 20]}

var MAPS: Array
var ENEMY_DEFS: Array
var ENEMY: Dictionary
var BOSS_DEFS: Dictionary
var HORDE: Dictionary
var MAP_TUNE: Array
var B6: Dictionary
var BAND: Dictionary
var GIANT: Dictionary
var GIANT_HOME: Array
var TITAN: Dictionary
var DREAD: Dictionary
var WAVE_CHARS: Dictionary
var HEART_BOSSES: Array
var ENDLESS_G: Array

var siege: SiegeDirector
var dread: DreadKeeper

var _allow: Dictionary = {}       # met types this wave (empty = no filter)
var _fresh: Dictionary = {}
var _cur: Dictionary = {}
var _allow_on := false
var _sk := 1.0
var _d0 := NAN
var _allow_c: Dictionary = {}
var _heart_c: Dictionary = {}
static var _ladder: Array = []
static var _maps_s: Array = []

func _ready() -> void:
	MAPS = KsData.table("maps"); _maps_s = MAPS
	ENEMY_DEFS = KsData.table("enemy_defs")
	ENEMY = {}
	for d in ENEMY_DEFS: ENEMY[d.id] = d
	BOSS_DEFS = KsData.table("boss_defs")
	HORDE = KsData.table("horde")
	MAP_TUNE = KsData.table("map_tune")
	B6 = KsData.table("b6_hp")
	BAND = KsData.table("band")
	GIANT = KsData.table("giant")
	GIANT_HOME = KsData.table("giant_home")
	TITAN = KsData.table("titan")
	DREAD = KsData.table("dread")
	WAVE_CHARS = KsData.table("wave_chars")
	HEART_BOSSES = KsData.table("heart_bosses")
	ENDLESS_G = KsData.table("endless_g")
	_ladder = KsData.table("size_ladder")
	siege = SiegeDirector.new(self)
	dread = DreadKeeper.new(self)

func _process(_dt: float) -> void:
	pass

# ------------------------------------------------------------------------------------------------- helpers (V6.2 globals)
func waves_of(mi: int) -> int:
	return int((MAPS[mi] if mi < MAPS.size() else MAPS[0]).waves)

func hp_at(mi: int) -> float:
	return HORDE.hp / (1.0 + HORDE.hpLate * mi)

func small_at(mi: int, w: int) -> float:
	var W := waves_of(mi)
	return HORDE.small + HORDE.smallRealm * mi + HORDE.smallWave * minf(1.0, (w - 1) / float(maxi(1, W - 1)))

func gold_at(mi: int, w: int) -> float:
	return HORDE.gold / small_at(mi, w)

static func size_win(mi: int, w: int) -> Dictionary:
	var L: Array = _ladder[clampi(mi, 0, _ladder.size() - 1)]
	var W := int(_maps_s[mi].waves) if mi < _maps_s.size() else 50
	var f := clampf((mini(w, W) - 1) / float(maxi(1, W - 1)), 0.0, 1.0)
	return {"lo": int(L[0]), "hi": int(L[2]) if f >= 0.45 else int(L[1]), "lift": float(L[3]) * (0.6 + 0.4 * f)}

static func sz_i(d: Dictionary) -> int:
	return SZ_ORD.find(d.get("size", ""))

func lean_k() -> float:
	var p := FoeMath.sys("Perf")
	return p.lean_k() if p and p.has_method("lean_k") else 1.0

func ngp_k(k: String) -> float:
	var m := FoeMath.sys("Meta")
	return m.ngp_k(k) if m and m.has_method("ngp_k") else 1.0

func realm_gold(mi: int) -> float:
	var R: Array = KsData.table("realm_gold")
	return float(R[clampi(mi, 0, R.size() - 1)])

func late_gold(mi: int, w: int) -> float:
	var LG: Dictionary = KsData.table("late_gold")
	var f := clampf((w - 1) / float(maxi(1, waves_of(mi) - 1)), 0.0, 1.0)
	return (1.0 + LG.ramp * pow(f, LG.pow)) * (1.0 + LG.realm * mi)

func trait_of(d: Dictionary, k: String) -> Variant:
	var t: Variant = d.get("traits")
	return t.get(k) if t is Dictionary else null

static func truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL: return false
		TYPE_BOOL: return v
		TYPE_INT, TYPE_FLOAT: return v != 0
		TYPE_STRING: return v != ""
	return true

func is_air_or_smoke(d: Dictionary) -> bool:
	return truthy(trait_of(d, "kite")) or truthy(trait_of(d, "smoke"))

func total_hp(id: String) -> float:
	var d: Dictionary = ENEMY.get(id, {})
	return float(d.get("totalHp", 1.0)) if not d.is_empty() else 1.0

func foe_intro_of(id: String) -> Array:
	return FOE_INTRO.get(id, [0, 1])

func foe_allowed(mi: int, w: int) -> Dictionary:
	var ww := mini(w, waves_of(mi))
	var key := "%d:%d" % [mi, ww]
	if _allow_c.has(key): return _allow_c[key]
	var S := {}
	for d in ENEMY_DEFS:
		if d.get("boss", false): continue
		var ri: Array = foe_intro_of(d.id)
		if ri[0] < mi or (ri[0] == mi and ri[1] <= ww): S[d.id] = true
	_allow_c[key] = S
	return S

func foe_cur(mi: int, w: int) -> Dictionary:
	var S := {}
	var ww := mini(w, waves_of(mi))
	for id in FOE_INTRO:
		var ri: Array = FOE_INTRO[id]
		if ri[0] == mi and ri[1] <= ww: S[id] = true
	return S

func foe_fresh(mi: int, w: int) -> Dictionary:
	var S := {}
	if w > waves_of(mi): return S
	for id in FOE_INTRO:
		var ri: Array = FOE_INTRO[id]
		if ri[0] == mi and ri[1] <= w and w - ri[1] < FOE_FRESH: S[id] = true
	return S

func bosses_met(mi: int) -> Array:
	var o := []
	for i in mini(mi, MAPS.size() - 1) + 1:
		if MAPS[i].get("boss"): o.append(MAPS[i].boss)
	return o

func giant_home(mi: int) -> String:
	return GIANT_HOME[clampi(mi, 0, GIANT_HOME.size() - 1)]

func giants_met(mi: int) -> Array:
	var o := []
	for i in mini(mi, GIANT_HOME.size() - 1) + 1:
		if not o.has(GIANT_HOME[i]): o.append(GIANT_HOME[i])
	return o

func giant_rot(mi: int, j: int) -> String:
	var home := giant_home(mi)
	var o := giants_met(mi).filter(func(id): return id != home)
	return o[(o.size() - 1 - j % o.size() + o.size()) % o.size()] if o.size() else home

## who comes on a titan wave: the real titans in the order he meets them, a few more with every realm, never one that has a wave of its own in this
## realm (the realm's giant, the wave-25 engine, the boss of the last wave, the guest of wave 38)
const TITANS := ["kagebo", "gasha", "daidara", "kikkosha", "nio", "raijin", "kagutsu", "mannendokei", "karasu", "ushioni", "mukuro", "kunikuzushi", "ozaru", "wanyudo", "tekkosen"]
func titans_of(mi: int, w: int, n: int) -> Array:
	var W := waves_of(mi)
	var own := [giant_home(mi), MAPS[mi].get("boss"), mid_boss(mi, roundi(W / 2.0))]
	if mi >= 1: own.append(giant_rot(mi, 0))
	if mi >= 9: own.append(giant_rot(mi, 1))
	var L := TITANS.slice(0, mini(TITANS.size(), 3 + roundi(mi * 1.35))).filter(func(id): return not own.has(id))
	if L.is_empty(): L = [giant_home(mi)]
	var at: int = TITAN.waves.find(float(w))
	if at < 0: at = int((w - W) / 10)   # (the endless waves go on through all of them)
	var o := []
	for i in n: o.append(L[(mi * 3 + at + i) % L.size()])
	return o

## how big it comes: the giants as their realm has them, the engines (half as tall as they are long) in their own full size
func titan_scale(id: String, mi: int) -> float:
	if KsData.table("boss_defs")[id].has("g") or id == "kagebo": return GIANT.shadeAt[clampi(mi, 0, GIANT.shadeAt.size() - 1)]
	return GIANT.engine[id]

func band_n(w: int) -> int:
	return clampi(roundi(1 + w / float(BAND.per)), 2, int(BAND.max))

func big_hp_k(sc: float) -> float:
	return minf(BIG_HP.max, pow(maxf(1.0, sc), BIG_HP.pow))

## A heart warden of decade n (V6.2 heartDef).
func heart_def(n: int, mi: int) -> Dictionary:
	n = maxi(1, n)
	var key := "%d:%d" % [mi, n]
	if _heart_c.has(key): return _heart_c[key]
	var A := foe_allowed(mi, mini(waves_of(mi), n * HEART_EVERY))
	var H0: Dictionary = HEART_BOSSES[(n - 1) % HEART_BOSSES.size()]
	var H: Dictionary = H0 if A.has(H0.id) else {}
	if H.is_empty():
		var pool := ENEMY_DEFS.filter(func(d): return A.has(d.id) and not d.get("boss", false) and not is_air_or_smoke(d))
		pool.sort_custom(func(a, b): return a.totalHp > b.totalHp)
		pool = pool.slice(0, 3)
		var d: Dictionary = pool[(n - 1) % maxi(1, pool.size())] if pool.size() else ENEMY.kohitsuji
		H = {"id": d.id, "name": "The Ruby " + str(d.name), "jp": "紅心", "scale": {"XS": 3.4, "S": 2.9, "M": 2.4, "L": 2.0, "XL": 1.6, "XXL": 1.15}.get(d.size, 2.0), "hp": minf(0.35, 0.28 + 0.012 * n)}
	_heart_c[key] = H
	return H

func thin_groups(groups: Array) -> float:
	var pre := 0.0
	var post := 0.0
	var lk := lean_k()
	for g in groups:
		var n0 := maxi(1, roundi(g.count * HORDE.thin))
		var n := maxi(1, roundi(g.count * HORDE.thin * lk))
		var h := total_hp(g.id)
		pre += g.count * h; post += n * h
		g.gap = float(g.get("gap", 0.0)) * g.count / n
		g.count = n
		g.lk = clampf(n / float(n0), 0.2, 1.0) if lk < 1.0 else 1.0
	return pre / post if post > 0.0 else 1.0

# ------------------------------------------------------------------------------------------------- the curve
func wq(mi: int, w: int) -> float:
	var m: Dictionary = MAPS[mi]
	var W := int(m.waves)
	var o := int(m.get("oldWaves", W))
	return 1.0 + (mini(w, W) - 1) * (o - 1) / float(maxi(1, W - 1))

func D(mi: int, w: int) -> float:
	var t: Dictionary = MAP_TUNE[mi]
	var d: float = t.dStart + (wq(mi, w) - 1.0) * t.dSlope
	return maxf(minf(d, 2.0), d - (3.2 if w <= 2 else (1.6 if w == 3 else 0.0)))

func budget(mi: int, w: int) -> float:
	var t: Dictionary = MAP_TUNE[mi]
	var W := waves_of(mi)
	if w <= W:
		var x := (w - 1) / float(maxi(1, W - 1))
		return t.start + (t.peak - t.start) * pow(x, B6.curve)
	return t.peak * pow(float(ENDLESS_G[clampi(mi, 0, ENDLESS_G.size() - 1)]), w - W)

func hp_mul(mi: int, w: int) -> float:
	var t: Dictionary = MAP_TUNE[mi]
	var W := waves_of(mi)
	var base: float = t.hp * B6.ram * hp_at(mi) * (1.0 + 0.025 * wq(mi, w)) * ngp_k("hp")
	return base if w <= W else base * pow(ENDLESS_HP, w - W)

func spd_mul(mi: int, w: int) -> float:
	var W := waves_of(mi)
	if w <= W: return HORDE.speed
	return minf(1.6, 1.0 + (w - W) * 0.012) * HORDE.speed

func roster(d_: float) -> Array:
	return ENEMY_DEFS.filter(func(d): return d.minD <= d_ + 0.001 and (not _allow_on or _allow.has(d.id)))

func early(d_: float) -> Array:
	if not _allow_on: return []
	return ENEMY_DEFS.filter(func(d): return d.minD > d_ + 0.001 and _allow.has(d.id) and _cur.has(d.id))

func is_boss_wave(mi: int, w: int) -> bool:
	return w % WARLORD_EVERY == 0 or w == waves_of(mi)

func mid_boss(mi: int, w: int) -> Variant:
	var W := waves_of(mi)
	if w != roundi(W / 2.0) or mi < 3: return null
	var id: Variant = null
	for i in mi + 1:
		if MAPS[i].get("boss"): id = MAPS[i].boss
	if mi == 6 or mi == 9: id = "kikkosha"
	return id

func n_gates(mi: int) -> int:
	return MAPS[mi].gates.size()

func _seeded_order(seed: int, n: int) -> Array:
	# V6.2 sorts [0..n) with a comparator returning r() - 0.5; emulate with a seeded shuffle (same idea: fixed per map)
	var r := FoeMath.mulberry32(seed)
	var order := range(n)
	for i in range(n - 1, 0, -1):
		var j := int(r.call() * (i + 1))
		var t: int = order[i]; order[i] = order[j]; order[j] = t
	return order

func active_gates(mi: int, w: int) -> Array:
	var nG := n_gates(mi)
	var W := waves_of(mi)
	var k := clampi(1 + int(floor((mini(w, W) - 1) * nG / maxf(1.0, (W - 1) * HORDE.sides))), 1, nG)
	var order := _seeded_order(int(MAPS[mi].seed) * 131 + 7, nG)
	var out := order.slice(0, nG if w > W else k)
	out.sort()
	return out

func boss_gate(mi: int, w: int) -> int:
	var nG := n_gates(mi)
	var order := _seeded_order(int(MAPS[mi].seed) * 977 + 5, nG)
	return order[int(floor(w / 3.0)) % nG]

func wave_shape(mi: int, w: int) -> String:
	if w % 10 == 0: return "invasion"
	if w <= 2: return "swarm"
	return WAVE_SHAPES[(w + mi * 3) % WAVE_SHAPES.size()]

func vol(mi: int, w: int) -> float:
	var W := waves_of(mi)
	if w <= W: return 1.0
	return maxf(1.0, budget(mi, w) / MAP_TUNE[mi].peak / pow(ENDLESS_HP, w - W))

# ------------------------------------------------------------------------------------------------- make
func make(mi: int, w: int, opts: Dictionary = {}) -> Dictionary:
	_allow = foe_allowed(mi, w); _allow_on = true; _fresh = foe_fresh(mi, w); _cur = foe_cur(mi, w)
	var r := _make0(mi, w, opts)
	_allow = {}; _allow_on = false; _fresh = {}; _cur = {}
	return r

func _make0(mi: int, w: int, opts: Dictionary) -> Dictionary:
	var map: Dictionary = MAPS[mi]
	var W := int(map.waves)
	var free := w > W
	var surge_k := siege.wave_k(mi, w)
	_sk = surge_k
	var D0 := D(mi, mini(w, W)) + ((w - W) * 0.6 if free else 0.0)
	var Dd: float = D0 + HORDE.promote * log(maxf(1.0, siege.mul() * surge_k / HORDE.numCap)) / log(2.0)
	_d0 = D0
	var hpm := hp_mul(mi, w)
	var bud: float = budget(mi, w) * opts.get("budget_mul", 1.0) * B6.ram * HORDE.budget * siege.mul() * surge_k * ngp_k("budget")
	var gates := active_gates(mi, w)
	var boss_wave := is_boss_wave(mi, w)
	var b_gate := boss_gate(mi, w)
	var opener := mi == 0 and w <= 5
	var vl := vol(mi, w) if free else 1.0
	var res: Dictionary = _opener(w) if opener else compose(mi, w, Dd, hpm, bud, vl)
	# a type's debut wave always shows it
	if not free and not opener:
		var win := size_win(mi, w)
		for id in FOE_INTRO:
			var ri: Array = FOE_INTRO[id]
			var d: Dictionary = ENEMY.get(id, {})
			if ri[0] != mi or ri[1] != w or d.is_empty() or res.groups.any(func(g): return g.id == id) or sz_i(d) < win.lo or sz_i(d) > win.hi: continue
			var cap: int = {"XS": 60, "S": 40, "M": 20, "L": 9, "XL": 4, "XXL": 2}.get(d.size, 6)
			var n := clampi(roundi(bud * 0.12 / maxf(1.0, d.totalHp * hpm)), 1, cap)
			for g in res.groups: g.count = maxi(1, roundi(g.count * 0.88))
			res.groups.append({"id": id, "count": n, "gap": 0.4 if (d.size == "XS" or d.size == "S") else 1.2, "delay": 1.5})
	if res.get("surround", false) and w >= 4: gates = range(n_gates(mi))
	var hpW: float = hpm * res.get("hp_boost", 1.0)
	# spread groups over the open gates (big groups split between them)
	var groups: Array = []
	var gi := (w * 5) % gates.size()
	for g in res.groups:
		if gates.size() > 1 and g.count >= 6:
			var parts: int = mini(gates.size(), maxi(2, g.count)) if res.get("surround", false) else mini(gates.size(), maxi(2, int(g.count / 8)))
			var left: int = g.count
			for k in parts:
				var c: int = left if k == parts - 1 else roundi(g.count / float(parts))
				left -= c
				if c > 0: groups.append({"id": g.id, "count": c, "gap": g.gap * mini(parts, 2) * 0.8, "delay": g.delay + k * (0.12 if res.get("surround", false) else 0.4), "gate": gates[(gi + k) % gates.size()], "lk": g.get("lk", 1.0), "hp_k": g.get("hp_k", 1.0)})
			gi += 1
		else:
			groups.append({"id": g.id, "count": g.count, "gap": g.gap, "delay": g.delay, "gate": gates[gi % gates.size()], "lk": g.get("lk", 1.0), "hp_k": g.get("hp_k", 1.0)})
			gi += 1
	for g in groups:
		if g.count * g.gap > HORDE.window: g.gap = HORDE.window / g.count
	var boss: Variant = null
	var warlord: Variant = null
	var boss_k := 1.0
	if not free and w == W and map.get("boss"): boss = map.boss
	elif not free and mid_boss(mi, w) != null:
		boss = mid_boss(mi, w); boss_k = MID_BOSS_K
	if free and (w - W) % 10 == 0:
		var met := bosses_met(mi)
		if met.size():
			boss = met[int((w - W) / 10 - 1) % met.size()]; boss_k = sqrt(vl)
	if boss_wave and boss == null:
		var rs := roster(Dd).filter(func(d): return d.size != "XS" and d.size != "S")
		if rs.is_empty(): rs = roster(Dd).filter(func(d): return not is_air_or_smoke(d))
		var target: float = bud / HORDE.budget / siege.mul() * ((0.36 if mi == 0 else 0.3) if w <= 3 else 0.42) / sqrt(vl)
		var best: Variant = null
		for d in rs:
			if d.totalHp * hpm <= target * 0.6 and (best == null or d.totalHp > best.totalHp): best = d
		if best == null:
			for d in rs:
				if best == null or d.totalHp < best.totalHp: best = d
		if best == null: best = ENEMY.kohitsuji
		var mul := maxf(hpm / hp_at(mi) * 2.5, target / best.hp)
		warlord = {"id": best.id, "hp_mul": mul * B6.warlord, "gate": b_gate, "relic": w < W or free}
		bud -= target * HORDE.budget * siege.mul()
	var wave_hp_of := func(k: float) -> float:
		var s := 0.0
		for g in res.groups: s += g.count * total_hp(g.id)
		return s * hpW * k
	# the Long Shadow and the realm giants
	var giants: Variant = null
	var g_share := 0.0
	var sc: float = GIANT.shadeAt[clampi(mi, 0, GIANT.shadeAt.size() - 1)]
	var glist := []
	var home := giant_home(mi)
	if not free and w == int(GIANT.waves[0]) and w < W: glist.append([home, sc])
	if not free and w == int(GIANT.waves[1]) and w < W and mi >= 1: glist.append([giant_rot(mi, 0), sc])
	if not free and w == W and (not map.get("boss") or mi >= 6):
		glist.append([home, GIANT.full if mi >= 6 else minf(GIANT.full, sc + 0.15)])
		if mi >= 9: glist.append([giant_rot(mi, 1), GIANT.full])
	if free and (w - W) % 10 == 5:
		var met := giants_met(mi)
		var j := int((w - W) / 10)
		for i in 1 + int((w - W) / 40): glist.append([met[(j + i * 3) % met.size()], GIANT.risen])
	# the titan waves (Noah, Jan 1, 2027: the real titans come, no more ordinary foes blown up)
	var nT := 0
	if free: nT = (1 + int((w - W) / 30)) if (w - W) % 10 == 7 else 0
	elif TITAN.waves.has(float(w)) and w < W and (mi > 0 or w >= int(TITAN.waves[1])):
		nT = 2 if (w == int(TITAN.waves[2]) and mi >= 3) else 1
	if nT and not opts.get("no_titan", false):
		for id in titans_of(mi, w, nT): glist.append([id, titan_scale(id, mi) * (float(GIANT.risen) if free else 1.0)])
	if glist.size():
		var whp: float = wave_hp_of.call(1.0)
		giants = []
		for it in glist:
			var sh: float = GIANT.shareFull if it[1] >= GIANT.full else GIANT.share
			g_share += sh
			giants.append({"id": it[0], "scale": it[1], "hp": maxf(whp * sh, minf(10000.0, float(BOSS_DEFS[it[0]].hp)) * (hpm / hp_at(mi)) * GIANT.hpK * pow(it[1], 1.2) * sqrt(vl))})
		g_share = minf(0.45, g_share)
	var boss_floor: float = wave_hp_of.call(1.0) * maxf(BOSS_SHARE[1], BOSS_SHARE[0] - g_share) if boss != null and not free and w == W else 0.0
	# the warband's brutes
	var brutes: Variant = null
	var b_share := 0.0
	if warlord != null or boss != null:
		var nb := band_n(w) - 1
		var share := minf(BAND.shareMax, BAND.share * nb)
		var whp: float = wave_hp_of.call(((0.7 if free else 0.4) if boss != null else (0.85 if free else 0.62)))
		var ground := roster(Dd).filter(func(d): return not is_air_or_smoke(d))
		var bigl := ground.filter(func(d): return d.size in ["M", "L", "XL", "XXL"])
		if bigl.is_empty(): bigl = ground.duplicate()
		if nb > 0 and bigl.size() and whp > 0.0:
			var bbud := whp * minf(BIG_HP.shareMax, share * BIG_HP.grow)
			var per := bbud / nb
			var cost := func(d): return d.totalHp * hpW * big_hp_k(BAND.scale.get(d.size, 2.0))
			var fit := ground.filter(func(d): return cost.call(d) <= per)
			fit.sort_custom(func(a, b): return cost.call(a) > cost.call(b))
			var n := nb
			if fit.is_empty():
				var c := ground.duplicate()
				c.sort_custom(func(a, b): return cost.call(a) < cost.call(b))
				fit = [c[0]]
				n = clampi(int(bbud / cost.call(c[0])), 1, nb)
			var pick_b := fit.slice(0, mini(4, fit.size()))
			brutes = []
			var spent := 0.0
			for i in n:
				var d: Dictionary = pick_b[i % pick_b.size()]
				var sc0: float = BAND.scale.get(d.size, 2.0)
				var norm: float = d.totalHp * hpW
				var want := norm * big_hp_k(sc0)
				if i > 0 and spent + want > bbud: break
				var hp := want
				var bsc := sc0
				if spent + hp > bbud:
					hp = maxf(bbud, norm * BIG_HP.minK)
					bsc = clampf(pow(hp / norm, 1.0 / BIG_HP.pow), BIG_HP.minScale, sc0)
				brutes.append({"id": d.id, "hp_mul": hp / d.totalHp, "scale": bsc})
				spent += hp
			b_share = minf(BIG_HP.shareMax, spent / whp)
	# the Dread
	var dr: Variant = null
	var dr_join: Variant = null
	if not opts.get("no_dread", false) and boss == null and warlord == null and giants == null:
		if dread.is_wave(mi, w):
			var ghp := 0.0
			for g in groups: ghp += g.count * total_hp(g.id) * g.get("hp_k", 1.0)
			dr = dread.pick(mi, w, Dd, hpW, ghp * hpW)
			if dr != null:
				for g in groups: g.count = maxi(1, roundi(g.count * DREAD.escort))
		else:
			dr_join = dread.join(mi, w)
	if g_share:
		for g in groups: g.count = maxi(1, roundi(g.count * (1.0 - g_share)))
	if boss != null:
		for g in groups: g.count = maxi(1, roundi(g.count * (0.7 if free else 0.4) * (1.0 - b_share)))
	elif warlord != null:
		for g in groups: g.count = maxi(1, roundi(g.count * (0.85 if free else 0.62) * (1.0 - b_share)))
	var all_gates := gates.duplicate()
	if (boss != null or warlord != null) and not all_gates.has(b_gate): all_gates.append(b_gate)
	# the heart warden
	var heart: Variant = null
	if w % HEART_EVERY == 0 and (boss != null or warlord != null) and not opts.get("no_heart", false):
		var n := int(w / HEART_EVERY)
		var H := heart_def(n, mi)
		var d: Dictionary = ENEMY.get(H.id, ENEMY.kohitsuji)
		var target: float = bud / HORDE.budget / siege.mul() * H.hp / sqrt(vl)
		var mul: float = maxf(hpm / hp_at(mi) * 2.5, target / d.hp) * B6.warlord
		var hg: int = gates[(maxi(0, gates.find(b_gate)) + 1) % gates.size()] if gates.size() else b_gate
		heart = {"n": n, "id": d.id, "hp_mul": mul, "gate": hg, "scale": H.scale}
		if not all_gates.has(hg): all_gates.append(hg)
	_sk = 1.0; _d0 = NAN
	return {"groups": groups, "theme": res.theme, "boss": boss, "boss_k": boss_k, "warlord": warlord, "heart": heart, "brutes": brutes, "b_share": b_share,
		"giants": giants, "titans": null, "dread": dr, "dread_join": dr_join, "boss_gate": b_gate, "gates": all_gates, "hp_mul": hpW,
		"boss_hp": hpm / hp_at(mi), "boss_floor": boss_floor, "spd_mul": spd_mul(mi, w), "w": w, "surge": surge_k > 1.0}

# ------------------------------------------------------------------------------------------------- compose (the organic wave)
func compose(mi: int, w: int, Dd: float, hpm: float, bud: float, vl := 1.0) -> Dictionary:
	var d0: float = Dd if is_nan(_d0) else _d0
	var rst := roster(Dd)
	if not _allow_on: rst = rst.filter(func(d): return d.minD <= d0 + 0.001 or not is_air_or_smoke(d))
	var capK: float = (minf(ENDLESS_CAPK, 1.0 + (w - waves_of(mi)) / 8.0) if vl > 1.0 else 1.0) * HORDE.capK
	var counts := [0, 0]   # want, got
	var theme: String = THEMES[(w * 7 + mi * 3) % THEMES.size()]
	var pick := func(L: Array, filter: Callable, sweet: float) -> Variant:
		var cands := L.filter(filter)
		if cands.is_empty(): cands = L
		var best: Variant = null
		var bs := -1e9
		for d in cands:
			var tot: float = d.totalHp * hpm
			var fresh_b := (0.7 if _fresh.has(d.id) else 0.0) if _allow_on else (0.35 if d.minD > Dd - 4 else 0.0)
			var score := -absf(log(tot / sweet)) + fresh_b + randf() * 0.9
			if score > bs: bs = score; best = d
		return best
	var groups: Array = []
	var add_group := func(d: Dictionary, share: float, gap: float, delay: float) -> void:
		var per: float = d.totalHp * hpm
		var count := maxi(1, roundi(bud * share / per))
		counts[0] += count
		var cap_n: float = {"XS": 260, "S": 180, "M": 90, "L": 40, "XL": 16}.get(d.size, 8)
		count = mini(count, roundi(cap_n * capK))
		counts[1] += count
		groups.append({"id": d.id, "count": count, "gap": gap, "delay": delay})
	var size_t := (bud / vl / (1.0 + (w - waves_of(mi)) * 0.08) if vl > 1.0 else bud) / small_at(mi, w) / pow(minf(siege.mul() * _sk, HORDE.numCap), 0.75)
	var shape := "army" if dread.is_wave(mi, w) else wave_shape(mi, w)
	var flav: String = theme if theme in ["fast", "air", "stealth"] else ""
	var flavF: Callable
	match flav:
		"fast": flavF = func(d): return d.speed >= 3.4
		"air": flavF = func(d): return truthy(trait_of(d, "kite"))
		"stealth": flavF = func(d): return truthy(trait_of(d, "smoke"))
	var win := size_win(mi, w)
	var in_win := func(d): return sz_i(d) >= win.lo and sz_i(d) <= win.hi
	var ground := func(d): return not is_air_or_smoke(d)
	var rw := rst.filter(in_win)
	for si in range(win.lo, win.hi + 1):
		if not rw.any(func(d): return sz_i(d) == si):
			var add := ENEMY_DEFS.filter(func(d): return sz_i(d) == si and not d.get("boss", false) and ground.call(d) and (not _allow_on or _allow.has(d.id)))
			add.sort_custom(func(a, b): return a.minD < b.minD)
			rw.append_array(add.slice(0, 2))
	if rw.size(): rst = rw
	var ext := roster(Dd + WAVE_BIG_REACH).filter(func(d): return (d.minD <= Dd + 0.001 or ground.call(d)) and in_win.call(d))
	var C: Dictionary = WAVE_CHARS.get(shape, WAVE_CHARS.army)
	var top: int = mini(5, win.hi + 1) if C.get("reach", false) else win.hi
	var pool := func(s: int) -> Array:
		var L: Array
		if s > win.hi: L = roster(Dd + WAVE_BIG_REACH).filter(func(d): return sz_i(d) == s and ground.call(d))
		else:
			var base := rst
			if s >= win.hi - 1:
				base = ext.duplicate()
				for d in rst:
					if not ext.has(d): base.append(d)
			L = base.filter(func(d): return sz_i(d) == s)
		return L.filter(func(d): return not flavF.is_valid() or not is_air_or_smoke(d) or d.minD <= Dd + 0.001)
	var minN: int = clampi(roundi(5 + w * 0.06), 5, 8) if C.mu >= 0.9 else 3
	var cheap := func(s: int) -> float:
		var L: Array = pool.call(s)
		var m := INF
		for d in L: m = minf(m, d.totalHp * hpm)
		return m
	var top2 := top
	while top2 > win.lo and bud * 0.62 / cheap.call(top2) < minN: top2 -= 1
	var steps: Array = []
	var wsum := 0.0
	var mu: float = win.lo + (top2 - win.lo) * C.mu
	for s in range(win.lo, top2 + 1):
		var L: Array = pool.call(s)
		if L.is_empty(): continue
		var wg := exp(-((s - mu) ** 2) / (2.0 * C.sd * C.sd))
		if wg < 0.04: continue
		steps.append({"s": s, "L": L, "wg": wg}); wsum += wg
	if steps.is_empty():
		steps.append({"s": win.lo, "L": rst.duplicate(), "wg": 1.0}); wsum = 1.0
	var flavK := 0.18 if (flavF.is_valid() and rst.any(flavF)) else 0.0
	var tdps: float = dread.tower_dps() if C.has("tough") else 0.0
	for st in steps:
		var share: float = st.wg / wsum * (1.0 - flavK)
		var L: Array = st.L
		var hs: Array = L.map(func(d): return d.totalHp * hpm)
		hs.sort()
		var med: float = hs[hs.size() >> 1] if hs.size() else 1.0
		var parts: Array = [share * 0.6, share * 0.4] if (share > 0.32 and L.size() > 1) else [share]
		var used: Variant = null
		for pi in parts.size():
			var sh: float = parts[pi]
			var sweet: float = minf(med, bud * sh / minN) if (st.s == top2 and C.mu >= 0.9) else med
			var d: Variant = pick.call(L, func(c): return c != used, sweet)
			if d == null: continue
			used = d
			add_group.call(d, sh * C.get("n", 1.0), SZ_GAP[st.s] * C.gapK, C.wave * (st.s - win.lo) + pi * 0.7)
			if C.has("tough") and st.s == top2 and tdps > 0.0:
				var g: Dictionary = groups[groups.size() - 1]
				var per: float = d.totalHp * hpm
				var k := clampf(tdps * C.tough / per, 1.0, 10.0)
				var nH := clampi(roundi((6 + mi * 0.5 + w * 0.1) * (0.5 if parts.size() > 1 else 1.0)), 3, 12)
				g.hp_k = k
				g.count = maxi(roundi(g.count / sqrt(k)) if g.count > nH * 2 else g.count, nH)
	if flavK > 0.0:
		add_group.call(pick.call(rst, flavF, size_t / 30.0), flavK, 0.45, 2.0)
	# this realm's early newcomers march as one company of the wave
	var E := early(Dd).filter(in_win)
	if E.size() and randf() < 0.75:
		var F := E.filter(func(d): return _fresh.has(d.id))
		var L2 := F if F.size() else E
		var d: Dictionary = L2[randi() % L2.size()]
		if not groups.any(func(g): return g.id == d.id):
			for g in groups: g.count = maxi(1, roundi(g.count * (1.0 - EARLY_SHARE)))
			add_group.call(d, EARLY_SHARE, 0.4 if (d.size == "XS" or d.size == "S") else 1.2, 1.5)
	# not so many spiders: past SPIDER_CAP of the numbers, trade them for shell-backs carrying the same hit points
	var tot := 0
	var spn := 0
	for g in groups:
		tot += g.count
		if SPIDERS.has(g.id): spn += g.count
	if tot >= 4 and spn > tot * SPIDER_CAP:
		for g in groups.duplicate():
			if not SPIDERS.has(g.id) or spn <= tot * SPIDER_CAP: continue
			var d: Dictionary = ENEMY[g.id]
			var si := SZ_ORD.find(d.size)
			var fly := truthy(trait_of(d, "kite"))
			var alts := rst.filter(func(c): return not SPIDERS.has(c.id) and truthy(trait_of(c, "kite")) == fly and not (trait_of(c, "smoke") and not trait_of(d, "smoke")) and absi(SZ_ORD.find(c.size) - si) <= 1)
			if alts.is_empty(): continue
			alts.sort_custom(func(a, b):
				var ka := (0 if a.fam == "kame" else 2) + absi(SZ_ORD.find(a.size) - si)
				var kb := (0 if b.fam == "kame" else 2) + absi(SZ_ORD.find(b.size) - si)
				return ka < kb if ka != kb else a.minD > b.minD)
			var alt: Dictionary = alts[0]
			var rr: float = d.totalHp / alt.totalHp
			var move := mini(g.count - (1 if g.count > 1 else 0), ceili((spn - tot * SPIDER_CAP) / (1.0 - SPIDER_CAP + SPIDER_CAP * rr)))
			if move <= 0: continue
			var n2 := maxi(1, roundi(move * rr * sqrt(maxf(1.0, d.speed / alt.speed))))
			g.count -= move; spn -= move; tot += n2 - move
			groups.append({"id": alt.id, "count": n2, "gap": maxf(0.1, g.gap * move / n2), "delay": g.delay + 0.6})
		groups = groups.filter(func(g): return g.count > 0)
	# a hard cap on foes per wave; the rest of the budget turns into toughness
	var hp_boost := 1.0
	var MAX: int = ENDLESS_MAX if vl > 1.0 else int(HORDE.max)
	if counts[1] > MAX:
		var k: float = MAX / float(counts[1])
		counts[1] = 0
		for g in groups:
			g.count = maxi(1, roundi(g.count * k)); counts[1] += g.count
	if counts[0] > counts[1]:
		hp_boost = counts[0] / float(counts[1]) if vl > 1.0 else minf(HORDE.hpCap, counts[0] / float(counts[1]))
	hp_boost *= thin_groups(groups)
	return {"groups": groups, "theme": shape + ("/" + flav if flav else ""), "hp_boost": hp_boost, "surround": C.get("surround", false)}

## Realm 1's authored opening waves.
func _opener(w: int) -> Dictionary:
	var o: float = HORDE.open
	var g := func(id: String, count: float, gap: float, delay := 0.0) -> Dictionary:
		return {"id": id, "count": roundi(count * o), "gap": gap / o, "delay": delay}
	var L: Array = [
		[g.call("kohitsuji", 6, 1.4)],
		[g.call("kohitsuji", 9, 0.9), g.call("ne", 6, 0.5, 6)],
		[g.call("ne", 8, 0.4), g.call("kohitsuji", 6, 0.9, 3), g.call("kamekozo", 2, 1.2, 5)],
		[g.call("kohitsuji", 12, 0.6), g.call("inu", 6, 0.9, 4)],
		[g.call("inu", 7, 1.1), g.call("kohitsuji", 10, 0.6, 2), g.call("ne", 7, 0.3, 6), g.call("kamekozo", 3, 1.0, 4)],
	][w - 1]
	var hb := thin_groups(L)
	return {"groups": L, "theme": "opener", "hp_boost": hb}
