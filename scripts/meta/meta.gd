extends Node
## Autoload `Meta` (V6.2 section 23 META): commander rank, charms (stored as "relics" in the save), mastery.
## Tables: data/rank_titles.json, data/relics.json (charms), data/mastery_t.json.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var RANK_TITLES: Array = KsData.table("rank_titles")
var RELICS: Array = KsData.table("relics")
var MASTERY_T: Array = KsData.table("mastery_t")
var raijin_t := 0.0

func _ready() -> void:
	sync()

var xp_mul: float:
	get: return 1.2 if has("gear") else 1.0

func has(id: String) -> bool:
	return Save.data.relics.owned.has(id)

func rank_need(r: int) -> int:
	return roundi(260.0 * pow(1.2, r - 1))

func rank_info() -> Dictionary:
	var r := int(Save.data.rank)
	var title: Array = RANK_TITLES[0]
	for t in RANK_TITLES:
		if t[0] <= r:
			title = t
	var need := rank_need(r)
	var into := float(Save.data.cxp)
	return {"rank": r, "title": title[1], "jp": title[2], "need": need, "into": into, "pct": clampf(into / need, 0, 1)}

func rank_dmg() -> float:
	return 1.0 + 0.015 * (int(Save.data.rank) - 1)

func mastery_stars(form: String) -> int:
	var k := float(Save.data.mastery.get(form, 0))
	var s := 0
	for t in MASTERY_T:
		if k >= t:
			s += 1
	return s

func charm(id: String) -> Dictionary:
	for c in RELICS:
		if c.id == id:
			return c
	return {}

## Commander XP; returns the ranks gained. Emits "relic" (a charm, at its rank) and "rankUp".
func add_cxp(c: float) -> Array:
	if Nb.v("Battle", "free", false) and has("mannenin"):
		c = round(c * 1.5)
	Save.data.cxp = float(Save.data.cxp) + c
	var ups := []
	var guard := 0
	while float(Save.data.cxp) >= rank_need(int(Save.data.rank)) and guard < 200:
		guard += 1
		Save.data.cxp = float(Save.data.cxp) - rank_need(int(Save.data.rank))
		Save.data.rank = int(Save.data.rank) + 1
		ups.append(Save.data.rank)
		for rel in RELICS:
			if int(rel.rank) == int(Save.data.rank) and not has(rel.id):
				Save.data.relics.owned.append(rel.id)
				Save.data.relics.equipped.append(rel.id)
				Bus.emit("relic", rel)
	if ups.size():
		Bus.emit("rankUp", Save.data.rank)
	Save.persist()
	return ups

## retro-unlock charms on load (older saves)
func sync() -> void:
	for rel in RELICS:
		if int(rel.rank) <= int(Save.data.rank) and not has(rel.id):
			Save.data.relics.owned.append(rel.id)
	var eq := []
	for rel in RELICS:
		if has(rel.id):
			eq.append(rel.id)
	Save.data.relics.equipped = eq

## t: a tower with branch, form, vow, possessed, st.dtype (V6.2 Tower fields; Dictionary or Object)
func tower_mul(t: Variant) -> Dictionary:
	var g := func(k: String, fb: Variant = null) -> Variant:
		var x: Variant = t.get(k) if (t is Dictionary or t is Object) else null
		return fb if x == null else x
	var br: String = g.call("branch", "")
	var form: String = g.call("form", "")
	var tier := 0
	var T: Variant = KsData.entry("towers", form) if form != "" else null
	if T is Dictionary:
		tier = int(T.get("tier", 0))
	var dmg := rank_dmg() * (1.0 + 0.03 * (mastery_stars(form) if tier == 3 else 0))
	var rng := 1.0; var rate := 1.0; var hp := 1.0
	if has("gunbai") and br == "A": dmg *= 1.35; hp *= 1.35
	if has("flint") and br == "C": rate *= 1.15
	if has("magatama") and br == "B": dmg *= 1.2
	if has("hachiman"): rng *= 1.1
	if has("tesshin") and g.call("vow"): dmg *= 1.25
	var st: Variant = g.call("st")
	if has("powder") and st != null and st.get("dtype") == "blast": dmg *= 1.2
	if has("tengu") and g.call("possessed", false): dmg *= 1.3
	return {"dmg": dmg, "range": rng, "rate": rate, "hp": hp}

## New Game+ multipliers (Waves asks Meta): see Save.ngp_k
func ngp_k(k: String) -> float: return Save.ngp_k(k)

func gate_bonus() -> int: return 40 if has("shimenawa") else 0
func leak_mul(d: float) -> float: return maxf(1.0, round(d * 0.75)) if has("ishigaki") else d
func start_xp() -> float: return float(KsData.table("xp_level")[2]) * 0.6 if has("horai") else 0.0
func start_kills() -> float: return float(KsData.table("kill_level")[2]) * 0.6 if has("horai") else 0.0
func detect_all() -> bool: return has("kitsune")
func overdrive_mul() -> float: return 1.4 if has("gokuin") else 1.0
func weak_mul() -> float: return 3.0 if has("key") else 2.0

## Raijin's Drum: every 15 s a thunderbolt on the strongest foe (needs Enemies; FX/Sfx when ported)
func update(dt: float) -> void:
	if not has("raijin") or not Nb.v("Battle", "active", false) or Nb.v("Battle", "state", "") != "wave":
		return
	raijin_t -= dt
	if raijin_t > 0:
		return
	raijin_t = 15.0
	var best: Variant = null
	for e in Nb.v("Enemies", "list", []):
		if e.alive and (best == null or e.hp + e.plates > best.hp + best.plates):
			best = e
	if best == null:
		return
	Nb.do("FX", "lightning_strike", [best])
	Nb.do("Enemies", "damage", [best, Nb.gv(best, "maxHp", 1.0) * (0.04 if best.boss else 0.35) + 200.0 * rank_dmg(), "magic", null])
	Nb.do("Sfx", "play", ["thunder", {"x": best.x, "z": best.z, "size": 2}])
