class_name KsBossRun
extends "res://scripts/net/rival.gd"
## Boss Run (Dec 24): the ten great engines one after another on one field, against the clock. His own level, gear and weapons, a small
## castle at his back that must not fall, three hearts for the whole run. An engine's life goes by what his own arm can do (power()), and
## their blows already take a share of his health, so a run is as long and as hard for a new captain as for an old one, and times compare.
## Between two engines he takes one card: his health back, or a power that lasts the run. An engine beaten without a fall earns its heart.
## It stands where a Rival Castles match stands (KsNet.rival): the campaign's save is laid aside, and nothing but the record comes back.

const KsU := preload("res://scripts/combat/ks.gd")
const FIELD_REALM := 0
const ORDER := ["karasu", "wanyudo", "ushioni", "ozaru", "raijin", "gasha", "kagutsu", "mukuro", "kikkosha", "tekkosen"]
const SECS := [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 20.0, 23.0]   # an engine's life: this long under his blows without a pause
const FIRST_BREATH := 5.0
const DEAL_IN := 1.6     # s after an engine falls, the cards are dealt (time stands still under them)
const BREATH := 4.0
const HEAL := 0.25       # of his health, as an engine falls
## the cards: [id, name, line, picture, colour, powers lent (Armory.power's names), melee only, times it can be taken]. pct = of what he has now
const CARDS := [
	["mend", "Mend", "All your health back", "br_mend", "#7fd08a", {}, false, 9],
	["edge", "Whetstone", "+20% damage", "br_whet", "#ff8a5a", {"dmg_pct": 0.2}, false, 2],
	["plate", "Iron Plates", "-20% damage taken", "m_armor", "#b9c4d6", {"armor_pct": 0.25}, false, 2],
	["glass", "Glass Blade", "+45% damage, but +30% damage taken", "br_glass", "#ff5a6a", {"dmg_pct": 0.45, "armor_pct": -0.23}, false, 1],
	["wind", "Wind Step", "Dodge again twice as soon", "br_wind", "#8fe0d0", {"windStep": 1.0}, false, 1],
	["hop", "Tengu Hop", "Jump once more in the air", "br_hop", "#c9a0ff", {"tenguHop": 1.0}, false, 1],
	["fire", "Fire Wave", "Every second swing sets the ground ahead alight", "br_fire", "#ffa040", {"fireWave": 1.0}, true, 1],
	["burn", "Pitch", "Your hits leave a burn", "x_oil", "#e0803a", {"burn": 1.0}, false, 1],
	["spring", "Spring Water", "Health comes back while you fight", "br_spring", "#7fc8ff", {"regen_pct": 0.012}, false, 1],
	["reach", "Long Arm", "Your swings reach further", "a_spear", "#e6d6a0", {"reach": 1.2}, true, 1],
	["stand", "Rooted", "Blows no longer stagger you", "br_root", "#d0a878", {"unbreakable": 1.0, "ironGuard": 1.0}, false, 1]]
## how each strikes, and the way out: said as it comes, until he has broken it once in a run
const TELLS := {
	"karasu": "Its wings spread wide, then iron feathers fly: leave the red rings",
	"wanyudo": "It rears up, then rolls straight ahead: step to the side",
	"ushioni": "Its head draws back, then it spits venom: leave the red rings and the green pools",
	"ozaru": "Its tail bends far back, then hurls a boulder: stay close under it",
	"raijin": "Both drumsticks rise, then lightning falls: leave the red rings",
	"gasha": "Both hands rise, then slam down in front of it: get behind it",
	"kagutsu": "The door in its chest opens, then fire pours out: get to its side",
	"mukuro": "The great sword rises, then falls in a straight line: step to the side",
	"kikkosha": "Drawn into its shell it hardly feels a blow: cut down its brood until it comes out",
	"tekkosen": "With each third of its life gone it marches faster and calls more beasts: finish it fast"}
const AWAY := 62.0       # m of road between an engine and the wall as it comes
const ARMOR := 150.0     # no captain goes in with less
const WALL := 5.0        # the little castle holds this much longer
const FAR := 11.0        # m past its feet: farther off than this he is shelled, so a bow is no free pass
const SHELL := {"every": 2.6, "fly": 1.0, "r": 3.6, "hurt": 0.34}
const LINES := {         # damage a second to one foe over dmg_base at weapon levels 0, 20, 40, 48 (tests/arms_power.gd, HANDOFF "Levelling and weapon power")
	"blade": [26, 90, 404, 524], "hammer": [26, 81, 235, 324], "axe": [24, 88, 392, 510], "bow": [19, 77, 165, 310], "sling": [18, 42, 150, 225], "spear": [17, 56, 198, 293]}
const MELEE := ["blade", "hammer", "axe", "spear"]

var i := 0               # the engine he faces, or the next one
var foe: Foe = null
var breath := 0.0
var falls := 0
var splits: Array = []   # seconds each took
var best := {}           # the record as it stood: {n, reach, time}
var record := false
var hud: Control = null
var clean := 0           # a bit for each engine beaten without a fall in this run
var took := {}           # card id -> how often
var dealt: Array = []    # the cards on the table (indexes of CARDS)
var arm := 0.0           # power() as the run began: an engine's life does not grow with his cards
var _deal_t := -1.0
var _shells: Array = []
var _far_t := 0.0
var _was := Vector2.ZERO
var _end_t := -1.0       # the last heart is gone: this long he still lies there
var _falls0 := 0
var _t0 := 0.0

func _ready() -> void: _when_ready()

func _when_ready() -> void:
	while Game.state != "title" or Game._loading_up(): await get_tree().process_frame
	begin()

## what his arm does in a second to one foe, at best
static func power(C: Node, A: Node) -> float:
	var L: Array = LINES.get(A.main(), LINES.blade); var l: float = A.lv(A.main())
	var k := 0 if l < 20.0 else 1 if l < 40.0 else 2; var x: Array = [0.0, 20.0, 40.0, 48.0]
	var f := clampf((l - x[k]) / (x[k + 1] - x[k]), 0.0, 1.0)
	return C.dmg_base * float(L[k]) * pow(float(L[k + 1]) / L[k], f)

func begin() -> void:
	if _snap == null: _snap = Save.data
	best = record_of(_snap)
	Save.dev_on = true
	var S: Dictionary = (_snap as Dictionary).duplicate(true)
	S.settings.intros = false; S.settings.tips = false; S.settings.autoWave = false; S.settings.hints = false
	S.story = {"intro": KsStory.VER}; S.run = null; S.checks = {}; S.castle = Save.fresh_castle(); S.ngp = 0
	Save.data = S
	Bus.emit("saveSwapped"); Castle.sim_p = null; Armory._pw = null
	i = 0; foe = null; breath = FIRST_BREATH; falls = 0; splits.clear(); T = 0.0; won = null; record = false; n = 0; clean = 0; took.clear(); dealt.clear(); _deal_t = -1.0; _end_t = -1.0
	Armory.boons.clear(); Armory._pw = null
	Game.start_battle(FIELD_REALM, null)
	Battle.prep_started = true; Battle.state = "between"; Battle.unlock_idx = 1; Battle.next_wave = {}
	if Captain.armor < ARMOR: Armory.boons.armor = ARMOR - Captain.armor; Armory._pw = null; Captain.refresh_stats()   # light gear is made up for
	arm = power(Captain, Arms)
	if hud: hud.queue_free()
	hud = load("res://scripts/hud/boss_run_hud.gd").new(); hud.setup(self); Hud.root.add_child(hud)
	on = true

func step(dt: float) -> void:
	if not on: return
	Battle.between_t = 99.0; Battle.bonus_t = 0.0; Battle.hearts = maxi(0, Battle.CAP_HEARTS - falls); Battle.rights = 0
	if _end_t > 0.0:
		_end_t -= dt
		if _end_t <= 0.0: _end(false)
		return
	if foe != null:
		T += dt
		if not foe.alive: _down()
		else: _far(dt)
		return
	if _deal_t > 0.0:
		_deal_t -= dt
		if _deal_t <= 0.0: _deal()
		return
	if breath > 0.0:
		breath -= dt
		if breath <= 0.0: _come()

func _come() -> void:
	var P: Array = Battle.paths; var at := Vector2(Captain.x, Captain.z); var p: GamePath = P[0]; var bd := 1e9
	for q: GamePath in P:   # the road's end nearest to him: no long way to the fight
		var o := GamePath.Out.new(); q.at(maxf(0.0, q.L - AWAY), 0.0, o); var d := at.distance_to(Vector2(o.x, o.z))
		if d < bd: bd = d; p = q
	Battle.wave = i + 1; Battle.state = "wave"; Battle.wave_time = 0.0
	Battle.wave_data = {"w": i + 1, "groups": [], "boss": ORDER[i], "boss_gate": 0, "gates": [0], "spd_mul": 1.0, "hp_mul": 1.0}
	var d: Dictionary = Enemies.def_of(ORDER[i])
	foe = Enemies.spawn(ORDER[i], p, maxf(0.0, p.L - AWAY), 0.0, {"hp_mul": SECS[i] * arm / float(d.hp)})
	foe.wave_idx = i + 1; n = i + 1; _t0 = T; _far_t = SHELL.every; _shells.clear(); _falls0 = falls
	Hud.banner("", str(d.get("title", d.name)), "", "boss")
	if hud:
		hud.row.queue_redraw()
		if i >= int(best.reach): hud.tell(TELLS[ORDER[i]])

## he keeps out of its reach: every few seconds a shell comes over to where he is going. A ring shows the place a second before; aside or a dodge
func _far(dt: float) -> void:
	var at := Vector2(Captain.x, Captain.z); var go := (at - _was) / maxf(dt, 1e-3); _was = at
	for s in _shells.duplicate():
		s.t -= dt; s.ring -= dt
		if s.ring <= 0.0:
			s.ring = 0.2; FX.ring(s.p.x, s.p.y + 0.2, s.p.z, SHELL.r * (0.6 + 0.5 * s.t / SHELL.fly), [3.6, 0.5, 0.25], 0.3)
		if s.t > 0.0: continue
		_shells.erase(s)
		FX.explosion(s.p.x, s.p.y + 0.4, s.p.z, SHELL.r * 0.8); Ground.mark("crack", s.p.x, s.p.z, SHELL.r * 0.8, {"life": 12})
		Sfx.play("siegeHit", {"x": s.p.x, "z": s.p.z, "size": "XL"})
		if at.distance_to(Vector2(s.p.x, s.p.z)) < SHELL.r and Captain.alive(): Captain.hurt(Captain.hp_max * SHELL.hurt, foe)
	if not Captain.alive() or foe.stun_t > 0.0 or at.distance_to(Vector2(foe.x, foe.z)) < float(foe.def.get("rad", 3.0)) * foe.scale + FAR:
		_far_t = maxf(_far_t, SHELL.every * 0.7); return
	_far_t -= dt
	if _far_t > 0.0: return
	_far_t = SHELL.every
	var to := at + go.limit_length(12.0) * SHELL.fly * randf_range(0.5, 1.0)
	var p := Vector3(to.x, KsU.ground_y(to.x, to.y), to.y); var top := Vector3(foe.x, foe.y + float(foe.def.get("center", 3.0)) * foe.scale * 1.5, foe.z)
	_shells.append({"p": p, "t": SHELL.fly, "ring": 0.0})
	FX.muzzle(top.x, top.y, top.z, 0.0, 1.0, 0.0, 2.0); FX.streak(top.x, top.y, top.z, p.x, p.y, p.z, [5, 2.4, 0.8], top.distance_to(p) / SHELL.fly, 0.22, 0.6)
	Sfx.play("kageWind", {"x": foe.x, "z": foe.z, "size": "XXL"})

func _down() -> void:
	_shells.clear()
	splits.append(T - _t0); foe = null; i += 1
	if falls == _falls0: clean |= 1 << (i - 1)
	for e: Foe in Enemies.list.duplicate(): if e.alive: Enemies.kill(e, null, {"no_split": true})   # its brood goes with it
	Enemies._spill_q.clear(); Spill.clear()
	Battle.state = "between"; Battle.gate = Battle.gate_max; breath = BREATH
	if Captain.mode != "down": Captain.hp = minf(Captain.hp_max, Captain.hp + Captain.hp_max * HEAL)
	if hud: hud.struck(i - 1)
	if i >= ORDER.size(): _end(true)
	else: _deal_t = DEAL_IN

## three cards: health if he lacks any, and powers he can still use
func _deal() -> void:
	var L: Array = []
	for k in range(1, CARDS.size()):
		var c: Array = CARDS[k]
		if int(took.get(c[0], 0)) >= int(c[7]) or (c[6] and not Arms.main() in MELEE): continue
		if int(c[7]) == 1 and c[5].keys().all(func(p): return not str(p).ends_with("_pct") and str(p) != "reach" and Armory.power(p) > 0.0): continue   # his gear has it already
		L.append(k)
	L.shuffle()
	dealt = L.slice(0, 2 if Captain.hp < Captain.hp_max * 0.9 else 3)
	if dealt.size() < 3: dealt.push_front(0)
	UI.choice("Take one", "%d of %d engines broken" % [i, ORDER.size()], dealt.map(func(k): return {"name": CARDS[k][1], "desc": CARDS[k][2], "ico": CARDS[k][3], "col": CARDS[k][4]}), take)
	UI.choice_back = _grab

func _grab() -> void:   # the mouse back to his view
	if Captain.ctl and Captain.player_input: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func take(at: int) -> void:
	if not on or at >= dealt.size(): return
	var c: Array = CARDS[dealt[at]]; dealt.clear(); _grab()
	took[c[0]] = int(took.get(c[0], 0)) + 1
	if c[0] == "mend": Captain.hp = Captain.hp_max
	for k in c[5]:
		var v: float = c[5][k]; var key: String = k
		match k:   # a share of what he has now, so a card is worth as much to every captain
			"dmg_pct": key = "dmg"; v *= 100.0 + Armory.power("dmg")
			"armor_pct": key = "armor"; v *= 100.0 + Captain.armor
			"regen_pct": key = "regen"; v *= Captain.hp_max
		Armory.boons[key] = float(Armory.boons.get(key, 0.0)) + v
	Armory._pw = null; Captain.refresh_stats()
	Sfx.play("upgrade")
	if hud: hud.took(c)

func fell() -> void:
	if not on: return
	falls += 1; Battle.hearts = maxi(0, Battle.CAP_HEARTS - falls)
	if falls >= Battle.CAP_HEARTS: _end_t = 1.6

func lost() -> void: _end(false)

func _end(win: bool) -> void:
	if not on: return
	on = false; won = win; foe = null
	if UI.choice_open: UI.close_choice()
	Battle.state = "victory" if win else "defeat"
	Sfx.play("victory" if win else "defeat")
	_note_record(win)
	over.emit(win)
	if hud: hud.result(win)

## the best so far: how many fell in one run, and the quickest full run
static func record_of(d: Variant) -> Dictionary:
	var r: Variant = d.get("bossrun") if d is Dictionary else null
	if not (r is Dictionary): r = {}
	var g := func(k: String) -> float: return float(r[k]) if r.get(k) is float or r.get(k) is int else 0.0
	return {"n": int(g.call("n")), "reach": clampi(int(g.call("reach")), 0, ORDER.size()), "time": maxf(0.0, g.call("time")), "clean": int(g.call("clean")) & 1023}

## it opens when the first realm is won (and stays open: a New Game+ clears the realms)
static func open(d: Dictionary) -> bool:
	return record_of(d).n > 0 or int(d.get("ngp", 0)) > 0 or d.get("maps", {}).values().any(func(m): return m is Dictionary and m.get("won", false))

## he has met this engine: in the campaign, in an earlier run, or in this one. The others stay strangers on the screen
func met(k: int) -> bool:
	return k < i or (k == i and foe != null) or (int(best.n) > 0 and k <= int(best.reach)) or (_snap is Dictionary and _snap.codex.enemies.has(ORDER[k]))

static func hearts_in(bits: int) -> int:
	var c := 0
	for k in ORDER.size(): c += bits >> k & 1
	return c

func _note_record(win: bool) -> void:
	if not (_snap is Dictionary): return
	var r := record_of(_snap); r.n += 1
	record = i > r.reach or (win and (r.time <= 0.0 or T < r.time))
	r.reach = maxi(r.reach, i); r.clean |= clean
	if win and (r.time <= 0.0 or T < r.time): r.time = snappedf(T, 0.1)
	_snap.bossrun = r
	var d := Save.data; var was := Save.dev_on
	Save.data = _snap; Save.dev_on = Game.dev._was_dev_save(); Save.persist()
	Save.data = d; Save.dev_on = was

func again() -> void: begin()
func _process(_dt: float) -> void: pass
func _unhandled_key_input(_ev: InputEvent) -> void: pass
func title() -> String: return "Boss Run · %d of %d" % [mini(i + 1, ORDER.size()), ORDER.size()]
func leave() -> void:
	if UI.choice_open: UI.choice_back = Callable(); UI.close_choice()
	Armory.boons.clear(); Armory._pw = null
	if hud and is_instance_valid(hud): hud.queue_free(); hud = null
	super.leave()
