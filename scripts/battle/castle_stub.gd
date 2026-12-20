class_name CastleStub
extends RefCounted
## Stand-in for the `Castle` autoload (V6.2 section 20, Castle+Keep thread, not ported yet): a stage-1 castle with no outer
## walls. Battle.castle() returns the real Castle once it exists (it must offer outer_r, stop_off, batter, max_hp; optional
## src + auto_mul for the castle's own guns). The battering formula is V6.2's Castle.batter without walls / workshop / FX.

const R_WALL := 9.6
const BOSS_WALL := 0.065
const BOSS_WALL_RAGE := 1.25

var src: Variant = null
var batter_k := 1.0

func outer_r() -> float:
	return R_WALL + 3.0

func stop_off(_e: Foe) -> float:
	return 0.0

func max_hp() -> float:
	return 160.0

func batter(e: Foe) -> void:
	var B := FoeMath.sys("Battle")
	var W := FoeMath.sys("Waves")
	var dmg := 0.0
	if e.boss:
		dmg = B.gate_max * BOSS_WALL * (BOSS_WALL_RAGE if (e.boss_state is Dictionary and e.boss_state.get("rage")) else 1.0)
	else:
		var b6: float = W.B6.batter
		var thin: float = W.HORDE.thin
		var titan_k: float = W.TITAN.wallK
		var k := 1.0 if e.warlord else (2.5 * titan_k if e.titan else (2.5 if e.brute else 1.0 / (thin * e.lk)))
		dmg = maxf(0.4, float(e.def.get("weight", 1)) * 0.6) * (3.0 if e.warlord else 1.0) * B.batter_k * b6 * W.ngp_k("batter") * k
	dmg *= W.siege.stand_k()
	if not e.boss: dmg = W.siege.take_batter(dmg)
	W.siege.hit(e, dmg)
	B.gate = maxf(0.0, B.gate - dmg)
	B.stats.leaks += 1 if e.boss else 0
	B.leak_flash = 1.0
	B.stats.batter = B.stats.get("batter", 0.0) + dmg
	Bus.emit("castleHit", e, dmg, atan2(e.z, e.x))
	if B.gate <= 0.0: B.defeat()
