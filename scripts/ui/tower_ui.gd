extends Node
## The tower side of V6.2's UI (sections 24/25): Choice.build / upgrade / vows / reset (big picture cards, time stops; the
## evolve watcher raises a tower's cards the moment it can evolve, "Not now" snoozes it 20 s), the tower panel
## (Hud.renderTowerPanel: next-form tiles, vow button, kills / vow-star bar, Upgrade G / Repair R / Take Q tiles, target modes,
## stat icons, reset with "sure?"), TowerMenu (U inside a tower: that panel over a stopped game) and Battle's tower actions
## (raiseTower / resetTower / upgrade), which no other port owns yet: Battle's own are used if it grows them.
## Reached as UI.tw. Towers come from the Towers port (Tower class): form, level, vow, stars, enh, dur, dur_max, mode...

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const TARGET_MODES := ["first", "last", "strong", "close"]
const TI := {"first": "t_first", "last": "t_last", "strong": "t_strong", "close": "t_close"}
const TT := {"first": "First: the foe closest to the castle", "last": "Last: the foe furthest back", "strong": "Strong: the toughest foe in reach", "close": "Close: the foe nearest this tower"}
const SNOOZE := 20.0
var snooze := {}          # tower -> sim time it may ask again
var queue: Array = []     # choices waiting for the open one to close
var reset_ask: Variant = null
var god_ask: Variant = null   # the tower whose "Ascend to TITAN?" is open
const GOD_AT := 25
const GOD_NAME := {"A": "Titan's Roar", "B": "Divine Judgment", "C": "Heaven's Barrage"}
var menu_t: Variant = null
var _menu_paused := false
var _clock := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

# ------------------------------------------------------------------ Battle's tower actions (V6.2 Battle.raiseTower ...)
func raise_tower(pl: Variant, id: String) -> Variant:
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

func reset_tower(t: Variant, id: String) -> Variant:
	var B := Nb.node("Battle")
	if B and (B.has_method("resetTower") or B.has_method("reset_tower")): return Nb.do("Battle", "resetTower", [t, id])
	var T: Variant = KsData.entry("towers", id)
	if t == null or not t.form or not (T is Dictionary) or int(T.tier) != 1 or Nb.v("Possess", "active") == t: return null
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
	return n

func upgrade(t: Variant, id: String) -> bool:
	var B := Nb.node("Battle")
	if B and B.has_method("upgrade"): return bool(B.upgrade(t, id))
	if t == null or not t.can_upgrade(): return false
	var lvl: int = t.level
	if not t.choose(id): return false
	var st: Variant = Nb.v("Battle", "stats")
	if st is Dictionary: st.upgrades = int(st.get("upgrades", 0)) + 1
	Bus.emit("towerUpgraded", t, lvl + 1)
	Nb.do("Sfx", "play", ["vow" if t.level == 4 else "upgrade", {"x": t.x, "z": t.z, "level": t.level}])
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

func _focus(t: Variant) -> void:
	if t != null and Nb.v("Cam", "camera") != null and Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false): Nb.do("Cam", "show_tower", [t])

## every tower card shows what the choice does as one flat symbol, never a picture of the model: these three for the paths,
## s_<id> for each later form and vow (tools/icons/tower_symbols.py draws them)
const BRANCH_ICO := {"A": "s_barracks", "B": "s_magic", "C": "s_arsenal"}

func build(pl: Variant) -> void:
	var ids := ["heisha", "onmyo", "yagura"]
	var cards := []
	for id in ids:
		var T: Dictionary = KsData.entry("towers", id)
		cards.append({"name": T.name, "jp": T.get("jp", ""), "tag": KsData.table("branch")[T.br].name, "col": br_col(id), "ico": BRANCH_ICO[T.br], "desc": UI._card_desc(T.get("desc", ""))})
	UI.choice("Raise a tower", "Choose its path", cards, func(i):
		_closed()
		raise_tower(pl, ids[i]))   # (the prompt under the crosshair already says E climbs in)
	_watch_cancel()

func upgrade_choice(t: Variant) -> void:
	if t == null or not t.can_upgrade(): return
	if t.level == 3: vows(t); return
	var opts: Array = t.options()
	var col := br_col(t.form)
	var cards := []
	for id in opts:
		var T: Dictionary = KsData.entry("towers", id)
		cards.append({"name": T.name, "jp": T.get("jp", ""), "tag": role_of(id), "col": col, "ico": "s_" + id, "desc": UI._card_desc(T.get("desc", ""))})
	_focus(t)
	UI.choice("%s can evolve" % KsData.entry("towers", t.form).name, "Pick its next form", cards, func(i):
		_closed()
		upgrade(t, opts[i]))
	_watch_cancel(t)

func vows(t: Variant) -> void:
	_focus(t)
	UI.vows(t, func(vid):
		_closed()
		upgrade(t, vid))
	_watch_cancel(t)

func reset_choice(t: Variant) -> void:
	if t == null or not t.form: return
	var v: Dictionary = t.reset_value()
	var cur: String = str(t.branch)
	var ids := ["heisha", "onmyo", "yagura"].filter(func(id): return t.level > 1 or KsData.entry("towers", id).br != cur)
	var cards := []
	for id in ids:
		var T: Dictionary = KsData.entry("towers", id)
		cards.append({"name": T.name, "col": br_col(id), "ico": BRANCH_ICO[T.br], "tag": "Same base · new upgrades" if T.br == cur else KsData.table("branch_en").get(T.br, ""), "desc": UI._card_desc(T.get("desc", ""))})
	_focus(t)
	UI.choice("Reset %s?" % tname(t), "%skeeps half its XP · pick its new path" % ("+%d gold back · " % v.gold if v.gold > 0 else ""), cards, func(i):
		_closed()
		var n: Variant = reset_tower(t, ids[i])
		if n != null: Hud.select(n)
		else: Nb.sfx("deny"))
	_watch_cancel()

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
func stat_lines(t: Variant) -> Array:
	var st: Dictionary = t.st
	var out := []
	var dm: float = t.dmg_mul()
	var fn := func(v: float) -> String: return Kit.fmt(Tower.nice_num(v)) if v >= 20 else str(roundi(v))
	if st.get("kind") == "units":
		var U: Dictionary = st.get("units", {})
		out.append(["Squad", str(U.get("n", 0)) + (" · holds %d" % U.block if U.get("block") else "")])
		out.append(["Strike", fn.call(float(U.get("dmg", 0)) * dm)])
	elif st.get("kind") == "traps":
		out.append(["Caltrops", fn.call(float(st.get("traps", {}).get("dmg", 0)) * dm)])
	else:
		out.append(["Damage", fn.call(float(st.get("dmg", 0)) * dm) + (" ×%d" % st.multi if st.get("multi") else " ×%d" % st.streams if st.get("streams") else "")])
		if st.get("rate"):
			var r: float = float(st.rate) * t.rate_mul() / (Tower.POSSESS_RATE if t.poss() else 1.0)
			out.append(["Rate", (str(roundi(r)) if r >= 10 else str(snappedf(r, 0.1))) + "/s"])
	out.append(["Range", "%d m" % roundi(t.range_()) + (" · +%d%%" % roundi(t.range_gold * 100) if t.range_gold else "")])
	out.append(["Kills", Kit.fmt(t.kills)])
	return out

func _tile(ico: String, label: String, tip: String, cb: Callable, cls := "", key := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(66, 62); b.focus_mode = Control.FOCUS_NONE; b.tooltip_text = tip
	var col := Kit.GOLD2 if cls == "go" else Color("#9fd8ff") if cls == "spirit" else Kit.BAD if cls == "red" else Kit.PAPER
	b.add_theme_stylebox_override("normal", Kit._box(Color(0.06, 0.045, 0.035, 0.9), Color(col, 0.35), 1, 10, Vector4(4, 4, 4, 4)))
	b.add_theme_stylebox_override("hover", Kit._box(Color(0.14, 0.1, 0.07, 0.95), col, 1, 10, Vector4(4, 4, 4, 4)))
	var v := Kit.vbox(1); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := Kit.icon(ico, col, 24); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Kit.rich("[center]%s%s[/center]" % [label, "  [key]%s[/key]" % key if key != "" else ""], 12); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic); v.add_child(l); b.add_child(v)
	if cls == "dis": b.modulate.a = 0.5
	b.pressed.connect(cb)
	return b

## fills v with the panel for tower t; redraw() is called after any button's action
func render_panel(t: Variant, v: VBoxContainer, redraw: Callable, in_menu := false) -> void:
	var T: Dictionary = KsData.entry("towers", t.form)
	var V: Variant = KsData.entry("vows", t.vow) if t.vow else null
	var bcol := Color(br_col(t.form))
	# head: name, level pips (or vow stars), reinforcements
	var pips := ("★".repeat(mini(10, t.stars)) + ("+%d" % (t.stars - 10) if t.stars > 10 else "")) if t.level >= 4 else "◆".repeat(t.level) + "◇".repeat(4 - t.level)
	if t.level >= 4 and t.stars == 0: pips = "◆◆◆◆"
	var head := Kit.hbox(10)
	var pic := TextureRect.new(); pic.custom_minimum_size = Vector2(56, 56); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.preview.get_tex("vows" if t.vow else "towers", t.vow if t.vow else t.form, KsPicSet.to(pic))
	var hv := Kit.vbox(0)
	hv.add_child(Kit.hbox(6, [Kit.label(tname(t).replace("Vow of the ", "").replace("Vow of ", ""), 20), Kit.label(str(V.get("jp", "") if V else T.get("jp", "")), 15, bcol, Kit.jp)]))
	hv.add_child(Kit.rich("[color=%s]%s[/color]%s" % ["#ffd27a" if t.level >= 4 else bcol.to_html(false), pips, "  [color=#ffd27a]+%d[/color]" % t.enh if t.enh else ""], 13))
	hv.add_child(Kit.label(UI._card_desc(str(V.name)).replace("Vow of the ", "").replace("Vow of ", "") if V else role_of(t.form), 12, bcol))
	head.add_child(pic); head.add_child(hv)
	head.tooltip_text = str(V.desc if V else T.get("desc", ""))
	v.add_child(head)
	_god_row(t, v, redraw)
	# 1 · the free upgrade, earned by fighting
	var ready: bool = t.can_upgrade()
	if t.level < 3 and ready:
		var row := Kit.hbox(6)
		var opts: Array = t.options()
		for i in opts.size():
			var id: String = opts[i]
			var N: Dictionary = KsData.entry("towers", id)
			var b := Kit.btn("%d  %s" % [i + 1, N.name], "", func():
				if upgrade(t, id): Hud.done_hint("upgrade"); redraw.call(), "BtnGold", 13)
			b.tooltip_text = "%s · %s\n%s" % [N.name, role_of(id), N.get("desc", "")]
			row.add_child(b)
		v.add_child(row)
	elif t.level == 3 and ready:
		v.add_child(Kit.btn("Swear a Vow", "m_relic", func(): close_menu(true); vows(t), "BtnRed", 15))
	else:
		var pct: float = t.prog_pct()
		var xr := Kit.hbox(8)
		xr.add_child(Kit.icon("m_xp" if t.level >= 4 else "m_ram", Kit.GOLD2, 18))
		var pb := Kit.pbar(pct, Kit.GOLD2, 6); pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		xr.add_child(pb); xr.add_child(Kit.label("%d%%" % roundi(pct * 100), 12))
		xr.tooltip_text = "Next vow star: fills as this tower fights" if t.level >= 4 else "Its %s is earned by KILLS: big foes count more, a hit that helps another tower's kill counts half, and in a swollen horde each kill counts for less" % ("vow" if t.level == 3 else "next form")
		v.add_child(xr)
	# 2 · actions as icon tiles
	var tiles := Kit.hbox(6)
	var ec: float = t.enhance_cost()
	var kind: String = str(t.st.get("kind", ""))
	var what := "more soldiers and war banners" if kind == "units" else "war banners and braziers" if kind in ["traps", "aura"] else "spirit gems and crystals" if str(t.branch) == "B" else "another barrel"
	var gold := float(Loot.gold)
	var enh := _tile("m_up", "[color=#ffd27a]%s[/color]" % Kit.fmt(ec), "Upgrade: +8%% damage, 10%% faster. Adds %s. Counts toward TITAN form." % what, func():
		if t.enhance(): Hud.done_hint("enhance"); redraw.call()
		else: Nb.sfx("deny"), "go" if gold >= ec else "dis", "G")
	enh.set_meta("a", "enh"); tiles.add_child(enh)
	var df: float = t.dur / maxf(1.0, t.dur_max)
	if df < 0.999:
		var rc: float = t.repair_cost()
		var rep := _tile("t_wrench", "[color=#ffd27a]%s[/color]" % Kit.fmt(rc), "%sRepair to full (%d%% now). Towers also mend slowly between waves." % ["Broken! " if t.broken else "", roundi(df * 100)], func():
			if buy_repair(t): redraw.call()
			else: Nb.sfx("deny"), "red" if t.broken else ("" if gold >= rc else "dis"), "R")
		rep.set_meta("a", "rep"); tiles.add_child(rep)
	if not in_menu:
		var C := Nb.node("Captain")
		var tip := "Send the captain: he runs there and climbs in"
		if C:
			var d := Vector2(C.x - t.x, C.z - t.z).length()
			if Nb.gv(C, "in_tower") == t and C.mode == "tower": tip = "You are in it: aim and fire"
			elif C.mode == "down": tip = "The captain is down"
			elif d <= float(Nb.gv(C, "hop_range", 18.0)): tip = "Lead the squad on foot" if str(t.branch) == "A" else "Leap in and fire it yourself"
		var pos := _tile("t_squad" if str(t.branch) == "A" else "m_eye", "Lead" if str(t.branch) == "A" else "Take", tip, func():
			if not Nb.do("Captain", "requestTower", [t, {"player": true}], false) and C and C.has_method("start_leap"): C.start_leap(t, true), "spirit", "E")
		pos.set_meta("a", "possess"); tiles.add_child(pos)
	# batch 38: villagers staff towers by themselves; this tile only keeps one away from this tower, or calls one back
	if Nb.node("Villagers") and not in_menu:
		var et: Button
		if t.engineer != null:
			et = _tile("t_eng", "✓", "Tower crew at work: repairs, +12% speed, +8% range, gathers gold, warns of big threats. Click to keep this tower without one (he goes to another).", func():
				t.no_eng = true; Nb.do("Villagers", "unassign", [t]); Nb.sfx("ui"); redraw.call(), "go")
		elif t.no_eng:
			et = _tile("t_eng", "✕", "No engineer here (you sent him away). Click to let one come back.", func():
				t.no_eng = false; Nb.do("Villagers", "assign", [t]); Nb.sfx("ui"); redraw.call())
		else:
			var idle: int = Nb.do("Villagers", "idle", [], []).size()
			et = _tile("t_eng", "…", "An engineer is coming" if idle else "Every villager is busy at another tower. More come as the castle grows.", func(): Nb.sfx("deny"), "dis")
		et.set_meta("a", "uneng" if t.engineer != null else "eng"); tiles.add_child(et)
	# the squad's post: Move, then click the ground (Hud.rally_mode; Game sends the click to Units.set_rally)
	if kind == "units" and not in_menu:
		var on: bool = Hud.rally_mode
		var rt := _tile("m_wave", "…" if on else "Move", "Click the ground where the squad should stand" if on else "Move the squad: then click the ground", func():
			Hud.rally_mode = not Hud.rally_mode; Nb.sfx("ui"); redraw.call(), "go" if on else "")
		rt.set_meta("a", "rally"); tiles.add_child(rt)
	v.add_child(tiles)
	# target modes
	if not kind in ["aura", "traps"]:
		var tg := Kit.hbox(4)
		for m in TARGET_MODES:
			var b := Button.new(); b.icon = Kit.tex(TI[m]); b.expand_icon = true; b.custom_minimum_size = Vector2(40, 32); b.tooltip_text = TT[m]
			b.toggle_mode = true; b.button_pressed = t.mode == m; b.focus_mode = Control.FOCUS_NONE
			b.add_theme_stylebox_override("normal", Kit._box(Color(0.06, 0.045, 0.035, 0.8), Color(Kit.GOLD, 0.25), 1, 8, Vector4(6, 3, 6, 3)))
			b.add_theme_stylebox_override("pressed", Kit._box(Color(0.3, 0.22, 0.1, 0.9), Kit.GOLD2, 1, 8, Vector4(6, 3, 6, 3)))
			b.pressed.connect(func(): t.mode = m; t.mode_set = true; t.target = null; Nb.sfx("ui"); redraw.call())
			tg.add_child(b)
		var tl := Kit.label("TARGET", 10, Kit.DIM); tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tg.add_child(tl); tg.add_child(Kit.key_cap("T", 28))
		v.add_child(tg)
	# stat icons
	var SI := {"Damage": "rs_sword", "Strike": "rs_sword", "Caltrops": "rs_sword", "Rate": "t_rate", "Range": "t_range", "Kills": "t_kill", "Squad": "t_squad"}
	var sr := Kit.hbox(12)
	for s in stat_lines(t):
		var c := Kit.hbox(4, [Kit.icon(SI.get(s[0], "m_xp"), Kit.DIM, 16), Kit.label(s[1], 13)])
		c.tooltip_text = s[0]
		sr.add_child(c)
	v.add_child(sr)
	# 3 · reset, last, with "sure?"
	var rv: Dictionary = t.reset_value()
	if reset_ask == t:
		var ra := Kit.hbox(8)
		ra.add_child(Kit.rich("[ico=m_restart] Reset this tower?%s" % (" [color=#ffd27a][b]+%d[/b][/color]" % rv.gold if rv.gold > 0 else ""), 13))
		ra.add_child(Kit.btn("Yes", "", func(): reset_ask = null; Nb.sfx("ui"); close_menu(true); reset_choice(t), "BtnRed", 13))
		ra.add_child(Kit.btn("No", "", func(): reset_ask = null; Nb.sfx("ui"); redraw.call(), "", 13))
		v.add_child(ra)
	else:
		var rb := Kit.btn("Reset%s" % (" +%d" % rv.gold if rv.gold > 0 else ""), "m_restart", func(): reset_ask = t; Nb.sfx("ui"); redraw.call(), "", 12)
		rb.flat = true; rb.tooltip_text = "Reset: pick a different path for this plot. You get back half the gold spent on it and keep half its XP. Asks first."
		rb.size_flags_horizontal = Control.SIZE_SHRINK_END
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
		var r := Kit.hbox(8, [Kit.icon("t_god", Kit.GOLD2, 22), Kit.label("TITAN", 15, Kit.GOLD2), Kit.label(god_name(t), 13)])
		r.tooltip_text = "TITAN form: every few seconds it unleashes %s" % god_name(t)
		v.add_child(r); return
	if not ok or not t.has_method("god_cost"):
		var r := Kit.hbox(8)
		r.add_child(Kit.icon("t_god", Kit.DIM, 18))
		var pb := Kit.pbar(minf(1.0, float(ups) / gat), Kit.GOLD, 6); pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(pb); r.add_child(Kit.label("%d/%d" % [ups, gat], 12, Kit.DIM))
		r.tooltip_text = "TITAN form can be chosen at %d upgrades (evolutions, reinforcements and vow stars). It gains a new power: %s." % [gat, god_name(t)]
		v.add_child(r); return
	var gc: float = float(t.god_cost())
	var other: Variant = god_holder(t)
	if god_ask == t:
		var a := Kit.hbox(8)
		a.add_child(Kit.icon("t_god", Kit.GOLD2, 22))
		var q := ("Move TITAN form here? [b]%s[/b] loses it." % tname(other)) if other else "Ascend this tower to TITAN form?"
		var l := Kit.rich("%s [color=#ffd27a][b]%s[/b][/color]" % [q, Kit.fmt(gc)], 13); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_child(l)
		a.add_child(Kit.btn("Yes", "", func():
			god_ask = null
			if not Nb.do("Towers", "ascend_god", [t], false): Nb.sfx("deny")
			redraw.call(), "BtnGold", 13))
		a.add_child(Kit.btn("No", "", func(): god_ask = null; Nb.sfx("ui"); redraw.call(), "", 13))
		v.add_child(a); return
	var b := Kit.btn("Ascend to TITAN  %s" % Kit.fmt(gc), "t_god", func():
		if float(Loot.gold) < gc:
			Nb.sfx("deny"); Nb.do("Hud", "toast", ["TITAN form costs %s gold" % Kit.fmt(gc)]); return
		Nb.sfx("ui"); god_ask = t; redraw.call(), "BtnGold", 15)
	b.set_meta("a", "god")
	b.tooltip_text = "TITAN form: a new power every few seconds (%s). Only one tower can hold it.%s" % [god_name(t), ("\nMoves it from %s." % tname(other)) if other else ""]
	if float(Loot.gold) < gc: b.modulate.a = 0.6
	v.add_child(b)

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
	_menu_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Nb.sfx("ui")
	_draw_menu()

func _draw_menu() -> void:
	if menu_t == null: return
	if not menu_t.form: close_menu(); return
	var v := UI.overlay(380)
	UI.mode = "towermenu"
	render_panel(menu_t, v, _draw_menu, true)
	v.add_child(UI.row([Kit.btn("Your gear", "m_armory", func(): close_menu(true); get_tree().paused = false; UI.openInventory(), "", 13),
		Kit.btn("Castle  [O]", "m_castle", func(): close_menu(true); get_tree().paused = false; UI.openCastle(), "", 13)]))
	v.add_child(Kit.rich("[center][color=#bdb19b]Time is stopped · [key]U[/key] or [key]Esc[/key] back to the fight[/color][/center]", 12))

func close_menu(for_choice := false) -> void:
	if menu_t == null: return
	menu_t = null
	UI.clear()
	if for_choice: return
	get_tree().paused = _menu_paused
	if Nb.v("Possess", "active") != null or Nb.v("Captain", "ctl", false): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo): return
	if menu_t != null:
		if ev.physical_keycode in [KEY_U, KEY_ESCAPE, KEY_Q, KEY_E]: close_menu(); Nb.sfx("ui"); get_viewport().set_input_as_handled()
		return
	if ev.physical_keycode == KEY_U and not UI.choice_open and UI.mode == "none" and menu_target() != null:
		var t: Variant = menu_target()
		# V6.2 batch 15/24: U picks the next form when one is ready, else opens this tower's own menu
		if t.can_upgrade(): upgrade_choice(t)
		else: open_menu(t)
		get_viewport().set_input_as_handled()
