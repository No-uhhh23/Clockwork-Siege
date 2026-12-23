extends RefCounted
## Dares (Dec 23, thread "Find ways to make the game more fun"; HANDOFF "Streaks, waves held, what comes next"): every second wave from FIRST on, one small
## thing to try that changes how he fights, for a little gold. Told in the break, so he can plan; nothing happens if he leaves it.
## Game.dares; scripts/hud/dare_hud.gd shows it. Not saved: a battle taken up again gets its next one after the next wave.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const FIRST := 4
const PAY := 0.2        # of the gold the last wave brought
const PAY_MIN := 20
const SHARE := 0.25     # a giant: this much of its life by his own hand, or the last blow (among ten towers that alone would be luck)
const DARES := {
	"seat": ["b_towers", "Break %d foes from inside a tower"],
	"plunge": ["a_shock", "Break %d foes with a jump attack"],
	"hop": ["b_volley", "Break foes from %d different towers"],
	"parry": ["b_blade", "Parry %d blows"],
	"great": ["m_boss", "Help bring down the giant"],
}
const ORDER := ["seat", "plunge", "hop", "parry"]

var on := true          # tests compare battles without it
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
var _great := false     # the last one was a giant: not twice running

func _init() -> void:
	Bus.on("battleStart", func(_a = null, _b = null, _c = null): _drop(); _next = 0; _gold0 = _gold())
	Bus.on("waveStart", func(_a = null, _b = null, _c = null): _gold0 = _gold())
	Bus.on("waveClear", func(w = null, _b = null, _c = null):
		var g := _gold() - _gold0
		_drop()
		if w is int or w is float: _offer.call_deferred(int(w) + 1, g))   # (the coming wave is made up just after this)
	Bus.on("captainKill", func(e = null, _b = null, _c = null): _broke(e, null))
	Bus.on("possessKill", func(_n = null, e = null, _c = null): _broke(e, Nb.v("Possess", "active")))
	Bus.on("captainParry", func(_a = null, _b = null, _c = null): if id == "parry": _step())

func _live() -> bool: return on and Battle.active and not Battle.attract and Battle.sword_start
func _gold() -> float: return float(Battle.stats.get("gold", 0.0))
func text() -> String: return DARES[id][1] % need if DARES[id][1].contains("%d") else DARES[id][1]
func icon() -> String: return DARES[id][0]

func _drop() -> void: id = ""; have = 0; need = 0; pay = 0; done = false; _seats.clear(); _dealt.clear()

func _offer(w: int, earned := 0.0) -> void:
	_drop()
	if not _live() or w < FIRST or w % 2 or (not Battle.free and w > Battle.waves_total()): return
	id = _pick(w)
	if id == "": return
	_wave = w
	need = {"seat": mini(30, 8 + w / 2), "plunge": mini(10, 3 + w / 8), "hop": 3, "parry": 3, "great": 1}[id]
	pay = maxi(PAY_MIN, roundi(earned * PAY))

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
		"hop":
			if seat != null and not _seats.has(seat.get_instance_id()): _seats[seat.get_instance_id()] = 1; _step()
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

func _step() -> void:
	if done or not _live() or Battle.state != "wave" or Battle.wave != _wave: return
	have += 1
	if have < need: return
	done = true
	Loot.add_gold(pay, 0, 0, true)
	KsU.sfx("drum", {"possessed": true, "gainK": 0.9})
	Bus.emit("dareDone", id, pay)
