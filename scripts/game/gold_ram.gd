extends RefCounted
## The golden ram (Dec 24, thread "Find ways to make the game more fun"; HANDOFF "Streaks, waves held, what comes next"): every fourth wave a small gilded
## runaway races in along one of the roads. Jan 1, 2027 (Noah: "it should be fast and have a lot of health and eventually drive away. but it should carry
## a ton of wealth"): it tears up and down before the walls for STAY s, faster than he runs and slower than he sprints, then drives off the way it came.
## Its life is so many seconds of his best weapon's fire, and it loses it at a set pace at most, so no weapon or tower breaks it at one blow. Each
## quarter of it gone knocks a spill of coins off it: it reels, then bolts. Break it and it bursts into the heap.
## It never harms anything and nothing waits for it: the wave ends without it (Battle.update), it runs on into the break. Towers let it be (it counts as
## veiled, and Enemies.find passes it by), so catching it is his: on foot, or from a tower's seat. Not in Rival Castles, not saved.
## Co-op: the host lets it out and says when it is gone (KsCoop "slip"); each copy shows its own coins, the host's purse counts. Game.gold_ram.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const ID := "golden"
const AS := "kohitsuji"  # whose shape it wears
const FIRST := 5
const EVERY := 4         # waves 5, 9, 13 ... (dares fall on the even ones)
const WAIT := 8.0        # s into the wave
const BACK := 70.0       # m before the banners
const SPEED := 12.0      # m/s: he runs 10, sprints 15
const BOLT := [16.5, 1.5] # m/s, s: after each spill
const REEL := [3.0, 1.1] # m/s, s: the moment before it, when it is easy to hit
const ACC := 15.0        # m/s2: it slows into its turns
const TURN := 6.5        # rad/s
const STAY := 46.0       # s from the banners until it makes off
const LAP := [55.0, 80.0] # m before its near turn it turns again
const LIFE := 12.0       # s of his best weapon's fire on a foe that stands still (edge())
const MIN_T := 15.0      # s: no faster than this, whatever strikes it (Enemies.damage)
const POOL := 0.1        # of its life at most in one blow
const TOWERS := 0.25     # of their harm is what towers do that nobody sits in (their blasts and fields; none aims at it)
const PAY := 2.0         # all it carries: of the gold the last wave brought
const PAY_MIN := 160
const SPILL := 0.15      # of that, at 3/4, 1/2 and 1/4 of its life: the rest is the heap
const COINS := 34
const GEMS := ["diamond", "emerald", "sapphire", "ruby", "emerald", "diamond", "sapphire", "ruby"]   # in the heap, GEM_K of its worth
const GEM_K := 0.3
const TRAIL := 0.003     # of what it carries, once a second while it runs
const SLIP := 14.0       # m before the outermost wall it turns back
## what one line's weapon does to a single foe a second, in his bare blows (Captain.dmg_base), at level 0; it doubles every 11 levels (tests/arms_power.gd)
const EDGE := {"blade": 22.0, "bow": 22.0, "axe": 20.0, "hammer": 18.0, "spear": 13.0, "sling": 12.0}

var on := true           # tests compare battles without it
var ask := false          # tests: also in a battle the bot builds (Battle.sword_start is off there)
var e: Foe = null        # the one on the field
var pay := 0
var broken := 0          # tests
var slipped := 0
var _due := -1.0
var _gold0 := 0.0
var _earned := 0.0
var v := 0.0             # m/s along the road, below 0 on the way out
var dir := 1.0
var leaving := false
var _turn := 0.0         # where on the road it turns next
var _stay := 0.0
var _reel := 0.0
var _bolt := 0.0
var _spilt := 0
var _yaw := 0.0
var _s0 := 0.0
var _drip := 0.0
var _glint := 0.0
var shine: MultiMeshInstance3D = null   # its light (scripts/fx/ram_shine.gd)

func _init() -> void:
	var d: Dictionary = Enemies.def_of(AS).duplicate(true)
	d.merge({"id": ID, "as": AS, "name": "Golden Ram", "speed": 0.0, "col": ["#c98a1c", "#ffd35a", "#fff0b0"]}, true)
	Enemies.defs[ID] = d   # (not in the foes' table: no codex page, no wave picks it)
	Bus.on("battleStart", func(_a = null, _b = null, _c = null):
		e = null; _due = -1.0; _gold0 = _gold(); _earned = 0.0
		if not Battle.attract:
			Enemies._kind(ID)
			if shine == null: shine = load("res://scripts/fx/ram_shine.gd").new(); FX.add_child(shine)
			shine.warm())
	Bus.on("waveStart", func(w = null, _b = null, _c = null):
		_gold0 = _gold(); _due = WAIT if (w is int or w is float) and _wave(int(w)) else -1.0)
	Bus.on("waveClear", func(_w = null, _b = null, _c = null): _earned = _gold() - _gold0; _due = -1.0)
	Bus.on("foeSpawn", func(f = null, _b = null, _c = null): if f is Foe and f.id == ID: _out(f))
	Bus.on("foeDeath", func(f = null, _b = null, _c = null): if f is Foe and f.id == ID: _burst(f))

func _gold() -> float: return float(Battle.stats.get("gold", 0.0))
func _wave(w: int) -> bool: return w >= FIRST and w % EVERY == 1 and (Battle.free or w < Battle.waves_total())
func _live() -> bool: return on and Battle.active and not Battle.attract and (Battle.sword_start or ask) and KsNet.rival == null

## once a battle step, on both copies
func step(dt: float) -> void:
	if _due > 0.0 and Battle.state == "wave":
		_due -= dt
		if _due <= 0.0 and _live() and not (KsNet.co and KsNet.co.in_it): let_out()
	if e == null: return
	if not e.alive: _slip(); return   # (broken ones are let go in _burst: this one was taken off the field)
	e.smoke = true; e.reveal_t = 0.0; e.smoke_until = 0.0   # what unveils foes for the towers must not turn them all on it
	if e.blocker: e.blocker.release(e); e.blocker = null
	_drip -= dt; _glint -= dt
	if _drip <= 0.0:
		_drip += 1.0; Loot.drop_coins(e.x, e.y + 0.8, e.z, maxf(1.0, pay * TRAIL), 1)
	if _glint <= 0.0:
		_glint += 0.075
		if shine: shine.glitter(Vector3(e.x + randf_range(-0.7, 0.7), e.y + randf_range(0.4, 2.2), e.z + randf_range(-0.7, 0.7)), Vector3(0, 0.5, 0))
	var q := ceili(4.0 * e.hp / e.max_hp)
	while _spilt < 4 - q and _spilt < 3: _spilt += 1; _spill()
	var mirror: bool = KsNet.co and KsNet.co.in_it
	if mirror:   # the host drives it
		v = lerpf(v, (e.s - _s0) / maxf(1e-3, dt), 1.0 - exp(-6.0 * dt)); _s0 = e.s
		if absf(v) > 1.5: dir = signf(v)
	else: _drive(dt)
	if e == null: return
	# the foes' own step only knows the way to the castle: on the way out it is turned round here
	e.dist += absf(v) * dt if not mirror else 0.0
	_yaw = FoeMath.ang_approach(_yaw, atan2(e.tx * dir, e.tz * dir), TURN * dt)
	e.yaw = _yaw; e.bend = 0.0; e.lean = 0.0

func _drive(dt: float) -> void:
	_stay -= dt; _bolt = maxf(0.0, _bolt - dt)
	if _reel > 0.0:
		_reel -= dt
		if _reel <= 0.0: _bolt = BOLT[1]
	var near: float = e.path.L - (Castle.outer_r() - Castle.R_WALL) - SLIP
	if _stay <= 0.0 and not leaving:
		leaving = true; dir = -1.0; Nb.do("Hud", "tell", ["The golden ram is making off with its gold", "gold"])
	elif not leaving and (e.s - minf(_turn, near)) * dir >= 0.0:
		dir = -dir
		_turn = near - randf_range(0.0, 12.0) if dir > 0.0 else maxf(minf(e.path.ext_s + 4.0, near - 30.0), near - randf_range(LAP[0], LAP[1]))
	var want: float = REEL[0] if _reel > 0.0 else BOLT[0] if _bolt > 0.0 else SPEED
	if e.stun_t > 0.0 or e.stagger_t > 0.0: want *= 0.5   # it can be slowed, never nailed down
	want *= maxf(0.7, e.slow_mul)
	v = move_toward(v, want * dir, ACC * dt * (1.6 if _reel > 0.0 else 1.0)); e.s = clampf(e.s + v * dt, 0.0, near + 3.0)
	if leaving and e.s <= maxf(0.5, e.path.ext_s - BACK * 0.6):
		if KsNet.co and KsNet.co.live: KsNet.co.slip(e)
		e.alive = false; _slip()

## a quarter of its life is gone: coins fly off it, it reels and bolts
func _spill() -> void:
	_reel = REEL[1]; _bolt = 0.0
	Loot.fountain(e.x, e.y + 0.9, e.z, pay * SPILL, 9)
	KsU.fx(&"sparks", [e.x, e.y + 0.8, e.z, 18, 6.0, [4.0, 2.8, 0.8], 0.6, 0.09]); KsU.fx(&"ring", [e.x, e.y + 0.2, e.z, 2.2, [2.4, 1.7, 0.5], 0.35])
	KsU.sfx("shellClank", {"x": e.x, "z": e.z})

## Enemies.damage: what of a blow gets through
func share(src: Variant) -> float: return TOWERS if src is Tower and Possess.active != src else 1.0

## his best weapon's harm a second to one foe
func edge() -> float:
	var C := Nb.node("Captain"); var best: float = EDGE.blade
	for k in EDGE: best = maxf(best, EDGE[k] * pow(2.0, Arms.lv(k) / 11.0))
	return best * maxf(1.0, float(C.dmg_base) if C else 1.0)

func let_out() -> void:
	if e != null or Battle.paths.is_empty(): return
	var p: GamePath = Battle.paths[randi() % Battle.paths.size()]
	Enemies.spawn(ID, p, maxf(0.0, p.ext_s - BACK), 0.0, {"hp_mul": LIFE * edge() / float(Enemies.defs[ID].hp), "spd_mul": 1.0, "scale": 1.5})

func _out(f: Foe) -> void:
	e = f; f.smoke = true; f.ignore_block = true; f.wave_idx = Battle.wave
	pay = maxi(PAY_MIN, roundi(_earned * PAY)); _drip = 1.0; _glint = 0.0
	v = SPEED; dir = 1.0; leaving = false; _reel = 0.0; _bolt = 0.0; _spilt = 0; _yaw = f.yaw; _s0 = f.s
	_turn = f.path.L - (Castle.outer_r() - Castle.R_WALL) - SLIP - randf_range(0.0, 12.0); _stay = STAY + (f.path.ext_s - f.s) / SPEED
	if shine: shine.foe = f
	KsU.sfx("drum", {"possessed": true, "gainK": 0.6})
	var T: Dictionary = Save.data.tutorial
	Nb.do("Hud", "tell", ["A golden ram is loose" if T.get("goldRam") else "A golden ram is loose. Break it before it drives off", "gold"])
	T.goldRam = 1

func _burst(f: Foe) -> void:
	if f != e: return
	e = null; broken += 1
	var y := f.y + 0.8
	var heap := pay * (1.0 - SPILL * _spilt)
	Loot.fountain(f.x, y, f.z, heap * (1.0 - GEM_K), COINS); Loot.fountain_gems(f.x, y, f.z, heap * GEM_K, GEMS)
	if shine: shine.burst(Vector3(f.x, y, f.z))
	KsU.fx(&"sparks", [f.x, y, f.z, 26, 7.0, [4.0, 2.8, 0.8], 0.7, 0.1]); KsU.fx(&"ring", [f.x, f.y + 0.2, f.z, 3.0, [2.4, 1.7, 0.5], 0.45])
	KsU.sfx("drum", {"possessed": true, "gainK": 0.9}); Bus.emit("goldRam", pay)
	Nb.do("Hud", "tell", ["The golden ram is broken: %d gold" % pay, "gold"])

func _slip() -> void:
	var f := e; e = null; slipped += 1
	KsU.fx(&"sparks", [f.x, f.y + 0.8, f.z, 14, 5.0, [4.0, 2.8, 0.8], 0.6, 0.08]); KsU.fx(&"smoke", [f.x, f.y + 0.6, f.z, 5, 1.2, [0.75, 0.66, 0.48], 0.45, 1.2, 1.0])
