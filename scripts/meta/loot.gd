extends Node
## Autoload `Loot` (V6.2 section 27 LOOT, the purse half): the battle's gold, the +N pop on the HUD, the gold multiplier.
## Not ported yet (needs Enemies/World/FX in the tree): coins, gems, relics and gear lying on the field (onKill drops,
## magnet pickup, relic schedule). Those belong in this file; V6.2 Loot.onKill/dropCoins/dropGems/bossLoot are the reference.

var gold := 0.0
var popAmt := 0.0
var pop_t := 0.0
var gear_rolls := 0
var START_GOLD := float(KsData.table("start_gold"))
var REALM_GOLD: Array = KsData.table("realm_gold")

func reset() -> void:
	gold = START_GOLD + 50.0 * float(Nb.do("Castle", "flagN", ["startGold"], 0)) + (float(Nb.do("Castle", "purse", [], 0)) if Nb.v("Battle", "swordStart", false) else 0.0)
	gear_rolls = 0
	popAmt = 0.0

func realm_gold(mi: int) -> float: return float(REALM_GOLD[clampi(mi, 0, REALM_GOLD.size() - 1)])

func gold_mul() -> float:
	var w := int(Nb.v("Battle", "wave", 0))
	return realm_gold(int(Nb.v("Battle", "mapIdx", 0))) * (1.0 + 0.2 * float(Nb.do("Castle", "work", ["treasury"], 0)) + Armory.power("gold") / 100.0) \
		* float(Nb.do("Castle", "mul", ["gold"], 1.0)) * (1.0 + 0.15 * float(Nb.do("Castle", "charm", ["luck"], 0))) \
		* (Save.ngp_k("gold") if Save.ngp_on() else 1.0) * (2.0 if w and int(Nb.v("Battle", "harvest", 0)) >= w else 1.0)

func add_gold(v: float, x := 0.0, z := 0.0, silent := false) -> void:
	if not (v > 0): return
	gold += v
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.gold = float(st.get("gold", 0)) + v
	popAmt += v; pop_t = 0.6
	if not silent and not Nb.v("Battle", "attract", false):
		Nb.do("Sfx", "play", ["coin", {"x": x, "z": z, "n": v}])
func addGold(v: float, x := 0.0, z := 0.0, silent := false) -> void: add_gold(v, x, z, silent)

func spend(v: float) -> bool:
	if gold + 1e-6 < v: return false
	gold -= v
	return true

func _process(dt: float) -> void:
	if pop_t > 0:
		pop_t -= dt
		if pop_t <= 0: popAmt = 0.0
