extends RefCounted
## What the player himself does in a wave (Dec 23, thread "Find ways to make the game more fun"; HANDOFF "Streaks, waves held, what comes next").
## Streak: foes he breaks one after another, on foot and from a tower's seat, no more than GAP s apart (battle time). At each of MARKS the coins
## around fly to him, a taiko sounds (heavier each time) and, on foot and from the second mark on, he gets a breath of health.
## Wave held: the last foe falls in slow motion if it was his; then one banner says what he did, and a wave that never touched the castle pays a little.
## Game.feats; the HUD reads live(), left() and Bus "streakMark"(k). Nothing here is saved.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const GAP := 1.5   # (measured: a first wave gives about 5, wave 10 about 50, a surge at wave 40 about 110)
const MARKS := [10, 25, 50, 100]       # past the last one, every doubling
const MEND := [0.0, 0.05, 0.07, 0.08]  # of his full health
const PULL := 26.0                     # m: the coins that come at a mark
const HELD_MIN := 10                   # and never less than this: in the first waves the share was a coin or two, a poor thanks
const HELD_GOLD := 0.08                # an untouched castle: this share of the gold the wave brought

var on := true        # tests compare battles without it
var ask := false          # tests: also in a battle the bot builds (Battle.sword_start is off there)
var n := 0            # the streak now
var best := 0         # the wave's longest
var mine := 0         # foes he broke this wave
var last_t := -99.0
var next_mark := 0
var host_paid := 0    # co-op friend: what the host paid for an untouched castle
var kills0 := 0; var batter0 := 0.0; var gold0 := 0.0

func _init() -> void:
	Bus.on("captainKill", func(_e = null, _b = null, _c = null): kill(false))
	Bus.on("possessKill", func(_n = null, _b = null, _c = null): kill(true))
	Bus.on("battleStart", func(_a = null, _b = null, _c = null): n = 0; last_t = -99.0; _wave_new())
	Bus.on("waveStart", func(_a = null, _b = null, _c = null): _wave_new())
	Bus.on("waveClear", func(w = null, _b = null, _c = null): _held(int(w) if w is int or w is float else 0))

func _live() -> bool: return on and Battle.active and not Battle.attract and (Battle.sword_start or ask) and KsNet.rival == null and Battle.state != "victory" and Battle.state != "defeat"

func live() -> int: return n if Battle.total_time - last_t <= GAP else 0
func left() -> float: return clampf(1.0 - (Battle.total_time - last_t) / GAP, 0.0, 1.0)

static func mark_at(i: int) -> int: return MARKS[i] if i < MARKS.size() else int(MARKS[-1]) << (i - MARKS.size() + 1)

func kill(tower: bool) -> void:
	if not _live(): return
	if live() == 0: n = 0; next_mark = 0
	n += 1; mine += 1; last_t = Battle.total_time
	best = maxi(best, n)
	if n >= mark_at(next_mark):
		next_mark += 1
		_mark(mini(next_mark - 1, MEND.size() - 1), tower)
	if _was_last(): _last_blow()

func _mark(i: int, tower: bool) -> void:
	var C := Nb.node("Captain")
	var who: Object = Nb.v("Possess", "active") if tower else C
	if who == null: return
	Loot.call_in(float(who.x), float(who.z), PULL, who)
	if not tower:
		if C.pilot == null and C.mode != "down": C.hp = minf(C.hp_max, C.hp + C.hp_max * float(MEND[i]))
		KsU.fx(&"ring", [C.x, C.y + 0.2, C.z, 2.6 + i * 0.8, [1.6, 1.2, 0.5], 0.4])
	KsU.sfx("drum", {"possessed": true, "gainK": 0.7 + 0.15 * i})
	Bus.emit("streakMark", mark_at(next_mark - 1))

## the wave's last foe was his: half a second of slow motion, unless he is busy with something the clock would spoil
func _last_blow() -> void:
	var C := Nb.node("Captain")
	if Nb.node("Game").get_tree().paused or UI.mode != "none" or UI.choice_open or C.mode == "down" or C.iframe_t > 0.0: return
	Nb.do("Game", "slow_mo", [0.5, 0.3, true])

## did that blow end the wave? (nobody left on the field, nobody still to come)
func _was_last() -> bool:
	if Battle.state != "wave" or Battle.spawners.size() or not Enemies._spill_q.is_empty() or Enemies.list.size() > 40: return false
	for e in Enemies.list: if e.alive and e.id != "golden": return false
	return not (Frac.owed > 0)

func _wave_new() -> void:
	host_paid = 0
	best = live(); mine = 0
	var S: Dictionary = Battle.stats
	kills0 = int(S.get("kills", 0)); batter0 = float(S.get("batter", 0.0)); gold0 = float(S.get("gold", 0.0))

func _held(w: int) -> void:
	if not _live() or w <= 0: return
	var S: Dictionary = Battle.stats
	var all := int(S.get("kills", 0)) - kills0
	if all <= 0: return
	var bits: Array = ["You broke %d of %d foes" % [mini(mine, all), all]]
	var friend: bool = KsNet.co != null and KsNet.co.in_it   # one purse for two: the host judges and pays, and tells the friend how much (KsCoop "held")
	var g := host_paid
	if not friend: g = maxi(HELD_MIN, roundi((float(S.get("gold", 0.0)) - gold0) * HELD_GOLD)) if float(S.get("batter", 0.0)) <= batter0 else 0
	if g > 0:
		if not friend:
			Loot.add_gold(g, 0, 0, true)
			if KsNet.co and KsNet.co.live: KsNet.co.link.say("held", g)
		bits.append("[color=#ffd27a]castle untouched, +%d gold[/color]" % g)
	if not Battle.free and w >= Battle.waves_total(): return   # the victory screen says it all
	Nb.do("Hud", "wave_held", [w, " · ".join(bits)])
