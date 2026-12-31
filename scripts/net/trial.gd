class_name KsTrial
extends "res://scripts/net/rival.gd"
## Trials (Dec 24): every realm he has won keeps one short battle with a rule of its own: six waves on its field, a warlord in the last. A weapon is lent for it,
## and everybody brings the same captain and the same castle, so a trial is as hard in the first week as in the last, and it is about the rule, not about his level.
## It stands where a Rival Castles match stands (KsNet.rival): the campaign's save is laid aside; only the record (SAVE.trials) and the Weapon Upgrades of a first
## win come back. The realm's card on the campaign map opens it (KsCampaign).

const KsU := preload("res://scripts/combat/ks.gd")
## a realm each: [name, line, weapon line, its level (stages at 0, 10, 20, 30, 40), rule]. Rule: rights (towers), rate (how fast they fire), blade (his own blows),
## n / hp / spd (the foes), wall (blows on the castle), falls (he may fall so often), clock (s between waves, broken or not), hard (all foes' life: what makes the twelve fair)
const TRIALS := [
	["The Lone Blade", "No towers. Hold the road alone", "blade", 12, {"rights": 0, "blade": 2.0}],
	["Clockwork Flood", "Twice the foes, and a minigun", "bow", 22, {"rights": 2, "n": 2.0, "hp": 0.5}],
	["Big Game", "Few foes, each as tough as four", "hammer", 24, {"rights": 3, "n": 0.25, "hp": 4.0}],
	["Paper Castle", "Every blow on the castle counts double", "spear", 24, {"rights": 5, "wall": 2.0, "hard": 0.65}],
	["One Life", "Fall once and it is over", "axe", 32, {"rights": 3, "falls": 1}],
	["Against the Clock", "A new wave every 30 seconds", "sling", 22, {"rights": 4, "clock": 30.0}],
	["Hour of Towers", "Your own blows only scratch", "blade", 22, {"rights": 7, "blade": 0.15, "rate": 1.6}],
	["Forced March", "Foes come half again as fast", "sling", 42, {"rights": 4, "spd": 1.5}],
	["The Long Shot", "No towers. One rifle, tough foes, a long road", "spear", 34, {"rights": 0, "blade": 2.0, "n": 0.5, "hp": 2.0, "spd": 0.8, "hard": 0.45}],
	["Duel on the Bridges", "No towers. A handful of foes, each very tough", "axe", 44, {"rights": 0, "blade": 2.0, "n": 0.15, "hp": 6.0, "hard": 0.3}],
	["Ember Tide", "Twice the foes, a third faster", "hammer", 44, {"rights": 5, "n": 2.0, "hp": 0.5, "spd": 1.33}],
	["The Last Trial", "One life, a paper castle, foes on the run", "blade", 48, {"rights": 5, "falls": 1, "wall": 3.0, "spd": 1.25, "hard": 0.8}]]
const PAY := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3]   # Weapon Upgrades for a first win
const WAVES := 6
const FROM := 11                                       # the realm's waves it is made of: 11 to 16, without their dread foes and giants
const COUNT := [24, 30, 36, 42, 48, 36]                # foes a wave before the rule
const HP := [900.0, 1200.0, 1550.0, 2000.0, 2600.0, 2000.0]   # and their life all together
const LORD := 1500.0                                   # the warlord's, in the last
const LEVEL := 15                                      # the captain's
const ARM := 190.0                                     # what every lent weapon does in a second to one foe, before the rule (KsBossRun.power)
const ARMOR := 80.0
const PURSE := 500.0
const BREAK := 8.0

var falls := 0
var best := {}
var record := false
var paid := 0
var hud: Control = null
var _end_t := -1.0
var _made := 0

static func of(i: int) -> Array: return TRIALS[i]
static func rec_of(d: Variant, id: String) -> Dictionary:
	var a: Variant = d.get("trials") if d is Dictionary else null; var r: Variant = a.get(id) if a is Dictionary else null
	var t: Variant = r.get("time") if r is Dictionary else null
	return {"won": r is Dictionary and r.get("won", false) == true, "time": maxf(0.0, float(t)) if t is float or t is int else 0.0}
func rule() -> Dictionary: return TRIALS[realm][4]
func lives() -> int: return int(rule().get("falls", Battle.CAP_HEARTS))
## the lent weapon as the armory shows it: {name, ico}
static func lent(i: int) -> Dictionary:
	var q: Array = TRIALS[i]; var st: Array = Arms.PATHS[q[2]].stages
	return st[clampi(int(q[3]) / Arms.ARMS_FORM, 0, st.size() - 1)]

func _ready() -> void: _when_ready()
func _when_ready() -> void:
	while Game.state != "title" or Game._loading_up(): await get_tree().process_frame
	begin()

func begin() -> void:
	if _snap == null: _snap = Save.data
	var M: Dictionary = Waves.MAPS[realm]; var R: Dictionary = rule(); var q: Array = TRIALS[realm]
	best = rec_of(_snap, M.id)
	Save.dev_on = true
	var S: Dictionary = Save.fresh_save()
	S.settings = (_snap.settings as Dictionary).duplicate(true)
	S.settings.intros = false; S.settings.tips = false; S.settings.autoWave = false; S.settings.hints = false
	S.story = {"intro": KsStory.VER}; S.unlocked = 12
	S.castle = Castle.expected_castle(1, false); S.codex = (_snap.codex as Dictionary).duplicate(true)
	for l in range(1, LEVEL): S.capXp += Captain.cap_lv_need(l)
	Save.data = S
	var A: Dictionary = Arms.S(); A.got[q[2]] = 1; A.lv[q[2]] = int(q[3]); A.main = q[2]
	Bus.emit("saveSwapped"); Castle.sim_p = null; Armory.boons.clear(); Armory._pw = null
	n = 0; T = 0.0; won = null; record = false; paid = 0; falls = 0; _end_t = -1.0; _made = 0
	Game.start_battle(realm, null)
	Arms.sync()
	Battle.prep_started = true; Battle.state = "between"; Battle.unlock_idx = 1; Battle.next_wave = {}
	Loot.gold = PURSE
	if int(R.rights) > 0: Battle.grant_rights(int(R.rights))
	KsTrialNow.tower = float(R.get("rate", 1.0)); KsTrialNow.wall = float(R.get("wall", 1.0))
	if Captain.armor < ARMOR: Armory.boons.armor = ARMOR - Captain.armor
	Armory._pw = null; Captain.refresh_stats()
	var k := ARM / KsBossRun.power(Captain, Arms) * float(R.get("blade", 1.0))
	Armory.boons.dmg = (100.0 + Armory.power("dmg")) * (k - 1.0); Armory._pw = null; Captain.refresh_stats(); Captain.hp = Captain.hp_max
	_prep(20.0 if int(R.rights) > 0 else BREAK)
	if hud: hud.queue_free()
	hud = load("res://scripts/hud/trial_hud.gd").new(); hud.setup(self); Hud.root.add_child(hud)
	on = true

func _prep(t: float) -> void:
	Battle.next_wave = make(Battle.wave + 1); _made = Battle.wave + 1
	Battle.between_t = t; Battle.between_max = t; Battle.bonus_t = 0.0; Battle.bonus_max = 1.0

## the realm's own foes, their number and life set by the trial: every realm's field, none of its arithmetic
func make(w: int) -> Dictionary:
	var R := rule(); var wd: Dictionary = Waves.make(realm, FROM + w - 1)
	for k in ["boss", "warlord", "heart", "brutes", "giants", "titans", "dread", "dread_join"]: wd[k] = null
	var c := 0; var life := 0.0
	for g in wd.groups: c += int(g.count)
	var f := float(COUNT[w - 1]) * float(R.get("n", 1.0)) / maxf(1, c)
	for g in wd.groups:
		var was := int(g.count); g.count = maxi(1, roundi(was * f)); g.gap = float(g.gap) * was / g.count; g.lk = 1.0
		life += g.count * Waves.total_hp(g.id) * float(g.get("hp_k", 1.0))
	wd.hp_mul = HP[w - 1] * float(R.get("n", 1.0)) * float(R.get("hp", 1.0)) * float(R.get("hard", 1.0)) / maxf(1.0, life)
	wd.w = w; wd.spd_mul = float(R.get("spd", 1.0)); wd.surge = false
	if w == WAVES:
		var ids: Array = wd.groups.map(func(g): return g.id).filter(func(id): return not Enemies.traits_of(Enemies.def_of(id)).get("kite", false))
		ids.sort_custom(func(a, b): return Waves.total_hp(a) > Waves.total_hp(b))
		var id: String = ids[0] if ids.size() else wd.groups[0].id
		wd.warlord = {"id": id, "gate": wd.gates[0] if wd.gates.size() else 0, "hp_mul": LORD * float(R.get("hard", 1.0)) / Waves.total_hp(id), "relic": false}
	return wd

## Battle.update calls this first, once a step
func step(dt: float) -> void:
	if not on: return
	Battle.hearts = maxi(0, lives() - falls)
	if Battle.state == "between": Battle.bonus_t = 0.0
	if _end_t > 0.0:
		_end_t -= dt
		if _end_t <= 0.0: _end(false)
		return
	n = Battle.wave
	if Battle.state == "wave" or n > 0: T += dt
	if Battle.state == "between":
		if n >= WAVES: _end(true); return
		if _made != n + 1: _prep(BREAK)
	elif Battle.state == "wave" and n < WAVES and rule().has("clock") and Battle.wave_time >= float(rule().clock):   # the next one comes, broken or not
		Battle.next_wave = make(n + 1); _made = n + 1; Battle.start_wave()
	KsTrialNow.gold = 0.6 * Waves.gold_at(1, FROM + n) * Loot.realm_gold(1) / maxf(0.01, Waves.gold_at(realm, maxi(1, n)) * Loot.realm_gold(realm))   # as much as in the second realm

func fell() -> void:
	if not on: return
	falls += 1; Battle.hearts = maxi(0, lives() - falls)
	if falls >= lives(): _end_t = 1.6
func lost() -> void: _end(false)

func _end(win: bool) -> void:
	if not on: return
	on = false; won = win
	Battle.state = "victory" if win else "defeat"
	if win: Music.victory()
	else: Music.defeat()
	if win: _note_record()
	over.emit(win)
	if hud: hud.result(win)

func _note_record() -> void:
	if not (_snap is Dictionary): return
	var id: String = Waves.MAPS[realm].id
	record = best.time <= 0.0 or T < best.time
	if not (_snap.get("trials") is Dictionary): _snap.trials = {}
	_snap.trials[id] = {"won": true, "time": snappedf(T if record else best.time, 0.1)}
	var d := Save.data; var was := Save.dev_on
	Save.data = _snap; Save.dev_on = Game.dev._was_dev_save()
	if not best.won: paid = PAY[realm]; Arms.add_tok(paid, true)
	Save.persist()
	Save.data = d; Save.dev_on = was

func again() -> void: begin()
func _process(_dt: float) -> void: pass
func _unhandled_key_input(_ev: InputEvent) -> void: pass
func title() -> String: return "%s · wave %d of %d" % [TRIALS[realm][0], maxi(1, n), WAVES]
func leave() -> void:
	Armory.boons.clear(); Armory._pw = null; KsTrialNow.tower = 1.0; KsTrialNow.gold = 1.0; KsTrialNow.wall = 1.0
	if hud and is_instance_valid(hud): hud.queue_free(); hud = null
	super.leave()
