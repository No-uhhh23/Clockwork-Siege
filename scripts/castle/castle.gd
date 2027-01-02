extends Node
## V6.2 section 20 CASTLE, the runtime half (the looks are exported: assets/castle/, drawn by CastleView). Names are V6.2's in
## snake_case and every tuning number is V6.2's. The castle's progress lives in the save (Save.data.castle, V6.2's SAVE.castle)
## and carries from realm to realm: relic stages 1..50, works, ascensions, the workshop, boons, the keep's weapon.
## Battle calls: reset, max_hp, batter, outer_r, stop_off, gain_upgrades, repair_perim, shop_val, recalc, walls_save/restore,
## on_wave_clear (relic growth + ascension cards), auto_mul (Enemies, for damage from Castle.src), update (per frame / step).
## Neighbours (Battle, Enemies, Combat, Waves, World, Towers, Loot, UI, Hud, FX, Sfx, Cam, Captain, Keep) are optional.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const R_WALL := 9.6
const STAGE_MAX := 50
const WALL_MAX := 13.2
const CASTLE_EVERY := 3
const ASC_EVERY := 3
const CASTLE_REACH := 9.0
const KEEP_AT := [0, 6, 16, 26, 36, 46]
const TIER_AT := [0, 1, 5, 11, 20, 30, 40]
const GUN_ROWS := [16, 48, 16]
const GUN_LONG := 10
const GUN_P16 := [0, 2, 1, 3, 4, 6, 5, 7, 8, 10, 9, 11, 12, 14, 13, 15]
const GUN_P8 := [0, 4, 2, 6, 1, 5, 3, 7]
const HATCH_U := [1, -1, 2, -2, 3, -3]
const ASC_AFTER_AT := {"gunR": 10, "gunF": 18, "gunD": 26}
const CBUFF_W := {"hp": 3, "cannon": 2, "arrows": 2, "volley": 1.5, "mend": 1.2, "spikes": 1.5, "ward": 1.5, "keep": 1.5, "charge": 1, "gold": 1, "blade": 1.5, "towers": 1.2}
const SHOP_AUTO := 0.05
const POSTS_MAX := 16
const BOSS_MENACE := {"wall": 0.065, "wallRage": 1.25, "outer": 0.2}
const WALLSEG := {"share": 0.16, "inside": 1.35, "closeAt": 0.4, "mend": 0.0035, "mendVil": 0.0015, "big": 1.7, "boss": 0.6}
## V6.2 WORKS (closure-only in V6.2, so kept here). tag = what it gives, in numbers; desc = something the tag does not say (tests/card_text_test.gd)
const WORKS := {
	"cannon": {"name": "Keep Cannon", "max": 6, "ico": "w_cannon", "col": "#ffb35a", "tag": "+1 cannon on the keep", "desc": "It loads and fires on its own, always at the strongest foe near the castle."},
	"archers": {"name": "Arrow Loops", "max": 6, "ico": "w_archers", "col": "#ffe07a", "tag": "Wall archers shoot faster and farther", "desc": "New loopholes all along the wall. Whoever comes closest is shot first."},
	"hall": {"name": "Longhouse", "max": 4, "ico": "w_hall", "col": "#e8c890", "tag": "+2 villagers", "desc": "Trained as engineers, they stand at a tower, repair it and make it fire faster."},
	"shrine": {"name": "Mending Shrine", "max": 4, "ico": "w_shrine", "col": "#8af0b0", "tag": "The castle slowly mends itself", "desc": "Its blessing reaches the nearest towers too: their damage heals while they fight."},
	"gate": {"name": "Iron-Banded Walls", "max": 5, "ico": "w_gate", "col": "#d0d6dc", "tag": "+30% castle health", "desc": "Iron bands with sharp edges: engines hurt themselves with every blow they land."},
	"treasury": {"name": "Treasury", "max": 4, "ico": "w_treasury", "col": "#e3bb55", "tag": "+20% gold from every foe", "desc": "A strongroom under the keep, so nothing goes missing on the way home."},
	"bell": {"name": "Resonance Bell", "max": 3, "ico": "w_bell", "col": "#c88c48", "tag": "Overdrive: +1 linked tower, charges 15% faster", "desc": "When you fight from inside a tower, its toll calls the neighbours to join your volley."},
	"forge": {"name": "Captain’s Forge", "max": 5, "ico": "w_forge", "col": "#ff8a4a", "tag": "Captain: +20% damage, +10 armor", "desc": "A smithy in the castle yard, lit day and night for your weapons and plates alone."},
	"walls": {"name": "Outer Wall", "max": 12, "ico": "w_walls", "col": "#d9c08a", "tag": "", "desc": "The outer wall stands well in front of the castle and takes the blows meant for it."},
	"stakes": {"name": "Spike Ring", "max": 12, "ico": "w_stakes", "col": "#c0c8d0", "tag": "", "desc": "Sharpened stakes in the ground outside the wall. Flyers pass over them."},
}
const OLD_CASTLE := [170, 210, 250, 270, 280, 290, 300, 300, 300, 300, 300, 300]
## 1 -> I. 0 and below: "" (V6.2 had a table up to XIII: from wave 42 on every castle rank read XIII)
static func roman(n: int) -> String:
	var o := ""
	for r in [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= r[0]: o += r[1]; n -= r[0]
	return o

var ASC: Dictionary
var CBUFF: Dictionary
var SHOP: Dictionary
var SHOP_PREV: Dictionary
var RELIC_DEFS: Array
var RELIC_BY := {}
var RELIC_POOL: Array
var CASTLE_AUTO: Dictionary
var WALL_GUN: Dictionary
var KEEP_TREES: Dictionary

var sim_p: Variant = null          # a stand-in profile (stage previews, sims); else Save.data.castle
var _fallback_p := {}
var src := CastleSrc.new("castle")
var fang_src := CastleSrc.new("fangs")
var view: CastleView
var meta := {}                     # the exported stage's numbers (assets/castle/stage_<s>.json)
var info := {}

var cannon_t := [1.0, 2.0, 3.0, 1.5, 2.5, 3.5]
var arrow_t := 0.0
var regen_t := 0.0
var spike_t := 0.0
var zap_t := 2.0
var hit_t := 0.0
var last_hit_a := 0.0
var hit_log: Array = []
var cannons: Array = []            # [{x, y, z, yaw, aim}] (the works cannons; CastleView turns their meshes)
var sec: Array = []                # outer wall sections [{j, a, on, hp, max, broken, rise_t}]
var order: Array = []
var spike_on: Array = []
var gained := {"relics": [], "ups": 0}
var gate_angles: Array = []
var top := 8.0
var wall_h := 2.0
var weapon_at := [0.0, 8.0, 0.0]
var forge_pos: Variant = null
var keep_spec: Variant = null
var asc_guns: Array = []
var asc_tur: Array = []
var asc_fires: Array = []
var asc_rods: Array = []
var bat := {"acc": 0.0, "scan_t": 0.0, "tg": []}
var asc_sn_t := 0.0
var asc_tur_t := 0.0
var asc_tur_i := 0
var asc_aura_t := 0.0
var asc_rod_t := 0.0
var owed_ask := ""               # a castle question from a game left with it open, not yet asked again
var _later: Array = []             # [t, Callable] (V6.2 setTimeoutGame)
var _fx := {}
var _fl := {}
var _wr := R_WALL
var _S := 1.0
var _k := 1.0
var _tm := {"A": 1.0, "B": 1.0, "C": 1.0}
var _tr := {"A": 1.0, "B": 1.0, "C": 1.0}
var _regrow: Variant = null
var _sim_t := 0.0
var vents: Array = []              # V6.2 vents / pillars (steam and gate light of the last stages, already scaled)
var pillars: Array = []
var _rar: Variant = null           # the rarity of the card being taken (CastleCards sets it; ascShow reads it)
var _fx_el: Control = null         # statShow's panel
var royal_mark: RoyalMark = null    # V6.2 RoyalMark: the King's banner where every squad was called

func _ready() -> void:
	var D := KsData
	ASC = D.table("asc"); CBUFF = D.table("cbuff"); SHOP = D.table("shop")
	RELIC_DEFS = D.table("relic_defs"); RELIC_POOL = D.table("relic_pool")
	CASTLE_AUTO = D.table("castle_auto"); WALL_GUN = D.table("wall_gun"); KEEP_TREES = D.table("keep_trees")
	for r in RELIC_DEFS: RELIC_BY[r.id] = r
	var rows: Dictionary = D.table("shop_rows")
	for g in rows:
		var p: Variant = null
		for k in rows[g]:
			if k in ["posts", "offering", "racks"]: continue
			SHOP_PREV[k] = p; p = k
	_fallback_p = fresh_castle()
	view = CastleView.new()
	view.name = "CastleView"
	add_child(view)

static func fresh_castle() -> Dictionary:
	return {"v": 1, "gv": 2, "relics": [], "buffs": {}, "works": {}, "asc": {}, "shop": {}, "seen": {}, "boon": {}, "luck": {}, "rlv": 0, "keep": {"tree": null, "picks": {}}}

# ------------------------------------------------------------------------------------------------- neighbours
func _sys(n: String) -> Node: return KsU.node(n)
func _battle() -> Node: return _sys("Battle")
func _b(k: String, d: Variant = null) -> Variant:
	var b := _battle()
	return b.get(k) if b and b.get(k) != null else d
func _fxc(m: StringName, a: Array) -> void: KsU.fx(m, a)
func _sfx(n: String, o: Dictionary = {}) -> void: KsU.sfx(n, o)
func _emit(ev: String, a: Variant = null, b: Variant = null, c: Variant = null) -> void: KsU.emit(ev, a, b, c)
func _persist() -> void:
	if sim_p != null: return
	var s := _sys("Save")
	if s and s.has_method("persist"): s.persist()
func _hud(m: StringName, a: Array) -> void: KsU.call_sys("Hud", m, a)
func ground_y(x: float, z: float) -> float: return KsU.ground_y(x, z)
func castle_h() -> float:
	var w := _sys("World")
	return float(w.castle_h) if w and w.get("castle_h") != null else 0.0

# ------------------------------------------------------------------------------------------------- persistent progress
var P: Dictionary:
	get:
		if sim_p is Dictionary: return sim_p
		var s := _sys("Save")
		if s and s.get("data") is Dictionary and s.data.get("castle") is Dictionary: return s.data.castle
		return _fallback_p

func stage() -> int: return clampi(1 + P.relics.size(), 1, STAGE_MAX)
static func stage_tier(s: int) -> int:
	var t := 1
	for i in range(2, 7):
		if s >= TIER_AT[i]: t = i
	return t
var level: int:
	get: return stage_tier(stage())
var works: Dictionary:
	get: return P.works
func work(id: String) -> int: return int(P.works.get(id, 0))
func flag_n(f: String) -> int: return int(_fl.get(f, 0))
func bonus(k: String) -> float:
	var B: Dictionary = CBUFF[k]
	var v: float = (float(P.buffs.get(k, 0)) + float(_fx.get(k, 0))) * float(B.per)
	return minf(float(B.cap), v) if B.get("cap") else v
func mul(k: String) -> float:
	return 1.0 + (bonus(k) + (6.0 * asc("gold") + 3.0 * boon("tithe") + 20.0 * boon("e_mint") if k == "gold" else 0.0)) / 100.0
func asc(k: String) -> int: return int(P.get("asc", {}).get(k, 0))
func boon(k: String) -> int: return int(P.get("boon", {}).get(k, 0))
static func gun_n(L: int) -> int: return mini(80, 2 * maxi(0, L))
static func gun_old(L: int) -> float:
	var n := gun_n(L)
	return n / 4.0 if n <= 16 else (4.0 + (n - 16) / 8.0 if n <= 64 else 10.0 + (n - 64) / 8.0)
func gun_l() -> float: return gun_old(asc("gun"))
func asc_total() -> int:
	var n := 0
	for k in ASC: n += asc(k)
	return n
func asc_open(k: String) -> bool:
	var A: Dictionary = ASC[k]
	if not A.get("after"): return true
	return asc(A.after) >= int(ASC_AFTER_AT.get(k, ASC[A.after].max))
func asc_every() -> int: return ASC_EVERY
func castle_every(mi: int) -> int: return maxi(CASTLE_EVERY, relic_gap(mi) + 3)
func relic_gap(mi: int) -> int:
	var maps: Array = KsData.table("maps")
	var m: Dictionary = maps[clampi(mi, 0, maps.size() - 1)]
	return maxi(4, roundi(float(m.waves) / float(RELIC_POOL[mi] if mi < RELIC_POOL.size() else 5)))
func wall_r() -> float: return _wr
const WARD_OUT := 3.65   # the spirit ward's circle, m outside outer_r: clear of the spike ring, whose points end at 2.9 (tests/ring_clash_test.gd)
func outer_r() -> float: return _wr + 3.0
func village_out() -> float: return 8.9 * _S
func village_in() -> float: return 7.0 * _S
func keep_tier() -> int:
	var s := stage()
	var t := 0
	for i in range(1, 6):
		if s >= KEEP_AT[i]: t = i
	return t
func keep_ready() -> bool: return keep_tier() >= 1 and P.keep.get("tree") != null
func tower_dmg(t: Variant) -> float:
	var br: Variant = t.branch if t is Tower else KsU.g(t, &"branch", "")
	if br != "A": return float(_tm.get(br, 1.0))
	var u := _sys("Units")
	var ro: Variant = u.get("royal") if u else null
	return float(_tm.get(br, 1.0)) * (float(ro.get("mul", 1.0)) if ro is Dictionary else 1.0)
func tower_rate(t: Variant) -> float: return float(_tr.get(t.branch if t is Tower else KsU.g(t, &"branch", ""), 1.0))
func charm(id: String) -> int:
	var c: Variant = _b("charms")
	return int(c.get(id, 0)) if c is Dictionary else 0
var x: float:
	get: return 0.0
var z: float:
	get: return 0.0
var y: float:
	get: return castle_h()
var batter_k: float:
	get: return batter_k_of(int(_b("map_idx", 0)))
var hitT: float:
	get: return hit_t

## castle integrity a profile gives (V6.2 castleHpOf; pure)
func castle_hp_of(p: Dictionary) -> float:
	var s := clampi(1 + p.relics.size(), 1, STAGE_MAX)
	var fx := 0.0
	for id in p.relics:
		var r: Variant = RELIC_BY.get(id)
		if r and r.fx.get("hp"): fx += float(r.fx.hp)
	var A: Dictionary = p.get("asc", {})
	var Bn: Dictionary = p.get("boon", {})
	return (160.0 + 5.0 * (s - 1)) * (1.0 + 0.3 * float(p.works.get("gate", 0))) * (1.0 + (float(p.buffs.get("hp", 0)) + fx + shop_steps(p, "hp")) * float(CBUFF.hp.per) / 100.0) \
		* (1.0 + 0.04 * float(A.get("gold", 0)) + 0.08 * float(A.get("iron", 0))) * (1.0 + 0.04 * float(Bn.get("grit", 0)) + 0.25 * float(Bn.get("e_mountain", 0)))

func max_hp() -> float:
	var m := _sys("Meta")
	return (roundf(castle_hp_of(P)) + (float(m.gate_bonus()) if m and m.has_method("gate_bonus") else 0.0)) * (KsBossRun.WALL if KsNet.rival is KsBossRun else 1.0)

## V6.2 batterK: rams hit harder in later realms, in step with the castle a player has grown by then
func batter_k_of(mi: int) -> float:
	return maxf(1.0, castle_hp_of(expected_castle(mi, false)) / float(OLD_CASTLE[clampi(mi, 0, 11)]))

## V6.2 expectedCastle: what a player who found ~70% of the relics would have (bots, title, sims)
func expected_castle(mi: int, showcase: bool) -> Dictionary:
	var maps: Array = KsData.table("maps")
	var cum := [0]
	for i in 12: cum.append(cum[i] + int(RELIC_POOL[i]))
	var n_rel: int = maxi(18, roundi(cum[mini(12, mi + 3)] * 0.7)) if showcase else roundi(cum[mi] * 0.7)
	var p := fresh_castle()
	var own: Array = []
	for r in RELIC_DEFS:
		if own.size() < n_rel and int(r.n) % 10 < 7: own.append(r.id)
	for r in RELIC_DEFS:
		if own.size() < n_rel and not own.has(r.id): own.append(r.id)
	p.relics = own
	var ren := 0.0
	for i in mini(mi + (2 if showcase else 0), 12):
		var W: float = float(maps[i].get("oldWaves", maps[i].waves))
		ren += W * (3 + int(i / 3)) + 2 * ceili(W / 3.0)
	var sw := 0.0
	for k in CBUFF_W: sw += CBUFF_W[k]
	for k in CBUFF_W: p.buffs[k] = roundi(ren * CBUFF_W[k] / sw)
	p.rlv = ren
	var n := 0
	for i in mini(mi + (2 if showcase else 0), 12): n += int(maps[i].waves / ASC_EVERY)
	var ks := ASC.keys()
	var q := 0
	var i2 := 0
	while q < n and i2 < 400:
		var k: String = ks[i2 % ks.size()]
		var lvof := func(j): return int(p.asc.get(j, 0))
		var open: bool = not ASC[k].get("after") or int(p.asc.get(ASC[k].after, 0)) >= int(ASC_AFTER_AT.get(k, ASC[ASC[k].after].max))
		if int(p.asc.get(k, 0)) < int(ASC[k].max) and open:
			p.asc[k] = mini(int(ASC[k].max), int(p.asc.get(k, 0)) + (2 if k == "gun" else 1)); q += 1
		i2 += 1
	var ord := ["cannon", "walls", "archers", "stakes", "gate", "shrine", "walls", "cannon", "stakes", "forge", "archers", "treasury", "hall", "bell"]
	var i3 := 0
	var k3 := 0
	while i3 < own.size() and k3 < 400:
		var id: String = ord[k3 % ord.size()]
		if int(p.works.get(id, 0)) < int(WORKS[id].max):
			p.works[id] = int(p.works.get(id, 0)) + 1; i3 += 1
		k3 += 1
	p.keep.tree = ["gun", "tesla", "throne"][mi % 3]
	return p

## V6.2 autoK: the castle's AUTOMATIC fire is held to the castle a player could have built by the end of this realm
func auto_k() -> float:
	var B := _battle()
	if not B or not B.active or B.get("attract") or B.free: return 1.0
	var c := 3
	for i in mini(11, int(B.map_idx)) + 1: c += int(RELIC_POOL[i])
	var k := minf(1.0, float(c) / stage())
	return k * k

## what Enemies multiplies damage from Castle.src by (V6.2 Enemies.damage, batch 14/16)
func auto_mul(e: Variant) -> float:
	var W := _sys("Waves")
	var sf: float = W.siege.stand_fire() if W and W.get("siege") else 1.0
	var big := bool(KsU.g(e, &"boss", false)) or bool(KsU.g(e, &"warlord", false))
	return float(CASTLE_AUTO.all) * (float(CASTLE_AUTO.big) if big else 1.0) * auto_k() * shop_auto() * sf

## everything derived from the profile, cached (towers ask every frame)
func recalc() -> void:
	var p := P
	p.relics = p.relics.filter(func(id): return RELIC_BY.has(id))
	var fx := {}
	var fl := {}
	for id in p.relics:
		var r: Dictionary = RELIC_BY[id]
		for k in r.fx: fx[k] = float(fx.get(k, 0)) + float(r.fx[k])
		if r.get("flag"): fl[r.flag] = int(fl.get(r.flag, 0)) + 1
	if not (p.get("shop") is Dictionary): p.shop = {}
	for k in p.shop:
		var D: Variant = SHOP.get(k)
		if D and D.get("track"): fx[D.track] = float(fx.get(D.track, 0)) + shop_eff(k, int(p.shop[k])) * float(D.pct) / float(CBUFF[D.track].per)
	_fx = fx; _fl = fl
	var s := stage()
	_wr = R_WALL + (WALL_MAX - R_WALL) * pow(float(s - 1) / (STAGE_MAX - 1), 0.85)
	_S = _wr / R_WALL
	_k = 1.0 + 0.45 * (_S - 1.0)
	var kt := keep_tier()
	var tree: Variant = p.keep.get("tree")
	var tw := 1.0 + bonus("towers") / 100.0
	var fury := 1.0 + 0.1 * charm("fury")
	var haste := 1.0 + 0.08 * charm("haste")
	for b in ["A", "B", "C"]:
		var sync := kt if tree != null and KEEP_TREES.get(tree, {}).get("br") == b else 0
		_tm[b] = tw * fury * (1.0 + 0.06 * sync) * (1.0 + shop_fx("drillD", shop("drills")) if b == "A" else 1.0) * (1.0 + 0.06 * boon("banners")) * (1.0 + 0.15 * boon("e_standard"))
		_tr[b] = haste * (1.0 + 0.05 * boon("drums")) * (1.0 + 0.06 * boon("e_standard")) * (1.0 + 0.04 * sync if b == "B" and sync else 1.0)

func reset() -> void:
	cannon_t = [1.0, 2.0, 3.0, 1.5, 2.5, 3.5]; arrow_t = 0.0; regen_t = 0.0; hit_t = 0.0; hit_log = []; spike_t = 0.0; zap_t = 2.0
	gained = {"relics": [], "ups": 0}; _regrow = null; _later = []; owed_ask = ""
	bat = {"acc": 0.0, "scan_t": 0.0, "tg": []}
	recalc()
	rebuild(true)
	reset_perim()
	var wl := _sys("Walls")
	if wl and wl.has_method("reset"): wl.reset()
	var kp := _sys("Keep")
	if kp and kp.has_method("reset"): kp.reset()
	var bn := _sys("Boons")
	if bn and bn.has_method("reset"): bn.reset()
	var skm := _sys("SkyMissiles")
	if skm and skm.has_method("clear"): skm.clear()

## the castle's model + the numbers its exported stage carries (wall height, keep top, weapon seat, gates, cannon slots...)
func rebuild(instant: bool) -> void:
	recalc()
	var s := stage()
	meta = view.stage_meta(s)
	top = float(meta.get("top", 8.0)); wall_h = float(meta.get("wallH", 2.0))
	weapon_at = meta.get("weaponAt", [0.0, top + 0.75, 0.0])
	keep_spec = meta.get("keepSpec")
	gate_angles = meta.get("gates", []) if meta.get("gates") is Array else []
	info = {"shrine": meta.get("shrineLocal", [0, 0, 0])}
	cannons = []
	var cs: Array = meta.get("cannons", [])
	for i in mini(work("cannon"), cs.size()):
		cannons.append({"x": float(cs[i].x), "y": float(cs[i].y), "z": float(cs[i].z), "yaw": float(cs[i].yaw)})
	forge_pos = meta.get("forgePos") if work("forge") else null
	vents = meta.get("vents", []) if meta.get("vents") is Array else []
	pillars = meta.get("pillars", []) if meta.get("pillars") is Array else []
	view.build(s, instant)
	var wl := _sys("Walls")
	if wl and wl.get("segs") is Array and wl.segs.size(): wl.sync_gates()
	sync_asc()

# ------------------------------------------------------------------------------------------------- the port grid (batch 19)
func bay_a(j: int, u: float) -> float: return j * TAU / 8.0 + u * TAU / 56.0
func bay_of(n: int) -> Dictionary:
	var lv := int(n / 4) % 4
	var q := n % 4
	return {"j": q * 2 + (lv % 2), "side": 1 if lv < 2 else -1}
func sec_on(j: int) -> bool: return j < sec.size() and sec[j].on
func gate_at(j: int) -> bool:
	var a := j * TAU / 8.0
	for g in gate_angles:
		if absf(KsU.ang_diff(float(g), a)) < 0.1: return true
	return false
func port_y() -> float:
	var m := wall_mat()
	return 1.45 if m == 0 else 1.2 + m * 0.2 + 0.62
func wall_base(px: float, pz: float) -> float: return ground_y(px, pz) - castle_h() + 0.05
## nobori banners along the wall (batch 8): one more for every upgrade point; white, then red, indigo, gold (golden-angle spread)
func banner_n() -> int: return mini(64, int(floor(sqrt(float(P.get("rlv", 0)) + 2.0 * shop_total()) * 4.0)))
func banner_at(i: int) -> float:
	var a := i * 2.39996 + 0.35
	for g in gate_angles:
		var d := KsU.ang_diff(a, float(g))
		if absf(d) < 0.2: a = float(g) + (signf(d) if d != 0.0 else 1.0) * 0.2
	for n in 16:
		var g := sniper_a(n)
		var d := KsU.ang_diff(a, g)
		if absf(d) < 0.09:
			a = g + (signf(d) if d != 0.0 else 1.0) * 0.09; break
	return a
func _sync_banners() -> void:
	var B := _battle()
	if B and B.get("attract"): return
	view.sync_banners(B != null and B.active)

func sniper_a(n: int) -> float: return (n % 4) * TAU / 4.0 + [36, 54, 18, 72][int(n / 4) % 4] * PI / 180.0
func sniper_win(n: int) -> Variant:
	var sn: Array = meta.get("snipers", [])
	if n >= sn.size() or sn[n] == null: return null
	var w: Dictionary = sn[n]
	return {"a": float(w.a), "x": float(w.x), "z": float(w.z), "R": KsU.hyp(w.x, w.z), "y": float(w.y), "h": wall_h, "sec": -1, "outer": false, "row": 2, "win": true, "mx": float(w.mx), "my": float(w.my), "mz": float(w.mz)}
func sec_idx(a: float) -> int: return posmod(roundi(a / (TAU / 8.0)), 8)

func asc_slot(type: String, i: int) -> Dictionary:
	var S := _S
	var k := _k
	var a := 0.0
	if type == "gun":
		var row := 0 if i < GUN_ROWS[0] else (1 if i < GUN_ROWS[0] + GUN_ROWS[1] else 2)
		if row == 2:
			var sn0 := i - GUN_ROWS[0] - GUN_ROWS[1]
			var sn: int = (sn0 & ~3) | int([0, 2, 1, 3][sn0 & 3])
			var W: Variant = sniper_win(sn)
			if W: return W
			a = sniper_a(sn)
			var R0 := 8.4 * S * 0.9
			return {"a": a, "x": cos(a) * R0, "z": sin(a) * R0, "R": R0, "y": wall_h + 2.4 * k, "h": wall_h, "sec": -1, "outer": false, "row": 2}
		var j := 0
		var u := 0.0
		if row == 0:
			var q := bay_of(GUN_P16[i]); j = q.j; u = q.side * 2
		else:
			var n := i - GUN_ROWS[0]; j = GUN_P8[n % 8]; u = HATCH_U[int(n / 8) % 6]
		var on := sec_on(j)
		var gate := not on and gate_at(j)
		if gate and row == 1 and absf(u) < 3:
			var h := wall_h + 0.5 * k
			var yy := h * (0.5 if absf(u) == 1 else 0.8)
			var R := 8.4 * S
			var a0 := j * TAU / 8.0
			var lat := signf(u) * 1.75 * k
			var face := R + (1.72 - 0.2 * yy / h) * k
			var b := a0 + atan2(lat, face)
			return {"a": b, "x": cos(b) * R, "z": sin(b) * R, "R": R, "y": yy, "sec": -1, "outer": false, "row": row, "j": j, "u": u, "face": KsU.hyp(face, lat), "sc": k, "mz": KsU.hyp(face, lat) + 0.86 * k}
		if gate and row == 0: u = signf(u) * 2.25
		a = bay_a(j, u)
		var P2 := asc_slot_wall(a, "gun")
		P2.row = row; P2.j = j; P2.u = u
		if row == 1:
			if P2.outer:
				P2.face = P2.R + 0.22; P2.y = wall_base(P2.x, P2.z) + port_y(); P2.sc = 1.0
			else:
				P2.face = P2.R + 0.12; P2.y -= 1.35 * k; P2.sc = k
			P2.mz = P2.face + 0.86 * P2.sc
		return P2
	elif type == "turret":
		a = [0, 4, 2, 6, 1, 5, 3, 7][i % 8] / 8.0 * TAU + PI / 8.0
	elif type == "fire":
		var q := bay_of(i % 16)
		if not sec_on(q.j) and gate_at(q.j):
			var R := 8.4 * S + 2.1
			var b: float = q.j * TAU / 8.0 + q.side * 2.7 * _k / R
			var px := cos(b) * R
			var pz := sin(b) * R
			return {"a": b, "x": px, "z": pz, "R": R, "y": wall_base(px, pz), "sec": -1, "outer": false, "ground": true}
		return asc_slot_wall(bay_a(q.j, q.side), type)
	elif type == "rod":
		var j: int = [0, 4, 2, 6, 1, 5][i % 6]
		a = j * TAU / 8.0
		var P3 := asc_slot_wall(a, type)
		if P3.outer and wall_mat() >= 4:
			P3.y = wall_base(P3.x, P3.z) + 1.6 + 5.65 * 0.62; P3.on_top = true
		elif not P3.outer and gate_at(j):
			P3.y = wall_h + 3.15 * k; P3.on_top = true
		return P3
	else:
		a = i / 8.0 * TAU
	for g in gate_angles:
		var d := KsU.ang_diff(a, float(g))
		if absf(d) < 0.16: a = float(g) + (signf(d) if d != 0.0 else 1.0) * 0.16
	return asc_slot_wall(a, type)

func asc_slot_wall(a: float, type: String) -> Dictionary:
	var j := sec_idx(a)
	var g0 := y - 0.05
	if sec_on(j):
		var R := outer_r()
		var px := cos(a) * R
		var pz := sin(a) * R
		var m := wall_mat()
		if type != "iron":
			var tp := 2.45 if m == 0 else 1.2 + m * 0.2 + 1.4 + 0.3
			return {"a": a, "x": px, "z": pz, "R": R, "y": ground_y(px, pz) - castle_h() + y + tp - g0, "sec": j, "outer": true}
		var h := 2.3 if m == 0 else 1.2 + m * 0.2 + 1.4
		return {"a": a, "x": px, "z": pz, "R": R, "y": ground_y(px, pz) - castle_h() + y - g0, "h": h, "sec": j, "outer": true}
	var R0 := 8.4 * _S
	return {"a": a, "x": cos(a) * R0, "z": sin(a) * R0, "R": R0, "y": wall_h, "h": wall_h, "sec": -1, "outer": false}

## the ascension parts' sources for the update loop (V6.2 syncAsc's second half; their models: see HANDOFF, not drawn yet)
func sync_asc() -> void:
	var wp := func(sl: Dictionary) -> Dictionary:
		sl.wy = float(sl.y) + y - 0.05
		return sl
	asc_guns = []
	for i in gun_n(asc("gun")): asc_guns.append(wp.call(asc_slot("gun", i)))
	asc_tur = []
	for i in asc("turret"): asc_tur.append(wp.call(asc_slot("turret", i)))
	asc_fires = []
	for i in mini(16, asc("fire") * 4): asc_fires.append(wp.call(asc_slot("fire", i)))
	asc_rods = []
	for i in asc("rod"): asc_rods.append(wp.call(asc_slot("rod", i)))
	view.sync_asc()

func asc_live(sl: Dictionary) -> bool:
	if int(sl.sec) < 0: return true
	var s: Variant = sec[sl.sec] if int(sl.sec) < sec.size() else null
	return s != null and s.on and not s.broken

# ------------------------------------------------------------------------------------------------- perimeter
func reset_perim() -> void:
	var mi := int(_b("map_idx", 0))
	var W := _sys("Waves")
	var maps: Array = KsData.table("maps")
	var m: Dictionary = maps[clampi(mi, 0, maps.size() - 1)]
	var ord: Array = []
	if W and W.has_method("active_gates"):
		for w in range(1, int(m.waves) + 1):
			for gi in W.active_gates(mi, w):
				var sp := sector_point(m, int(gi))
				var j := sec_idx(atan2(sp.y, sp.x))
				if not ord.has(j): ord.append(j)
	for j in 8:
		if not ord.has(j): ord.append(j)
	order = ord
	sec = []
	for j in 8: sec.append({"j": j, "a": j * TAU / 8.0, "on": false, "hp": 0.0, "max": 1.0, "broken": false, "rise_t": 1.0})
	rebuild_perim(true)

## V6.2 sectorPoint: the mean direction of a gate's camps, 60 m out
static func sector_point(m: Dictionary, gi: int) -> Vector2:
	var g: Dictionary = m.gates[gi]
	var v := Vector2.ZERO
	for si in g.spawns: v += Vector2(m.spawns[si][0], m.spawns[si][1])
	var r := v.length()
	return v / (r if r > 0 else 1.0) * 60.0

func wall_mat() -> int: return maxi(0, work("walls") - 8)
func sec_max() -> float: return (80.0 + 14.0 * stage()) * [1.0, 1.6, 2.3, 3.1, 4.0][wall_mat()] * mul("ward")

func rebuild_perim(fresh := false) -> void:
	if sec.is_empty(): return
	var nW := mini(8, work("walls"))
	var nS := mini(8, work("stakes"))
	var mx := sec_max()
	spike_on = []
	for j in 8:
		var s: Dictionary = sec[j]
		var rank := order.find(j)
		var was: bool = s.on
		s.on = rank < nW
		var f: float = s.hp / s.max if was and not fresh and s.max > 0 else 1.0
		s.max = mx
		s.hp = (0.0 if s.broken else s.max * f) if s.on else 0.0
		if not was and s.on and not fresh:
			s.broken = false; s.hp = s.max; s.rise_t = 0.0
		spike_on.append(rank < nS)
	view.build_perim()
	if asc_total() > 0: sync_asc()

func repair_perim() -> void:
	for s in sec:
		if s.on:
			if s.broken:
				s.broken = false; s.rise_t = 0.0
			s.hp = s.max
	view.sync_perim()

## a foe bends toward a breach (hole_k, a step) in half a second: at once, it skipped 2 m sideways when a wall fell or it reached the next section
const HOLE_EASE := 0.06

## how much farther out than the old fixed wall a ram stops: at an outer wall section, or at the castle wall
func _thru(e: Foe, base: float) -> float:
	var wl := _sys("Walls")
	var sw: float = e.path.L - e.wall_off - base
	e.hole_k = move_toward(e.hole_k, clampf(1.0 - (sw - e.s) / 10.0, 0.0, 1.0), HOLE_EASE)
	if e.s >= sw - 0.3: e.in_hole = true
	return wl.keep_off()

func stop_off(e: Foe) -> float:
	var base := _wr - R_WALL
	var wl := _sys("Walls")
	if e.in_hole and wl:
		if e.hole_k < 1.0: e.hole_k = move_toward(e.hole_k, 1.0, HOLE_EASE)
		return wl.keep_off()
	var hole := false
	var si := -1   # the section this foe faces (once a step per foe: this runs for every foe every step)
	if wl and not e.kite and not e.boss and not e.brute and not e.train and float(e.def.get("rad", 1)) * e.scale <= WALLSEG.big and wl.segs.size():
		si = sec_idx(atan2(e.z, e.x))
		hole = wl.hole(si)
	if not hole and e.hole_k > 0.0: e.hole_k = move_toward(e.hole_k, 0.0, HOLE_EASE)
	if e.kite or e.past_outer or sec.is_empty(): return _thru(e, base) if hole else base
	if si < 0: si = sec_idx(atan2(e.z, e.x))
	var s: Dictionary = sec[si]
	if not s.on or s.broken:
		e.outer_sec = null
		return _thru(e, base) if hole else base
	var off := outer_r() - R_WALL
	if e.s > e.path.L - e.wall_off - off + 0.8:
		e.past_outer = true; e.outer_sec = null
		return base
	e.outer_sec = s
	return off

## What stop_off reads, once a step: Enemies' C++ pass 1 (native/src/ks_foe_step.cpp KsFoeStep::stop_off) applies the same rules
## to every foe from this instead of calling stop_off per foe. Keep the two in step.
func stop_snap() -> Dictionary:
	var wl := _sys("Walls")
	var holes := PackedByteArray(); holes.resize(8)
	var segs_n := 0
	if wl:
		segs_n = wl.segs.size()
		for j in 8: holes[j] = 1 if wl.hole(j) else 0
	return {"base": _wr - R_WALL, "walls": wl != null, "keep_off": wl.keep_off() if wl else 0.0, "segs_n": segs_n, "holes": holes,
		"sec": sec, "off": outer_r() - R_WALL, "big": float(WALLSEG.big)}

func batter_outer(e: Foe, s: Dictionary, dmg: float) -> void:
	s.hp -= dmg
	var a := atan2(e.z, e.x)
	var r := outer_r() - 0.4
	var hx := cos(a) * r
	var hz := sin(a) * r
	var hy := ground_y(hx, hz) + 0.8 + randf() * 0.6
	var col := [0.55, 0.52, 0.48] if wall_mat() else [0.42, 0.28, 0.16]
	for i in 3: _fxc(&"chunks", [hx, hy, hz, (randf() - 0.5) * 4 + cos(a) * 2, 2 + randf() * 3, (randf() - 0.5) * 4 + sin(a) * 2, 0.12 + randf() * 0.15, col, 1.2, 10])
	if flag_n("wallThorns"):
		Enemies.damage(e, (10.0 + 4.0 * stage()) * flag_n("wallThorns"), "melee", src)
		_fxc(&"sparks", [hx, hy, hz, 3, 3, [3, 2.6, 2], 0.3, 0.06])
	_sfx("gateHit", {"x": hx, "z": hz, "size": "L" if dmg * 0.5 >= 4.0 else "M"})
	if s.hp <= 0.0:
		s.hp = 0.0; s.broken = true; e.outer_sec = null
		view.sync_perim()
		for i in 24:
			var aa := a + (randf() - 0.5) * 0.7
			_fxc(&"chunks", [cos(aa) * r, hy, sin(aa) * r, (randf() - 0.5) * 6, 3 + randf() * 4, (randf() - 0.5) * 6, 0.18 + randf() * 0.25, col, 1.6, 12])
		_fxc(&"smoke", [hx, hy, hz, 10, 2.4, [0.55, 0.5, 0.45], 0.55, 1.6, 0.8])
		_sfx("gateBreak", {"x": hx, "z": hz})
		KsU.shake(0.35)
		_emit("outerBreach", s)

# ------------------------------------------------------------------------------------------------- rams at the wall
## Dec 22: without the early sword's white slashes (8 m of reach) the captain alone lets more foes at the walls in realm 1's opening
## waves, so blows on the castle count for less there: 0.55 in waves 1-5, then rising to 1 at wave 10 (HANDOFF "First waves")
static func open_ease(mi: int, w: int) -> float: return 1.0 if mi != 0 else clampf(0.55 + 0.09 * (w - 5), 0.55, 1.0)
func batter(e: Foe) -> void:
	var B := _battle()
	var W := _sys("Waves")
	var dmg := 0.0
	if e.boss:
		var rage: bool = e.boss_state is Dictionary and e.boss_state.get("rage", false)
		dmg = B.gate_max * BOSS_MENACE.wall * float(e.get("bat_k") if e.get("bat_k") else 1.0) * (BOSS_MENACE.wallRage if rage else 1.0)
	else:
		var k := 1.0 if e.warlord else (2.5 * float(W.TITAN.wallK) if e.titan else (2.5 if e.brute else 1.0 / (float(W.HORDE.thin) * e.lk)))
		dmg = maxf(0.4, float(e.def.get("weight", 1)) * 0.6) * (3.0 if e.warlord else 1.0) * B.batter_k * float(W.B6.batter) * W.ngp_k("batter") * k
	dmg *= W.siege.stand_k()
	if not e.boss: dmg = W.siege.take_batter(dmg)
	var M := _sys("Meta")
	if M and M.has_method("leak_mul"): dmg = M.leak_mul(dmg)
	dmg *= gate_arm_k() * KsTrialNow.wall
	W.siege.hit(e, dmg)
	dmg *= open_ease(int(B.map_idx), int(B.wave))   # after the director's count: it sizes the next wave as if nothing was eased
	var os: Variant = e.outer_sec
	if os is Dictionary and os.hp > 0 and not e.past_outer:
		batter_outer(e, os, os.max * BOSS_MENACE.outer if e.boss else dmg * 1.4)
		return
	var wl := _sys("Walls")
	if e.in_hole: dmg *= WALLSEG.inside
	elif wl and wl.segs.size(): wl.hit(sec_idx(atan2(e.z, e.x)), dmg, e)
	if e.swarm and Game.swarm: dmg *= Game.swarm.spare()
	B.gate = maxf(0.0, B.gate - dmg)
	if e.swarm: W.siege.swarm_lost += dmg / B.gate_max   # (Game.swarm, and the director leaves it out)
	B.hurt_by("castle", e, dmg)
	B.stats.leaks += 1 if e.boss else 0
	B.leak_flash = 1.0
	B.stats.batter = float(B.stats.get("batter", 0.0)) + dmg
	var a := atan2(e.z, e.x)
	var wr: float = wl.keep_r() + 0.3 if e.in_hole and wl else _wr - 1.0
	var hx := cos(a) * wr
	var hz := sin(a) * wr
	var hy := y + 0.8 + randf() * 0.6
	var woody := level <= 2
	var col := [0.36, 0.24, 0.14] if woody else [0.5, 0.48, 0.45]
	for i in mini(6, 2 + roundi(dmg)):
		_fxc(&"chunks", [hx, hy, hz, (randf() - 0.5) * 4 - cos(a) * 2, 2 + randf() * 3, (randf() - 0.5) * 4 - sin(a) * 2, 0.12 + randf() * 0.18, col, 1.2, 10])
	_fxc(&"alpha", [hx, hy, hz, cos(a) * 1.5, 0.6, sin(a) * 1.5, 0.9, 0.6, 1.8, [0.5, 0.42, 0.32] if woody else [0.6, 0.58, 0.55], 0.45, null, -0.2, 1.5, 0, randf() * 6, 0.4])
	if work("gate"):
		Enemies.damage(e, (8.0 + 2.2 * stage()) * work("gate"), "melee", src)
		_fxc(&"sparks", [hx, hy, hz, 4, 4, [3, 2.6, 2], 0.3, 0.06])
	if asc("iron"):
		Enemies.damage(e, (10.0 + 1.5 * stage()) * asc("iron"), "pierce", src)
		_fxc(&"sparks", [hx, hy, hz, 5, 5, [3.4, 3, 2.6], 0.3, 0.06])
	if shop("fangs") and e.alive:
		Enemies.damage(e, (7.0 + 1.1 * stage()) * shop("fangs") * (0.25 if e.boss else 1.0), "true", fang_src)
		_fxc(&"sparks", [hx, hy, hz, 6, 5, [4, 1.4, 0.8], 0.3, 0.06])
	hit_t = 0.4; last_hit_a = a
	hit_log.append({"t": _sim_t, "a": a})
	if hit_log.size() > 30: hit_log.pop_front()
	_sfx("gateBreak" if e.boss else "gateHit", {"x": hx, "z": hz, "size": "L" if dmg >= 4.0 else "M"})
	if e.boss or dmg >= 4.0: KsU.shake(minf(0.6 if e.boss else 0.35, 0.12 + dmg * 0.02), hx, hz)
	_emit("castleHit", e, dmg, a)
	if B.gate <= 0.0:
		var bn := _sys("Boons")
		if not (bn and bn.has_method("rise") and bn.rise()): B.defeat()

func under_attack() -> Array: return hit_log.filter(func(h): return _sim_t - float(h.t) < 3.0)

# ------------------------------------------------------------------------------------------------- relics, works, keep tree
func bot() -> bool:
	var B := _battle()
	if B and B.get("attract"): return true
	var bt := _sys("Bot")
	if bt and bt.get("on"): return true
	var ui := _sys("UI")
	return ui == null or not ui.has_method("choice") or DisplayServer.get_name() == "headless"

func relics_left(mi: int) -> int:
	var lt := _sys("Loot")
	if lt and lt.has_method("relics_left"): return lt.relics_left(mi)
	var n := 0
	for r in RELIC_DEFS:
		if int(r.realm) == mi and not P.relics.has(r.id): n += 1
	return n

func relics_behind(mi: int, w: int) -> int:
	var maps: Array = KsData.table("maps")
	var pool := int(RELIC_POOL[mi]) if mi < RELIC_POOL.size() else 5
	var W := int(maps[clampi(mi, 0, maps.size() - 1)].waves)
	return int(floor(mini(w, W) * pool / float(W))) - (pool - relics_left(mi))

func roll_relic() -> Variant:
	var lt := _sys("Loot")
	if lt and lt.has_method("roll_relic"): return lt.roll_relic()
	var mi := int(_b("map_idx", 0))
	var pool := RELIC_DEFS.filter(func(r): return int(r.realm) == mi and not P.relics.has(r.id))
	if pool.is_empty() and _b("free", false): pool = RELIC_DEFS.filter(func(r): return int(r.realm) <= mi and not P.relics.has(r.id))
	return pool[randi() % pool.size()].id if pool.size() else null

## Battle's wave-clear hook (V6.2 Battle.waveCleared, batch 7/9/17/37b): the walls are patched, a relic comes home if the realm's
## are overdue, and every ASC_EVERY waves the castle ascends (cards)
func on_wave_clear(B: Node) -> void:
	var wl := _sys("Walls")
	var bt := _sys("Bot")
	if wl and wl.has_method("wave_end"): wl.wave_end(B.get("attract") or (bt and bt.get("on")))
	if B.get("attract"): return
	B.relic_due = int(B.relic_due) + 1
	if B.relic_due >= castle_every(int(B.map_idx)):
		var lt := _sys("Loot")
		var lying: Variant = lt.relics[0] if lt and lt.get("relics") is Array and lt.relics.size() else null
		if lying and lt.has_method("take_relic"):
			lt.take_relic(lying); B.relic_due = 0; enshrine(str(lying.rel.id))
			var hd := _sys("Hud")
			if hd: hd.toast("Villagers carried a relic home", "good")
		elif B.free or relics_behind(int(B.map_idx), int(B.wave)) > 0:
			var id: Variant = roll_relic()
			if id: B.relic_due = 0; enshrine(str(id))
	B.asc_due = int(B.wave) % ASC_EVERY
	if B.asc_due == 0:
		if not B.free and int(B.wave) >= int(B.waves_total()):
			var o := asc_choices()
			if o.size(): ascend(o[0], true)
		else: offer_ascend()

func enshrine(relic_id: String, quiet := false) -> void:
	if _regrow != null: regrow()
	var p := P
	var rel: Variant = RELIC_BY.get(relic_id)
	var sx: float = float(info.get("shrine", [0, 0, 0])[0]) * _k
	var sz: float = float(info.get("shrine", [0, 0, 0])[2]) * _k
	var glow_c: Array = rel.get("glow", [2.0, 3.2, 4.0]) if rel is Dictionary else [2.0, 3.2, 4.0]
	_fxc(&"glow", [sx, y + 3, sz, 10, glow_c.map(func(v): return float(v) * 1.5), 0.6])
	for i in 70:
		var a := randf() * TAU
		_fxc(&"add", [sx + cos(a) * 0.5, y + 1 + randf() * 2, sz + sin(a) * 0.5, cos(a) * 3, 6 + randf() * 8, sin(a) * 3, 1.4, 0.4, 0.05, glow_c, 1, null, 2, 0.6])
	_fxc(&"ring", [0.0, y + 0.3, 0.0, 14, glow_c, 1.1])
	_sfx("enshrine", {"x": 0, "z": 0})
	var B := _battle()
	if rel == null or p.relics.has(relic_id):
		if B: B.gate = B.gate_max
		gain_upgrades(6, "blessing")
		_emit("blessing", {"id": "blessing", "name": "Kami Blessing"})
		return
	var old_max: float = B.gate_max if B else 0.0
	var old_tier := level
	var old_keep := keep_tier()
	p.relics.append(relic_id)
	if B and (sim_p == null or B.active): B.relic_due = 0
	gained.relics.append(relic_id)
	_persist()
	if not quiet and not bot() and work_choices().size():
		_regrow = {"old_max": old_max, "old_tier": old_tier, "old_keep": old_keep, "rel": rel}
		offer_works()
		if keep_tier() >= 1 and p.keep.get("tree") == null: offer_tree()
		return
	rebuild(false)
	apply_hp(old_max, 0.4)
	rebuild_perim()
	_emit("castleUp", stage(), rel, level != old_tier)
	_rise_dust(y)
	KsU.shake(0.5)
	_sfx("castleUp", {"x": 0, "z": 0, "level": level})
	var kt := keep_tier()
	if kt > old_keep: _emit("keepTier", kt)
	if quiet or bot():
		var w := work_choices()
		if w.size(): choose_work(w[0])
		if kt >= 1 and p.keep.get("tree") == null: offer_tree()
		return
	offer_works()
	if kt >= 1 and p.keep.get("tree") == null: offer_tree()

func apply_hp(old_max: float, heal_frac: float) -> void:
	var B := _battle()
	if not B: return
	var m := max_hp()
	B.gate_max = m
	var wl := _sys("Walls")
	if wl and wl.segs.size(): wl.refit()
	B.gate = clampf(B.gate + (m - old_max) + m * heal_frac, 1.0, m)

func work_choices() -> Array:
	var ids: Array = WORKS.keys().filter(func(k): return work(k) < int(WORKS[k].max))
	var pick: Array = []
	if work("cannon") == 0 and ids.has("cannon"): pick.append("cannon")
	if ids.has("walls") and work("walls") < 8: pick.append("walls")
	else:
		var per: Array = ["walls", "stakes"].filter(func(k): return ids.has(k))
		per.sort_custom(func(a, b): return work(a) < work(b))
		if per.size(): pick.append(per[0] if randf() < 0.7 else per[per.size() - 1])
	var rest: Array = ids.filter(func(k): return not pick.has(k))
	while pick.size() < 3 and rest.size(): pick.append(rest.pop_at(randi() % rest.size()))
	return pick

func work_tag(id: String) -> String:
	var n := work(id)
	if id == "walls": return "Section %d of 8" % (n + 1) if n < 8 else ["Stone walls · 60% stronger", "Iron-banded · stronger still", "Gold-capped · stronger still", "Gate towers · strongest"][mini(3, n - 8)]
	if id == "stakes": return "Section %d of 8 · cuts foes that cross it" % (n + 1) if n < 8 else ["Iron tips · +40% damage", "Double rows · +40% damage", "Barbed · +40% damage", "Ward-steel · +40% damage"][mini(3, n - 8)]
	return WORKS[id].tag

func offer_works() -> void:
	var opts := work_choices()
	if opts.is_empty():
		gain_upgrades(4, "works"); return
	if bot():
		choose_work(opts[0]); return
	var cards: Array = []
	for id in opts:
		var W: Dictionary = WORKS[id]
		var n := work(id)
		cards.append({"name": W.name + (" " + roman(n + 1) if n else ""), "ico": W.ico, "col": W.col, "tag": work_tag(id), "desc": W.desc})
	_sys("UI").choice("The castle grows", "Stage %d of %d · choose a castle work" % [stage(), STAGE_MAX], cards, func(i): choose_work(opts[i]); _sfx("confirm"); UI.tw.castle_done(), UI.tw.castle_first().merged({"pop": true}))
	_sys("UI").set("asking", "works")

func offer_tree() -> void:
	if bot():
		if P.keep.get("tree") == null: P.keep.tree = "gun"
		recalc(); view.rebuild_weapon(); return
	var ids := ["gun", "tesla", "throne"]
	var cards: Array = []
	for id in ids:
		var T: Dictionary = KEEP_TREES[id]
		cards.append({"name": T.name, "ico": T.ico, "col": T.col, "tag": T.sync})
	_sys("UI").choice("The keep awakens", "Choose the castle’s own weapon · man it from the top of the keep", cards, func(i): UI.tw.castle_done(); set_tree(ids[i]), UI.tw.castle_first().merged({"pop": true}))
	_sys("UI").set("asking", "tree")

## a game left with one of the castle's questions open asks it again, once nothing else is on the screen (Battle.restore)
func ask_again(what: String) -> void:
	if not what in ["cards", "works", "tree"]: return
	owed_ask = what
	_later.append([1.5, func():
		var ui := _sys("UI")
		if ui.choice_open or ui.mode != "none": ask_again(what); return
		owed_ask = ""
		if what == "cards": _sys("CastleCards").offer()
		elif what == "works": offer_works()
		else: offer_tree()])

func set_tree(id: String) -> void:
	if not KEEP_TREES.has(id): return
	P.keep.tree = id
	_persist()
	recalc(); view.rebuild_weapon()
	_emit("keepTree", id)
	var kp := _sys("Keep")
	if kp and kp.has_method("offer_picks") and _b("active", false) and not _b("attract", false): kp.offer_picks()

## V6.2 batch 5: switch the keep's build for a flat fee (KEEP_SWITCH x keep tier), free while the realm is still in prep.
## Pick any weapon (or the same one again: its tier cards are asked again from tier II up). Stages, relics, works and upgrades stay.
const KEEP_SWITCH := 100.0
func switch_free() -> bool:
	return bool(_b("active", false)) and not bool(_b("attract", false)) and str(_b("state", "")) == "prep"

func switch_cost() -> float:
	return 0.0 if switch_free() else KEEP_SWITCH * maxi(1, keep_tier())

## the Hud's "Switch build" button: false when the keep isn't a weapon yet or the gold is short
func offer_switch() -> bool:
	var T := keep_tier()
	var cur: Variant = P.keep.get("tree")
	if T < 1: return false
	if cur == null: offer_tree(); return true
	var cost := switch_cost()
	if float(Nb.v("Loot", "gold", 0.0)) + 1e-6 < cost: return false
	var ids: Array = ["gun", "tesla", "throne"].filter(func(id): return id != cur or T >= 2)
	if bot(): switch_build(ids[0]); return true
	var cards: Array = []
	for id in ids:
		var D: Dictionary = KEEP_TREES[id]
		cards.append({"name": D.name, "ico": D.ico, "col": D.col, "tag": "Same weapon · choose its tier cards again" if id == cur else D.sync})
	_sys("UI").choice("Switch the keep’s build", ("%s gold" % Kit.fmt(cost) if cost > 0 else "Free before wave 1") + " · the castle keeps every stage, relic and upgrade", cards, func(i): UI.tw.castle_done(); switch_build(ids[i]), UI.tw.castle_first())
	return true

func switch_build(id: String) -> bool:
	if not KEEP_TREES.has(id) or P.keep.get("tree") == null: return false
	var sc := switch_cost()
	if KsNet.not_his(): return false
	if sc > 0 and not Nb.do("Loot", "spend", [sc], false): _sfx("deny"); return false
	var K: Dictionary = P.keep
	if K.get("picks") is Dictionary: K.picks.erase(id)
	if id == K.tree:
		_persist()
		view.rebuild_weapon()
		var kp := _sys("Keep")
		if kp and kp.has_method("offer_picks") and _b("active", false) and not _b("attract", false): kp.offer_picks()
	else: set_tree(id)
	_emit("keepSwitch", id)
	return true

func choose_work(id: String) -> bool:
	if not WORKS.has(id) or work(id) >= int(WORKS[id].max): return false
	var B := _battle()
	var old_max: float = B.gate_max if B else 0.0
	P.works[id] = work(id) + 1
	_persist()
	if id == "gate": apply_hp(old_max, 0.0)
	if id == "hall": KsU.call_sys("Villagers", &"grant", [2])
	if id == "forge": KsU.call_sys("Captain", &"refresh_stats")
	if _regrow != null:
		_regrow.perim = id == "walls" or id == "stakes"
		regrow(); _emit("castleWork", id); return true
	rebuild(true)
	if id == "walls" or id == "stakes": rebuild_perim()
	_emit("castleWork", id)
	return true

## the deferred half of enshrine (one rebuild for the relic's stage + the work picked)
## the dust of a castle rising (V6.2 enshrine / regrow)
func _rise_dust(y0: float) -> void:
	for i in 40:
		var a := randf() * TAU
		var r := 6 + randf() * 4 * _S
		_fxc(&"alpha", [cos(a) * r, y0 + 0.4, sin(a) * r, cos(a) * 3, 1 + randf() * 2, sin(a) * 3, 2.2, 1.4, 4.2, [0.62, 0.58, 0.52], 0.5, null, -0.2, 1.2, 0, randf() * 6, 0.4])

func regrow() -> void:
	var G: Variant = _regrow
	if G == null: return
	_regrow = null
	var wr0 := _wr
	rebuild(false)
	apply_hp(G.old_max, 0.4)
	if G.get("perim") or level != G.old_tier or _wr != wr0: rebuild_perim()
	_emit("castleUp", stage(), G.rel, level != G.old_tier)
	_rise_dust(y)
	KsU.shake(0.5)
	_sfx("castleUp", {"x": 0, "z": 0, "level": level})
	if keep_tier() > G.old_keep: _emit("keepTier", keep_tier())

# ------------------------------------------------------------------------------------------------- ascension
func asc_choices() -> Array:
	var ids: Array = ASC.keys().filter(func(k): return asc(k) < int(ASC[k].max) and asc_open(k))
	var w: Array = ids.map(func(k): return [k, randf() * (1.4 - float(asc(k)) / float(ASC[k].max)) * (0.45 if k.begins_with("gun") else 1.0)])
	w.sort_custom(func(a, b): return a[1] > b[1])
	return w.slice(0, 3).map(func(q): return q[0])

func offer_ascend() -> void:
	var cc := _sys("CastleCards")
	if cc and cc.has_method("offer"):
		if bot():
			var c: Array = cc.deal(3)
			if c.size(): cc.take(c[randi() % c.size()], true)
		else: cc.offer()
		return
	var o := asc_choices()
	if o.size(): ascend(o[randi() % o.size()] if bot() else o[0], bot())

func ascend(id: String, quiet := false, n := 1) -> bool:
	if not ASC.has(id) or asc(id) >= int(ASC[id].max): return false
	return asc_raise({id: n}, quiet)

func asc_raise(M: Dictionary, quiet := false) -> bool:
	var p := P
	var ids: Array = M.keys().filter(func(k): return ASC.has(k) and asc(k) < int(ASC[k].max))
	if ids.is_empty(): return false
	if not (p.get("asc") is Dictionary): p.asc = {}
	var pop: String = ids[0]
	var n0 := _asc_n(pop)
	for k in ids: p.asc[k] = mini(int(ASC[k].max), asc(k) + int(M[k]))
	var B := _battle()
	var old_max: float = B.gate_max if B else 0.0
	recalc()
	if B and B.active: apply_hp(old_max, 0.15)
	sync_asc()
	_persist()
	if not quiet:
		_asc_pop_fx(pop, n0)
		var A: Dictionary = ASC[ids[0]]
		var title := "%s %s" % [A.name, roman(asc(ids[0]))] if M.size() == 1 else str(A.name)
		if M.has("gunR") and M.has("gunF"): title = "Master Gunners"
		asc_show(title, str(A.tip).split(". ")[0], str(A.col), asc(ids[0]))
	for k in ids: _emit("castleAscend", k)
	return true

## how many parts of one ascension type stand (V6.2 syncAsc's n)
func _asc_n(type: String) -> int:
	if type == "fire": return mini(16, asc(type) * 4)
	if type == "gun": return gun_n(asc("gun"))
	return asc(type)

## V6.2 ascUpdate's pop end: the new parts flash once they have risen (0.9 s)
func _asc_pop_fx(type: String, n0: int) -> void:
	var n1 := _asc_n(type)
	if n1 <= n0 and not type in ["ward", "gold", "iron"]: return
	var i0 := 0 if type == "fire" and asc("fire") > 4 else n0
	var lc := KsU.lin(str(ASC[type].get("col", "#ffd27a")))
	var col := [lc.x * 3, lc.y * 3, lc.z * 3]
	_later.append([0.9, func():
		var y0 := y
		if type in ["ward", "gold", "iron"]: _fxc(&"ring", [0.0, y0 + 0.5, 0.0, outer_r() + WARD_OUT, col, 0.8, 2])
		else:
			for i in range(i0, n1):
				var S: Dictionary = asc_slot(type, i)
				var sy: float = float(S.y) + y0 + 1
				_fxc(&"sparks", [S.x, sy, S.z, 14, 6, col, 0.6, 0.1]); _fxc(&"glow", [S.x, sy, S.z, 3, col, 0.5])])

## V6.2 ascShow (batch 53): flares climb from the wall and burst over the keep, light, shake, a breath of slow motion, the fanfare
func asc_show(title: String, tip: String, col: String, lv: int) -> void:
	var R0 := 8.4 * _S
	var y1 := y + (wall_h if wall_h else 3.0)
	var rar: String = str(_rar) if _rar != null else "rare"
	var big := rar == "legendary" or rar == "elite"
	var N := 9 if big else 7 if rar == "epic" else 5
	var lc := KsU.lin(col)
	var c3 := [lc.x * 4, lc.y * 4, lc.z * 4]
	var gold := [5, 3.6, 1.2]
	for i in N:
		var a := float(i) / N * TAU + randf() * 0.4
		var x0 := cos(a) * R0 * 0.9
		var z0 := sin(a) * R0 * 0.9
		var d := 0.12 * i
		var hgt := 14 + randf() * 8 + (6 if big else 0)
		_later.append([d, func():
			for j in 6: _fxc(&"add", [x0, y1 + 1, z0, -x0 * 0.12 + (randf() - 0.5) * 1.2, hgt * 1.1 + j * 0.6, -z0 * 0.12 + (randf() - 0.5) * 1.2, 0.75, 0.42, 0.1, gold if j % 2 else c3, 1, null, 9, 0.5])])
		_later.append([d + 0.72, func():
			var bx := x0 * 0.4
			var by := y1 + hgt * 0.9
			var bz := z0 * 0.4
			_fxc(&"sparks", [bx, by, bz, 40 if big else 26, 12 if big else 9, gold if i % 2 else c3, 1.1, 0.16, -0.25]); _fxc(&"light", [bx, by, bz, 26, gold if i % 2 else c3, 0.35, 1])
			if i % 3 == 0: _sfx("boom", {"x": bx, "z": bz, "size": "M"})])
	_fxc(&"light", [0.0, y1 + 6, 0.0, 40, c3, 0.6, 1.4])
	_fxc(&"sparks", [0.0, y1 + 2, 0.0, 50, 7, gold, 0.9, 0.12, 0.6])
	KsU.shake(0.8 if big else 0.55)
	var B := _battle()
	if B and B.active and not B.attract: KsU.call_sys("Game", &"slow_mo", [0.9 if big else 0.5, 0.35 if big else 0.5, true])
	_sfx("ascend", {"level": lv})
	if big: _later.append([0.25, func(): _sfx("godMode", {})])
	_hud(&"banner", [title, "The castle ascends", tip, "asc"])

## V6.2 statSnap (batch 53): the castle in numbers, before a card
func stat_snap() -> Dictionary:
	var B := _battle()
	var o := {"hp": B.gate_max if B and B.active else max_hp(), "gold": float(Nb.v("Loot", "gold", 0)), "guns": asc("gun") * 2, "sec": sec_max() if sec.size() else 0.0, "enh": 0, "boons": 0}
	for k in CBUFF: o["m_" + k] = mul(k)
	var T := _sys("Towers")
	if T and T.get("list") is Array:
		for t in T.list: o.enh += int(KsU.f(t, &"enh"))
	for k in P.get("boon", {}): o.boons += int(P.boon[k])
	return o

## what lies between two stat_snaps, as rows [icon, colour, text]
func stat_rows(s0: Dictionary, s1: Dictionary) -> Array:
	var L: Array = []
	if s1.hp > s0.hp + 0.5: L.append(["w_gate", "#ff9a7a", "Castle health [b]%s[/b] → [b]%s[/b]" % [Kit.fmt(roundf(s0.hp)), Kit.fmt(roundf(s1.hp))]])
	if s1.sec > s0.sec + 0.5: L.append(["w_walls", "#d9c08a", "Outer walls [b]%s[/b] → [b]%s[/b]" % [Kit.fmt(roundf(s0.sec)), Kit.fmt(roundf(s1.sec))]])
	if s1.guns > s0.guns: L.append(["w_cannon", "#ffb35a", "Wall cannons [b]%d[/b] → [b]%d[/b]" % [s0.guns, s1.guns]])
	for k in CBUFF:
		if k != "hp" and float(s1["m_" + k]) > float(s0.get("m_" + k, 0.0)) + 1e-4:
			L.append([CBUFF[k].ico, CBUFF[k].col, "%s %s" % [CBUFF[k].name, pct_step(float(s0["m_" + k]), float(s1["m_" + k]))]])
	if s1.gold > s0.gold + 0.5: L.append(["w_treasury", "#ffd24a", "[b]+%s[/b] gold" % Kit.fmt(roundf(s1.gold - s0.gold))])
	if s1.enh > s0.enh: L.append(["m_up", "#ff9a5a", "[b]%d[/b] tower upgrade%s, free" % [s1.enh - s0.enh, "s" if s1.enh - s0.enh > 1 else ""]])
	return L
## a bonus before and after, in the castle panel's own percents, so a card that says 3% adds 3 ("+34% → +37%")
static func pct_step(a: float, b: float) -> String:
	var p := (a - 1.0) * 100.0; var q := (b - 1.0) * 100.0
	var f := func(v: float) -> String: return "+%d%%" % roundi(v) if roundi(p) != roundi(q) else "+%.1f%%" % v
	return "[b]%s[/b]" % f.call(q) if p < 0.05 else "[b]%s[/b] → [b]%s[/b]" % [f.call(p), f.call(q)]

## V6.2 statShow: what a card changed, in numbers (a panel in the HUD for 5 s), so even a small card is felt
func stat_show(s0: Variant, c: Variant = null) -> void:
	var hud := _sys("Hud")
	if not (s0 is Dictionary) or not hud or not hud.get("built") or DisplayServer.get_name() == "headless": return
	var L := stat_rows(s0, stat_snap())
	if L.is_empty() and c is Dictionary and c.get("tag"): L.append([c.get("ico", "m_up"), c.get("col", "#ffd27a"), str(c.tag)])
	if L.is_empty(): return
	var rc := Color(str(KsData.table("card_rar").get(c.get("rar", ""), {}).get("col", "#ffd27a"))) if c is Dictionary else Color("#ffd27a")
	if _fx_el and is_instance_valid(_fx_el): _fx_el.queue_free()
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.03, 0.93); sb.border_color = rc; sb.set_border_width_all(2); sb.set_corner_radius_all(12)
	sb.content_margin_left = 18; sb.content_margin_right = 18; sb.content_margin_top = 12; sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.55); sb.shadow_size = 14
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := Kit.label((str(c.name) if c is Dictionary and c.get("name") else "The castle grows").to_upper(), 17, rc, Kit.serif_b)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	var rows: Array = []
	for q in L.slice(0, 4):
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 9)
		r.add_child(Kit.icon(str(q[0]), Color(str(q[1])), 24))
		var t := Kit.rich(str(q[2]), 15, Color("#f4ead8"))
		t.custom_minimum_size.x = 260
		r.add_child(t)
		r.modulate.a = 0.0
		v.add_child(r); rows.append(r)
	var host: Node = hud.get("root") if hud.get("root") else hud
	host.add_child(p)
	p.custom_minimum_size.x = 280
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.36; p.anchor_bottom = 0.36
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.scale = Vector2(0.8, 0.8); p.modulate.a = 0.0
	_fx_el = p
	var tw := p.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(p, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(p, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in rows.size(): tw.parallel().tween_property(rows[i], "modulate:a", 1.0, 0.4).set_delay(0.25 + 0.2 * i)
	tw.tween_interval(5.2 - 0.55)
	tw.tween_property(p, "modulate:a", 0.0, 0.45)
	tw.parallel().tween_property(p, "position:y", p.position.y - 14, 0.45)
	tw.tween_callback(p.queue_free)

func take_boon(id: String, _quiet := false) -> bool:
	var D: Variant = KsData.table("boon").get(id)
	if D == null or boon(id) >= int(D.get("max", 1)): return false
	if not (P.get("boon") is Dictionary): P.boon = {}
	var B := _battle()
	var old_max: float = B.gate_max if B else 0.0
	P.boon[id] = boon(id) + 1
	recalc()
	if B and B.active: apply_hp(old_max, 0.0)
	if id in ["edge", "e_blade"]: KsU.call_sys("Captain", &"refresh_stats")
	_persist()
	if not _quiet:
		var l := boon(id)
		asc_show("%s %s" % [D.name, roman(l)] if int(D.get("max", 1)) > 1 else str(D.name), str(D.get("tip", "")).split(". ")[0], str(D.get("col", "#ffd27a")), 6)
	var bn := _sys("Boons")
	if bn and bn.get("t") is Dictionary and bn.t.has(id): bn.t[id] = 3.0   # it shows itself soon
	_emit("castleBoon", id)
	return true

# ------------------------------------------------------------------------------------------------- the workshop (batch 16/37b)
func shop(k: String) -> int: return int(P.get("shop", {}).get(k, 0))
func shop_total() -> int:
	var n := 0
	for k in P.get("shop", {}): n += int(P.shop[k])
	return n
func shop_eff(k: String, lv: int) -> float:
	var D: Variant = SHOP.get(k)
	if D == null: return 0.0
	return float(lv) if lv <= int(D.max) or D.get("tail") == null else float(D.max) + (lv - float(D.max)) * float(D.tail)
func shop_steps(p: Dictionary, track: String) -> float:
	var n := 0.0
	for k in p.get("shop", {}):
		var D: Variant = SHOP.get(k)
		if D and D.get("track") == track: n += shop_eff(k, int(p.shop[k])) * float(D.pct) / float(CBUFF[track].per)
	return n
static func soft_up(lv: float, tp: float, n: float) -> float: return tp * (1.0 - exp(-lv / n))
func shop_fx(k: String, lv: int) -> float:
	match k:
		"masons": return 0.012 * lv if lv <= 20 else 0.24 + soft_up(lv - 20, 0.16, 25)
		"lookout": return 0.015 * lv if lv <= 15 else 0.225 + soft_up(lv - 15, 0.3, 30)
		"gatearm": return soft_up(lv, 0.45, 30)
		"quarter": return soft_up(lv, 0.5, 28)
		"veteran": return 0.05 * shop_eff("veteran", lv)
		"drillD": return 0.05 * shop_eff("drills", lv)
		"drillH": return 0.06 * shop_eff("drills", lv)
		"masonHp": return 0.08 * lv
		"masonCut": return soft_up(lv, 0.6, 25)
		"masonMend": return 0.1 * lv
		"purse": return 60.0 * lv
	return 0.0
static func nice_num(n: float) -> float:
	n = roundf(n)
	if n < 20: return n
	if n < 100: return roundf(n / 5.0) * 5.0
	var m := pow(10.0, floor(log(n) / log(10.0)) - 1.0)
	return roundf(n / m) * m
func shop_cost(k: String) -> float:
	if k == "posts": return post_cost()
	return nice_num(float(SHOP[k].get("base", 50)) * (1.0 + 0.4 * shop(k)) * pow(1.085, shop(k)))
func shop_val(k: String) -> float:
	var lv := shop(k)
	if k == "masons" or k == "lookout": return shop_fx(k, lv)
	return lv * float(SHOP[k].val) if SHOP.has(k) and SHOP[k].get("val") else 0.0
func shop_auto() -> float:
	var n := 0
	for k in SHOP:
		if SHOP[k].get("auto"): n += shop(k)
	return 1.0 + SHOP_AUTO * n if n <= 90 else 5.5 + soft_up(n - 90, 1.5, 60)
func shop_open(k: String) -> bool:
	if k in ["posts", "offering", "racks"] or shop(k) > 0: return true
	if P.get("seen", {}).get(k): return true
	var pv: Variant = SHOP_PREV.get(k)
	return pv == null or shop(pv) >= 3
func gate_arm_k() -> float: return (1.0 - shop_fx("gatearm", shop("gatearm"))) * pow(0.9, boon("e_mountain"))
func quarter_k() -> float: return 1.0 - shop_fx("quarter", shop("quarter"))
var _vet := 1.0; var _vet_lv := -1
func vet_k() -> float:   # (every blow of every tower asks)
	var lv := shop("veteran")
	if lv != _vet_lv: _vet_lv = lv; _vet = 1.0 + shop_fx("veteran", lv)
	return _vet
func drill_hp_k() -> float: return 1.0 + shop_fx("drillH", shop("drills"))
func purse() -> float: return shop_fx("purse", shop("purse"))
func posts_n() -> int: return clampi(int(P.get("posts", 0)), 0, POSTS_MAX)
func post_cost() -> float:
	var n := posts_n()
	return nice_num(20000.0 + 5000.0 * n if n < 10 else (20000.0 + 5000.0 * 10) * pow(1.4, n - 10))

func _refit_towers(troops: bool) -> void:
	var tw := _sys("Towers"); if tw == null: return
	for t in tw.list:
		if not t.form: continue
		t.compute_stats()
		if troops and t.branch == "A": KsU.call_sys("Units", &"sync_tower", [t, true])

func buy_shop(k: String, free := false) -> bool:
	if not SHOP.has(k) or k == "offering" or k == "posts": return false   # offering / posts: with the field half of Loot + World posts
	var D: Dictionary = SHOP[k]
	var lv := shop(k)
	if D.get("cap") and lv >= int(D.cap): return false
	var c := shop_cost(k)
	var lt := _sys("Loot")
	if not free and KsNet.not_his(): return false
	if not free and not (lt and lt.spend(c)):
		_sfx("deny"); return false
	if not (P.get("shop") is Dictionary): P.shop = {}
	var B := _battle()
	var old_max: float = B.gate_max if B else 0.0
	P.shop[k] = lv + 1
	recalc()
	if B and B.active: apply_hp(old_max, 0.0)
	if D.get("track") == "ward":
		for s in sec:
			var f: float = s.hp / s.max if s.max else 1.0
			s.max = sec_max()
			if s.on: s.hp = s.max * f
	if D.get("track") == "blade": KsU.call_sys("Captain", &"refresh_stats")
	if D.get("track") == "towers" or k in ["lookout", "drills"]: _refit_towers(k == "drills")   # the towers that stand gain it at once
	if k == "masonry": KsU.call_sys("Walls", &"refit")
	_persist()
	_sync_banners()
	if view and view.group:
		var R0 := _wr
		var a := randf() * TAU
		var yy := y + wall_h + 1
		var lc := KsU.lin(str(D.get("col", "#ffd27a")))
		_fxc(&"ring", [0.0, y + 0.3, 0.0, R0 + 1.5, [lc.x, lc.y, lc.z], 0.45])
		_fxc(&"sparks", [cos(a) * R0, yy, sin(a) * R0, 14, 6, [4, 3, 1.4], 0.5, 0.08]); _fxc(&"glow", [cos(a) * R0, yy, sin(a) * R0, 3, [3, 2.4, 1], 0.4])
	_sfx("enhance")
	_emit("castleShop", k, lv + 1)
	return true

# ------------------------------------------------------------------------------------------------- castle upgrades (every wave)
func gain_upgrades(n: int, why: String) -> void:
	if n <= 0: return
	var p := P
	var got := {}
	var dormant := {"cannon": work("cannon") == 0, "spikes": work("stakes") == 0, "ward": work("walls") == 0, "keep": keep_tier() == 0, "charge": keep_tier() == 0}
	var ws: Array = []
	var tot := 0.0
	for k in CBUFF_W:
		var cap: Variant = CBUFF[k].get("cap")
		var w: float = CBUFF_W[k] * (0.35 if dormant.get(k, false) else 1.0) * (0.0 if cap and bonus(k) >= float(cap) else 1.0)
		ws.append([k, w]); tot += w
	for i in n:
		var r := randf() * tot
		var k: String = ws[0][0]
		for q in ws:
			r -= q[1]
			if r <= 0.0:
				k = q[0]; break
		p.buffs[k] = int(p.buffs.get(k, 0)) + 1; got[k] = int(got.get(k, 0)) + 1
	p.rlv = float(p.get("rlv", 0)) + n
	gained.ups += n
	var B := _battle()
	var old_max: float = B.gate_max if B else 0.0
	recalc()
	if B and B.active: apply_hp(old_max, 0.0)
	if got.has("ward"):
		for s in sec:
			var f: float = s.hp / s.max if s.max else 1.0
			s.max = sec_max()
			if s.on: s.hp = s.max * f
	if got.has("blade"): KsU.call_sys("Captain", &"refresh_stats")
	_persist()
	_sync_banners()
	_emit("castleUps", got, n, why)

# ------------------------------------------------------------------------------------------------- per frame
## In battle, Game.step_sim calls update() at the simulation rate (SIM_SYS; it sets Battle.manual); a Battle stepping itself
## (no Game) gets the castle stepped here at the physics rate; out of battle only the model animates
func _physics_process(dt: float) -> void:
	var B := _battle()
	if B and B.active and not B.manual: update(dt)

func _process(dt: float) -> void:
	var B := _battle()
	if B and B.active: return
	_sim_t += dt
	view.update(dt)
	ambient_fx(dt)

func _later_tick(dt: float) -> void:
	var i := 0
	while i < _later.size():
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var f: Callable = _later[i][1]; _later.remove_at(i); f.call()
		else: i += 1

var _aside := {}   # instance id -> what stands aside just now
## what stands on the wall (sky engines, wall turrets) never hides the captain: whatever lies between the eye and him leaves only its shadow
func _clear_view() -> void:
	var Cp := _sys("Captain"); var sky := _sys("SkyMissiles")
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var on: bool = cam != null and Cp != null and Cp.get("ctl") == true and not Cp.get("mode") in ["tower", "keep", "leap"] and not Cam.menu_shown()
	if not on and _aside.is_empty(): return
	var tall: Array = []
	if sky: tall = sky.racks + sky.parts.map(func(P): return P.g)
	if view and view.get("asc") and is_instance_valid(view.asc): tall += view.asc.get_children().filter(func(n): return n.has_meta("tall"))
	var h := Vector2(float(Cp.x), float(Cp.z)) if on else Vector2.ZERO
	var e := Vector2(cam.global_position.x, cam.global_position.z) if on else Vector2.ZERO
	var now := {}
	for n in tall:
		if not is_instance_valid(n): continue
		var p := Vector2(n.global_position.x, n.global_position.z)
		var was: bool = _aside.has(n.get_instance_id())
		var hides: bool = on and (p - h).dot(e - h) > 0.0 and Geometry2D.get_closest_point_to_segment(p, h, e).distance_to(p) < (2.0 if was else 1.6) * maxf(_k, 0.8)
		if hides: now[n.get_instance_id()] = n
		if hides == was: continue
		for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			if hides:
				m.set_meta("cast0", m.cast_shadow)
				# a part that throws no shadow is simply gone
				if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: m.set_meta("hid", m.visible); m.visible = false
				else: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			elif m.has_meta("cast0"):
				m.cast_shadow = m.get_meta("cast0"); m.visible = m.visible or m.get_meta("hid", false); m.set_meta("hid", false)
	_aside = now

func update(dt: float) -> void:
	_sim_t += dt
	view.update(dt)
	_clear_view()
	var wl := _sys("Walls")
	if wl and wl.has_method("update"): wl.update(dt)
	for s in sec:
		if s.rise_t < 1.0: s.rise_t = minf(1.0, s.rise_t + dt / 1.2)
	ambient_fx(dt)
	var B := _battle()
	if not B or not B.active or B.state == "victory" or B.state == "defeat":
		if royal_mark: royal_mark.visible = false
		return
	if not (B.get("map") is Dictionary) or B.map.is_empty(): return
	_later_tick(dt)
	# the War Call / King's Throne order runs out (V6.2 Castle.update ticks Units.royal) and its banner stands where it was called
	var U := _sys("Units")
	var ro: Variant = U.get("royal") if U else null
	if ro is Dictionary:
		ro.t = float(ro.t) - dt
		if ro.get("follow"):
			var cp := _sys("Captain")
			if cp: ro.x = float(cp.get("x")); ro.z = float(cp.get("z"))
		if ro.t <= 0.0: U.set("royal", null)
	if royal_mark == null and (ro is Dictionary):
		royal_mark = RoyalMark.new()
		var host := view.get_parent() if view and view.get_parent() is Node3D else self
		host.add_child(royal_mark)
	if royal_mark: royal_mark.update(_sim_t, true)
	if hit_t > 0.0: hit_t -= dt
	var st := stage()
	var y0 := y
	var S := _S
	var E: Node = Enemies
	var C: Node = KsU.combat()
	# the works cannons
	for i in cannons.size():
		var c: Dictionary = cannons[i]
		cannon_t[i] = float(cannon_t[i]) - dt
		var t: Foe = E.find(c.x, c.z, maxf(4.0, minf(26.0 * S + 2.0, outer_r() + CASTLE_REACH - KsU.hyp(c.x, c.z))), "strong", {"detect": true, "ground": true, "min_r": 3.0})
		if t: c.yaw = KsU.ang_lerp(c.yaw, atan2(t.x - c.x, t.z - c.z), minf(1.0, dt * 4.0))
		if cannon_t[i] <= 0.0 and t:
			cannon_t[i] = 3.2
			var yaw: float = c.yaw
			var mx: float = c.x + sin(yaw) * 2.15 * _k
			var mz: float = c.z + cos(yaw) * 2.15 * _k
			var my: float = y0 + c.y + 0.9 * _k
			var a: Vector3 = C.lead(t, mx, my, mz, 20.0)
			var dmg := (110.0 + 5.0 * st) * mul("cannon")
			for q in mini(1, flag_n("twinCannon")) + 1:
				var ox := (randf() - 0.5) * 3.0 if q else 0.0
				var oz := (randf() - 0.5) * 3.0 if q else 0.0
				C.fire({"kind": "bigshell", "x": mx, "y": my, "z": mz, "tx": a.x + ox, "ty": ground_y(a.x + ox, a.z + oz), "tz": a.z + oz, "speed": 18.0 if q else 22.0, "arc": 1.1, "shell": true, "dmg": dmg, "dtype": "blast", "src": src, "splash": 3.2, "st": {}, "ground": true})
			_fxc(&"muzzle", [mx, my, mz, sin(yaw), 0.3, cos(yaw), 2.6])
			_sfx("cannonBig", {"x": mx, "z": mz})
	# wall guards (every stage) and arrow loops
	arrow_t -= dt
	if arrow_t <= 0.0:
		var loops := work("archers")
		arrow_t = 1.0 / ((1.0 + 0.03 * st + 1.2 * loops) * mul("volley"))
		var reach := (_wr - R_WALL) + (3.4 if work("walls") else 0.0)
		var cap := outer_r() + CASTLE_REACH
		var t: Foe = E.find(0, 0, minf(cap, 18.0 + reach + loops), "close", {"detect": true}) if loops else E.find(0, 0, minf(cap, 12.5 + reach), "first", {"detect": true})
		if t:
			for q in 1 + (flag_n("loops2") if loops else 0):
				var a := atan2(t.z, t.x) + (randf() - 0.5) * 0.4
				C.fire({"kind": "arrow", "x": cos(a) * (_wr - 1.4), "y": y0 + wall_h + 0.6, "z": sin(a) * (_wr - 1.4), "target": t, "speed": 38.0, "homing": 5.0, "dmg": ((12.0 if loops else 8.0) + 0.9 * st) * mul("arrows"), "dtype": "pierce", "src": src, "range": 30.0, "life": 1.4})
			if randf() < 0.3: _sfx("bow", {"x": cos(atan2(t.z, t.x)) * _wr, "z": sin(atan2(t.z, t.x)) * _wr})
	# the spike ring (outside the outer wall)
	if work("stakes"):
		spike_t -= dt
		if spike_t <= 0.0:
			spike_t = 0.2
			var g := maxi(0, work("stakes") - 8)
			var dps := (6.0 + 3.2 * st) * (1.0 + 0.4 * g) * mul("spikes") * (1.5 if flag_n("spikeSlow") else 1.15)
			var r0 := outer_r() - 0.3
			var r1 := outer_r() + 3.2
			for e: Foe in E.in_radius(0, 0, r1):
				if e.kite or not e.alive: continue
				if KsU.hyp(e.x, e.z) < r0 or not spike_on[sec_idx(atan2(e.z, e.x))]: continue
				E.damage(e, dps * 0.2, "pierce", src)
				if randf() < 0.15: _fxc(&"sparks", [e.x, e.y + 0.3, e.z, 2, 2, [1.6, 0.4, 0.3], 0.3, 0.05])
	# the mending shrine
	if work("shrine"):
		var k := work("shrine")
		B.gate = minf(B.gate_max, B.gate + B.gate_max * 0.0022 * k * mul("mend") * dt)
		regen_t -= dt
		if regen_t <= 0.0:
			regen_t = 1.0
			var tk := 0.015 * k * mul("mend") * (2.0 if flag_n("mendTower") else 1.0)
			var T := _sys("Towers")
			if T and T.get("list") is Array:
				for tw in T.list:
					if KsU.g(tw, &"form") and KsU.f(tw, &"dur") < KsU.f(tw, &"dur_max") and KsU.hyp(KsU.f(tw, &"x"), KsU.f(tw, &"z")) < 24.0 * S + 4.0 and tw.has_method("repair"):
						tw.repair(KsU.f(tw, &"dur_max") * tk)
	# the thunder spire zaps on its own from tier III
	var kp := _sys("Keep")
	if P.keep.get("tree") == "tesla" and kp and kp.has_method("has") and kp.has(3) and not kp.active:
		zap_t -= dt
		if zap_t <= 0.0:
			zap_t = 2.5; kp.auto_zap()
	if forge_pos is Array and randf() < dt * 6:
		var fp: Array = forge_pos
		_fxc(&"smoke", [fp[0], y0 + fp[1], fp[2], 1, 0.8, [0.25, 0.24, 0.24], 0.4, 2, 1.6])
		if randf() < 0.4: _fxc(&"sparks", [fp[0], y0 + fp[1], fp[2], 2, 2, [4, 2, 0.6], 0.6, 0.06, 1])
	asc_update(dt)

## V6.2 Castle.update's life before the battle check: dust while the castle rises, steam from the vents, light from the pillars,
## and ascUpdate's ambient flames on the braziers, the ward's shimmer, sparks on the thunder rods
func ambient_fx(dt: float) -> void:
	var y0 := y
	if view and view.rise_t < 1.0 and randf() < dt * 30:
		var a := randf() * TAU
		var r := randf() * 9 * _S
		_fxc(&"alpha", [cos(a) * r, y0 + 0.5, sin(a) * r, 0, 1.5, 0, 1.4, 1, 3, [0.62, 0.58, 0.52], 0.4, null, -0.2, 1, 0, randf() * 6, 0.4])
	if vents.size() and randf() < dt * 4:
		var p: Array = vents[randi() % vents.size()]
		_fxc(&"smoke", [p[0], y0 + p[1], p[2], 1, 0.9, [0.85, 0.85, 0.85], 0.35, 1.8, 2.2])
	if pillars.size() and randf() < dt * 6:
		var p: Array = pillars[randi() % pillars.size()]
		_fxc(&"add", [p[0] + (randf() - 0.5), y0 + p[1], p[2] + (randf() - 0.5), 0, 6 + randf() * 4, 0, 1.4, 0.5, 0.05, [3.2, 2.6, 1.2], 0.8, null, 0, 0.6])
	var k := _k
	if asc_fires.size() and randf() < dt * asc_fires.size() * 1.5:
		var f: Dictionary = asc_fires[randi() % asc_fires.size()]
		if asc_live(f): _fxc(&"fire", [f.x * 0.985, f.wy + 1.2 * k, f.z * 0.985, 1, 0.45 * k, 0.5])
	var wl := asc("ward")
	if wl:
		var rw := outer_r() + WARD_OUT
		if randf() < dt * (6 + wl * 3):
			var a := randf() * TAU
			var x := cos(a) * rw
			var z := sin(a) * rw
			_fxc(&"add", [x, ground_y(x, z) + 0.2, z, 0, 1.5 + wl * 0.3, 0, 1.6, 0.18 + wl * 0.02, 0.03, [1.2, 3.6, 3.0], 0.8])
		if wl >= 6 and randf() < dt * 2: _fxc(&"add", [(randf() - 0.5) * 3, y0 + (top if top else 8.0) + 2, (randf() - 0.5) * 3, 0, 3, 0, 1.4, 0.4, 0.06, [1.6, 4, 3.4], 0.7])
	if asc_rods.size() and randf() < dt * 2:
		var r: Dictionary = asc_rods[randi() % asc_rods.size()]
		if asc_live(r): _fxc(&"crackle", [cos(r.a) * (r.R - 0.2), r.wy + 4.45 * k, sin(r.a) * (r.R - 0.2), [1.6, 2.6, 4], 3, 0.6, 0.1])

func asc_update(dt: float) -> void:
	var B := _battle()
	var st := stage()
	var k := _k
	var E: Node = Enemies
	var C: Node = KsU.combat()
	var bn := _sys("Boons")
	if bn and bn.has_method("update"): bn.update(dt)
	var skm := _sys("SkyMissiles")
	if skm and skm.has_method("update"): skm.update(dt)
	var R0 := 8.4 * _S
	var now := _sim_t
	# the battery: every gun that faces a foe in reach takes its turn (batch 37/39)
	if asc_guns.size():
		var L := gun_l()
		var long := L >= GUN_LONG
		var reach := outer_r() + CASTLE_REACH * (2.2 if long else 1.0) * 1.5 * (1.0 + 0.15 * asc("gunR"))
		var rate := minf(40.0, (L * 4.0 / 3.0) * 1.9 * (1.0 + 0.12 * asc("gunF")))
		bat.scan_t -= dt
		if bat.scan_t <= 0.0:
			bat.scan_t = 0.25
			bat.tg = E.nearest_n(0, 0, reach, 28, null, true).filter(func(e): return KsU.hyp(e.x, e.z) > R0 + 1.0)
		if bat.tg.size(): bat.acc = minf(bat.acc + dt * rate, 8.0)
		else: bat.acc = 0.0
		var mo := 2.9 if long else 1.65
		var shot := 0
		var tries := 0
		# where every gun of it stands and looks, once a step: a shot asks up to 24 times round the whole battery
		var guns: Array = []; var pose := PackedVector4Array(); var gone := PackedFloat32Array()
		if bat.acc >= 1.0:
			for g in asc_guns:
				if g.row == 2 or not asc_live(g): continue
				var ca := cos(g.a); var sa := sin(g.a); var gr: float = g.R + mo * k
				guns.append(g); pose.append(Vector4(ca * gr, sa * gr, ca, sa)); gone.append(minf(2.0, now - float(g.get("last_t", -9.0))))
		var cone := float(WALL_GUN.cone)
		while bat.acc >= 1.0 and shot < 8 and tries < 24:
			tries += 1
			var t: Foe = bat.tg[randi() % bat.tg.size()]
			if not t or not t.alive: continue
			var best: Variant = null
			var bi := -1
			var bd := 1e9
			var tx := t.x
			var tz := t.z
			var rad := float(t.def.get("rad", 1)) * t.scale
			for i in guns.size():
				var q := pose[i]
				var dx := tx - q.x
				var dz := tz - q.y
				var al := dx * q.z + dz * q.w
				if al < 2.0: continue
				var pp := absf(dz * q.z - dx * q.w)
				var s := pp / al - gone[i]
				if s >= bd or atan2(maxf(0.0, pp - rad), al) > cone: continue
				bd = s; bi = i
			if bi >= 0:
				best = guns[bi]; gone[bi] = 0.0
			if best == null: continue
			bat.acc -= 1.0; shot += 1
			best.last_t = now
			var mr: float = best.get("mz", best.R + mo * k)
			var mx := cos(best.a) * mr
			var mz := sin(best.a) * mr
			var my: float = best.wy + (0.02 if best.row == 1 else 0.25) * k
			var dmg := (34.0 + 2.6 * st) * mul("cannon") * (1.0 + 0.03 * L) * (1.0 + 0.15 * asc("gunD")) * 0.7 * (1.6 if Enemies.at_castle(t) or t.at_wall else 1.0)
			if t.kite:
				var ty := t.y + float(t.def.get("center", 0)) * t.scale
				C.fire({"kind": "bullet", "x": mx, "y": my, "z": mz, "tx": t.x, "ty": ty, "tz": t.z, "target": t, "homing": 8.0, "speed": 75.0, "dmg": dmg * 1.8, "dtype": "blast", "src": src, "splash": 2.4, "st": {}, "tracer": [3.4, 2.4, 1.2]})
			else:
				var a: Vector3 = C.lead(t, mx, my, mz, 26.0)
				var ga: float = best.a + (randf() - 0.5) * 2.0 * float(WALL_GUN.sway)
				var dl := maxf(2.0, (a.x - mx) * cos(best.a) + (a.z - mz) * sin(best.a))
				var lx := mx + cos(ga) * dl
				var lz := mz + sin(ga) * dl
				C.fire({"kind": "shell", "x": mx, "y": my, "z": mz, "tx": lx, "ty": ground_y(lx, lz), "tz": lz, "speed": 26.0, "arc": 0.5, "shell": true, "dmg": dmg, "dtype": "blast", "src": src, "splash": 2.0 + float(WALL_GUN.splashUp), "st": {}, "ground": true})
			_fxc(&"muzzle", [mx, my, mz, cos(best.a), 0.1, sin(best.a), 1.8])
			_fxc(&"smoke", [mx + cos(best.a) * 0.6, my, mz + sin(best.a) * 0.6, 2, 1.1, [0.62, 0.6, 0.57], 0.5, 1.3, 1.1])
			_sfx("cannon", {"x": mx, "z": mz, "castleGun": true})
	# sniper nests (batch 18)
	if asc_guns.size() > GUN_ROWS[0] + GUN_ROWS[1]:
		asc_sn_t -= dt
		if asc_sn_t <= 0.0:
			var sn := asc_guns.filter(func(g): return g.row == 2)
			asc_sn_t = clampf(3.2 / clampf(gun_l() * 4.0 - 36.0, 4.0, 12.0), 0.25, 1.2) * (0.85 + randf() * 0.3) / (1.0 + 0.12 * asc("gunF"))
			var t: Foe = E.find(0, 0, outer_r() + CASTLE_REACH * 4.0 * (1.0 + 0.15 * asc("gunR")), "strong", {"detect": true, "min_r": R0 + 1.0})
			if t and sn.size():
				var ta := atan2(t.z, t.x)
				var best: Dictionary = sn[0]
				var bd := 9.0
				for g in sn:
					var d := absf(KsU.ang_diff(g.a, ta))
					if d < bd:
						bd = d; best = g
				var mx: float = best.mx if best.get("win") else cos(best.a) * (best.R + 1.5 * k)
				var mz: float = best.mz if best.get("win") else sin(best.a) * (best.R + 1.5 * k)
				var my: float = best.my + y - 0.05 if best.get("win") else best.wy + 0.42 * k
				var ty := t.y + float(t.def.get("center", 0.6)) * t.scale
				C.fire({"kind": "bullet", "x": mx, "y": my, "z": mz, "tx": t.x, "ty": ty, "tz": t.z, "target": t, "homing": 6.0, "speed": 140.0, "dmg": (34.0 + 2.6 * st) * mul("cannon") * (1.0 + 0.03 * gun_l()) * 1.4 * (1.0 + 0.15 * asc("gunD")) * (1.8 if t.kite else 1.0), "dtype": "pierce", "src": src, "pierce": 2, "st": {}, "tracer": [3.0, 2.4, 1.2], "range": outer_r() + CASTLE_REACH * 4.0 + 12.0})
				_fxc(&"muzzle", [mx, my, mz, cos(best.a), 0, sin(best.a), 1.2])
				_sfx("sniper", {"x": mx, "z": mz})
	# wall turrets: three-arrow bursts
	if asc_tur.size():
		asc_tur_t -= dt
		if asc_tur_t <= 0.0:
			asc_tur_t = 1.5 / asc_tur.size()
			asc_tur_i = (asc_tur_i + 1) % asc_tur.size()
			var T: Dictionary = asc_tur[asc_tur_i]
			var t: Foe = E.find(T.x, T.z, maxf(6.0, outer_r() + CASTLE_REACH - KsU.hyp(T.x, T.z) + 2.0), "close", {"detect": true}) if asc_live(T) else null
			if t:
				for q in 3:
					_later.append([q * 0.08, func():
						if t.alive: C.fire({"kind": "arrow", "x": T.x, "y": T.wy + 1.0 * k, "z": T.z, "target": t, "speed": 40.0, "homing": 6.0, "dmg": (14.0 + 1.2 * st) * mul("arrows"), "dtype": "pierce", "src": src, "range": 32.0, "life": 1.4})])
				_sfx("bow", {"x": T.x, "z": T.z})
	# beacon fires and the spirit ward
	var wl := asc("ward")
	asc_aura_t -= dt
	if asc_aura_t <= 0.0 and (asc("fire") or wl):
		asc_aura_t = 0.25
		var fl := asc("fire")
		var rf := outer_r() + 4.0
		var rw := outer_r() + maxf(WARD_OUT, 2.4 + wl * 0.35)   # never less than the circle that is seen
		var fdps := (3.0 + 0.8 * st) * fl
		var wdps := (2.0 + 0.7 * st) * wl * 1.8
		for e: Foe in E.in_radius(0, 0, maxf(rf, rw)):
			if not e.alive: continue
			var r := KsU.hyp(e.x, e.z)
			if fl and r < rf:
				E.damage(e, fdps * 0.25, "fire", src)
				if randf() < 0.06: _fxc(&"fire", [e.x, e.y + 0.6, e.z, 1, 0.5, 0.4])
			if wl and r < rw and e.alive:
				E.damage(e, wdps * 0.25, "magic", src)
				if randf() < 0.08: _fxc(&"sparks", [e.x, e.y + 0.8, e.z, 3, 3, [1.2, 3.6, 3], 0.4, 0.07])
	# thunder rods
	if asc_rods.size():
		asc_rod_t -= dt
		if asc_rod_t <= 0.0:
			asc_rod_t = maxf(1.2, 4.0 - 0.45 * asc_rods.size())
			var live := asc_rods.filter(func(r): return asc_live(r))
			var tg: Array = E.nearest_n(0, 0, outer_r() + CASTLE_REACH, live.size(), null, true) if live.size() else []
			for i in tg.size():
				var e: Foe = tg[i]
				var r: Dictionary = live[i % live.size()]
				_fxc(&"bolt", [cos(r.a) * (r.R - 0.2), r.wy + 4.45 * k, sin(r.a) * (r.R - 0.2), e.x, e.y + float(e.def.get("center", 1)), e.z, [1.8, 2.8, 4.4], 0.16, 0.18, 3])
				_fxc(&"glow", [e.x, e.y + 1, e.z, 2.5, [1.8, 2.8, 4.4], 0.2])
				E.damage(e, (40.0 + 3.0 * st) * mul("keep"), "magic", src)
				if C.has_method("stun"): C.stun(e, 0.3)
			if tg.size(): _sfx("zap", {"x": tg[0].x, "z": tg[0].z})

# ------------------------------------------------------------------------------------------------- save
func walls_save() -> Variant:
	var wl := _sys("Walls")
	return wl.save() if wl and wl.has_method("save") else null
func walls_restore(a: Variant) -> void:
	var wl := _sys("Walls")
	if wl and wl.has_method("restore"): wl.restore(a)

## preview a stage without touching the save (V6.2 __ks.castleStage): stage, works, keep tree
func castle_stage(s: int, wk: Dictionary = {}, tree: Variant = null) -> int:
	var p := fresh_castle()
	p.relics = RELIC_DEFS.slice(0, clampi(s - 1, 0, 87)).map(func(r): return r.id)
	p.works = wk.duplicate()
	p.keep.tree = tree
	sim_p = p
	recalc(); rebuild(true); reset_perim()
	return stage()

## the developer's world (DevMode): jump the castle to stage s (relics in pool order), with the rise
func set_stage(s: int) -> void:
	var B := _battle()
	var old_max: float = B.gate_max if B else 0.0
	P.relics = RELIC_DEFS.slice(0, clampi(s - 1, 0, 87)).map(func(r): return r.id)
	rebuild(false)
	if B and B.active: apply_hp(old_max, 0.0)
	rebuild_perim()
	_persist()
	_emit("castleUp", stage(), null, true)
