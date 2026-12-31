extends Node
## Autoload `Armory` (V6.2 section 26 GEAR, the save-side half): the captain's five gear slots, rarity unlocks, upgrade tokens,
## the per-realm find allowance, tempering (the Forge) and the summed powers. GearFX (what the 60 abilities DO in a fight)
## belongs with the Captain port; it reads Armory.power(key) exactly like V6.2.
## Tables: data/gear_line.json (names/looks; its stat() functions are ported below), gear_abil, gear_slots, gear_w, rarity,
## rar_order, gear_max, gear_per, temper, armor_find_at.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var SLOTS: Array = KsData.table("gear_slots")
var LINE: Dictionary = KsData.table("gear_line")
var ABIL: Dictionary = KsData.table("gear_abil")
var GEAR_W: Array = KsData.table("gear_w")
var RARITY: Dictionary = KsData.table("rarity")
var RAR_ORDER: Array = KsData.table("rar_order")
var GEAR_MAX: int = int(KsData.table("gear_max"))
var GEAR_PER: int = int(KsData.table("gear_per"))
var TEMPER: Dictionary = KsData.table("temper")
var FIND_AT: Array = KsData.table("armor_find_at")
const ICO := {"weapon": "odachi", "armor": "m_armor", "helmet": "g_helm", "banner": "g_banner", "boots": "g_boots"}
var _pw: Variant = null
var boons := {}   # powers lent for one Boss Run, on top of the gear's (KsBossRun)

func _ready() -> void:
	Bus.on("saveSwapped", func(_a = null, _b = null, _c = null): _pw = null)

func st(slot: String) -> Dictionary: return Save.data.gear.slots[slot]
func tier(slot: String) -> int: return int(st(slot).r)
func slot_name(slot: String) -> String:
	for s in SLOTS:
		if s[0] == slot:
			return s[1]
	return slot

## a gear entry: {id, slot, rarity, r, name, look, token}
func gear(id: String) -> Dictionary:
	if id == "tok_arms":
		return {"id": id, "slot": "arms", "rarity": "arms", "r": -1, "token": true, "arms": true, "name": "Weapon Upgrade"}
	var p := id.split("_")
	if p[0] == "tok":
		return {"id": id, "slot": p[1], "rarity": "token", "r": -1, "token": true, "name": slot_name(p[1]) + " Upgrade"}
	var r := RAR_ORDER.find(p[1])
	if p.size() != 2 or not LINE.has(p[0]) or r < 0:
		return {}
	return {"id": id, "slot": p[0], "rarity": p[1], "r": r, "name": LINE[p[0]].names[r], "look": LINE[p[0]].looks[r], "token": false}

## the piece worn in a slot: always the best rarity unlocked
func equipped(slot: String) -> Dictionary:
	var r := tier(slot)
	return gear(slot + "_" + RAR_ORDER[r]) if r >= 0 else {}

func has(id: String) -> bool:
	var g := gear(id)
	return not g.is_empty() and not g.token and tier(g.slot) >= g.r

static func _rv(a: Array, r: int) -> float: return float(a[maxi(0, r)])
static func _gu(u: float) -> float: return u if u <= 60 else 60 + (u - 60) * 0.3

## GEAR_LINE[slot].stat(r, u), ported from V6.2
func line_stat(slot: String, r: int, u: float) -> Dictionary:
	match slot:
		"weapon": return {"dmg": _rv([8, 16, 26, 38, 52], r) + 1.2 * u, "armor": _rv([1, 2, 3, 4, 6], r) + 0.1 * u, "reach": _rv([0, 0, 0, 0.6, 1.0], r), "burn": 1 if r >= 4 else 0}
		"armor": return {"armor": _rv([8, 14, 22, 32, 45], r) + 0.6 * u, "hp": _rv([20, 40, 60, 85, 120], r) + 3 * u, "regen": _rv([0, 0, 0, 2, 4], r)}
		"helmet": return {"armor": _rv([3, 5, 8, 11, 15], r) + 0.2 * u, "odDur": _rv([8, 14, 20, 28, 38], r) + 0.8 * _gu(u), "weak": _rv([0, 0, 0, 0.3, 0.5], r), "links": 1 if r >= 4 else 0}
		"banner": return {"armor": _rv([2, 3, 4, 6, 8], r) + 0.1 * u, "auraDmg": _rv([4, 6, 9, 12, 16], r) + 0.4 * u, "odRate": _rv([5, 9, 14, 20, 28], r) + 0.6 * _gu(u), "gold": 10 if r >= 4 else 0}
		"boots": return {"speed": _rv([4, 7, 10, 14, 18], r) + 0.5 * _gu(u), "armor": _rv([2, 4, 6, 8, 11], r) + 0.25 * u, "leap": _rv([0, 0, 0, 6, 12], r)}
	return {}

func stats(slot: String) -> Dictionary:
	var S := st(slot)
	return line_stat(slot, int(S.r), float(S.u)) if int(S.r) >= 0 else {}

func maxed(slot: String) -> bool: return tier(slot) >= 0 and int(st(slot).u) >= GEAR_MAX
func temper_k(S: Dictionary) -> float: return 1.0 + minf(TEMPER.max, TEMPER.per * float(S.get("tq", 0)))

## how far a slot can be upgraded now: 5 levels per realm reached; New Game+ keeps raising it
## gear upgrades in hand that the Forge would take now
func to_forge() -> int:
	var n := 0
	for sl in SLOTS:
		var S := st(sl[0]); n += mini(int(S.get("tok", 0)), maxi(0, cap() - int(S.get("u", 0))))
	return n

func cap() -> int:
	var n := Save.ngp()
	var maps := 12
	var ri := maxi(int(Save.data.unlocked), int(Nb.v("Battle", "mapIdx", 0)) + 1 if (Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false)) else 1)
	return mini(GEAR_MAX, GEAR_PER * (clampi(ri if n else maxi(ri, 1), 1, maps) + maps * n))

func abil_n(slot: String) -> int:
	var S := st(slot)
	return mini(12, int(S.u) / GEAR_PER) if int(S.r) >= 0 else 0

## the blade line's weapon before its first form: 0 the farmer's staff until his first sword (found, or sword upgrade 5), 1 a plain sword,
## 3 a katana from upgrade 10 on, finer ones every 5 (V6.2 had a wooden sword at 10, a step back from steel)
func sword_look() -> int:
	var t := look_tier("weapon")
	if t < 2: return 1 if t == 1 or tier("weapon") >= 0 else 0
	return maxi(3, t)
func look_tier(slot: String) -> int: return clampi(int(st(slot).get("u", 0)) / GEAR_PER, 0, 12)
## the look he wears in a slot (0..12): the first piece shows at once, and each step's look comes with its FIRST upgrade, not its last
## (Noah, Dec 30: three maps of armour upgrades and nothing to see). The blade keeps V6.2's steps (sword_look)
func shown_tier(slot: String) -> int:
	if slot == "weapon": return look_tier(slot)
	return 0 if tier(slot) < 0 else clampi(ceili(float(st(slot).get("u", 0)) / GEAR_PER), 1, 12)
## upgrades until that slot looks different
func to_next_look(slot: String) -> int:
	var u := int(st(slot).get("u", 0))
	return GEAR_PER - u % GEAR_PER if slot == "weapon" else GEAR_PER * shown_tier(slot) + 1 - u
## his title: the armour he has on, by name (V6.2 averaged the five slots, so he stayed a Peasant in iron)
func armor_set_name() -> String:
	var N: Array = KsData.table("armor_set_name")
	return str(N[clampi(shown_tier("armor"), 0, N.size() - 1)])

## summed powers of the worn gear (+1 for each awake ability, plus its passive stats), cached until something changes
func power(key: String) -> float:
	if _pw == null:
		var P := {}
		for s in SLOTS:
			var S := st(s[0])
			if int(S.r) < 0:
				continue
			var v := line_stat(s[0], int(S.r), float(S.u))
			var tk := temper_k(S)
			for k in v:
				P[k] = P.get(k, 0.0) + v[k] * (tk if TEMPER["keys"].has(k) else 1.0)
			var AB: Array = ABIL[s[0]]
			for i in abil_n(s[0]):
				var a: Array = AB[i]
				P[a[0]] = P.get(a[0], 0.0) + 1
				if a.size() > 3:
					for k in a[3]:
						P[k] = P.get(k, 0.0) + a[3][k]
		for k in boons: P[k] = P.get(k, 0.0) + boons[k]
		_pw = P
	return float(_pw.get(key, 0.0))

func changed() -> void:
	_pw = null
	Save.persist()
	Nb.do("Captain", "refreshStats", [true])   # true: his look follows the armour (V6.2 changed())

func _melt(msg: String) -> void:
	var gold := 40 + 8 * maxi(1, int(Nb.v("Battle", "wave", 1)))
	Nb.do("Loot", "add_gold", [gold, 0, 0, true])
	Nb.do("Hud", "tell", ["%s · melted for %d gold" % [msg, gold]])

## a find: "slot_rarity" unlocks that rarity (a lower one than worn becomes a token), "tok_slot" is an upgrade token
func grant(id: String) -> bool:
	var g := gear(id)
	if g.is_empty():
		return false
	if g.get("arms"):
		Nb.do("Arms", "addTok", [1, true]); Bus.emit("armsToken"); return true
	var S := st(g.slot)
	if g.token or g.r <= int(S.r):
		if room(g.slot) <= 0 and g.slot == "weapon":
			Nb.do("Arms", "addTok", [1, true])
			Nb.do("Hud", "note", ["Spare sword upgrade · [b]+1 Weapon Upgrade[/b]", "#7fe8ff"])
			return false
		if room(g.slot) <= 0:
			_melt("All %s upgrades found here" % slot_name(g.slot).to_lower()); return false
		if int(S.r) < 0:
			S.r = 0; changed(); Bus.emit("gearUnlock", g.slot + "_" + RAR_ORDER[0])
		if int(S.u) + int(S.tok) >= cap():
			_melt("%s is at its cap (+%d) for now" % [slot_name(g.slot), cap()]); return false
		note_find(g.slot); S.tok = int(S.tok) + 1; _pw = null; Save.persist(); Bus.emit("gearToken", g.slot, not g.token)
		return true
	S.r = g.r; changed(); Bus.emit("gearUnlock", g.id)
	return true

func temper(slot: String, n: int) -> void:
	var S := st(slot)
	S.tq = int(S.get("tq", 0)) + maxi(0, n)
	changed()

## spend a token on a slot's next upgrade level
func upgrade(slot: String) -> bool:
	var S := st(slot)
	if int(S.tok) <= 0 or int(S.u) >= cap():
		return false
	if int(S.r) < 0: S.r = 0
	S.tok = int(S.tok) - 1; S.u = int(S.u) + 1; changed()
	if int(S.u) % GEAR_PER == 0:
		Bus.emit("gearAbility", slot, int(S.u) / GEAR_PER - 1)
	Bus.emit("gearUpgrade", slot, S.u)
	return true

## what a kill (or milestone) drops: a rarity unlock rolled by realm, made useful, or a token
func roll(big: bool, realm: int) -> String:
	var W: Array = GEAR_W[clampi(realm, 0, GEAR_W.size() - 1)].duplicate()
	if big and realm >= 5: W[4] *= 1.3
	var tot := 0.0
	for w in W: tot += w
	var x := randf() * tot
	var r := 0
	while r < 4:
		x -= W[r]
		if x <= 0: break
		r += 1
	var want := []
	for s in SLOTS:
		if tier(s[0]) < r: want.append(s[0])
	if want.is_empty():
		return token_id()
	return want.pick_random() + "_" + RAR_ORDER[r]

func token_id() -> String: return "tok_" + SLOTS.pick_random()[0]

# ---- batch 16: finds gated per realm (ARMOR_FIND_AT) ----
func in_realm() -> bool: return Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false) and Nb.v("Battle", "map") != null
func find_key() -> String: return str(Nb.v("Battle", "map", {}).get("id")) + ("+%d" % Save.ngp() if Save.ngp() else "")
func found(slot: String) -> int:
	if not in_realm(): return 0
	return int(Save.data.gear.found.get(find_key(), {}).get(slot, 0))
func allowed() -> int:
	if not in_realm(): return FIND_AT.size()
	var w := int(Nb.v("Battle", "wave", 0))
	return FIND_AT.filter(func(a): return w >= a).size()
func room(slot: String) -> int: return allowed() - found(slot) if in_realm() else 99

## a token for the slot furthest behind its realm allowance ("" when every slot is at its allowance)
func token_for() -> String:
	if not in_realm(): return token_id()
	var best := ""
	var br := 0.0
	for s in SLOTS:
		var S := st(s[0])
		if int(S.u) + int(S.tok) >= cap(): continue
		var r := room(s[0]) + randf() * 0.5
		if room(s[0]) > 0 and r > br:
			br = r; best = s[0]
	return "tok_" + best if best != "" else ""

func note_find(slot: String) -> void:
	if not in_realm(): return
	var F: Dictionary = Save.data.gear.found
	var id := find_key()
	if not F.has(id): F[id] = {}
	F[id][slot] = int(F[id].get(slot, 0)) + 1

func next_find_wave() -> int:
	var n := allowed()
	return int(FIND_AT[n]) if n < FIND_AT.size() else 0

## a realm won: a gear roll and two tokens; a ten-wave mark: one token
func milestone(kind: String, realm: int) -> void:
	var ids := [roll(true, realm), token_for(), token_for()] if kind == "realm" else [token_for()]
	for id in ids:
		if id != "" and grant(id):
			var s: Variant = Nb.v("Battle", "stats")
			if s is Dictionary: s.gear = int(s.get("gear", 0)) + 1
			Bus.emit("gearFound", id, "milestone")

## the next rarity a slot can find, and from which realm
func next_hint(slot: String) -> Dictionary:
	var r := tier(slot) + 1
	if r > 4: return {}
	var from := 0
	for i in GEAR_W.size():
		if GEAR_W[i][r] > 0:
			from = i; break
	return {"rk": RAR_ORDER[r], "realm": from + 1}
