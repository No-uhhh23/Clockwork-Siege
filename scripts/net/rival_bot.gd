class_name KsRivalBot
extends RefCounted
## The computer rival. Not a second battle: a castle on paper. Foes (measured in "waves' worth of life") queue at its walls, its
## towers and captain clear them at a pace its gold has bought, and what stands too long batters the walls. Its numbers are fitted to what
## the test players did in real matches (tests/rival_match.gd).

const R := preload("res://scripts/net/rival_rules.gd")
const CLEAR0 := 2.85             # first waves' worth cleared in a wave's time by the captain and towers nobody reinforces
const CLEAR_UP := 1.01          # growing a wave, as towers evolve by their kills and he levels
const CLEAR_K := 1.8            # more by gold: at the pace of someone who puts all he earns by himself into towers
const CLEAR_P := 1.0
const STAND := 0.6              # this much of a wave may stand before the walls suffer
const BITE := 0.008             # of the castle a second for each wave's worth over that
const BRACE := 1.2              # so many waves' worth of packs within about a wave
const GUARD := 1.18              # and while they come he stands at the gate himself
const KILLS := 1.5              # gold from foes broken, of a wave's base income, for each wave's worth

var purse := R.Purse.new()
var plan: KsRivalRules.Plan
var gold := R.PURSE0
var share := 1.0
var queue := 0.0
var inflow := 0.0               # a second, while a wave marches in
var in_t := 0.0
var into := 0.0                 # gold in towers
var due: Array = []             # [t, load]
var n := 0
var need := 1.0                 # gold a plain guard would have put in by now
var think := 0.0
var skill := 1.0
var heat := 0.0                 # packs that came lately, in waves' worth: he braces for more of them
var rng := RandomNumberGenerator.new()

func _init(kind := "mixed", seed_ := 1, skill_ := 1.0) -> void:
	plan = R.Plan.new(kind, seed_); rng.seed = seed_ + 77; skill = skill_

func foes() -> int: return roundi(queue * 30.0)

func wave(w: int) -> void:
	n = w; gold += purse.income(n) * minf(1.0, skill); purse.wave()   # (an easy rival earns less, a hard one never more)
	need += R.base(n) * (1.0 + KILLS)
	share = minf(1.0, share + R.MEND)
	queue *= R.swell(maxi(1, n - 1)) / R.swell(n)
	var L := (rng.randf_range(1.3, 1.9) if rng.randf() < 0.3 else rng.randf_range(0.7, 1.1))   # some waves are nastier than others
	inflow = L / 20.0; in_t = 20.0

func hit(k: int, _n: int) -> void: due.append([R.WARN, float(R.PACKS[k].load)]); heat += float(R.PACKS[k].load)

func pace() -> float:   # in the present wave's worth a second
	return skill * (GUARD if heat > BRACE else 1.0) * CLEAR0 * pow(CLEAR_UP, n - 1) * (1.0 + CLEAR_K * pow(into / need, CLEAR_P)) / R.swell(maxi(1, n)) / R.WAVE_T

func step(dt: float, m: Object) -> void:
	if n < 1: return
	heat *= exp(-dt / R.WAVE_T)
	if in_t > 0.0: in_t -= dt; queue += inflow * dt
	for i in range(due.size() - 1, -1, -1):
		due[i][0] -= dt
		if due[i][0] <= 0.0: queue += due[i][1]; due.remove_at(i)
	var c := minf(queue, pace() * dt)
	queue -= c; gold += c * KILLS * R.base(n) * minf(1.0, skill)
	share -= minf(0.012, maxf(0.0, queue - STAND) * BITE) * dt   # (never gone in a blink)
	think -= dt
	if think > 0.0: return
	think = rng.randf_range(0.8, 2.2)
	var braced := heat > BRACE   # pack after pack: most of the gold goes to the towers, the rest hits back at a gate nobody reinforces
	var k := 3 if braced and plan.on_packs > 0.5 * plan.on_towers else plan.pick(n, share, m.my_share(), queue > STAND and not braced)
	if k == 3:
		var a := minf(gold, (1.0 if braced else 0.35) * R.base(n))
		if gold >= 0.2 * R.base(n): gold -= a; into += a; plan.did(3, a)
	elif gold >= purse.price(k, n):
		var p := purse.price(k, n)
		gold -= p; purse.bought(k, n); plan.did(k, p); m.receive(k)
