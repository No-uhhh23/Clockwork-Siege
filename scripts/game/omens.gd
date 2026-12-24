class_name KsOmens
extends RefCounted
## Omens (Dec 24, thread "Find ways to make the game more fun"; HANDOFF "Omens"): in the break before waves 7, 17, 27 ... he may take one of two cards that change how
## the next two waves are fought, and pay for it. "Not now" costs nothing and changes nothing. The omen travels inside the wave itself (Battle.next_wave.omen), so a
## friend in co-op fights the same one: the host chooses, both copies read it as the wave starts. A run saved in between keeps it (Battle.run_now). Game.omens.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const AT := 7            # of every ten waves: the first of the two (never the tenth's boss, never the ninth's surge)
const LAST := 2          # waves it holds
const LATEST := 1.2      # s before an auto-skipped break ends: then they come over whatever is said
const WAIT := 1.4        # s into the break before the cards are dealt
## [id, name, line, picture, colour, what it does]. spd / n / hp: the foes; tower / blade: how fast towers fire, how hard he hits; wall: blows on the castle; gold: what foes pay (KsOmenNow); blade goes through Armory.boons
const OMENS := [
	["haste", "Forced March", "Foes come a third faster", "g_boots", "#8fd0ff", {"spd": 1.33, "gold": 1.4}],
	["few", "Few but Mighty", "Half as many foes, each tougher and worth two", "m_ram", "#ff9a5a", {"n": 0.5, "hp": 1.25, "gold": 1.4}],
	["blade", "Lone Blade", "You hit twice as hard, towers fire a third slower", "a_katana", "#ffd27a", {"blade": 2.0, "tower": 0.67, "gold": 1.4}],
	["towers", "Hour of Towers", "Towers fire half again as fast, you hit half as hard", "b_towers", "#7fd0c0", {"tower": 1.5, "blade": 0.5, "gold": 0.6}],
	["walls", "Paper Walls", "Blows on the castle count double", "m_castle", "#ff6a5a", {"wall": 2.0, "gold": 1.6}]]

var on := true           # tests compare battles without it
var ask := false         # tests: also when nobody sits at the keys
var id := ""             # the omen taken ("" = none)
var until := 0           # the last wave it holds for
var dealt: Array = []
var saved: Array = []    # from a run taken up again: [id, until]
var _wait := -1.0
var _last := ""
var _asked := 0          # the last wave the cards were dealt for: refused is refused, also after a saved game goes on

func _init() -> void:
	Bus.on("battleStart", func(_a = null, _b = null, _c = null):
		_wait = -1.0; id = ""; until = 0; _last = ""; _asked = 0; _hold({})
		if saved.size() == 2:
			if _row(str(saved[0])).size(): id = saved[0]; until = int(saved[1]); mark()
			else: _asked = int(saved[1])
		saved = []
		if Battle.state == "between" and not (KsNet.co and KsNet.co.in_it): _prep(Battle.wave + 1))   # (taken up again in the break: no "prep" comes)
	Bus.on("waveStart", func(_w = null, wd = null, _c = null):
		_wait = -1.0; _hold(_row(str(wd.omen))[5] if wd is Dictionary and wd.has("omen") and _row(str(wd.omen)).size() else {}))
	Bus.on("waveClear", func(_w = null, _b = null, _c = null): _hold({}))
	Bus.on("prep", func(w = null, _wd = null, _c = null):
		if (w is int or w is float) and not (KsNet.co and KsNet.co.in_it): _prep(int(w)))

## the omen on the wave under way or the coming one, as both copies see it
static func shown() -> String:
	return str((Battle.wave_data if Battle.state == "wave" else Battle.next_wave).get("omen", ""))

static func _row(k: String) -> Array:
	for r in OMENS: if r[0] == k: return r
	return []

func _live() -> bool:
	return on and Battle.active and not Battle.attract and KsNet.rival == null and (ask or (Battle.sword_start and Captain.player_input and not (Nb.v("Bot", "on", false))))

func _prep(w: int) -> void:
	if id != "" and w > until: _last = id; id = ""
	if id != "": mark(); return
	if w % 10 == AT and _asked != w and not (Battle.map_idx == 0 and w == AT) and (Battle.free or w <= Battle.waves_total()): _wait = WAIT   # (the very first realm teaches first)

## once a battle step
func step(dt: float) -> void:
	if _wait < 0.0: return
	if Battle.state != "between" or Battle.wave % 10 != AT - 1: _wait = -1.0; return
	if not _live() or UI.choice_open or UI.mode != "none" or UI.pause_open or Captain.mode == "down" or Captain.in_village(): return   # one thing at a time
	_wait = maxf(0.0, _wait - dt)
	if _wait > 0.0 or (Hud.banner_up() and Battle.between_t > LATEST): return   # "Wave held" or a castle card's title is read first
	_wait = -1.0; deal()

func deal() -> void:
	var L := range(OMENS.size()).filter(func(k): return OMENS[k][0] != _last and not (OMENS[k][0] in ["blade", "towers"] and Nb.v("Towers", "list", []).is_empty()))
	_asked = Battle.wave + 1; L.shuffle(); dealt = L.slice(0, 2)
	UI.choice("An omen", "For the next two waves", dealt.map(func(k): var r: Array = OMENS[k]; return {"name": r[1], "desc": r[2], "ico": r[3], "col": r[4], "tag": "%+d%% gold" % roundi((float(r[5].gold) - 1.0) * 100.0)}), take)
	UI.choice_back = _grab

func _grab() -> void:   # the mouse back to the fight
	if Nb.v("Possess", "active") != null or (Captain.ctl and Captain.player_input): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func take(at: int) -> void:
	_grab()
	if at >= dealt.size() or Battle.state != "between": return
	id = OMENS[dealt[at]][0]; until = Battle.wave + LAST; dealt = []
	mark(); Sfx.play("drum", {"possessed": true})
	if KsNet.co and KsNet.co.live: KsNet.co.link.say("prep", [Battle.wave + 1, Battle.next_wave])

## the coming wave is made over
func mark() -> void:
	var wd: Dictionary = Battle.next_wave
	if wd.is_empty() or wd.has("omen") or int(wd.get("w", 0)) > until: return
	wd.omen = id; var o: Dictionary = _row(id)[5]
	wd.spd_mul *= float(o.get("spd", 1.0))
	if o.has("n"):
		for g in wd.groups:
			var c := maxi(1, roundi(g.count * float(o.n)))
			g.hp_k = float(g.get("hp_k", 1.0)) * float(o.hp) * (float(g.count) * float(o.n) / c)
			g.lk = float(g.get("lk", 1.0)) * c / g.count   # each stands for more: gold, experience and blows on the castle add up as before
			g.gap *= float(g.count) / c; g.count = c

func _hold(o: Dictionary) -> void:
	if KsNet.rival: return   # (a trial keeps its own rule there)
	KsOmenNow.tower = float(o.get("tower", 1.0)); KsOmenNow.gold = float(o.get("gold", 1.0)); KsOmenNow.wall = float(o.get("wall", 1.0))
	var b := float(o.get("blade", 1.0))
	if Armory.boons.has("dmg") or b != 1.0:
		Armory.boons.erase("dmg"); Armory._pw = null
		if b != 1.0: Armory.boons.dmg = (100.0 + Armory.power("dmg")) * (b - 1.0); Armory._pw = null
		Captain.refresh_stats()

func rec() -> Array: return [id, until] if id != "" else ["", _asked] if _asked >= maxi(1, Battle.wave) else []   # (a run is saved as its wave starts)
