extends RefCounted
## Dares (Dec 23, thread "Find ways to make the game more fun"; HANDOFF "Streaks, waves held, what comes next"): every second wave from FIRST on, one small
## thing to try that changes how he fights, for a little gold. Told in the break, so he can plan; nothing happens if he leaves it.
## Two captains (co-op) share one dare and one purse: the host picks it, counts what either does (step_of) and pays once; the friend's copy only shows
## it (state / show) and asks for each step. Game.dares; scripts/hud/dare_hud.gd shows it. Not saved: a battle taken up again gets its next one after the next wave.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const FIRST := 4
const PAY := 0.2        # of the gold the last wave brought
const PAY_MIN := 20
const SHARE := 0.25     # a giant: this much of its life by his own hand, or the last blow (among ten towers that alone would be luck)
const LATE := 1.5       # s after a wave that the friend's last steps in it still count
const DARES := {
	"seat": ["b_towers", "Break %d foes from inside a tower"],
	"plunge": ["a_shock", "Break %d foes with a jump attack"],
	"hop": ["b_volley", "Break foes from %d different towers"],
	"parry": ["b_blade", "Parry %d blows"],
	"great": ["m_boss", "Help bring down the giant"],
}
const ORDER := ["seat", "plunge", "hop", "parry"]

var on := true          # tests compare battles without it
var ask := false          # tests: also in a battle the bot builds (Battle.sword_start is off there)
var id := ""            # the dare now ("" = none)
var need := 0
var have := 0
var pay := 0
var done := false
var _wave := 0          # the wave it is for
var _next := 0          # where ORDER goes on
var _seats := {}        # hop: the towers he has struck from
var _gold0 := 0.0
var _dealt := {}        # great: giant -> what he took of its life
var _late := []         # [the next wave, what the last one brought] while that is so
var _great := false     # the last one was a giant: not twice running

func _init() -> void:
	Bus.on("battleStart", func(_a = null, _b = null, _c = null): _late = []; _drop(); _next = 0; _gold0 = _gold())
	Bus.on("waveStart", func(_a = null, _b = null, _c = null): _gold0 = _gold(); _close())
	Bus.on("waveClear", func(w = null, _b = null, _c = null):
		if _friend(): return   # (the host says what comes next)
		var g := _gold() - _gold0
		if (w is int or w is float) and id != "" and not done and KsNet.co and KsNet.co.live:
			_late = [int(w) + 1, g]; Game.get_tree().create_timer(LATE, true, false, true).timeout.connect(_close)
			return
		_drop()
		if w is int or w is float: _offer.call_deferred(int(w) + 1, g))   # (the coming wave is made up just after this)
	Bus.on("captainKill", func(e = null, _b = null, _c = null): _broke(e, null))
	Bus.on("possessKill", func(_n = null, e = null, _c = null): _broke(e, Nb.v("Possess", "active")))
	Bus.on("captainParry", func(_a = null, _b = null, _c = null): if id == "parry": _step())

## two captains: the friend's last blow may have ended the wave, and his word for it is still on its way
func _close() -> void:
	if _late.is_empty(): return
	var l := _late; _late = []
	_offer(l[0], l[1])

func _live() -> bool: return on and Battle.active and not Battle.attract and (Battle.sword_start or ask) and KsNet.rival == null
func _gold() -> float: return float(Battle.stats.get("gold", 0.0))
func text() -> String: return DARES[id][1] % need if DARES[id][1].contains("%d") else DARES[id][1]
func icon() -> String: return DARES[id][0]

func _drop() -> void: id = ""; have = 0; need = 0; pay = 0; done = false; _seats.clear(); _dealt.clear()

func _offer(w: int, earned := 0.0) -> void:
	if _friend(): return   # (the host's word is on its way)
	_drop(); _tell()
	if not _live() or w < FIRST or w % 2 or (not Battle.free and w > Battle.waves_total()): return
	id = _pick(w)
	if id == "": return
	_wave = w
	need = {"seat": mini(30, 8 + w / 2), "plunge": mini(10, 3 + w / 8), "hop": 3, "parry": 3, "great": 1}[id]
	pay = maxi(PAY_MIN, roundi(earned * PAY)); _tell()

## a giant on the road comes first; else the next in turn that he can do with what he has
func _pick(w: int) -> String:
	var wd: Dictionary = Battle.next_wave
	if wd.get("w") == w and not _great:
		for k in ["giants", "titans"]:
			if wd.get(k) != null and wd[k].size(): _great = true; return "great"
	_great = false
	for i in ORDER.size():
		var k: String = ORDER[(_next + i) % ORDER.size()]
		if can(k): _next = (_next + i + 1) % ORDER.size(); return k
	return ""

func can(k: String) -> bool:
	var C := Nb.node("Captain")
	match k:
		"seat": return _towers() >= 1
		"hop": return _towers() >= 3
		"plunge": return C != null and C.arms != null and C.arms.is_melee()
		"parry": return C != null and C.arms != null and C.arms.is_melee() and C.art.art() != "axe"
	return true

func _towers() -> int:
	return Nb.v("Towers", "list", []).filter(func(t): return t.get("form") and not t.get("broken")).size()

func _broke(e: Variant, seat: Variant) -> void:
	match id:
		"seat": if seat != null: _step()
		"hop": if seat != null: _step(World.plots.find(seat.get("plot")))
		"plunge":
			if seat == null:
				var A: Variant = Nb.v("Captain", "act")
				if A is Dictionary and A.get("kind") == "plunge": _step()
		"great": if e is Object and (e.boss or e.titan): _step()

## what he did to a foe, on foot (CapSrc) or in a tower's seat (Possess.on_hit); only asked while a giant is the dare
func hurt(e: Variant, d: float) -> void:
	if id != "great" or done or not (e is Object) or not (e.boss or e.titan): return
	var k: int = e.get_instance_id(); _dealt[k] = float(_dealt.get(k, 0.0)) + d
	if _dealt[k] >= e.max_hp * SHARE: _step()

## one step done here. at = the tower's plot ("hop": each tower counts once, whoever sits in it)
func _step(at := -1, his := false) -> void:
	if done or not _live() or Battle.wave != _wave or (Battle.state != "wave" and not (his and _late.size())): return
	if id == "hop" and (at < 0 or _seats.has(at)): return
	if id == "hop": _seats[at] = 1
	if _friend():   # (also while the host's word is being carried out: that is when his foes fall)
		if KsNet.co.live: KsNet.co.link.say("ask", ["dare", [id, _wave, at]])
		return
	have += 1
	if have >= need:
		done = true
		Loot.add_gold(pay, 0, 0, true)
		_ring()
	_tell()

func _ring() -> void:
	KsU.sfx("drum", {"possessed": true, "gainK": 0.9})
	Bus.emit("dareDone", id, pay)

# ---------------------------------------------------------------- two captains
## host: the friend did a step of this dare in this wave (a late or a wrong claim counts for nothing)
func step_of(what: String, w: int, at: int) -> void:
	if what == id and w == _wave and at < World.plots.size(): _step(at, true)

func _friend() -> bool: return KsNet.co != null and KsNet.co.in_it
func state() -> Array: return [id, need, have, pay, done, _wave]
func _tell() -> void:
	if KsNet.co and KsNet.co.live and not KsNet.co.guest: KsNet.co.link.say("dare", state())

## friend: the dare as the host has it
func show(s: Array) -> void:
	var was: bool = done and id == s[0] and _wave == s[5]
	if id != s[0] or _wave != s[5]: _drop()
	id = s[0]; need = s[1]; have = s[2]; pay = s[3]; done = s[4]; _wave = s[5]
	if done and not was: _ring()
