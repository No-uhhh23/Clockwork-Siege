extends Node
## The tower side of V6.2's UI (sections 24/25): Choice.build / upgrade / vows / reset (big picture cards, time stops; the
## evolve watcher raises a tower's cards the moment it can evolve, "Not now" snoozes it 20 s), the tower panel
## (Hud.renderTowerPanel: next-form tiles, vow button, kills / vow-star bar, Upgrade G / Repair R / Take Q tiles, target modes,
## stat icons, reset with "sure?"), TowerMenu (U inside a tower: that panel over a stopped game) and Battle's tower actions
## (raiseTower / resetTower / upgrade), which no other port owns yet: Battle's own are used if it grows them.
## Reached as UI.tw. Towers come from the Towers port (Tower class): form, level, vow, stars, enh, dur, dur_max, mode...

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const Up := preload("res://scripts/ui/up.gd")

const TARGET_MODES := ["first", "last", "strong", "close"]
const TI := {"first": "t_first", "last": "t_last", "strong": "t_strong", "close": "t_close"}
const TT := {"first": "First: the foe closest to the castle", "last": "Last: the foe furthest back", "strong": "Strong: the toughest foe in reach", "close": "Close: the foe nearest this tower"}
const TW_ := {"first": "First", "last": "Last", "strong": "Strong", "close": "Close"}
const SNOOZE := 20.0
var snooze := {}          # tower -> sim time it may ask again
var queue: Array = []     # choices waiting for the open one to close
var reset_ask: Variant = null
var god_ask: Variant = null   # the tower whose "Ascend to TITAN?" is open
const GOD_AT := 25
const GOD_NAME := {"A": "Titan's Roar", "B": "Divine Judgment", "C": "Heaven's Barrage"}
var menu_t: Variant = null
var _menu_paused := false
var _menu_at := {}   # where the U menu stands (_focus)
var _clock := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

# ------------------------------------------------------------------ Battle's tower actions (V6.2 Battle.raiseTower ...)
func raise_tower(pl: Variant, id: String) -> Variant:
	if KsNet.co and pl != null and KsNet.co.ask("raise", [World.plots.find(pl), id]): return null
	var B := Nb.node("Battle")
	if B and (B.has_method("raiseTower") or B.has_method("raise_tower")): return Nb.do("Battle", "raiseTower", [pl, id])
	if pl == null or not pl.get("open", false) or pl.get("tower") != null: return null
	var free := not bool(Nb.v("Battle", "swordStart", true)) or bool(Nb.v("Battle", "attract", false))
	if not free and int(Nb.v("Battle", "rights", 0)) <= 0: return null
	var TW := Nb.node("Towers")
	if TW == null: return null
	var t: Object = TW.create(pl)
	t.choose(id)
	if not free: Nb.do("Battle", "useRight")
	t.xp += float(Meta.start_xp())
	t.add_kills(float(Meta.start_kills()))
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.upgrades = int(st.get("upgrades", 0)) + 1
	if not Nb.v("Battle", "attract", false): Nb.do("Sfx", "play", ["build", {"x": t.x, "z": t.z}])
	return t

## He may be in it, or lead its squad: then he steps out, the new one rises and he is back in it at once.
func reset_tower(t: Variant, id: String) -> Variant:
	var inside: bool = t != null and Nb.v("Possess", "active") == t
	if KsNet.co and KsNet.co.live and t != null:
		if KsNet.co.taken(t): Nb.sfx("deny"); Hud.tell("Your ally is in there"); return null
		if inside and not Nb.v("Possess", "remote", false) and KsNet.co.guest: Possess.exit("foot"); KsNet.co._say_post(); KsNet.co.back_in = [World.plots.find(t.plot), KsNet.co.clock + 5.0]   # (the host tears down no tower with a captain in it: out first, told first)
		if KsNet.co.ask("reset", [World.plots.find(t.plot), id]): return null
	var B := Nb.node("Battle")
	if B and (B.has_method("resetTower") or B.has_method("reset_tower")): return Nb.do("Battle", "resetTower", [t, id])
	var T: Variant = KsData.entry("towers", id)
	if t == null or not t.form or not (T is Dictionary) or int(T.tier) != 1: return null
	var back_in: bool = inside and not Nb.v("Possess", "remote", false)
	if inside: Possess.exit("foot" if back_in else "map")
	var pl: Variant = t.plot
	var back: Dictionary = t.reset_value()
	var md: Variant = t.mode if t.mode_set else null
	if Nb.v("Captain", "in_tower") == t: Nb.do("Captain", "leaveTower", [false, true])
	if t.has_method("destroy"): t.destroy()
	t.form = null
	var TW := Nb.node("Towers")
	TW.list.erase(t)
	if pl is Dictionary: pl.tower = null
	elif pl is Object: pl.set("tower", null)
	var n: Variant = null
	var save_sword: Variant = Nb.v("Battle", "sword_start")
	if B and save_sword != null: B.set("sword_start", false)   # a reset costs no build right (V6.2 _noRight)
	n = raise_tower(pl, id)
	if B and save_sword != null: B.set("sword_start", save_sword)
	if n == null: return null
	n.xp = maxf(n.xp, back.xp); n.kp = maxf(n.kp, back.kp)
	if md != null: n.mode = md; n.mode_set = true
	if back.gold > 0: Loot.add_gold(back.gold, 0, 0, true)
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.resets = int(st.get("resets", 0)) + 1
	Bus.emit("towerReset", n, back)
	if back_in: Nb.do("Captain", "requestTower", [n, {"player": true}])
	return n

func upgrade(t: Variant, id: String) -> bool:
	if KsNet.co and t != null and KsNet.co.ask("upgrade", [World.plots.find(t.plot), id]): return true
	var B := Nb.node("Battle")
	if B and B.has_method("upgrade"): return bool(B.upgrade(t, id))
	if t == null or not t.can_upgrade(): return false
	var lvl: int = t.level
	if not t.choose(id): return false
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.upgrades = int(st.get("upgrades", 0)) + 1
	Bus.emit("towerUpgraded", t, lvl + 1)
	Nb.do("Sfx", "play", ["vow" if t.level == 4 else "upgrade", {"x": t.x, "z": t.z, "level": t.level}])
	Nb.do("Game", "freeze_for", [t])
	if t.vow: Save.codex_add("vows", t.vow)
	else: Save.codex_add("forms", t.form)
	return true

func buy_repair(t: Variant) -> bool:
	if t.has_method("buy_repair"): return t.buy_repair()
	var c: float = t.repair_cost()
	if c <= 0 or not Loot.spend(c): return false
	t.repair(1e9)
	Nb.do("Sfx", "play", ["repair", {"x": t.x, "z": t.z}])
	Bus.emit("repaired", t)
	return true

# ------------------------------------------------------------------ the card choices (V6.2 Choice)
static func tname(t: Variant) -> String:
	if t.vow: return str(KsData.entry("vows", t.vow).name)
	return str(KsData.entry("towers", t.form).name)
static func role_of(id: String) -> String:
	var T: Variant = KsData.entry("towers", id)
	if not (T is Dictionary): return ""
	return str(T.get("role", KsData.table("role2").get(id, "")))
## the line over a card's description: what the form is good at. role_of and V6.2's branch lines say the description again for these
const CARD_SAYS := {
	"heisha": "Soldiers · buy time for the rest", "onmyo": "Magic · fire, storm and darkness", "bushi": "Melee path · holds the road", "mahou": "Magic path · fire, storm and void", "kyuba": "Ranged path",
	"kaen": "Strong against crowds", "raiden": "Strong against groups", "shiki": "Strong against tough foes", "tane": "Steady damage", "ozutsu": "Strong against groups", "oyumi": "Strong against columns",
	"odachi": "Strong against crowds", "enjutsu": "Strong against groups", "raijutsu": "Strong against groups", "anjutsu": "Strong against tough foes", "denjiho": "Strong against columns",
	"kagutsuchi": "Strong against groups", "hoo": "Strong against giants", "raijin": "Strong against groups", "fujin": "Strong against groups", "ofuda": "Strong against crowds", "tokiyomi": "Strong against slow foes",
	"kagami": "Strong against columns", "sanpatsu": "Strong against crowds", "bohiya": "Strong against crowds", "renki": "Strong against many small foes", "oishiyumi": "Strong against columns", "kusarigama": "Strong against crowds"}
static func card_says(id: String, tag: String) -> String: return CARD_SAYS.get(id, tag)

static func br_col(id: String) -> String:
	var T: Variant = KsData.entry("towers", id)
	return str(KsData.table("branch").get(T.br, {}).get("color", "#d7b05a")) if T is Dictionary else "#d7b05a"

func ask(fn: Callable) -> void:
	if UI.choice_open: queue.append(fn)
	else: fn.call()

func _closed() -> void:
	Nb.do("Cam", "end_show")
	if queue.size() and not UI.choice_open:
		var f: Callable = queue.pop_front()
		get_tree().create_timer(0.16, true, false, true).timeout.connect(func(): if UI.choice_open: queue.push_front(f) else: f.call())

## the view goes to the tower before anything is chosen for it (Noah: "make sure the camera pans over to the tower before I decide on the
## upgrade, not after"), and its menu stands beside it. Returns what UI.choice needs: the cards come up once the view is there
const PAN := 0.45
func castle_first() -> Dictionary: return _focus(Cam.THE_CASTLE)
## a castle choice is taken: in a break the view stays while the new part rises; with foes on the field he gets it back at once
func castle_done() -> void:
	if Nb.v("Battle", "state", "") in ["prep", "between"]: Cam.hold_on(Cam.THE_CASTLE, 2.0)

func _focus(t: Variant) -> Dictionary:
	if t == null or Nb.v("Cam", "camera") == null or not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false): return {}
	var s: Variant = Cam.show
	var there: float = s.k if s != null and is_same(s.t, t) else 0.0
	Cam.show_menu(t, UI.beside_free)
	return {"beside": true, "wait": PAN * (1.0 - there)}

## every tower card shows what the choice does as one flat symbol, never a picture of the model: these three for the paths,
## s_<id> for each later form and vow (tools/icons/tower_symbols.py draws them)
const BRANCH_ICO := {"A": "s_barracks", "B": "s_magic", "C": "s_arsenal"}

func build(pl: Variant) -> void:
	var ids := ["heisha", "onmyo", "yagura"]
	var cards := []
	for id in ids: cards.append(_path_card(id, path_says(id)))
	UI.choice("Raise a tower", "It is free. Its path decides everything it can grow into.", cards, func(i):
		_closed()
		raise_tower(pl, ids[i]))   # (the prompt under the crosshair already says E climbs in)
	_watch_cancel()

static func path_says(id: String) -> String: return card_says(id, KsData.table("branch_en").get(KsData.entry("towers", id).br, ""))

func _path_card(id: String, tag: String) -> Dictionary:
	var T: Dictionary = KsData.entry("towers", id)
	return {"name": T.name, "jp": T.get("jp", ""), "tag": tag, "col": br_col(id), "ico": BRANCH_ICO[T.br], "desc": UI._card_desc(T.get("desc", "")), "stats": compare(null, id), "then": then_icos(id), "then_l": "Grows into"}

func upgrade_choice(t: Variant) -> void:
	if t == null or not t.can_upgrade(): return
	if t.level == 3: vows(t); return
	var opts: Array = t.options()
	var col := br_col(t.form)
	var cards := []
	for id in opts:
		var T: Dictionary = KsData.entry("towers", id)
		cards.append({"name": T.name, "jp": T.get("jp", ""), "tag": card_says(id, role_of(id)), "col": col, "ico": "s_" + id, "desc": UI._card_desc(T.get("desc", "")),
			"stats": compare(t, id), "then": then_icos(id), "then_l": "Later vows" if int(T.tier) >= 3 else "Grows into"})
	var o := _focus(t)
	UI.choice("%s can evolve" % KsData.entry("towers", t.form).name, "It earned this by fighting: free. Pick its next form.", cards, func(i):
		_closed()
		upgrade(t, opts[i]), o)
	_watch_cancel(t)

func vows(t: Variant) -> void:
	var o := _focus(t)
	UI.vows(t, func(vid):
		_closed()
		upgrade(t, vid), o)
	_watch_cancel(t)

# ---- numbers a player can compare: what one hit does, how often, how far
## a form's (or vow's) own numbers before anything the tower has earned
static func form_vals(id: String, vow: Variant = null) -> Dictionary:
	var s: Dictionary = KsData.entry("towers", id).get("st", {})
	if vow: s = Tower.apply_mods(s, KsData.entry("vows", vow).get("mods", {}))
	var kind := str(s.get("kind", ""))
	var k := float(Tower.ELEM_K.get(Tower.ELEM_OF.get(id, ""), 1.0)) * float(Tower.FORM_K.get(id, 1.0)) * float(Tower.FORM_BAL.get(id, 1.0))
	var o := {"kind": kind, "dmg": 0.0, "rate": 0.0, "n": 0, "x": 1, "range": float(s.get("range", 10)) * float(Tower.RANGE_MUL.get(kind, Tower.RANGE_MUL.default))}
	if kind == "units":
		var u: Dictionary = s.get("units", {})
		var r: Dictionary = u.get("ranged", {}) if u.get("ranged") is Dictionary else {}
		var w := r if float(r.get("dmg", 0)) > float(u.get("dmg", 0)) else u   # what they mostly fight with
		o.n = int(u.get("n", 1)); o.dmg = float(w.get("dmg", 0)) * (1.25 if w == u else 1.0) * k; o.rate = float(w.get("rate", 0))
	elif kind == "traps": o.dmg = float(s.traps.dmg) * 1.3 * k
	else:
		o.dmg = float(s.get("dmg", 0)) * 1.3 * k; o.rate = float(s.get("rate", 0)) if kind != "aura" else 0.0
		o.x = int(s.get("multi", s.get("streams", 1)))
		if s.get("orbit") is Dictionary: o.rate = float(s.orbit.n) / float(s.orbit.cd)
	if id == "odeppo" and vow: o.range *= Tower.SNIPER_VOW_K
	return o

## the tower's own strength without the captain inside, so the numbers are the same from the field, the tower and the castle
static func own_dmg(t: Variant) -> float:
	var P := Nb.node("Possess")
	return t.dmg_mul() / (Tower.POSSESS_DMG * (float(P.streak_mul) if P and P.active == t else 1.0) if t.poss() else 1.0)
static func own_rate(t: Variant) -> float: return t.rate_mul() / (Tower.POSSESS_RATE if t.poss() else 1.0)
static func own_range(t: Variant) -> float: return t.range_() / (1.15 if t.possessed and not t.remote else 1.0)

static func num(v: float) -> String: return Kit.fmt(Tower.nice_num(v)) if v >= 100 else str(roundi(v)) if v >= 10 else str(snappedf(v, 0.1))

## rows for a card: [icon, name, now, after, better]. t null = a new tower: only what it will be
static func compare(t: Variant, id: String, vow: Variant = null) -> Array:
	var B := form_vals(id, vow)
	var A := {}; var kd := 1.0; var kr := 1.0; var kg := 1.0; var more := 0
	if t is Tower:
		A = form_vals(t.form, t.vow if t.vow else null)
		var F := float(Tower.ELEM_K.get(Tower.ELEM_OF.get(t.form, ""), 1.0)) * float(Tower.FORM_K.get(t.form, 1.0)) * float(Tower.FORM_BAL.get(t.form, 1.0))
		kd = own_dmg(t) / F; kr = own_rate(t); kg = own_range(t) / maxf(0.1, A.range)
		if A.n: more = int(t.st.get("units", {}).get("n", A.n)) - int(A.n)
	var out := []
	var add := func(ico: String, name: String, a: float, b: float, suf := "", x := 1) -> void:
		if b <= 0: return
		var N := func(v: float) -> String: return str(roundi(v)) if name == "Soldiers" else num(v)
		var bs: String = N.call(b) + (" ×%d" % x if x > 1 else "") + suf
		if A.is_empty() or a <= 0: out.append([ico, name, bs, "", true])
		else: out.append([ico, name, N.call(a) + (" ×%d" % A.x if A.x > 1 and suf == "" and name != "Soldiers" else "") + suf, bs, b * x >= a * A.x if suf == "" else b >= a])
	if B.n: add.call("t_squad", "Soldiers", float(A.get("n", 0) + more) if A.get("n", 0) else 0.0, float(B.n + more))
	add.call("rs_sword", "Damage", float(A.get("dmg", 0)) * kd, B.dmg * kd, "", B.x)
	add.call("t_rate", "Speed", float(A.get("rate", 0)) * kr, B.rate * kr * (1.1 if t is Tower else 1.0), "/s")
	add.call("t_range", "Range", A.get("range", 0.0) * kg, B.range * kg, " m")
	return out

## the symbols of what a form can become after this
static func then_icos(id: String) -> Array:
	var T: Dictionary = KsData.entry("towers", id)
	var out := []
	for n in (T.get("vows", []) if int(T.tier) >= 3 else T.get("next", [])):
		var D: Dictionary = KsData.entry("vows" if int(T.tier) >= 3 else "towers", n)
		out.append(["s_" + n, str(D.name)])
	return out

func reset_choice(t: Variant) -> void:
	if t == null or not t.form: return
	var v: Dictionary = t.reset_value()
	var cur: String = str(t.branch)
	var ids := ["heisha", "onmyo", "yagura"].filter(func(id): return t.level > 1 or KsData.entry("towers", id).br != cur)
	var cards := []
	for id in ids: cards.append(_path_card(id, "Same path, start again" if KsData.entry("towers", id).br == cur else path_says(id)))
	var o := _focus(t)
	UI.choice("Reset %s?" % tname(t), "%sit keeps half its progress. Pick its new path." % ("You get [b][color=#ffd27a]%s gold[/color][/b] back and " % Kit.fmt(v.gold) if v.gold > 0 else ""), cards, func(i):
		_closed()
		var n: Variant = reset_tower(t, ids[i])
		if n != null: Hud.select(n)
		else: Nb.sfx("deny"), o)
	_watch_cancel()

## Backspace in a tower (the small line at the foot of its card): sure? Then the same cards as "Change its path". Yes is Y or a click, never the key that asked
var _sure: Variant = null
var _sure_v: Control = null   # its words: Y counts only while they stand there
func restart_ask(t: Variant) -> void:
	if t == null or not t.form or UI.choice_open: return
	if KsNet.co and KsNet.co.taken(t): Nb.sfx("deny"); Hud.tell("Your ally is in there"); return
	var rv: Dictionary = t.reset_value()
	var v := UI.overlay(740); UI.mode = "choice"; UI.choice_open = true; UI._choice_n = 0; UI.choice_back = Callable()
	_sure = t; _sure_v = v
	get_tree().paused = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Nb.sfx("ui")
	var hd := Up.text("Restart %s?" % Kit.vow_name(tname(t)), 30, Kit.PAPER, true); hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hd)
	var lost := PackedStringArray()
	if t.vow: lost.append("its vow")
	if t.enh > 0: lost.append("%d upgrade%s" % [t.enh, "" if t.enh == 1 else "s"])
	if t.kills > 0: lost.append("%s kill%s" % [Kit.fmt(t.kills), "" if t.kills == 1 else "s"])
	var what := ", ".join(lost.slice(0, -1)) + " and " + lost[-1] if lost.size() > 1 else "".join(lost)
	var q := Kit.rich("[center]Are you sure? It starts over as a first form.\n%sYou get %s, and it keeps half its progress.[/center]" % ["It loses %s.\n" % what if what != "" else "",
		"[b][color=#ffd27a]%s gold[/color][/b] back" % Kit.fmt(rv.gold) if rv.gold > 0 else "no gold back"], 20, Kit.PAPER); q.custom_minimum_size.x = 700; v.add_child(q)
	var yes := _key_btn("Yes, restart", "Y", _sure_yes, "BtnRed")
	var no := _key_btn("No, keep it", "Esc", func(): UI.close_choice(); Bus.emit("choiceCancel"))
	v.add_child(UI.row([yes, no]))

func _key_btn(words: String, k: String, cb: Callable, look := "") -> Button:
	var b := Button.new(); b.theme_type_variation = look; b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(cb)
	Up.fill(b, Kit.hbox(12, [Up.text(words, 20, Kit.PAPER, true), Kit.key_cap(k, 32)]), 0, Vector2(20, 10))
	return b

func _sure_yes() -> void:
	var t: Variant = _sure; _sure = null
	UI.close_choice()
	if t != null and is_instance_valid(t) and t.form and Nb.v("Towers", "list", []).has(t): reset_choice(t)
	else: Nb.sfx("deny")

## "Not now" / Esc: the tower's cards wait SNOOZE s before they ask again
func _watch_cancel(t: Variant = null) -> void:
	var h := [Callable()]   # a lambda captures locals by value: hand it the listener's off through an array
	var off: Callable = Bus.on("choiceCancel", func(_a = null, _b = null, _c = null):
		if t != null: snooze[t] = _clock + SNOOZE
		_closed()
		if h[0].is_valid(): h[0].call())
	h[0] = off
	# the pick path also closes; drop the listener once the choice is gone
	get_tree().create_timer(0.1, true, false, true).timeout.connect(func(): _drop_when_closed(off))

func _drop_when_closed(off: Callable) -> void:
	if UI.choice_open: get_tree().create_timer(0.25, true, false, true).timeout.connect(func(): _drop_when_closed(off))
	else: off.call()

## the watcher: a tower that can evolve raises its cards (V6.2 Choice.update)
func _process(dt: float) -> void:
	if not get_tree().paused: _clock += dt
	if UI.choice_open or not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false): return
	if get_tree().paused or UI.mode != "none" or UI.get("pause_open") or Nb.v("Battle", "state", "") in ["victory", "defeat"]: return
	if Nb.v("Cam", "mode", "") == "fly": return
	var H := Nb.node("Hud")
	if H and H.get("intro") and H.intro.hold: return
	for t in Nb.v("Towers", "list", []):
		if not t.form or not t.can_upgrade(): continue
		if float(snooze.get(t, -1.0)) > _clock: continue
		upgrade_choice(t)
		return

# ------------------------------------------------------------------ the tower panel (V6.2 Hud.renderTowerPanel)
## what one more upgrade does: [icon, name, now, after]
func up_lines(t: Variant) -> Array:
	var V := form_vals(t.form, t.vow if t.vow else null)
	var F := float(Tower.ELEM_K.get(Tower.ELEM_OF.get(t.form, ""), 1.0)) * float(Tower.FORM_K.get(t.form, 1.0)) * float(Tower.FORM_BAL.get(t.form, 1.0))
	var d: float = V.dmg * own_dmg(t) / F; var r: float = V.rate * own_rate(t); var g := own_range(t)
	var e: int = t.enh
	var x := " ×%d" % V.x if V.x > 1 else ""
	var out := []
	if V.n:
		var n := int(t.st.get("units", {}).get("n", V.n))
		var n1 := n + (mini(4, (e + 1) / 4) - mini(4, e / 4) if V.n <= 1 else mini(Tower.UNIT_GOLD_MAX, (e + 1) / 2) - mini(Tower.UNIT_GOLD_MAX, e / 2))
		out.append(["t_squad", "Soldiers", str(n), str(n1)])
	if d > 0: out.append(["rs_sword", "Damage", num(d) + x, num(d * (1 + 0.08 * (e + 1)) / (1 + 0.08 * e)) + x])
	if r > 0: out.append(["t_rate", "Speed", num(r) + "/s", num(r * 1.1) + "/s"])
	out.append(["t_range", "Range", num(g) + " m", num(g * (1 + minf(Tower.RANGE_GOLD_CAP, Tower.RANGE_PER_G * (e + 1))) / (1 + t.range_gold)) + " m"])
	return out

## what of the panel depends on the purse: only whether each price can be paid, and how much is missing while it can't
static func _purse_key(costs: Array) -> String:
	var g := float(Loot.gold); var s := ""
	for c in costs: s += "y" if g >= c else str(floori(g / maxf(5.0, float(c) * 0.04)))   # (how much is missing moves in steps of 4%: each redraw costs a few ms)
	return s
## (its kills and its way to the next form change all the time in a fight: live() moves those, the panel stands; its health in steps of 5%)
func panel_key(t: Variant) -> String:
	return "%d:%d:%d:%s:%s:%s:%s:%s:%s" % [t.level, t.enh, 21 if t.dur >= t.dur_max * 0.999 else ceili(t.dur / maxf(1.0, t.dur_max) * 20.0), t.can_upgrade(), t.mode, t.stars, t.get("god_on"), god_ask == t, god_holder(t) != null] + \
		_purse_key([t.enhance_cost(), t.repair_cost()] + ([float(t.god_cost())] if t.get("god") and t.has_method("god_cost") else []))

var _live: Dictionary = {}   # the drawn panel's moving parts: {t, kills, bar, left}
func live(t: Variant) -> void:
	if not is_same(_live.get("t"), t) or not is_instance_valid(_live.kills): return
	var k: int = t.kills
	if _live.n != k: _live.n = k; _live.kills.text = Kit.fmt(k)
	if not is_instance_valid(_live.bar): return
	var pct: float = t.prog_pct()
	if absf(_live.pct - pct) < 0.002: return
	_live.pct = pct; _live.bar.value = pct; _live.left.text = _left(t)

func _left(t: Variant) -> String:
	if t.level >= 4: return "%d%%" % roundi(t.prog_pct() * 100)
	var k: int = t.kills_left()
	return "%d more kill%s" % [k, "" if k == 1 else "s"]

func do_enhance(t: Variant) -> bool:
	if t.enhance(): Hud.done_hint("enhance"); return true
	Nb.sfx("deny"); return false

func next_target(t: Variant) -> void:
	t.mode = TARGET_MODES[(TARGET_MODES.find(t.mode) + 1) % TARGET_MODES.size()]; t.mode_set = true; t.target = null; Nb.sfx("ui")
	if KsNet.co: KsNet.co.ask("mode", [World.plots.find(t.plot), t.mode])

## fills v with the panel for tower t; redraw() is called after any button's action
## From the top: who it is; the free next form (or how far off it is); one more upgrade for gold; repair; whom it aims at; TITAN;
## then the crew and squad orders, and reset last.
func render_panel(t: Variant, v: VBoxContainer, redraw: Callable, in_menu := false) -> void:
	v.add_theme_constant_override("separation", 10)
	var T: Dictionary = KsData.entry("towers", t.form)
	var V: Variant = KsData.entry("vows", t.vow) if t.vow else null
	var bcol := Color(br_col(t.form))
	var gold := float(Loot.gold)
	var sz := 21 if in_menu else 18   # over the stopped game there is room for bigger letters
	# who it is: symbol, name, tier (or vow stars), role
	var hv := Kit.vbox(0); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(Kit.hbox(8, [Up.text(Kit.vow_name(tname(t)), sz + 8, Kit.PAPER, true), Kit.label(str(V.get("jp", "") if V else T.get("jp", "")), 17, bcol, Kit.jp)]))
	var stars := "★".repeat(mini(5, t.stars)) + ("+%d" % (t.stars - 5) if t.stars > 5 else "")
	var sub := Kit.hbox(10, [Up.text("◆".repeat(t.level) + "◇".repeat(4 - t.level) + (" " + stars if stars != "" else ""), sz - 1, Kit.GOLD2 if t.level >= 4 else bcol), Up.text(str(T.name) if V else role_of(t.form), sz - 1, Kit.DIM)])
	hv.add_child(sub)
	var head := Kit.hbox(12, [Up.emblem("s_" + str(t.vow) if t.vow else "s_" + str(t.form) if int(T.tier) > 1 else BRANCH_ICO[T.br], bcol, 80 if in_menu else 66), hv])
	head.tooltip_text = str(V.desc if V else T.get("desc", ""))
	var kl := Up.text(Kit.fmt(t.kills), 17, Kit.DIM)
	if in_menu: kl.free(); head.add_child(Up.purse(gold))
	else:
		head.add_child(Kit.hbox(5, [Kit.icon("t_kill", Kit.DIM, 20), kl]))
		_live = {"t": t, "n": int(t.kills), "kills": kl, "pct": t.prog_pct(), "bar": null, "left": null}
	v.add_child(head)
	# 1 · the next form: free, earned by fighting
	var opts := Kit.hbox(6)
	for id in (t.options() if t.level < 4 else []):
		var ic := Kit.icon("s_" + str(id), Color(bcol, 0.9), 26); ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; opts.add_child(ic)
	if t.can_upgrade():
		var b := Button.new(); b.theme_type_variation = "BtnRed" if t.level == 3 else "BtnGold"; b.focus_mode = Control.FOCUS_NONE
		var fg := Color("#fff1e6") if t.level == 3 else Color("#2a1a06")
		for c in opts.get_children(): c.modulate = fg; c.custom_minimum_size = Vector2(32, 32)
		var tx := Up.text("Swear its vow" if t.level == 3 else "Choose its next form", sz + 2, fg, true); tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		Up.fill(b, Kit.hbox(10, [tx, opts, Kit.key_cap("U", 30)]), 0, Vector2(16, 12))
		b.tooltip_text = "Free: this tower earned it by fighting"
		b.pressed.connect(func(): close_menu(true); upgrade_choice(t))
		b.set_meta("a", "evolve"); v.add_child(b)
	elif t.level < 4:
		var nb := Up.next_bar("t_kill", "Vow" if t.level == 3 else "Next form", _left(t), t.prog_pct(), Kit.GOLD2, opts, sz - 1)
		if not in_menu: _live.bar = nb.get_child(1); _live.left = nb.get_child(0).get_child(-1)
		nb.tooltip_text = "Free, earned by fighting. Big foes count more; a hit that helps another tower's kill counts half; in a swollen horde each kill counts for less."
		v.add_child(Up.box([nb]))
	else:
		var nb := Up.next_bar("m_xp", "Next star: +12% damage, +3% speed", _left(t), t.prog_pct(), Kit.GOLD2, null, sz - 1)
		if not in_menu: _live.bar = nb.get_child(1); _live.left = nb.get_child(0).get_child(-1)
		v.add_child(Up.box([nb]))
	# 2 · one more upgrade, for gold
	var ec: float = t.enhance_cost()
	var gr := GridContainer.new(); gr.columns = 2 if in_menu else 1; gr.add_theme_constant_override("h_separation", 26); gr.add_theme_constant_override("v_separation", 3)
	gr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gr.add_child(Up.diff("m_up", "Level", "+%d" % t.enh, "+%d" % (t.enh + 1), true, sz, sz * 4))
	for s in up_lines(t): gr.add_child(Up.diff(s[0], s[1], s[2], s[3], true, sz, sz * 4))
	var enh := Up.buy("Upgrade", ec, gold, func():
		if do_enhance(t): redraw.call(), "G", 150, "c_purse", Up.COIN, sz + 1)
	enh.set_meta("a", "enh"); enh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	enh.tooltip_text = "Each upgrade makes the next one dearer, and counts toward TITAN form"
	v.add_child(Up.box([Kit.hbox(12, [gr, enh])], Kit.GOLD, gold >= ec))
	# 3 · repair, only when it is hurt
	var df: float = t.dur / maxf(1.0, t.dur_max)
	if df < 0.999:
		var rc: float = t.repair_cost()
		var col := Kit.BAD if t.broken else Color("#ffb35a")
		var nb := Up.next_bar("t_wrench", "Broken: it can't fight" if t.broken else "Damaged", "%d%%" % roundi(df * 100), df, col, null, sz - 1); nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var rep := Up.buy("Repair", rc, gold, func():
			if buy_repair(t): redraw.call()
			else: Nb.sfx("deny"), "R", 150, "c_purse", Up.COIN, sz + 1)
		rep.tooltip_text = "Towers also mend slowly between waves"
		rep.set_meta("a", "rep"); v.add_child(Up.box([Kit.hbox(12, [nb, rep])], col, t.broken))
	_god_row(t, v, redraw)
	# 4 · whom it aims at
	var kind: String = str(t.st.get("kind", ""))
	if not kind in ["aura", "traps"]:
		var tg := Kit.hbox(5, [Up.text("Aim at", 17, Kit.DIM)])
		for m in TARGET_MODES:
			var b := Up.act(TI[m] if in_menu else "", TW_[m], func():
				t.mode = m; t.mode_set = true; t.target = null; Nb.sfx("ui"); redraw.call()
				if KsNet.co: KsNet.co.ask("mode", [World.plots.find(t.plot), m])
				, "", Kit.GOLD2, t.mode == m)
			b.tooltip_text = TT[m]; tg.add_child(b)
		tg.add_child(Kit.key_cap("T", 28))
		v.add_child(tg)
	# 5 · orders: go there, move the squad, its crew
	if not in_menu:
		var ord := Kit.hbox(6)
		var C := Nb.node("Captain")
		var squad := str(t.branch) == "A"
		var tip := "Send the captain: he runs there and climbs in"
		if C:
			var d := Vector2(C.x - t.x, C.z - t.z).length()
			if Nb.gv(C, "in_tower") == t and C.mode == "tower": tip = "You are in it: aim and fire"
			elif C.mode == "down": tip = "The captain is down"
			elif d <= float(C.enter_reach() if C.has_method("enter_reach") else 18.0): tip = "Lead the squad on foot" if squad else "Leap in and fire it yourself"
		var pos := Up.act("t_squad" if squad else "m_eye", "Lead it" if squad else "Climb in", func():
			if not Nb.do("Captain", "requestTower", [t, {"player": true}], false) and C and C.has_method("start_leap"): C.start_leap(t, true), "E", Color("#9fd8ff"))
		pos.tooltip_text = tip; pos.set_meta("a", "possess"); ord.add_child(pos)
		# the squad's post: Move, then click the ground (Hud.rally_mode; Game sends the click to Units.set_rally)
		if kind == "units":
			var on: bool = Hud.rally_mode
			var rt := Up.act("m_wave", "Click the ground" if on else "Move", func(): Hud.rally_mode = not Hud.rally_mode; Nb.sfx("ui"); redraw.call(), "", Kit.GOLD2, on)
			rt.tooltip_text = "Move the squad: then click the ground where it should stand"
			rt.set_meta("a", "rally"); ord.add_child(rt)
		# batch 38: villagers staff towers by themselves; this only keeps one away from this tower, or calls one back
		if Nb.node("Villagers"):
			var et: Button
			if t.engineer != null:
				et = Up.act("t_eng", "Crew", func(): t.no_eng = true; Nb.do("Villagers", "unassign", [t]); Nb.sfx("ui"); redraw.call(), "", Color("#9be37a"), true)
				et.tooltip_text = "Its crew is at work: repairs, +12% speed, +8% range, gathers gold, warns of big threats. Click to send the crew to another tower."
			elif t.no_eng:
				et = Up.act("t_eng", "No crew", func(): t.no_eng = false; Nb.do("Villagers", "assign", [t]); Nb.sfx("ui"); redraw.call(), "", Kit.BAD)
				et.tooltip_text = "You sent its crew away. Click to let one come back."
			else:
				var idle: int = Nb.do("Villagers", "idle", [], []).size()
				et = Up.act("t_eng", "Crew coming" if idle else "No crew free", func(): Nb.sfx("deny"), "", Kit.DIM); et.modulate.a = 0.6
				et.tooltip_text = "A villager is on the way" if idle else "Every villager is busy at another tower. More come as the castle grows."
			et.set_meta("a", "uneng" if t.engineer != null else "eng"); ord.add_child(et)
		v.add_child(ord)
	# 6 · reset, last, with "sure?"
	var rv: Dictionary = t.reset_value()
	if reset_ask == t:
		var q := Up.para("Start this tower again on another path?%s" % (" %s gold back." % Kit.fmt(rv.gold) if rv.gold > 0 else ""), 17, Kit.PAPER)
		v.add_child(Up.box([Kit.hbox(8, [q, Kit.btn("Yes", "", func(): reset_ask = null; Nb.sfx("ui"); close_menu(true); reset_choice(t), "BtnRed", 17),
			Kit.btn("No", "", func(): reset_ask = null; Nb.sfx("ui"); redraw.call(), "", 17)])], Kit.SHU2, true))
	else:
		var rb := Kit.btn("Change its path%s" % (" · %s gold back" % Kit.fmt(rv.gold) if rv.gold > 0 else ""), "m_restart", func(): reset_ask = t; Nb.sfx("ui"); redraw.call(), "", 16)
		rb.flat = true; rb.modulate.a = 0.75; rb.focus_mode = Control.FOCUS_NONE
		rb.tooltip_text = "Pick a different path for this plot. You get back half the gold spent on it and keep half its progress. Asks first."
		rb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(rb)

## TITAN form (V6.2 batch 12): a progress bar to GOD_AT upgrades, then a big gold button with a "sure?", then the TITAN row.
## Only one tower holds it; asking on another says which tower loses it. Towers.ascend_god(t) spends, strips and plays it.
func god_name(t: Variant) -> String:
	return str(t.god_name()) if t.has_method("god_name") else str(GOD_NAME.get(str(t.branch), ""))

func god_holder(t: Variant) -> Variant:
	for o in Nb.v("Towers", "list", []):
		if o != t and is_instance_valid(o) and o.get("god_on"): return o
	return null

func _god_row(t: Variant, v: VBoxContainer, redraw: Callable) -> void:
	if not t.has_method("ups"): return
	var ups: int = int(t.ups())
	var gat: int = int(t.get_script().get_script_constant_map().get("GOD_AT", GOD_AT))
	var on := bool(t.get("god_on")) if t.get("god_on") != null else false
	var ok := bool(t.get("god")) if t.get("god") != null else false
	if on:
		var r := Kit.hbox(10, [Kit.icon("t_god", Kit.GOLD2, 30), Up.text("TITAN", 21, Kit.GOLD2, true), Up.para("%s every few seconds" % god_name(t), 17, Kit.PAPER)])
		v.add_child(Up.box([r], Kit.GOLD2, true)); return
	if not ok or not t.has_method("god_cost"):
		var nb := Up.next_bar("t_god", "TITAN form: %s" % god_name(t), "%d of %d upgrades" % [ups, gat], minf(1.0, float(ups) / gat), Kit.GOLD, null, 20 if menu_t != null else 17)
		nb.tooltip_text = "At %d upgrades (forms, gold upgrades and vow stars all count) this tower can become a TITAN: it unleashes %s every few seconds. Only one tower can be the TITAN." % [gat, god_name(t)]
		v.add_child(Up.box([nb])); return
	var gc: float = float(t.god_cost())
	var other: Variant = god_holder(t)
	if god_ask == t:
		var l := Up.para(("Move TITAN form here? %s loses it." % tname(other)) if other else "Make this tower your one TITAN?", 17, Kit.PAPER)
		v.add_child(Up.box([Kit.hbox(8, [l, Up.buy("Yes", gc, float(Loot.gold), func():
			god_ask = null
			if not Nb.do("Towers", "ascend_god", [t], false): Nb.sfx("deny")
			redraw.call()), Kit.btn("No", "", func(): god_ask = null; Nb.sfx("ui"); redraw.call(), "", 17)])], Kit.GOLD2, true)); return
	var b := Up.buy("Ascend", gc, float(Loot.gold), func():
		if float(Loot.gold) < gc:
			Nb.sfx("deny"); Nb.do("Hud", "toast", ["TITAN form costs %s gold" % Kit.fmt(gc)]); return
		Nb.sfx("ui"); god_ask = t; redraw.call(), "", 150)
	b.set_meta("a", "god")
	b.tooltip_text = "TITAN form: a new power every few seconds (%s). Only one tower can hold it.%s" % [god_name(t), ("\nMoves it from %s." % tname(other)) if other else ""]
	var gt := Kit.vbox(0, [Up.text("TITAN form", 20, Kit.GOLD2, true), Up.para("%s every few seconds. One tower only." % god_name(t), 16, Kit.DIM)]); gt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Up.box([Kit.hbox(12, [Kit.icon("t_god", Kit.GOLD2, 34), gt, b])], Kit.GOLD2, float(Loot.gold) >= gc))

# ------------------------------------------------------------------ TowerMenu: U inside a tower (time stops, mouse free)
func menu_target() -> Variant:
	var a: Variant = Nb.v("Possess", "active")
	if a != null and a.form: return a
	var c: Variant = Nb.v("Captain", "cmd")
	if c != null and c is Object and c.get("form"): return c
	var u: Variant = Nb.do("Game", "u_tower", [], null)   # on foot beside a tower, or one picked in the castle menu
	return u if u is Object and u.get("form") else null

func open_menu(t: Variant = null) -> void:
	if t == null: t = menu_target()
	if t == null or menu_t != null: return
	menu_t = t
	_menu_paused = get_tree().paused and not (KsNet.co and KsNet.co._held_up)   # (the friend's pause is his to end)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Nb.sfx("ui")
	_menu_at = _focus(t)
	_draw_menu()

func _draw_menu() -> void:
	if menu_t == null: return
	if not menu_t.form: close_menu(); return
	var v := UI.overlay(860, 1000, UI.mode == "towermenu", [], _menu_at.get("beside", false), _menu_at.get("wait", 0.0) * 0.6)
	UI.mode = "towermenu"
	render_panel(menu_t, v, _draw_menu, true)
	v.add_child(UI.row([Kit.btn("Your gear", "m_armory", func(): close_menu(true); get_tree().paused = false; UI.openInventory(), "", 17),
		Kit.btn("Castle  [O]", "m_castle", _to_castle, "", 17), Kit.btn("Back to the fight  [U]", "m_play", func(): close_menu(), "", 17)]))

func _to_castle() -> void: close_menu(true); get_tree().paused = false; UI.openCastle()

func close_menu(for_choice := false) -> void:
	if menu_t == null: return
	menu_t = null
	UI.clear()
	Nb.do("Cam", "end_show")   # (the tower's own cards, if they come next, take the view back at once)
	if for_choice: return
	get_tree().paused = _menu_paused
	if Nb.v("Possess", "active") != null or Nb.v("Captain", "ctl", false): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo): return
	if menu_t != null:
		if ev.physical_keycode in [KEY_U, KEY_ESCAPE, KEY_Q, KEY_E]: close_menu(); Nb.sfx("ui")
		else:
			var t: Variant = menu_t
			match ev.physical_keycode:   # the same keys as on the field, so an upgrade never needs the mouse
				KEY_G: do_enhance(t)
				KEY_R:
					if t.dur >= t.dur_max or not buy_repair(t): Nb.sfx("deny")
				KEY_T: next_target(t)
				KEY_O: _to_castle()
				_: return
			if menu_t != null: _draw_menu()
		get_viewport().set_input_as_handled()
		return
	if ev.physical_keycode == KEY_Y and UI.choice_open and _sure != null and is_instance_valid(_sure_v) and _sure_v.is_inside_tree(): _sure_yes(); get_viewport().set_input_as_handled(); return
	if ev.physical_keycode == KEY_BACKSPACE and Hud.tcard != null and Hud.tcard.visible and UI.mode == "none" and not UI.choice_open and not get_tree().paused and not Hud.intro.hold:
		restart_ask(Possess.active); get_viewport().set_input_as_handled(); return
	if ev.physical_keycode == KEY_U and not UI.choice_open and UI.mode == "none" and menu_target() != null:
		var t: Variant = menu_target()
		# V6.2 batch 15/24: U picks the next form when one is ready, else opens this tower's own menu
		if t.can_upgrade(): upgrade_choice(t)
		else: open_menu(t)
		get_viewport().set_input_as_handled()
