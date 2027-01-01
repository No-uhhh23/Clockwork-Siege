extends Node
## Autoload `Loot` (V6.2 section 27 LOOT, game.js 35713-36121): the battle's purse AND what lies on the field.
##  purse   gold, the +N pop on the HUD, the gold multiplier (realm, treasury, gear, charms, NG+, Harvest Moon)
##  field   coins and gems flung from kills (bounce, magnet to the captain / his tower / engineer towers, swept home at half
##          value at wave start), relics (boss schedule, RELIC_POOL), gear finds and the glowing upgrade pickups (cuirass /
##          planted katana with an inverted-hull outline), treasure (gem pile, battle charm, builder's scroll), owed upgrades.
##  carry   the captain's walk-over pickups and the relic carried home (V6.2 Captain.pickRelic / enshrineCarried, 40249-40300):
##          kept here until the Captain port grows its own (if Captain has pick_relic(), Loot hands the relic to it instead).
## Models: assets/models/loot/{coin,gear,tok,arms,ruby,sapphire,emerald,diamond}.glb (export_models.js loot), relics/<id>.glb.
## Coins and gems are MultiMeshes; gear and relics are single meshes. FX calls go through KsU.fx (no-ops until FX lands).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var gold := 0.0
var popAmt := 0.0
var pop_t := 0.0
var gear_rolls := 0
var START_GOLD := float(KsData.table("start_gold"))
var REALM_GOLD: Array = KsData.table("realm_gold")
var COIN_CAP := int(KsData.table("coin_cap"))
var ENG_LOOT_R := float(KsData.table("eng_loot_r"))
var GEM_VALUE: Dictionary = KsData.table("gem_value")
var GEM_GLOW: Dictionary = KsData.table("gem_glow")
var CHARMS: Dictionary = KsData.table("charms")
var RELIC_POOL: Array = KsData.table("relic_pool")
var RELIC_DEFS: Array = KsData.table("relic_defs")
var RELIC_BY := {}
const GEM_CAP := 160
const GEMS := ["ruby", "sapphire", "emerald", "diamond"]

## a coin or gem on the field; st: 0 flying, 1 resting, 2 homing to tgt
class Coin:
	var x := 0.0; var y := 0.0; var z := 0.0
	var vx := 0.0; var vy := 0.0; var vz := 0.0
	var v := 0.0; var st := 0; var t := 0.0; var ph := 0.0
	var tgt: Variant = null; var half := false; var gem := ""

## field state: coins/gems (Coin); relics {x,y,z,rel,t,node};
## gears {x,y,z,id,t,tok,node,line,line_col}
var coins: Array = []                 # KsCoin (native/src/ks_coins.cpp) when the extension is there, else Coin
var native_on := true                 # off (before the first coin): the GDScript loops
var _nat: Object = null; var _nat_tried := false
func _native() -> Object:
	if not _nat_tried:
		_nat_tried = true
		if native_on and ClassDB.class_exists(&"KsCoins"): _nat = ClassDB.instantiate(&"KsCoins")
	return _nat
var relics: Array = []
var gears: Array = []
var carrying: Variant = null          # the relic on the captain's back (until Captain owns it)
var owed := {"gear": 0, "arms": 0}
var _owed_old := {"gear": 0, "arms": 0}
var arms_wave := 0
var coin_sfx_t := 0.0
var real_t := 0.0
var auto_tick := true

var _layer: Node3D
var _coin_mm: MultiMesh
var _gem_mm := {}
var _mesh := {}                       # loot model meshes by key
var _outline := {}                    # inverted hulls for tok / arms
var carry: KsRelicCarry               # the relic beside him (it places itself on every drawn frame)
var _offs: Array = []

func _ready() -> void:
	for r in RELIC_DEFS: RELIC_BY[r.id] = r
	_layer = Node3D.new(); _layer.name = "LootLayer"; add_child(_layer)
	_offs.append(Bus.on("captainDown", func(_a = null, _b = null, _c = null): drop_carried()))

func _exit_tree() -> void:
	for f in _offs: if f is Callable: f.call()

# ------------------------------------------------------------------------------------------------- purse
func reset() -> void:
	clear()
	gold = START_GOLD + 50.0 * float(Nb.do("Castle", "flagN", ["startGold"], 0)) + (float(Nb.do("Castle", "purse", [], 0)) if Nb.v("Battle", "swordStart", false) else 0.0)
	gear_rolls = 0
	popAmt = 0.0

func clear() -> void:
	coins.clear(); _late.clear()
	if _nat: _nat.forget()
	for r in relics: if r.node: r.node.queue_free()
	for g in gears: if g.node: g.node.queue_free()
	relics.clear(); gears.clear()
	owed = {"gear": 0, "arms": 0}; _owed_old = {"gear": 0, "arms": 0}; arms_wave = 0
	_set_carry(null)
	render()

func realm_gold(mi: int) -> float: return float(REALM_GOLD[clampi(mi, 0, REALM_GOLD.size() - 1)])

## remembered for the sim step it was asked in (a chain of kills asks it twice a foe)
var _gm := 0.0; var _gm_key := Vector4i(-1, 0, 0, 0); var _ticks := 0
func gold_mul() -> float:
	var w := int(Nb.v("Battle", "wave", 0)); var mi := int(Nb.v("Battle", "mapIdx", 0))
	var key := Vector4i(Engine.get_process_frames(), _ticks, w, mi)
	if key != _gm_key: _gm = _gold_mul(w, mi); _gm_key = key
	return _gm

func _gold_mul(w: int, mi: int) -> float:
	return KsTrialNow.gold * realm_gold(mi) * (1.0 + 0.2 * float(Nb.do("Castle", "work", ["treasury"], 0)) + Armory.power("gold") / 100.0) \
		* float(Nb.do("Castle", "mul", ["gold"], 1.0)) * (1.0 + 0.15 * float(Nb.do("Castle", "charm", ["luck"], 0))) \
		* (Save.ngp_k("gold") if Save.ngp_on() else 1.0) * (2.0 if w and int(Nb.v("Battle", "harvest", 0)) >= w else 1.0)

func add_gold(v: float, x := 0.0, z := 0.0, silent := false) -> void:
	if not (v > 0): return
	gold += v
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.gold = float(st.get("gold", 0)) + v
	popAmt += v; pop_t = 0.6
	if not silent and not Nb.v("Battle", "attract", false):
		coin_sfx_t -= 1
		if coin_sfx_t <= 0:
			coin_sfx_t = 1
			Nb.do("Sfx", "play", ["coin", {"x": x, "z": z, "n": v}])
func addGold(v: float, x := 0.0, z := 0.0, silent := false) -> void: add_gold(v, x, z, silent)

func spend(v: float) -> bool:
	if gold + 1e-6 < v: return false
	gold -= v
	if KsNet.co: KsNet.co.ask("spend", [v])   # (one purse for two)
	return true

# ------------------------------------------------------------------------------------------------- drops
static func _g(o: Variant, k: StringName, d: Variant = null) -> Variant: return KsU.g(o, k, d)
static func _b(o: Variant, k: StringName) -> bool:
	var v: Variant = KsU.g(o, k, false)
	if v is bool: return v
	if v is int or v is float: return v != 0
	if v is String: return v != ""
	return v != null

func _mi() -> int: return int(Nb.v("Battle", "mapIdx", 0))
func _wave() -> int: return int(Nb.v("Battle", "wave", 0))
func _waves_total(mi: int) -> int:
	var m: Variant = Nb.v("Battle", "map")
	if m is Dictionary and m.has("waves"): return int(m.waves)
	var W := FoeMath.sys("Waves")
	return W.waves_of(mi) if W and W.has_method("waves_of") else 50
func _reward(kind := "") -> float:
	var W := FoeMath.sys("Waves")
	return W.siege.reward(kind) if W and W.get("siege") else 1.0
func _horde(k: String, d: float) -> float:
	var W := FoeMath.sys("Waves")
	return float(W.HORDE.get(k, d)) if W and W.get("HORDE") is Dictionary else d
func _gold_at(mi: int, w: int) -> float:
	var W := FoeMath.sys("Waves")
	return W.gold_at(mi, w) if W else 1.0
func _late_gold(mi: int, w: int) -> float:
	var W := FoeMath.sys("Waves")
	return W.late_gold(mi, w) if W else 1.0
func _attract() -> bool: return bool(Nb.v("Battle", "attract", false))
func _gy(x: float, z: float) -> float: return KsU.ground_y(x, z)
func _in_field(x: float, z: float) -> Vector2:
	var w := FoeMath.sys("World")
	var p: Vector2 = w.in_field(x, z) if w and w.has_method("in_field") else Vector2(x, z)
	var Ca := FoeMath.sys("Castle")   # a foe killed in a breach drops it before the wall: once the wall is mended nobody could reach it inside
	var r: float = Ca.wall_r() + 2.0 if Ca and Ca.has_method("wall_r") else 0.0
	if p.length() < r: p = (p.normalized() if p.length() > 0.1 else Vector2(0, 1)) * r
	return p
func _fx(m: StringName, a: Array) -> void: KsU.fx(m, a)
static func _mulc(c: Variant, k: float) -> Array:
	if c is Vector3: return [c.x * k, c.y * k, c.z * k]   # (KsU.lin gives a Vector3; a for loop over one yields nothing)
	if c is Color: return [c.r * k, c.g * k, c.b * k]
	var o := []
	for v in c: o.append(float(v) * k)
	return o

## what every kill of a step shares (wave, realm, gold and drop rates): worked out once, remembered like gold_mul
var _env := {}; var _env_key := Vector4i(-1, 0, 0, 0); var _env_p := -1.0
func _kill_env() -> Dictionary:
	var W := FoeMath.sys("Waves"); var p: float = W.siege.mul() if W and W.get("siege") else 1.0
	var mi := _mi(); var w := _wave()
	# (in a surge something falls every step: eight of them share it)
	var key := Vector4i(Engine.get_process_frames() >> 3, _ticks >> 3, w, mi) if KsU.spread else Vector4i(Engine.get_process_frames(), _ticks, w, mi)
	if key != _env_key or p != _env_p:
		_env_key = key; _env_p = p
		var wv := maxi(1, w)
		_env = {"gold": _reward("gold"), "xp": _reward(), "gold_at": _gold_at(mi, wv), "late": _late_gold(mi, wv), "drop": _horde("drop", 0.4),
			"free": bool(Nb.v("Battle", "free", false)), "gk": float(Nb.v("Battle", "goldK", 1.0)), "attract": _attract(), "gm": gold_mul(),
			"gem": _reward("gold") * _gold_at(mi, wv)}
	return _env

## At most KILLS drops are laid out in one step; when a chain of blasts kills more at once the rest fall over the next steps
## (a third of them each, so within three). Bosses and warlords never wait.
const KILLS := 3
var _late: Array = []; var _n_step := 0; var _n_key := Vector2i(-1, 0)
func on_kill(e: Variant, src: Variant = null) -> void:
	if KsNet.rival is KsBossRun: return   # (nothing found in a Boss Run could be kept)
	var key := Vector2i(Engine.get_process_frames(), _ticks)
	if key != _n_key: _n_key = key; _n_step = 0
	_n_step += 1
	if _n_step > KILLS and KsU.spread and e is Foe and not (e.boss or e.warlord or e.brute): _late.append(e)
	else: _drop(e)

func _run_late(all := false) -> void:
	var n := _late.size() if all else mini(_late.size(), maxi(KILLS, ceili(_late.size() / 3.0)))
	var q := _late; _late = q.slice(n)
	for i in n: _drop(q[i])

const P_GEAR := {"XS": 0.0005, "S": 0.001, "M": 0.0025, "L": 0.008, "XL": 0.02, "XXL": 0.04}
const P_ARMS := {"M": 0.003, "L": 0.018, "XL": 0.05, "XXL": 0.1}
const P_TOK := {"M": 0.003, "L": 0.012, "XL": 0.035, "XXL": 0.07}
func _drop(e: Variant) -> void:
	var EV := _kill_env()
	var d: Dictionary; var boss: bool; var warlord: bool; var brute: bool; var titan: bool; var rush: bool
	var sz: String; var lk: float; var ex: float; var ey: float; var ez: float
	if e is Foe:
		var f: Foe = e
		d = f.def; boss = f.boss; warlord = f.warlord; brute = f.brute; titan = f.titan; rush = f.rush
		sz = f.size; lk = f.lk; ex = f.x; ey = f.y; ez = f.z
	else:
		d = _g(e, &"def", {}); boss = _b(e, &"boss"); warlord = _b(e, &"warlord"); brute = _b(e, &"brute"); titan = _b(e, &"titan"); rush = _b(e, &"rush")
		sz = str(_g(e, &"size", d.get("size", "M"))); lk = float(_g(e, &"lk", 1.0))
		ex = float(_g(e, &"x", 0.0)); ey = float(_g(e, &"y", 0.0)); ez = float(_g(e, &"z", 0.0))
	var big := boss or warlord
	if lk <= 0: lk = 1.0
	var mi := _env_key.w
	var BAND: Dictionary = KsData.table("band"); var TITAN: Dictionary = KsData.table("titan")
	var w := 60.0 if boss else float(d.get("weight", 1)) * (8.0 if warlord else float(BAND.gold) * float(TITAN.gold) if titan else float(BAND.gold) if brute else 1.0)
	var gk: float = EV.gk if EV.free and int(_g(e, &"wave_idx", 0)) > _waves_total(mi) else 1.0
	var value: float = EV.late * w * 1.6 * EV.gm * gk
	if not (big or brute):
		value *= EV.gold_at * EV.gold * (float(KsData.table("charge").gold) if rush else 1.0) * (float(KsData.table("spill").gold) if _b(e, &"spilt") else 1.0) / lk
	var n := 16 if boss else 12 if warlord else 1 if sz in ["XS", "S"] else 2 if sz == "M" else 3 if sz == "L" else 5 if sz == "XL" else 8
	drop_coins(ex, ey + float(d.get("center", 0.5)), ez, value, n)
	if big or not (sz == "S" or sz == "XS"): drop_gems(e)   # (the little ones carry none)
	if int(_g(e, &"heart_boss", 0)) > 0: Nb.do("HeartBoss", "drop", [e])
	elif big and not (KsNet.rival is KsTrial): boss_loot(e)
	if EV.attract or KsNet.rival is KsTrial: return   # (gear found in a trial could not be kept)
	var drop: float = EV.drop; var rw: float = EV.xp
	var p := 1.0 if boss else ((1.0 if _owned_n() == 0 else 0.4) if warlord else float(P_GEAR.get(sz, 0.0)) * drop / lk * rw)
	if not big and gear_rolls >= 3: p = 0.0
	if p > 0 and randf() < p:
		drop_gear(ex, ez, Armory.roll(big, mi))
		if not big: gear_rolls += 1
	var hard := big or sz in ["M", "L", "XL", "XXL"]
	if hard and int(owed.gear) > 0 and not big:
		var t0 := Armory.token_for()
		if t0 != "": drop_gear(ex, ez, t0); owed.gear -= 1
	if hard and int(owed.arms) > 0: drop_gear(ex - 0.8, ez + 0.8, "tok_arms"); owed.arms -= 1
	var pa := 3.0 if boss else 2.0 if warlord else (float(P_ARMS.get(sz, 0.0)) * drop / lk * rw if arms_wave < 2 else 0.0)
	if pa >= 1:
		for i in int(pa): drop_gear(ex + cos(i * 2.1) * 1.6, ez + sin(i * 2.1) * 1.6, "tok_arms")
	elif pa > 0 and randf() < pa:
		arms_wave += 1; drop_gear(ex, ez - 1, "tok_arms")
	var pt := 1.0 if big else float(P_TOK.get(sz, 0.0)) * drop / lk * rw
	if pt > 0 and randf() < pt:
		var t1 := Armory.token_for()
		if t1 != "": drop_gear(ex + 1, ez + 1, t1)
		if big:
			var t2 := Armory.token_for()
			if t2 != "" and t2 != t1: drop_gear(ex - 1, ez - 1, t2)
func onKill(e: Variant, src: Variant = null) -> void: on_kill(e, src)

func _owned_n() -> int:
	var n := 0
	for s in Armory.SLOTS: if Armory.tier(s[0]) >= 0: n += 1
	return n

func _coin(x: float, y: float, z: float, v: float, vy0: float, vyr: float, spr := 2.5, gem := "") -> void:
	var a := randf() * TAU; var sp := 1.5 + randf() * spr
	var c: Object = ClassDB.instantiate(&"KsCoin") if _native() else Coin.new()
	c.x = x; c.y = y; c.z = z
	c.vx = cos(a) * sp; c.vy = vy0 + randf() * vyr; c.vz = sin(a) * sp
	_past_solids(c)
	c.v = v; c.ph = randf() * TAU; c.gem = gem
	coins.append(c)

## a coin that would come to rest inside a rock, a house or a tree is thrown to the nearest free place beside it instead
const COIN_ROOM := 0.35
func _past_solids(c: Object) -> void:
	var S: Object = World.solids
	if S == null: return
	# quick: most coins fall with nothing solid near (a cell also lists what stands within 1.5 m of it). 1.4 = _slide_t's bounces, for a usual throw
	var q0: float = c.vy * 0.1 * 1.4; var cell := Vector2i(floori((c.x + c.vx * q0) / S.CELL), floori((c.z + c.vz * q0) / S.CELL))
	if not S._g.has(cell): return
	var x: float = c.x; var z: float = c.z; var t := 0.0
	for i in 2: t = _slide_t(c, x, z); x = c.x + c.vx * t; z = c.z + c.vz * t
	if S.near(x, z).is_empty(): return
	var p := Vector2(x, z)
	for i in 6:   # (out of one may be into the next: ruins and columns stand close)
		var q: Vector2 = S.push(p.x, p.y, COIN_ROOM, World.height(p.x, p.y))
		if q.length_squared() < 0.0004 and S.deep(p.x, p.y, COIN_ROOM, World.height(p.x, p.y)) < 0.05:
			if i == 0: return
			break
		p = p + q if i < 5 else Vector2(c.x, c.z)   # no way out: straight down
	t = _slide_t(c, p.x, p.y); c.vx = (p.x - c.x) / t; c.vz = (p.y - c.z) / t

## seconds a coin moves over the ground at its first pace until it rests at (x, z), as its step has it: it falls at 20 m/s2, each bounce
## keeps 0.35 of its fall and 0.6 of its pace
func _slide_t(c: Object, x: float, z: float) -> float:
	var fall := sqrt(maxf(1.0, c.vy * c.vy + 40.0 * (c.y - _gy(x, z) - 0.28)))
	var t: float = (c.vy + fall) / 20.0; var pace := 1.0
	while fall > 2.0: fall *= 0.35; pace *= 0.6; t += pace * fall / 10.0
	return t

func drop_coins(x: float, y: float, z: float, value: float, n: int) -> void:
	# batch 42 (Noah #20): never more coins than whole gold pieces
	n = clampi(int(floor(minf(n, value))), 1, maxi(1, n))
	var per := maxf(1.0, value / n)
	for i in n:
		if coins.size() >= COIN_CAP - 2:
			var best: Object = _nat.nearest(coins, x, z) if _nat else null
			var bd := 1e9; var k := coins.size() if _nat else 0
			while k < coins.size():
				var c: Coin = coins[k]
				var dd: float = (c.x - x) ** 2 + (c.z - z) ** 2
				if dd < bd and c.st != 2: bd = dd; best = c
				k += 3
			if best: best.v += per
			else: add_gold(per, x, z, true)
			continue
		_coin(x, y, z, per, 4.0, 3.0)
## a heap thrown wide and high: the coins are in the air for a second before any magnet has them
func fountain(x: float, y: float, z: float, value: float, n: int) -> void:
	n = clampi(int(floor(minf(n, value))), 1, n)
	if coins.size() + n > COIN_CAP - 2: drop_coins(x, y, z, value, n); return
	for i in n:
		_coin(x, y, z, value / n, 9.0, 5.0, 3.0); coins[-1].t = -0.75
## the same with gems that share `value` by what their kind is worth
func fountain_gems(x: float, y: float, z: float, value: float, kinds: Array) -> void:
	if coins.size() + kinds.size() > COIN_CAP - 2: drop_coins(x, y, z, value, kinds.size()); return
	var sum := 0.0
	for k: String in kinds: sum += float(GEM_VALUE[k])
	for k: String in kinds: _coin(x, y, z, value * float(GEM_VALUE[k]) / sum, 8.0, 5.0, 3.0, k); coins[-1].t = -0.75
func dropCoins(x: float, y: float, z: float, value: float, n: int) -> void: drop_coins(x, y, z, value, n)

func _gem_v(k: String, gm: float) -> float: return float(GEM_VALUE[k]) * gm * (1.0 + 0.25 * float(Nb.do("Castle", "flagN", ["gem"], 0)))

const GEM_KIND: Array[String] = ["ruby", "sapphire", "emerald", "diamond"]   # the order they are rolled in
const GEM_ROLL := {"M": [0.05, 0.015], "L": [0.15, 0.08, 0.04, 0.01], "XL": [0.15, 0.2, 0.16, 0.06], "XXL": [0.25, 0.3, 0.28, 0.14]}
func drop_gems(e: Variant) -> void:
	if e is Foe and not (e.boss or e.warlord) and (e.size == "S" or e.size == "XS"): return   # (the little ones carry none)
	var d: Dictionary = _g(e, &"def", {})
	var EV := _kill_env(); var gm: float = EV.gm; var y := float(_g(e, &"y", 0.0)) + float(d.get("center", 0.5))
	var ex := float(_g(e, &"x", 0.0)); var ez := float(_g(e, &"z", 0.0))
	var boss := _b(e, &"boss"); var warlord := _b(e, &"warlord")
	var out: Array[String] = []
	var glk := 1.0 if boss or warlord else maxf(1e-6, float(_g(e, &"lk", 1.0)))
	var gk0 := 1.0 if boss or warlord else float(EV.gem)
	var gk := gk0 / glk; var gr := sqrt(gk0) / glk
	if boss: out.assign(["diamond", "diamond", "diamond", "diamond", "emerald", "emerald", "emerald", "sapphire", "sapphire", "sapphire", "ruby", "ruby"])
	elif warlord: out.assign(["diamond", "emerald", "emerald", "sapphire", "ruby"])
	else:
		var R: Array = GEM_ROLL.get(str(_g(e, &"size", d.get("size", "M"))), [])
		for i in R.size():
			if randf() < float(R[i]) * (gk if i == 0 else gr): out.append(GEM_KIND[i])
	for k in out:
		_coin(ex, y, ez, _gem_v(k, gm), 5.0, 3.0, 2.5, k)
		if k != "ruby" and KsU.spend(2): _fx(&"glow", [ex, y + 1, ez, 5.0 if k == "diamond" else 3.5, _mulc(GEM_GLOW[k], 1.5), 0.5])

func spawn_gem(x: float, y: float, z: float, k: String) -> void: _coin(x, y, z, _gem_v(k, gold_mul()), 5.0, 4.0, 3.0, k)

## warlords and great engines: the realm's relics on a schedule (batch 32), treasure when the roll misses
func boss_loot(e: Variant) -> void:
	var mi := _mi(); var W := _waves_total(mi); var w := _wave()
	var behind := relics_behind(mi, w); var major := _b(e, &"boss") and not _b(e, &"shade")
	var n := maxi(1 + (1 if w >= W and not Nb.v("Battle", "free", false) else 0), mini(2, behind)) if major else clampi(behind, 0, 2)
	var got := 0
	var ex := float(_g(e, &"x", 0.0)); var ez := float(_g(e, &"z", 0.0))
	for i in n:
		var id := roll_relic()
		if id == "": break
		drop_relic(ex + (i - (n - 1) / 2.0) * 2.4, ez, id); got += 1
	if not got or (_b(e, &"boss") and randf() < 0.5): drop_treasure(e)

func _castle_relics() -> Array:
	var P: Variant = Nb.v("Castle", "P")
	if P is Dictionary and P.get("relics") is Array: return P.relics
	return Save.data.castle.relics

func _taken() -> Dictionary:
	var t := {}
	for id in _castle_relics(): t[id] = true
	for r in relics: t[r.rel.id] = true
	var c: Variant = carried()
	if c is Dictionary: t[c.rel.id] = true
	return t

func relics_behind(mi: int, w: int) -> int:
	var pool := int(RELIC_POOL[mi]) if mi < RELIC_POOL.size() else 5
	var W := _waves_total(mi)
	return int(floor(mini(w, W) * pool / float(W))) - (pool - relics_left(mi))

func relics_left(mi: int) -> int:
	var t := _taken(); var n := 0
	for r in RELIC_DEFS: if int(r.realm) == mi and not t.has(r.id): n += 1
	return n

func roll_relic() -> String:
	var mi := _mi(); var t := _taken()
	var pool := RELIC_DEFS.filter(func(r): return int(r.realm) == mi and not t.has(r.id))
	if pool.is_empty() and Nb.v("Battle", "free", false): pool = RELIC_DEFS.filter(func(r): return int(r.realm) <= mi and not t.has(r.id))
	return str(pool.pick_random().id) if not pool.is_empty() else ""

func drop_treasure(e: Variant) -> void:
	var r := randf(); var d: Dictionary = _g(e, &"def", {})
	var ex := float(_g(e, &"x", 0.0)); var ez := float(_g(e, &"z", 0.0)); var y := float(_g(e, &"y", 0.0)) + float(d.get("center", 1))
	if r < 0.5:
		var n := 14 if _b(e, &"boss") else 7; var dp := 0.15 + 0.35 * _mi() / 11.0
		for i in n: spawn_gem(ex, y, ez, "diamond" if randf() < dp else "emerald" if randf() < 0.45 else "sapphire" if randf() < 0.5 else "ruby")
		_fx(&"glow", [ex, y + 1, ez, 7.0, [3, 4.4, 5], 0.6])
		Bus.emit("treasure", "gems", e)
	elif r < 0.82:
		var id: String = CHARMS.keys().pick_random()
		var ch: Variant = Nb.v("Battle", "charms")
		if ch is Dictionary: ch[id] = int(ch.get(id, 0)) + 1
		if id == "mend":
			var B := FoeMath.sys("Battle")
			if B and B.get("gate_max") != null: B.gate = minf(B.gate_max, B.gate + B.gate_max * 0.3)
		Nb.do("Castle", "recalc", [])
		if id == "blade": Nb.do("Captain", "refreshStats", [])
		var col := _mulc(KsU.lin(CHARMS[id].col), 3.0)
		_fx(&"glow", [ex, y + 1.5, ez, 6.0, col, 0.6]); _fx(&"ring", [ex, _gy(ex, ez) + 0.2, ez, 5.0, col, 0.8])
		Bus.emit("treasure", "charm", e, id)
	else:
		Nb.do("Castle", "gain_upgrades", [8 if _b(e, &"boss") else 4, "scroll"])
		_fx(&"glow", [ex, y + 1.5, ez, 6.0, [3.4, 2.8, 1.6], 0.6])
		Bus.emit("treasure", "scroll", e)

func drop_relic(x: float, z: float, id: String) -> void:
	var f := _in_field(x, z); x = f.x; z = f.y
	var y := _gy(x, z)
	if not RELIC_BY.has(id): return
	var rel: Dictionary = RELIC_BY[id]
	if _attract() or Nb.v("Bot", "on", false): enshrine(id); return
	var r := {"x": x, "z": z, "y": y, "rel": rel, "t": 0.0, "node": _model("relics", id)}
	if r.node: (r.node as Node3D).position = Vector3(x, y + 1.4, z)
	_halo(r)
	relics.append(r)
	_fx(&"glow", [x, y + 2, z, 8.0, rel.glow, 0.6]); _fx(&"ring", [x, y + 0.2, z, 6.0, rel.glow, 0.9])
	KsU.sfx("relicDrop", {"x": x, "z": z})
	Bus.emit("relicDrop", r)

func drop_gear(x: float, z: float, id: String) -> void:
	var f := _in_field(x, z); x = f.x; z = f.y
	var y := _gy(x, z)
	var GB := Armory.gear(id)
	if GB.is_empty(): return
	var key := "arms" if GB.get("arms", false) else "tok" if GB.token else "gear"
	var g := {"x": x, "z": z, "y": y, "id": id, "t": 0.0, "tok": bool(GB.token), "node": _model("loot", key), "line": null, "line_col": Color.WHITE}
	var R0: Dictionary = Armory.RARITY[GB.rarity]
	if g.node:
		(g.node as Node3D).position = Vector3(x, y, z)
		if GB.token:   # batch 21: a thin glowing outline in the pickup's colour, breathing in update()
			var gl: Array = R0.glow; var mx := maxf(gl[0], maxf(gl[1], gl[2]))
			g.line_col = Color(gl[0] / mx, gl[1] / mx, gl[2] / mx) * 1.6
			g.line = _outline_for(key, 0.02 if key == "arms" else 0.022)
			if g.line: g.node.add_child(g.line)
	gears.append(g)
	_fx(&"glow", [x, y + 1, z, 2.5 if GB.token else 6.0, R0.glow, 0.5])
	KsU.sfx("gearDrop", {"x": x, "z": z, "rarity": GB.rarity})
	Bus.emit("gearDrop", g)

func take_relic(r: Dictionary) -> void:
	var i := relics.find(r)
	if i < 0: return
	relics.remove_at(i)
	if r.node: r.node.queue_free(); r.node = null

func take_gear(g: Dictionary, who: String) -> void:
	var i := gears.find(g)
	if i < 0: return
	gears.remove_at(i)
	if g.node: g.node.queue_free(); g.node = null
	var GB := Armory.gear(g.id)
	var R0: Dictionary = Armory.RARITY[GB.rarity]
	var st: Variant = Nb.v("Battle", "stats")
	var got: bool = Armory.grant(g.id)   # (false: over what this realm gives; it was melted or swapped, and Armory has said so)
	if got and st is Dictionary and not GB.get("arms", false): st.gear = int(st.get("gear", 0)) + 1
	_fx(&"glow", [g.x, g.y + 1, g.z, 4.0, R0.glow, 0.4])
	KsU.sfx("gearGet", {"rarity": GB.rarity})
	if GB.token and who == "captain" and Nb.v("Hud", "built", false):
		var C := FoeMath.sys("Captain")
		var cx: float = float(C.x) if C else g.x; var cy: float = float(C.y) if C else g.y; var cz: float = float(C.z) if C else g.z
		var col: Array = R0.glow
		_fx(&"glow", [cx, cy + 1.6, cz, 7.0, _mulc(col, 1.3), 0.6]); _fx(&"ring", [cx, cy + 0.2, cz, 4.0, col, 0.6]); _fx(&"sparks", [cx, cy + 1.5, cz, 30, 7.0, col, 0.6, 0.1])
		if GB.get("arms", false):
			Nb.do("Hud", "weapon_ups", [1, int(Nb.do("Arms", "tok_n", [], Nb.v("Arms", "tok", 1)))])   # (a gear upgrade tells itself: Hud.gear_card, on gearFound)
	if GB.get("arms", false): Bus.emit("armsFound", who)
	elif got: Bus.emit("gearFound", g.id, who)

# owed upgrades (batch 17): a wave mark owes one; the next tough foe drops it, or it is laid on the field at the next mark
func owe(k: String) -> void: owed[k] = int(owed.get(k, 0)) + 1

func lay_owed() -> void:
	for k in ["gear", "arms"]:
		var n := mini(int(_owed_old.get(k, 0)), int(owed.get(k, 0)))
		for i in n:
			var id := "tok_arms" if k == "arms" else Armory.token_for()
			if id == "": continue
			var a := randf() * TAU; var r := 24.0 + randf() * 30.0; var x := cos(a) * r; var z := sin(a) * r
			drop_gear(x, z, id); owed[k] -= 1
			if Nb.v("Hud", "built", false):
				Nb.do("Hud", "note", ["An upgrade glows on the field · look for the [b]+[/b] on your map"])
				var pings: Variant = Nb.v("Hud", "pings")
				if pings is Array: pings.append({"x": x, "z": z, "t": 0.0, "col": Color("#7fe8ff" if k == "arms" else "#ffe08a")})
		_owed_old[k] = int(owed.get(k, 0))
func layOwed() -> void: lay_owed()

## wave start: villagers sweep up what was left lying, at half value
func sweep() -> int:
	_run_late(true)
	var n := 0
	for c in coins:
		if c.st != 2: c.st = 2; c.tgt = "castle"; c.half = true; c.t = 0.0; n += 1
	return n

## every coin and gem lying within r of a point flies to who (a streak's mark)
func call_in(x: float, z: float, r: float, who: Object) -> void:
	for c in coins:
		if c.st == 2: continue
		var dx: float = c.x - x; var dz: float = c.z - z
		if dx * dx + dz * dz < r * r: c.st = 2; c.tgt = who; c.t = 0.0

## battle over: nothing permanent is lost
func bank_all() -> void:
	_run_late(true)
	for g in gears.duplicate(): take_gear(g, "bank")
func bankAll() -> void: bank_all()

## leaving in a break: upgrades are taken, coins come in as the villagers bring them (half), and the relics still out are named, to lie there again
func pack() -> Array:
	bank_all()
	for c in coins:
		if c.st != 2: c.half = true
		add_gold(maxf(1.0, c.v * 0.5 if c.half else c.v), 0.0, 0.0, true)
	coins.clear()
	if _nat: _nat.forget()
	var out: Array = relics.map(func(r): return r.rel.id)
	var on_back: Variant = carried()
	if on_back is Dictionary: out.append(on_back.rel.id)
	return out

func unpack(run: Dictionary) -> void:
	for id in run.get("relics", []) if run.get("relics") is Array else []:
		if RELIC_BY.has(str(id)) and not _castle_relics().has(str(id)): drop_relic(0.0, float(Nb.do("Castle", "wall_r", [], 14.0)) + 14.0, str(id))
	if run.get("owed") is Dictionary:
		for k in owed: owed[k] = int(run.owed.get(k, 0)); _owed_old[k] = owed[k]

func nearest_item(x: float, z: float, r: float) -> Variant:
	var best: Variant = null; var bd := r * r
	for it in relics + gears:
		var d: float = (it.x - x) ** 2 + (it.z - z) ** 2
		if d < bd: bd = d; best = it
	return best

# ------------------------------------------------------------------------------------------------- the captain's pickups
func carried() -> Variant:
	var C := FoeMath.sys("Captain")
	if C and C.has_method("pick_relic"): return C.get("carrying")
	return carrying

func enshrine(id: String, quiet := false) -> void:
	var C := FoeMath.sys("Castle")
	if C and C.has_method("enshrine"): C.enshrine(id, quiet); return
	var L := _castle_relics()
	if not L.has(id): L.append(id)
	Bus.emit("relicEnshrined", id)

func pick_relic(r: Dictionary) -> void:
	take_relic(r)
	_set_carry(r)
	KsU.sfx("relicPick", {"x": r.x, "z": r.z})
	_fx(&"glow", [r.x, r.y + 1.5, r.z, 5.0, r.rel.glow, 0.4])
	Bus.emit("relicPicked", r)

func enshrine_carried() -> void:
	var r: Dictionary = carrying
	_set_carry(null)
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.relics = int(st.get("relics", 0)) + 1
	enshrine(r.rel.id)

## the captain went down: the relic falls where he stood
func drop_carried() -> void:
	if not (carrying is Dictionary): return
	var C := FoeMath.sys("Captain")
	var r: Dictionary = carrying
	_set_carry(null)
	var f := _in_field(float(C.x) if C else 0.0, float(C.z) if C else 0.0)
	r.x = f.x; r.z = f.y; r.y = _gy(f.x, f.y); r.t = 0.0
	r.node = _model("relics", r.rel.id); _halo(r)
	relics.append(r)

func _halo(r: Dictionary) -> void:
	r.halo = null
	if r.node: r.halo = KsRelicCarry.halo(r.rel.glow); r.halo.scale = Vector3.ONE * 2.6; r.node.add_child(r.halo)

func _set_carry(r: Variant) -> void:
	carrying = r
	if carry: carry.queue_free(); carry = null
	if r is Dictionary:
		var ps := KsData.model("relics", r.rel.id)
		if ps: carry = KsRelicCarry.new(ps.instantiate(), r.rel.glow); _layer.add_child(carry)

func _captain_pickups(dt: float) -> void:
	var C := FoeMath.sys("Captain")
	if C == null or not C.has_method("alive") or not C.alive(): return
	if C.has_method("pick_relic"): return          # the Captain port does it itself
	var cx := float(C.x); var cz := float(C.z)
	if carrying is Dictionary and C.has_method("in_castle") and C.in_castle(): enshrine_carried()   # (in through E: he is home as well)
	if C.get("ctl") and C.get("mode") != "tower" and C.get("mode") != "leap":
		if carrying is Dictionary and KsU.hyp(cx, cz) < float(Nb.do("Castle", "wall_r", [], 9.6 * 0.875)) + 0.9: enshrine_carried()
		for r in relics.duplicate():
			if not (carrying is Dictionary) and KsU.hyp(r.x - cx, r.z - cz) < 2.6: pick_relic(r)
		for g in gears.duplicate():
			if KsU.hyp(g.x - cx, g.z - cz) < 2.6: take_gear(g, "captain")

# ------------------------------------------------------------------------------------------------- per frame
func _process(dt: float) -> void:
	if auto_tick: _tick(dt)
	_draw_field(dt)

## What lies on the field is drawn on every frame, not in the battle's step: FX forgets its immediate glows after each frame, so a glow added in a
## step was missing on every frame without one and blinked (worst at the horde governor's 30 Hz)
var _draw_t := 0.0
func _draw_field(dt: float) -> void:
	_draw_t += dt
	for r in relics:
		if r.node:
			r.node.position.y = r.y + 1.3 + sin((_draw_t + r.x) * 2.0) * 0.25
			r.node.rotation.y += dt * 1.2
			if r.get("halo"): ((r.halo as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("now", _draw_t)
		for k in 6: _fx(&"imm_add", [r.x, r.y + 0.6 + k * 2.2, r.z, 1.6 - k * 0.15, _mulc(r.rel.glow, 0.5 - k * 0.06), 0.7])
	for g in gears:
		if g.line or g.tok: continue
		for k in 5: _fx(&"imm_add", [g.x, g.y + 0.5 + k * 1.8, g.z, 1.1 - k * 0.12, _mulc(Armory.RARITY[Armory.gear(g.id).rarity].glow, 0.45 - k * 0.06), 0.7])
	if not coins.is_empty() or (_coin_mm and _coin_mm.visible_instance_count): render()

## stepped by Game's fixed sim step (SIM_SYS): from then on Loot stops ticking itself
func update(dt: float) -> void:
	auto_tick = false
	_tick(dt)

func _tick(dt: float) -> void:
	real_t += dt; _ticks += 1
	if _late.size(): _run_late()
	if pop_t > 0:
		pop_t -= dt
		if pop_t <= 0: popAmt = 0.0
	coin_sfx_t = maxf(0.0, coin_sfx_t - dt * 14)
	if coins.is_empty() and relics.is_empty() and gears.is_empty() and carrying == null: return
	# magnets: the captain on foot, the tower he occupies, engineer towers
	var mags := []
	var C := FoeMath.sys("Captain")
	if C and C.has_method("alive") and C.alive():
		var it: Variant = C.get("in_tower")
		if C.get("mode") == "tower" and it:
			mags.append({"x": float(it.x), "y": float(it.y) + 3, "z": float(it.z), "r": 8.0, "o": it})
		elif C.get("mode") != "leap":
			mags.append({"x": float(C.x), "y": float(C.y) + 1.4, "z": float(C.z), "r": float(C.get("magnet_r") if C.get("magnet_r") != null else 5.0 + Armory.power("magnet")), "o": C})
	if KsNet.co and KsNet.co.mate.alive: mags.append({"x": KsNet.co.mate.x, "y": KsNet.co.mate.y + 1.4, "z": KsNet.co.mate.z, "r": 5.0, "o": KsNet.co.mate})
	var T := FoeMath.sys("Towers")
	var tl: Array = T.list if T and T.get("list") is Array else []
	for t in tl:
		if t.engineer != null and t.form and not (t.dur <= 0): mags.append({"x": t.x, "y": t.y + 2, "z": t.z, "r": ENG_LOOT_R, "o": t})
	if _native():
		var own := []; var mp := PackedFloat64Array()
		for m in mags: own.append(m.o); mp.append_array([m.x, m.z, m.r * m.r])
		_nat.tick(coins, dt, self, FoeMath.sys("World"), mp, own, C)
	else: _coins_step(dt, mags, C)
	for r in relics: r.t += dt   # (relics bob and spin in _draw_field)
	# gear: bob (the planted sword stays planted), breathing outline, engineers sweep it up
	for g in gears.duplicate():
		g.t += dt
		var GB := Armory.gear(g.id)
		if g.node:
			g.node.rotation.y += dt * 0.8
			g.node.position.y = g.y if GB.get("arms", false) else g.y + 0.05 + absf(sin(g.t * 2.4)) * 0.08
		if g.line: ((g.line as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = g.line_col * (0.8 + 0.25 * sin(g.t * 3))
		for t in tl:
			if t.engineer != null and t.form and KsU.hyp(t.x - g.x, t.z - g.z) < ENG_LOOT_R: take_gear(g, "engineer"); break
	_captain_pickups(dt)

## the coins' step in GDScript (the reference of KsCoins.tick): fly, bounce, rest, home on a magnet, bank
func _coins_step(dt: float, mags: Array, C: Node) -> void:
	var nm := mags.size()
	var mx := PackedFloat64Array(); var mz := PackedFloat64Array(); var mr := PackedFloat64Array()
	for m in mags: mx.append(m.x); mz.append(m.z); mr.append(m.r * m.r)
	var castle_y := NAN   # looked up once a step, when a coin is on its way home
	var n := 0
	for i in coins.size():
		var c: Coin = coins[i]
		c.t += dt
		if c.st == 0:
			c.vy -= 20 * dt
			c.x += c.vx * dt; c.y += c.vy * dt; c.z += c.vz * dt
			var gy := _gy(c.x, c.z) + 0.28
			if c.y <= gy:
				c.y = gy
				if c.vy < -2: c.vy = -c.vy * 0.35; c.vx *= 0.6; c.vz *= 0.6
				else: c.st = 1; c.vx = 0.0; c.vz = 0.0; c.vy = 0.0
		if c.st != 2 and c.t > 0.35:
			var cx := c.x; var cz := c.z
			for j in nm:
				var dx := mx[j] - cx; var dz := mz[j] - cz
				if dx * dx + dz * dz < mr[j]: c.st = 2; c.tgt = mags[j].o; c.t = 0.0; break
		if c.st == 2:
			var tg: Variant = c.tgt
			var tx := 0.0; var ty := 3.0; var tz := 0.0
			if tg is String:   # the castle
				if is_nan(castle_y): castle_y = _castle_y()
				ty = castle_y + 3.0
			elif is_instance_valid(tg):
				tx = float(tg.x); tz = float(tg.z)
				ty = float(tg.y) + (1.4 if tg == C else 2.5)
			var dx: float = tx - c.x; var dy: float = ty - c.y; var dz: float = tz - c.z
			var l := sqrt(dx * dx + dy * dy + dz * dz); if l == 0: l = 1.0
			var sp: float = 6.0 + c.t * 30.0
			if l < 0.7 or c.t > 3:
				_bank(c); continue
			var k := minf(1.0, sp * dt / l)
			c.x += dx * k; c.y += dy * k + sin(c.t * 9) * 0.02; c.z += dz * k
		if n != i: coins[n] = c
		n += 1
	coins.resize(n)

func _castle_y() -> float: return float(Nb.v("Castle", "y", 0.0))

## a coin or gem has reached its magnet (or the castle)
func _bank(c: Object) -> void:
	add_gold(maxf(1.0, c.v * 0.5 if c.half else c.v), c.x, c.z, c.half)
	if c.gem != "" and not c.half:
		_fx(&"text", [c.x, c.y + 1.2, c.z, "+%d" % roundi(c.v), "gold", 1.0])
		KsU.sfx("gemPick", {"x": c.x, "z": c.z, "gem": c.gem})
	if not c.half and KsU.spend(1): _fx(&"spk", [c.x, c.y, c.z, 0, 2, 0, 0.25, 0.25, 0.05, [4, 3, 1], 1])

# ------------------------------------------------------------------------------------------------- rendering
func _src_mesh(cat: String, key: String) -> Mesh:
	var k := cat + "/" + key
	if not _mesh.has(k):
		var ps := KsData.model(cat, key)
		var src: Node = ps.instantiate() if ps else null
		var mis := src.find_children("*", "MeshInstance3D", true, false) if src else []
		_mesh[k] = (mis[0] as MeshInstance3D).mesh if not mis.is_empty() else null
		if src: src.free()
	return _mesh[k]

func _model(cat: String, key: String) -> Node3D:
	var ps := KsData.model(cat, key)
	if ps == null: return null
	var n: Node3D = ps.instantiate()
	_layer.add_child(n)
	return n

func _mm(key: String, cap: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _src_mesh("loot", key); mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))   # (never worked out again from the rows)
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.name = "loot_" + key
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.extra_cull_margin = 16384
	_layer.add_child(mmi)
	return mm

## batch 21: an inverted hull: each vertex pushed out along the AVERAGE normal of every face meeting at its position
## (flat-shaded boxes stay closed), drawn back faces only = a thin rim round the silhouette
func _outline_for(key: String, w: float) -> MeshInstance3D:
	if not _outline.has(key):
		var src := _src_mesh("loot", key)
		var am := ArrayMesh.new()
		if src:
			for si in src.get_surface_count():
				var a := src.surface_get_arrays(si)
				var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var acc := {}
				for i in P.size():
					var kk := Vector3i((P[i] * 2000.0).round())
					acc[kk] = acc.get(kk, Vector3.ZERO) + (N[i] if i < N.size() else Vector3.ZERO)
				var out := PackedVector3Array(); out.resize(P.size())
				for i in P.size():
					var nn: Vector3 = acc[Vector3i((P[i] * 2000.0).round())]
					out[i] = P[i] + (nn.normalized() if nn.length() > 0 else Vector3.ZERO) * w
				var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = out
				if a[Mesh.ARRAY_INDEX] != null: arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_outline[key] = am
	var mi := MeshInstance3D.new(); mi.mesh = _outline[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(1, 1, 1, 0.95); m.disable_fog = true
	mi.material_override = m
	return mi

## the coins, gems and pickup outlines, built behind the battle's load (KsWarm), not at the first kill
func warm() -> void:
	if _coin_mm == null:
		_coin_mm = _mm("coin", COIN_CAP)
		for k in GEMS: _gem_mm[k] = _mm(k, GEM_CAP)
	for k in ["arms", "tok"]: _outline_for(k, 0.02 if k == "arms" else 0.022).free()

func render() -> void:
	if _coin_mm == null:
		if coins.is_empty(): return
		warm()
	if _native():
		var F := KsU.node("FX"); var nf: bool = F != null and F.get("_nf") != null
		for c in _nat.draw(coins, real_t, _coin_mm, GEMS.map(func(k): return _gem_mm[k]), COIN_CAP, GEM_CAP, F if nf else null, GEMS.map(func(k): return GEM_GLOW.get(k, GEM_GLOW.diamond)) if nf else []):   # (those that may glint, when KsFx is off)
			if KsU.spend(0.2): _fx(&"imm_add", [c.x, c.y + 0.4, c.z, 0.9, GEM_GLOW.get(c.gem, GEM_GLOW.diamond), 0.6])
		return
	var gc := {"ruby": 0, "sapphire": 0, "emerald": 0, "diamond": 0}
	var n := 0
	var T := real_t
	for c: Coin in coins:
		if c.gem != "":
			var j: int = gc[c.gem]
			if j >= GEM_CAP: continue
			gc[c.gem] = j + 1
			var s: float = maxf(0.4, 1 - c.t * 0.5) * 1.3 if c.st == 2 else 1.5
			var by: float = c.y + 0.25 + (sin(T * 2.6 + c.ph) * 0.12 if c.st == 1 else 0.0)
			(_gem_mm[c.gem] as MultiMesh).set_instance_transform(j, Transform3D(Basis(Vector3.UP, T * 2.2 + c.ph).scaled(Vector3.ONE * s), Vector3(c.x, by, c.z)))
			if c.st == 1 and KsU.spend(0.2): _fx(&"imm_add", [c.x, c.y + 0.4, c.z, 0.9, GEM_GLOW.get(c.gem, GEM_GLOW.diamond), 0.6])
			continue
		if n >= COIN_CAP: continue
		var s2: float = maxf(0.4, 1 - c.t * 0.5) * 1.2 if c.st == 2 else 1.35
		var y2: float = c.y + (sin(T * 2 + c.ph) * 0.06 if c.st == 1 else 0.0)
		var a := T * 3 + c.ph; var ca := cos(a) * s2; var sa := sin(a) * s2   # = Basis(Vector3.UP, a).scaled(s2)
		_coin_mm.set_instance_transform(n, Transform3D(Vector3(ca, 0.0, -sa), Vector3(0.0, s2, 0.0), Vector3(sa, 0.0, ca), Vector3(c.x, y2, c.z)))
		n += 1
	_coin_mm.visible_instance_count = n
	for k in GEMS: (_gem_mm[k] as MultiMesh).visible_instance_count = gc[k]
