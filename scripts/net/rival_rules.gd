class_name KsRivalRules
extends RefCounted
## The numbers of Rival Castles, in one place for the real match, the computer rival and the balance runs (tests/rival_balance.gd).
## The purse has two uses: reinforce the towers, or send a pack to the rival. A pack raises the sender's own income for the rest of the
## match, so sending is an investment that leaves his gate barer now. Prices climb with every repeat and ease again as waves pass.

const WAVE_T := 45.0            # a wave every so many seconds on both sides, broken or not
const FIRST_T := 20.0
const WARN := 5.0               # a pack is announced this long before it comes out of the woods
const PACKS := [
	{"id": "swarm", "name": "Swarm", "icon": "m_wave", "key": "X", "price": 0.45, "load": 0.42, "income": 0.2},
	{"id": "rams", "name": "Rams", "icon": "m_ram", "key": "C", "price": 0.9, "load": 0.95, "income": 0.15},
	{"id": "warlord", "name": "Warlord", "icon": "m_boss", "key": "N", "price": 1.7, "load": 1.9, "income": 0.1}]
const REPEAT := 1.3            # each repeat of a pack costs this much more
const REPEAT_EASE := 1.2        # repeats forgotten a wave
const LEAN := 25.0               # foes of a pack pay the one they attack a 25th of the usual gold and experience: a pack must not feed him
const PURSE0 := 60.0
const MEND := 0.02               # of the castle, at most, comes back a wave: a dent lasts

static func camp_wave(n: int) -> int: return 2 + 3 * (n - 1)          # which campaign wave the n-th one is: three steps at a time
static func swell(n: int) -> float: return pow(1.15, n - 1)        # and bigger than there: a match should end within a quarter of an hour
static func base(n: int) -> float: return 60.0 * pow(1.22, n - 1)      # gold a wave brings by itself
static func price(k: int, n: int, reps: float) -> int: return roundi(PACKS[k].price * base(n) * pow(REPEAT, reps))
static func raise_(k: int, n: int, reps := 0.0) -> float: return PACKS[k].price * base(n) * float(PACKS[k].income) / pow(REPEAT, reps)   # the same pack again raises it less

## one side's money: used by the player's side, the test players and the computer
class Purse extends RefCounted:
	var extra := 0.0            # gold a wave from packs sent so far
	var reps := [0.0, 0.0, 0.0]
	var sent := 0
	var spent := 0.0
	func price(k: int, n: int) -> int: return KsRivalRules.price(k, n, reps[k])
	func gain(k: int, n: int) -> float: return KsRivalRules.raise_(k, n, reps[k])
	func income(n: int) -> int: return roundi(KsRivalRules.base(n) + extra)
	func bought(k: int, n: int) -> void:
		spent += price(k, n); extra += KsRivalRules.raise_(k, n, reps[k]); reps[k] += 1.0; sent += 1
	func wave() -> void:
		for i in 3: reps[i] = maxf(0.0, reps[i] - KsRivalRules.REPEAT_EASE)

## who spends how. "guard": all on his towers; "raid": all on packs; "mixed": invests early, looks to his gate when it is hurt or
## crowded, and strikes when the rival is weak. Returns 0..2 = send that pack, 3 = towers, -1 = wait
class Plan extends RefCounted:
	var kind := "mixed"
	var share := 0.45           # of his gold for packs
	var on_packs := 0.0
	var on_towers := 1.0
	var rng := RandomNumberGenerator.new()
	var _want := -9             # what he is saving for
	func _init(k := "mixed", seed_ := 1) -> void:
		kind = k; rng.seed = seed_
		share = rng.randf_range(0.38, 0.5)
	func pick(n: int, me: float, him: float, pressed: bool) -> int:
		if _want == -9:
			var send := false
			match kind:
				"guard": send = false
				"raid": send = true
				_:
					var s := share
					if n <= 3: s = 0.6
					if me < 0.55 or pressed: s = 0.12
					elif him < 0.45: s = 0.8
					send = on_packs / (on_packs + on_towers) < s
			_want = 3
			if send:
				var r := rng.randf()
				_want = (0 if r < 0.5 else 1 if r < 0.85 else 2) if him > 0.4 else (1 if r < 0.4 else 2)
		return _want
	func did(k: int, cost: float) -> void:
		if k == 3: on_towers += cost
		else: on_packs += cost
		_want = -9
