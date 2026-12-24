extends Node
## Autoload `Arms` (V6.2 Arms, the SAVE half, game.js 42446-42600): what the captain has found and how far each line has grown.
## Save.data.arms = {v:1, tok, main, lv{line}, got{line}, pick{line}, thr, own{throw}, tlv{throw}, lvk, fv, fv42, sp50, bw53}
## (V6.2-compatible, so "KRKR1:" codes carry it). Weapon Upgrades (tok) buy levels: every ARMS_FORM levels a new form, and from
## the second form on any form won can be carried at the newest form's power (pick). Throwables are found, equipped, levelled.
## The runtime side lives on the captain (CapArms main / si / lv, CapThrow thr / tlv): sync() pushes this save into it whenever
## something changes and at every battle start. Finds (ARMS_FIND): check() after a wave is held, realm_won() at a victory;
## the WeaponFind cinematic is not ported yet, so a find is granted at once with a note.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const ARMS_MAX := 24
const ARMS_STAGE := 5
const THROW_MAX := 15
const ARMS_LVK := 2
const ARMS_TOP := ARMS_MAX * ARMS_LVK
const ARMS_FORM := ARMS_STAGE * ARMS_LVK
const ARMS_GOLD := 5000

var PATHS: Dictionary = KsData.table("arms_paths")
var ORDER: Array = KsData.table("arms_order")
var FIND: Array = KsData.table("arms_find")
var FIND_BY: Dictionary = KsData.table("arms_find_by")
var THROWS: Dictionary = KsData.table("throws")
var THROW_ORDER: Array = KsData.table("throw_order")
var THROW_PERKS: Dictionary = KsData.table("throw_perks")
var POUCH: Dictionary = KsData.table("pouch")
var due: Variant = null          # a find waiting for the break (WeaponFind.due)
var _offs: Array = []

func _ready() -> void:
	_offs.append(Bus.on("battleStart", func(_a = null, _b = null, _c = null):
		due = null; sync.call_deferred()
		if not Battle.attract and not Save.dev_on: pay_crests.call_deferred()))
	_offs.append(Bus.on("waveClear", func(w = null, _b = null, _c = null):
		var B := FoeMath.sys("Battle")
		if B and B.get("sword_start") and not B.get("attract") and not B.get("free"): check(int(B.map_idx), int(w) if (w is int or w is float) else int(B.get("wave") if B.get("wave") != null else 0))))   # a test may emit waveClear with no wave number
	_offs.append(Bus.on("victory", func(_a = null, _b = null, _c = null):
		var B := FoeMath.sys("Battle")
		if B and B.get("sword_start"): realm_won(int(B.map_idx))))

func _exit_tree() -> void:
	for f in _offs: if f is Callable: f.call()

static func arms_cost(lv: int) -> int:
	var e := lv / ARMS_LVK
	return 1 + e / 6 if e < ARMS_MAX else 4 + (e - ARMS_MAX) / 12
static func throw_cost(lv: int) -> int: return 1 + lv / 6 if lv < THROW_MAX else 3 + (lv - THROW_MAX) / 10
## Dec 22: a line (or throwable) lagging behind the one you know best catches up at 1 a level until it is at CATCH_UP of it, and a new
## find arrives already there: a weapon found in realm 4 is worth picking up in realm 4
const CATCH_UP := 0.8
func _floor_of(levels: Dictionary) -> int:
	var best := 0
	for k in levels: if has(k): best = maxi(best, int(levels[k]))
	return int(floor(best * CATCH_UP))
func line_floor() -> int: return _floor_of(S().lv)
func throw_floor() -> int: return _floor_of(S().tlv)
## what the next level of a line / throwable costs now
func line_cost(k: String) -> int:
	var l := lv(k); return 1 if l < line_floor() else arms_cost(l)
func throw_cost_of(id: String) -> int:
	var l := int(S().tlv.get(id, 0)); return 1 if l < throw_floor() else throw_cost(l)
func last(k: String) -> int: return PATHS[k].stages.size() - 1 if PATHS.has(k) else 4
func melee(k: String) -> bool: return PATHS.has(k) and bool(PATHS[k].get("melee", false))

static func _d(v: Variant) -> Dictionary: return v if v is Dictionary else {}
static func _i(v: Variant) -> int: return int(v) if (v is int or v is float) else 0
static func _t(v: Variant) -> bool: return v != null and not (v is bool and v == false) and not ((v is int or v is float) and v == 0)

## Arms.S(): the save record, repaired and migrated as V6.2 does
func S() -> Dictionary:
	var A: Variant = Save.data.get("arms")
	if not (A is Dictionary) or _i(A.get("v")) != 1:
		A = {"v": 1, "tok": 0, "main": "blade", "lv": {}, "thr": "shuriken", "own": {}, "tlv": {}}
		Save.data.arms = A
	A.lv = _d(A.get("lv")); A.tlv = _d(A.get("tlv")); A.own = _d(A.get("own"))
	for k in ORDER: A.lv[k] = clampi(_i(A.lv.get(k)), 0, 99999)
	if _i(A.get("lvk")) != ARMS_LVK:
		var f := ARMS_LVK / float(maxi(1, _i(A.get("lvk"))))
		for k in ORDER: A.lv[k] = roundi(A.lv[k] * f)
		A.lvk = ARMS_LVK
	A.got = _d(A.get("got"))
	var won := maxi(0, int(Save.data.get("unlocked", 1)) - 1)
	if _i(A.get("fv")) != 1:
		A.fv = 1
		for k in ORDER: if k != "blade" and (_i(A.lv.get(k)) > 0 or A.get("main") == k): A.got[k] = 1
		for k in THROW_ORDER:
			if k != "shuriken" and not (_i(A.tlv.get(k)) > 0) and not (float(THROWS[k].get("unlock", 0)) > 0 and _t(A.own.get(k))): A.own.erase(k)
		for f in FIND: if int(f.realm) < won: (A.got if f.main else A.own)[f.id] = 1
	if _i(A.get("fv42")) < 1:
		A.fv42 = 1
		for f in FIND: if _t(f.get("b42")) and int(f.realm) < won: A.got[f.id] = 1
	A.own.shuriken = 1
	for k in THROW_ORDER: A.tlv[k] = clampi(_i(A.tlv.get(k)), 0, 99999)
	if not PATHS.has(str(A.get("main", ""))) or (A.main != "blade" and not _t(A.got.get(A.main))): A.main = "blade"
	if _i(A.get("cu")) != 1:   # Dec 22: weapons found before this rule and never levelled come up to it too
		A.cu = 1
		for w in [[A.lv, A.got], [A.tlv, A.own]]:
			var best := 0
			for k in w[0]: if k == "blade" or _t(w[1].get(k)): best = maxi(best, int(w[0][k]))
			for k in w[0]: if _t(w[1].get(k)) and int(w[0][k]) == 0: w[0][k] = int(floor(best * CATCH_UP))
	A.pick = _d(A.get("pick"))
	A.sp50 = 1; A.bw53 = 1
	for k in ORDER: if A.pick.get(k) != null: A.pick[k] = clampi(_i(A.pick[k]), 0, last(k))
	if not THROWS.has(str(A.get("thr", ""))) or not _t(A.own.get(A.thr)): A.thr = "shuriken"
	A.tok = maxi(0, _i(A.get("tok")))
	return A

func tok() -> int: return int(S().tok)
## the Weapon Upgrades in hand, or 0 when they don't yet reach for any weapon he has
func can_buy() -> int:
	var t := tok()
	return t if ORDER.any(func(k): return has(k) and line_cost(k) <= t) else 0
func tok_n() -> int: return tok()
func lv(k: String) -> int: return int(S().lv.get(k, 0))
func lv_e(k: String) -> float: return lv(k) / float(ARMS_LVK)
func top_idx(k: String) -> int: return clampi(int(floor(minf(lv_e(k), ARMS_MAX) / ARMS_STAGE + 1e-9)), 0, last(k))
func stage_idx(k: String) -> int:
	var top := top_idx(k); var p: Variant = S().pick.get(k)
	return clampi(int(p), 0, top) if top >= 1 and p != null else top
func stage(k: String) -> Dictionary: return stage_at(k, stage_idx(k))
## a line's form i as shown to the player: the blade's first is what is really in his hand (staff, plain sword, katana)
func stage_at(k: String, i: int) -> Dictionary: return CapArms.first_blade(Armory.sword_look()) if k == "blade" and i == 0 else CapArms.first_bow(lv(k)) if k == "bow" and i == 0 else PATHS[k].stages[i]
func main() -> String: return str(S().main)
func has(k: String) -> bool:
	var A := S()
	return (k == "blade" or _t(A.got.get(k))) if PATHS.has(k) else _t(A.own.get(k))
func throw_name(id: String) -> String:
	var l := int(S().tlv.get(id, 0))
	return str(THROWS[id].name) + (" +%d" % (l - THROW_MAX) if l > THROW_MAX else "")
func pouch_max() -> int: return int(POUCH.max) + 2 * mini(10, Captain.mark_n(1)) + 3 * mini(15, int(Nb.do("Castle", "shop", ["racks"], 0)))

func _persist() -> void: Save.persist()
func _note(t: String, col: String, ms := 2400) -> void:
	if Nb.v("Hud", "built", false): Nb.do("Hud", "note", [t, col, ms])

func add_tok(n: int, quiet := false) -> void:
	var A := S(); A.tok = int(A.tok) + n; _persist()
	if not quiet: Nb.do("Hud", "weapon_ups", [n, int(A.tok)])

## every realm crest (Battle.CRESTS) pays one Weapon Upgrade, once and for good: `A.crests` = map id -> the bits already paid (kept with the arms, so
## neither New Game+ nor a friend's battle pays them again). The crests won before this rule are paid as the next battle begins.
var crest_paid := {}   # what the last call paid (the victory screen shows it)
func pay_crests(quiet := false) -> int:
	var A := S(); A.crests = _d(A.get("crests")); crest_paid = {}; var n := 0
	for id in Save.data.maps:
		if not (Save.data.maps[id] is Dictionary): continue
		var had := _i(A.crests.get(id)); var fresh := Battle.crests_of(Save.data.maps[id]) & 7 & ~had
		if fresh == 0: continue
		A.crests[id] = had | fresh; crest_paid[id] = fresh
		for b in 3: n += fresh >> b & 1
	if n: add_tok(n, true)
	if n and not quiet: _note("[b]+%d Weapon Upgrade%s[/b] for your crests · [key]I[/key]" % [n, "s" if n > 1 else ""], "#7fe8ff", 4000)
	return n
func crest_done(id: String, k: int) -> bool: return _i(_d(S().get("crests")).get(id)) >> k & 1 == 1
func addTok(n: int, quiet := false) -> void: add_tok(n, quiet)

func upgrade(k: String, gold := false) -> bool:
	var A := S(); var l := int(A.lv[k]); var c := line_cost(k)
	if not has(k): return false
	if gold:
		if not Loot.spend(ARMS_GOLD): return false
	elif int(A.tok) < c: return false
	var s0 := top_idx(k)
	if not gold: A.tok = int(A.tok) - c
	A.lv[k] = l + 1; _persist(); Bus.emit("armsUpgrade", k)
	if k == "bow" and CapArms.bow_step(l + 1) != CapArms.bow_step(l):
		var B: Dictionary = CapArms.BOW_STEPS[CapArms.bow_step(l + 1)]
		Nb.do("Hud", "banner", [B.name, "Your bow grows", B.desc, "asc"])
	var s1 := top_idx(k)
	if s1 != s0:
		A.pick[k] = null; Bus.emit("armsEvolve", k, s1, 0)
	var C := FoeMath.sys("Captain")
	if C and C.has_method("alive") and C.alive():
		KsU.fx(&"glow", [C.x, C.y + 1.6, C.z, 4.0, [1, 2.6, 3.4], 0.5]); KsU.fx(&"sparks", [C.x, C.y + 1.4, C.z, 18, 6.0, [1.4, 3, 4], 0.5, 0.08])
	KsU.sfx("enhance", {"level": l + 1})
	sync()
	return true

func pick_form(k: String, si: int) -> bool:
	var A := S(); var top := top_idx(k)
	if top < 1: return false
	A.pick[k] = null if si >= top else clampi(si, 0, top - 1); _persist()
	KsU.sfx("select", {"possessed": true})
	_note("[b]%s[/b]%s" % [stage(k).name, (" · as strong as the %s" % PATHS[k].stages[top].name) if stage_idx(k) != top else ""], PATHS[k].col)
	sync()
	return true

func unlock(id: String) -> bool:
	var A := S(); var T: Dictionary = THROWS[id]
	if _t(A.own.get(id)) or int(A.tok) < int(T.unlock) or FIND_BY.has(id): return false
	A.tok = int(A.tok) - int(T.unlock); A.own[id] = 1; A.thr = id; _persist(); KsU.sfx("unlock"); sync()
	return true

func equip_throw(id: String) -> bool:
	var A := S()
	if not _t(A.own.get(id)): return false
	A.thr = id; _persist(); sync()
	return true

func up_throw(id: String) -> bool:
	var A := S(); var l := int(A.tlv[id]); var c := throw_cost_of(id)
	if not _t(A.own.get(id)) or int(A.tok) < c: return false
	if l == THROW_MAX: Nb.do("Hud", "banner", ["%s +1" % THROWS[id].name, "Past its peak", "every level now adds damage, speed and reach", "asc"])
	A.tok = int(A.tok) - c; A.tlv[id] = l + 1; _persist(); Bus.emit("armsUpgrade", id); KsU.sfx("enhance", {"level": l + 1}); sync()
	return true

func grant(id: String) -> bool:
	var A := S(); var f: Dictionary = FIND_BY.get(id, {})
	if f.is_empty() or has(id): return false
	if f.main: A.lv[id] = maxi(int(A.lv.get(id, 0)), line_floor()); A.got[id] = 1
	else: A.tlv[id] = maxi(int(A.tlv.get(id, 0)), throw_floor()); A.own[id] = 1; A.thr = id
	_persist(); Bus.emit("armsFound2", id); sync()
	return true

func set_main(k: String) -> bool:
	var A := S()
	if not PATHS.has(k) or A.main == k or not has(k): return false
	A.main = k; _persist()
	KsU.sfx("slash" if melee(k) else "select", {"possessed": true})
	var hint := " · hold [key]LMB[/key] to charge a leaping slam" if k == "hammer" else " · hold [key]LMB[/key] to whirl · [key]RMB[/key] throws" if k == "axe" else " · [key]Z[/key] switch"
	_note("[b]%s[/b] in hand%s" % [stage(k).name, hint], PATHS[k].col)
	sync()
	return true

## Z: the next line found (V6.2 Arms.cycle)
func cycle() -> bool:
	var L := ORDER.filter(func(k): return has(k))
	if L.size() < 2: return false
	return set_main(L[(L.find(main()) + 1) % L.size()])

## push the save into the captain's runtime arms (CapArms: main, si, lv on the old scale; CapThrow: thr, tlv)
func sync() -> void:
	var C := FoeMath.sys("Captain")
	if C == null: return
	var A := S()
	var ca: Variant = C.get("arms")
	if ca is Object:
		for k in ORDER:
			if ca.get("si") is Dictionary: ca.si[k] = stage_idx(k)
			if ca.get("lv") is Dictionary: ca.lv[k] = lv_e(k)
		if ca.has_method("set_main") and (ca.get("main") != A.main or C.get("rig") != null): ca.set_main(C, A.main, stage_idx(A.main))
	var th: Variant = C.get("throws")
	if th is Object:
		th.thr = A.thr
		if th.get("tlv") is Dictionary:
			for k in THROW_ORDER: th.tlv[k] = int(A.tlv.get(k, 0))
	if C.has_method("refresh_stats") and C.has_method("alive") and C.alive(): C.refresh_stats()

# ------------------------------------------------------------------------------------------------- finds (ARMS_FIND)
## after a wave is held: anything due in this realm (or left behind in an earlier one)
func check(mi: int, w: int) -> void:
	if due != null or KsNet.rival: return
	for f in FIND:
		if not has(f.id) and (int(f.realm) < mi or (int(f.realm) == mi and w >= int(f.wave))): due = f; break
	var fi: Variant = Nb.v("Hud", "intro")
	if due != null and not (fi is Object and fi.has_method("start_find")): give_due()   # no HUD (sims, tests): granted at once

## no cinematic yet: grant the find, take a new line in hand, say how to use it
func give_due() -> void:
	var f: Dictionary = due; due = null
	if grant(f.id):
		if f.main: set_main(f.id)
		_note("[b]%s[/b] found · %s" % [find_name(f.id), KsU.g(f, &"how", "").replace('<span class="key">', "[key]").replace("</span>", "[/key]")], find_col(f.id), 6000)

func realm_won(mi: int) -> void:
	for f in FIND:
		if int(f.realm) <= mi and grant(f.id): _note("[b]%s[/b] found · Weapons [key]I[/key]" % find_name(f.id), find_col(f.id), 4000)
	due = null

func find_name(id: String) -> String: return str(PATHS[id].stages[0].name) if PATHS.has(id) else str(THROWS[id].name)
func find_ico(id: String) -> String: return str(PATHS[id].stages[0].ico) if PATHS.has(id) else str(THROWS[id].ico)
func find_col(id: String) -> String: return str(PATHS[id].col) if PATHS.has(id) else str(THROWS[id].col)
