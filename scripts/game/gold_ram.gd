extends RefCounted
## The golden ram (Dec 24, thread "Find ways to make the game more fun"; HANDOFF "Streaks, waves held, what comes next"): every fourth wave a small gilded
## runaway races along one of the roads. It loses coins as it runs; break it and it bursts into a heap of them, or it slips away before the wall.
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
const SPEED := 5.0       # m/s: he runs 10
const LIFE := 14.0       # of his bare blow (Captain.dmg_base): a few good hits
const PAY := 0.4         # the heap: of the gold the last wave brought
const PAY_MIN := 40
const COINS := 24
const TRAIL := 0.012     # of the heap's worth, once a second while it runs
const SLIP := 14.0       # m before the outermost wall it is gone

var on := true           # tests compare battles without it
var ask := false          # tests: also in a battle the bot builds (Battle.sword_start is off there)
var e: Foe = null        # the one on the field
var pay := 0
var broken := 0          # tests
var slipped := 0
var _due := -1.0
var _gold0 := 0.0
var _earned := 0.0
var _drip := 0.0
var _glint := 0.0
var shine: MultiMeshInstance3D = null   # its light (scripts/fx/ram_shine.gd)

func _init() -> void:
	var d: Dictionary = Enemies.def_of(AS).duplicate(true)
	d.merge({"id": ID, "as": AS, "name": "Golden Ram", "speed": SPEED, "col": ["#c98a1c", "#ffd35a", "#fff0b0"]}, true)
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
	if KsNet.co and KsNet.co.in_it: return
	if e.s > e.path.L - (Castle.outer_r() - Castle.R_WALL) - SLIP:
		if KsNet.co and KsNet.co.live: KsNet.co.slip(e)
		e.alive = false; _slip()

func let_out() -> void:
	if e != null or Battle.paths.is_empty(): return
	var p: GamePath = Battle.paths[randi() % Battle.paths.size()]
	var C := Nb.node("Captain")
	var life: float = LIFE * maxf(1.0, float(C.dmg_base) if C else 1.0)
	Enemies.spawn(ID, p, maxf(0.0, p.ext_s - BACK), 0.0, {"hp_mul": life / float(Enemies.defs[ID].hp), "spd_mul": 1.0, "scale": 1.5})

func _out(f: Foe) -> void:
	e = f; f.smoke = true; f.ignore_block = true; f.wave_idx = Battle.wave
	pay = maxi(PAY_MIN, roundi(_earned * PAY)); _drip = 1.0; _glint = 0.0
	if shine: shine.foe = f
	KsU.sfx("drum", {"possessed": true, "gainK": 0.6})
	var T: Dictionary = Save.data.tutorial
	Nb.do("Hud", "tell", ["A golden ram is loose" if T.get("goldRam") else "A golden ram is loose. Break it before it slips away", "gold"])
	T.goldRam = 1

func _burst(f: Foe) -> void:
	if f != e: return
	e = null; broken += 1
	var y := f.y + 0.8
	Loot.fountain(f.x, y, f.z, pay, COINS)
	if shine: shine.burst(Vector3(f.x, y, f.z))
	KsU.fx(&"sparks", [f.x, y, f.z, 26, 7.0, [4.0, 2.8, 0.8], 0.7, 0.1]); KsU.fx(&"ring", [f.x, f.y + 0.2, f.z, 3.0, [2.4, 1.7, 0.5], 0.45])
	KsU.sfx("drum", {"possessed": true, "gainK": 0.9}); Bus.emit("goldRam", pay)

func _slip() -> void:
	var f := e; e = null; slipped += 1
	KsU.fx(&"sparks", [f.x, f.y + 0.8, f.z, 14, 5.0, [4.0, 2.8, 0.8], 0.6, 0.08]); KsU.fx(&"smoke", [f.x, f.y + 0.6, f.z, 5, 1.2, [0.75, 0.66, 0.48], 0.45, 1.2, 1.0])
