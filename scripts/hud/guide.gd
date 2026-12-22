extends Control
## V6.2 Guide (batch 11/32) and Lessons (batch 51), under the HUD (Hud.guide).
## GUIDE: small suggestion cards that react to a real battle. Never pauses or blocks: one card at a time, a gold marker on the
## thing it talks about (an edge arrow when it's off screen) or a pulsing ring round the HUD button to press. A tip is done for
## good when you do the thing (even before it shows), close it, or after it has shown twice. SAVE.guide.done = {id: 1}.
## LESSONS ("First steps"): realm 1, wave 0, once (SAVE.story.lessons): seven steps in order, each with a progress bar,
## passed straight through when the player is already ahead. Settings > Replay tutorial tips calls replay().
## THE CASTLE CHAPTER, the lessons' second part, once (SAVE.story.castleLesson): enter the castle, press Upgrade all, leap back out. It
## waits for the first break between waves with two towers standing and the gold for all of them in hand (c_want), in any realm.
## Systems are read through Nb (Battle, Towers, World.plots, Possess, Captain, Loot, Castle), so tips for systems not ported
## yet simply never fit. Flags come from V6.2's Bus events (towerBuilt, possess, enhance, repaired, relicPicked...).

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const GAP := 4.0
const LIFE := 30.0
const SNOOZE := 70.0
const FIRST := 2.5
var tips: Array = []
var lessons: Array = []        # the part that runs now: first_steps or castle_steps
var first_steps: Array = []
var castle_steps: Array = []
var flags := {}
var snoozed := {}
var shows := {}
var cur: Variant = null
var shown_t := 0.0
var gap_t := 0.0
var scan_t := 0.0
var start_t := 0.0
var clock := 0.0
var _pp: Variant = null
var _pp_t := 0.0
var _k := ""
# lessons
var l_active := false
var l_i := 0
var l_flags := {}
var fire_t := 0.0
var ok_t := 0.0
var _l_busy := false
var _l_wait := 0.0
var _l_pend := false
var _c_wait := 0.0
# views
var card: PanelContainer
var c_ico: TextureRect
var c_title: Label
var c_text: RichTextLabel
var c_sub: RichTextLabel
var c_foot: Label
var lcard: PanelContainer
var l_n: Label
var l_dots: HBoxContainer
var l_ico: TextureRect
var l_title: Label
var l_keys: RichTextLabel
var l_sub: RichTextLabel
var l_bar: ProgressBar
var l_bar_n: Label
var l_why: Label
var ptr: Control
var spot: Control
var _spot_el: Control = null
var _offs: Array = []

static func K(k: String) -> String: return "[key]%s[/key]" % k

# ------------------------------------------------------------------ the world, read safely
func towers() -> Array: return Nb.v("Towers", "list", []).filter(func(t): return Nb.gv(t, "form") != null and str(Nb.gv(t, "form")) != "")
func near(arr: Array, x: float, z: float) -> Variant:
	var b: Variant = null; var bd := 1e9
	for o in arr:
		var d := Vector2(float(Nb.gv(o, "x", 0.0)) - x, float(Nb.gv(o, "z", 0.0)) - z).length()
		if d < bd: bd = d; b = o
	return b
func gy(x: float, z: float) -> float: return float(Nb.do("World", "groundY", [x, z], Nb.do("World", "height", [x, z], 0.0)))
func tp(t: Variant) -> Variant:
	if t == null: return null
	return {"x": float(Nb.gv(t, "x", 0.0)), "y": float(Nb.gv(t, "y", 0.0)) + 6.4, "z": float(Nb.gv(t, "z", 0.0))}
func pp(pl: Variant) -> Variant:
	if pl == null: return null
	return {"x": float(pl.x), "y": gy(pl.x, pl.z) + 2.2, "z": float(pl.z)}
func here() -> Vector2:
	var a: Variant = Nb.v("Possess", "active")
	if a != null: return Vector2(Nb.gv(a, "x", 0.0), Nb.gv(a, "z", 0.0))
	return Vector2(Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0))
func wall_p() -> Dictionary:
	var h := here(); var d := maxf(h.length(), 1.0); var r := float(Nb.do("Castle", "wallR", [], 10.0)) + 0.6
	return {"x": h.x / d * r, "y": gy(h.x / d * r, h.y / d * r) + 2.6, "z": h.y / d * r}
func castle_p() -> Dictionary: return {"x": 0.0, "y": gy(0, 0) + 10.0, "z": 0.0}
func bulk_cost() -> float: return float(Nb.gv(Nb.do("Towers", "bulk", ["all"], {}), "cost", 1e12))
func _castle_way() -> String:
	var m := mode()
	return "Click the castle" if m == "map" else "Look at the castle and press %s, or jump down with %s" % [K("F"), K("Q")] if m == "tower" else "Run to the castle wall and press %s" % K("F")
func castle_open() -> bool: return str(Nb.v("Hud", "sel", "")) == "castle" and Hud.panel and Hud.panel.visible
func near_foe() -> Variant:
	var b: Variant = null; var bd := 60.0
	var cx := float(Nb.v("Captain", "x", 0.0)); var cz := float(Nb.v("Captain", "z", 0.0))
	for e in Nb.v("Enemies", "list", []):
		if not e.alive or Nb.gv(e, "kite", false) or Nb.gv(e, "untargetable", false): continue
		var d := Vector2(e.x - cx, e.z - cz).length()
		if d < bd: bd = d; b = e
	return b
func foe_p() -> Variant:
	var e: Variant = near_foe()
	if e == null: return null
	return {"x": e.x, "y": float(Nb.gv(e, "y", 0.0)) + float(e.def.get("center", 0.6)) * float(Nb.gv(e, "scale", 1.0)) * 2 + 1.2, "z": e.z, "foe": true}
func open_plots() -> Array: return Nb.v("World", "plots", []).filter(func(pl): return pl.get("open", false) and pl.get("tower") == null)
func rights() -> int: return int(Nb.v("Battle", "rights", 0))
func earn() -> int: return int(Nb.v("Battle", "stats", {}).get("earn", 0))
func gold() -> float: return float(Nb.v("Loot", "gold", 0.0))
func can_up(t) -> bool: return bool(Nb.do_on(t, "canUpgrade", [], false))
func enh_cost(t) -> float: return float(Nb.do_on(t, "enhanceCost", [], 1e12))
func carrying() -> bool:
	var c: Variant = Nb.do("Loot", "carried", [], Nb.v("Captain", "carrying"))
	return c != null and not (c is bool and c == false)
func wave() -> int: return int(Nb.v("Battle", "wave", 0))
func hop_t() -> Variant:
	var a: Variant = Nb.v("Possess", "active")
	if a == null or Nb.v("Captain", "cmd") != null or str(Nb.gv(a, "branch", "")) == "A": return null
	var b: Variant = null; var bd := 1e9; var hr := float(Nb.v("Captain", "hop_range", 18.0))
	for t in towers():
		if t == a or Nb.gv(t, "broken", false): continue
		var d := Vector2(t.x - a.x, t.z - a.z).length()
		if d <= hr and d < bd: bd = d; b = t
	return b

func mode() -> String:
	if Nb.v("Keep", "active", false): return "keep"
	if Nb.v("Possess", "active") != null: return "lead" if Nb.v("Captain", "cmd") != null else "tower"
	if Nb.v("Captain", "ctl", false): return "foot"
	if Nb.do("Captain", "inVillage", [], false) and str(Nb.v("Captain", "mode", "")) != "tower": return "castle"
	return "map"

# ------------------------------------------------------------------ the tips (V6.2 GUIDE_TIPS) and lessons (LESSONS)
func _defs() -> void:
	var tri := "[ico=heisha] Soldiers  [ico=onmyo] Magic  [ico=yagura] Guns"
	tips = [
		{"id": "move", "ico": "odachi", "title": "Fight on foot", "modes": ["foot"],
			"when": func(): return rights() <= 0 and towers().is_empty(),
			"text": func(_m): return "%s move · %s swing · %s sprint · %s dodge" % [K("WASD"), K("LMB"), K("Shift"), K("V")],
			"sub": func(_m):
				var nk := int(Nb.do("Battle", "nextUnlockKills", [], 0))
				return "Break [b]%d[/b] more foes to earn your first tower" % maxi(0, nk - earn()) if nk else "",
			"target": func(_m): return foe_p(),
			"done": func(): return earn() >= 4 or flags.has("built")},
		{"id": "build", "ico": "yagura", "title": "Build a tower", "modes": ["foot", "map"],
			"when": func(): return rights() > 0 and not open_plots().is_empty(),
			"text": func(m): return "Click any glowing plot to build your tower" if m == "map" else "Walk to any glowing plot and press %s" % K("E"),
			"sub": func(_m): return tri + "\nAny path can be reset later",
			"target": func(_m): var h := here(); return pp(near(open_plots(), h.x, h.y)),
			"done": func(): return flags.has("built")},
		{"id": "drum", "ico": "m_wave", "title": "Start the wave", "modes": ["foot", "map", "castle", "tower"],
			"when": func(): return Nb.v("Battle", "state", "") == "prep" and towers().size() > 0 and rights() <= 0,
			"text": func(_m): return "When you are ready, press %s or click the drum below" % K("Enter"),
			"sub": func(_m): return "It also starts by itself when its ring runs out. Calling early pays bonus gold.",
			"ui": func(_m): return Hud.ready_btn if Hud.ready_btn and Hud.ready_btn.is_visible_in_tree() else null,
			"done": func(): return wave() >= 1},
		{"id": "aim", "ico": "m_eye", "title": "You are in the tower", "modes": ["tower"], "life": 14.0, "once": true,
			"text": func(_m): return "%s look · %s fire · %s aim · %s jump down" % [K("Mouse"), K("LMB"), K("RMB"), K("Q")],
			"sub": func(_m): return "Fill the bar, then press %s for overdrive" % K("Space")},
		{"id": "lead", "ico": "t_squad", "title": "Leading the squad", "modes": ["lead"], "life": 14.0, "once": true,
			"text": func(_m): return "Your soldiers follow you. %s rally them to a spot" % K("RMB"),
			"sub": func(_m): return "%s strike · %s step out of the automaton" % [K("LMB"), K("Q")]},
		{"id": "repair", "ico": "t_wrench", "title": "A tower is damaged", "modes": ["foot", "map", "tower"],
			"when": func(): return towers().any(func(t): return float(Nb.gv(t, "dur", 1.0)) < float(Nb.gv(t, "durMax", 1.0)) * 0.6),
			"text": func(m): return "Click it, then press %s to repair it" % K("R") if m == "map" else "Jump down with %s, then press %s next to it" % [K("Q"), K("T")] if m == "tower" else "Stand next to it and press %s to repair it" % K("T"),
			"sub": func(_m): return "Repairs cost gold. A broken tower stops fighting.",
			"target": func(_m): var h := here(); return tp(near(towers().filter(func(t): return float(Nb.gv(t, "dur", 1.0)) < float(Nb.gv(t, "durMax", 1.0)) * 0.6), h.x, h.y)),
			"ui": func(m): return Hud.ui_el("rep") if m == "map" else null,
			"done": func(): return flags.has("repair")},
		{"id": "evolve", "ico": "m_up", "title": "Upgrade ready", "modes": ["foot", "map", "tower"],
			"when": func(): return towers().any(can_up),
			"text": func(m):
				var a: Variant = Nb.v("Possess", "active")
				if m == "map": return "Click the glowing [color=#ffd27a]▲[/color] tower and pick its next form"
				if m == "tower" and a != null and can_up(a): return "Press %s to pick this tower's next form" % K("U")
				return "Walk up to the glowing [color=#ffd27a]▲[/color] tower and press %s" % K("U"),
			"sub": func(_m): return "Towers earn upgrades from the foes they break",
			"target": func(_m):
				var a: Variant = Nb.v("Possess", "active")
				if a != null and can_up(a): return null
				var h := here(); return tp(near(towers().filter(can_up), h.x, h.y)),
			"done": func(): return flags.has("upgraded")},
		{"id": "relic", "ico": "m_relic", "title": "A relic dropped", "modes": ["foot", "map", "tower", "castle"],
			"when": func(): return not Nb.v("Loot", "relics", []).is_empty() and not carrying(),
			"text": func(m): return "Walk over the glowing relic to pick it up" if m == "foot" else "Leap out with %s, then walk over it" % K("Q") if m == "castle" else "Jump down with %s, then walk over it" % K("Q"),
			"sub": func(_m): return "Relics make your castle grow",
			"target": func(_m):
				var h := here(); var r: Variant = near(Nb.v("Loot", "relics", []), h.x, h.y)
				return {"x": r.x, "y": gy(r.x, r.z) + 1.8, "z": r.z} if r != null else null,
			"done": func(): return flags.has("relic") or carrying()},
		{"id": "carry", "ico": "m_castle", "title": "Carry it home", "modes": ["foot"],
			"when": func(): return carrying(),
			"text": func(_m): return "Bring the relic back into the castle",
			"target": func(_m): return wall_p(),
			"done": func(): return flags.has("home") and not carrying()},
		{"id": "climb", "ico": "yagura", "title": "Take over a tower", "modes": ["foot"],
			"when": func(): return wave() >= 1 and towers().size() > 0,
			"text": func(_m):
				var t: Variant = near(towers(), Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0))
				return "Walk up to your barracks and press %s to lead its squad" % K("F") if t != null and str(Nb.gv(t, "branch", "")) == "A" else "Walk up to a tower and press %s to climb in" % K("F"),
			"sub": func(_m):
				var t: Variant = near(towers(), Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0))
				return "You step into its automaton and the soldiers follow you. With you there it levels twice as fast." if t != null and str(Nb.gv(t, "branch", "")) == "A" else "You aim and fire it yourself. With you inside it hits much harder and levels twice as fast.",
			"target": func(_m): return tp(near(towers(), Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0))),
			"done": func(): return flags.has("possess")},
		{"id": "hop", "ico": "b_towers", "title": "Leap between towers", "modes": ["tower"],
			"when": func(): return hop_t() != null,
			"text": func(_m): return "Look at the other tower and press %s to leap to it" % K("F"),
			"sub": func(_m): return "Its number key works too. Only towers within a leap.",
			"target": func(_m): return tp(hop_t()),
			"done": func(): return flags.has("hop")},
		{"id": "gold", "ico": "rs_coin", "title": "Spend your gold", "modes": ["foot", "map", "tower"],
			"when": func(): return wave() >= 1 and towers().any(func(t): return gold() >= enh_cost(t)),
			"text": func(m): return "Click a tower, then press %s to upgrade it" % K("G") if m == "map" else "Press %s to upgrade this tower" % K("G") if m == "tower" else "Stand at a tower and press %s to upgrade it" % K("G"),
			"sub": func(_m): return "More damage and range every time. Gold comes from broken foes.",
			"target": func(_m):
				if Nb.v("Possess", "active") != null: return null
				var h := here(); return tp(near(towers().filter(func(t): return gold() >= enh_cost(t)), h.x, h.y)),
			"ui": func(m): return Hud.ui_el("enh") if m == "map" else null,
			"done": func(): return flags.has("enhance")},
		{"id": "guard", "ico": "w_gate", "title": "Upgrade the castle", "modes": ["foot", "castle", "map"],
			"when": func(): return wave() >= 2 and Nb.node("Castle") != null and gold() >= float(Nb.do("Castle", "shopCost", ["walls"], 1e12)),
			"text": func(_m): return "Press %s to open [b]Castle Upgrades[/b]" % K("O"),
			"sub": func(_m): return "Gold buys walls, guns, tower and treasury upgrades · they never run out",
			"ui": func(_m): return Hud.ui_el("castup") if castle_open() else null,
			"done": func(): return flags.has("guard") or float(Nb.do("Castle", "shopTotal", [], 0)) > 0},
		{"id": "gear", "ico": "m_armor", "title": "Gear found", "modes": ["foot", "map", "tower", "castle", "lead"],
			"when": func(): return flags.has("gearNew"),
			"text": func(_m): return "Press %s: new gear is worn at once, and upgrade tokens are spent there" % K("U"),
			"done": func(): return flags.has("inv")},
		{"id": "keep", "ico": "k_gun", "title": "Man the keep", "modes": ["foot", "castle", "tower"],
			"when": func(): return bool(Nb.do("Castle", "keepReady", [], false)),
			"text": func(m):
				var n: String = str(KsData.table("keep_trees").get(str(Save.data.castle.keep.get("tree", "")), {}).get("name", "keep"))
				return "Press %s to man the %s" % [K("E"), n] if m == "castle" else "Leap into the castle with %s, then press %s to man the %s" % [K("F"), K("E"), n] if m == "tower" else "At the castle wall press %s to man the %s" % [K("R"), n],
			"sub": func(_m): return "The castle's own great weapon. It grows with the castle.",
			"target": func(_m): return null if Nb.do("Captain", "inVillage", [], false) else wall_p(),
			"done": func(): return flags.has("keep")},
	]
	var unlock: Array = KsData.table("unlock_kills")
	first_steps = [
		{"id": "drum", "ico": "m_wave", "title": "Sound the war drum", "why": "The rams are already on the road. Meet them in the field.",
			"keys": func(): return "%s or click the drum below" % K("Enter"),
			"ui": func(): return Hud.ready_btn if Hud.ready_btn and Hud.ready_btn.is_visible_in_tree() else null,
			"done": func(): return wave() >= 1},
		{"id": "sword", "ico": "odachi", "title": func(): return "Break rams with your %s" % _held(), "why": "Every ram you break pays the villagers to build.",
			"keys": func(): return "%s move · %s swing · %s sprint · %s dodge" % [K("WASD"), K("LMB"), K("Shift"), K("V")],
			"prog": func(): var n := int(unlock[0]) if unlock.size() else 4; return [mini(n, earn()), n],
			"target": func(): return foe_p(),
			"done": func(): return rights() > 0 or towers().size() > 0},
		{"id": "build", "ico": "yagura", "title": "Build your first tower", "why": "A tower keeps fighting while you are busy somewhere else.",
			"keys": func(): return "Click a glowing plot" if mode() == "map" else "Walk to a glowing plot and press %s" % K("E"),
			"sub": func(): return tri,
			"target": func(): var h := here(); return pp(near(open_plots(), h.x, h.y)),
			"done": func(): return towers().size() > 0},
		{"id": "climb", "ico": "yagura", "title": "Climb into your tower", "why": "With you inside, it hits much harder and levels twice as fast.",
			"keys": func():
				var t: Variant = near(towers(), Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0))
				return "Walk up to your barracks and press %s to lead its squad" % K("F") if t != null and str(Nb.gv(t, "branch", "")) == "A" else "Walk up to it and press %s" % K("F"),
			"target": func(): return tp(near(towers(), Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0))),
			"done": func(): return l_flags.has("possess")},
		{"id": "fire", "ico": "m_eye", "title": "Aim and fire it yourself", "why": "No aim help: your shot goes exactly where you aim.",
			"keys": func(): return "%s strike · %s rally the squad · %s step out" % [K("LMB"), K("RMB"), K("Q")] if Nb.v("Captain", "cmd") != null else "%s look · %s fire · %s aim · %s jump down" % [K("Mouse"), K("LMB"), K("RMB"), K("Q")],
			"prog": func(): return [mini(3, floori(fire_t)), 3],
			"done": func(): return fire_t >= 3},
		{"id": "throw", "ico": "a_shuriken", "title": "Throw your shuriken", "why": "You get a handful each wave. Spend them when a crowd gets close: they come back at the next wave.",
			"keys": func(): return "Jump down with %s, then %s throws" % [K("Q"), K("R")] if mode() == "tower" else "%s throw · the stars find the foes near you" % K("R"),
			"prog": func(): return [mini(2, int(l_flags.get("thrown", 0))), 2],
			"target": func(): return foe_p(),
			"done": func(): return int(l_flags.get("thrown", 0)) >= 2 or wave() >= 4},
		{"id": "gold", "ico": "rs_coin", "title": "Upgrade a tower", "why": "Gold from broken rams makes every tower stronger.",
			"keys": func():
				var m := mode()
				return "Click a tower, then press %s" % K("G") if m == "map" else "Press %s to upgrade this tower" % K("G") if m == "tower" else "Stand at a tower and press %s" % K("G"),
			"sub": func():
				var ts := towers()
				return "Break more rams: [b]%s[/b] gold needed" % Kit.fmt(enh_cost(ts[0])) if ts.size() and gold() < enh_cost(ts[0]) else "",
			"target": func():
				if Nb.v("Possess", "active") != null: return null
				var h := here(); return tp(near(towers(), h.x, h.y)),
			"done": func(): return l_flags.has("enhance") or wave() >= 5},
	]
	castle_steps = [
		{"id": "castle", "ico": "m_castle", "title": "Enter your castle", "why": "From inside you can strengthen every tower at once.",
			"keys": _castle_way,
			"target": func(): return wall_p() if mode() == "foot" else castle_p(),
			"done": func(): return castle_open() or l_flags.has("upall")},
		{"id": "upall", "ico": "m_up", "title": "Upgrade every tower", "why": "More damage and faster fire, for all of them together. Come back whenever your purse is full.",
			"keys": func(): return "Click [b]Upgrade all[/b]" if castle_open() else _castle_way(),
			"sub": func():
				var c := bulk_cost()
				return "Break more rams: [b]%s[/b] gold needed" % Kit.fmt(c) if gold() < c else "",
			"ui": func(): return Hud.ui_el("upall"),
			"target": func(): return null if castle_open() else (wall_p() if mode() == "foot" else castle_p()),
			"done": func(): return l_flags.has("upall")},
		{"id": "out", "ico": "odachi", "title": "Back to the fight", "why": "In, upgrade, out: it takes a few seconds between waves.",
			"keys": func(): return "Press %s to leap out over the wall" % K("Q"),
			"done": func(): return mode() in ["foot", "tower", "lead"]},
	]

# ------------------------------------------------------------------ build
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_defs()
	card = _panel(Color(Kit.GOLD, 0.55))
	var h := Kit.hbox(12)
	c_ico = Kit.icon("odachi", Kit.GOLD2, 40); c_ico.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := Kit.vbox(4)
	c_title = Kit.label("", 22, Kit.GOLD2, Kit.serif_b)
	c_text = Kit.rich("", 20); c_text.custom_minimum_size.x = 440
	c_sub = Kit.rich("", 16, Kit.DIM); c_sub.custom_minimum_size.x = 440
	var f := Kit.hbox(10)
	c_foot = Kit.label("", 11, Kit.DIM); c_foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var off := Kit.btn("Hide tips", "", func(): off_tips(); Nb.sfx("ui"); Hud.toast("Tips hidden · turn them back on in Settings"), "", 11); off.flat = true
	var x := Kit.btn("×", "", func():
		if cur != null: finish(cur, true)
		Nb.sfx("ui"), "", 14); x.flat = true; x.tooltip_text = "Got it"
	f.add_child(c_foot); f.add_child(off); f.add_child(x)
	v.add_child(c_title); v.add_child(c_text); v.add_child(c_sub); v.add_child(f)
	h.add_child(c_ico); h.add_child(v); card.add_child(h)
	card.anchor_left = 0; card.anchor_top = 0.3; card.anchor_bottom = 0.3; card.offset_left = 18
	card.visible = false
	add_child(card)
	# the lesson card
	lcard = _panel(Color("#ffd27a", 0.7))
	var lv := Kit.vbox(6)
	var lh := Kit.hbox(10)
	l_n = Kit.label("", 11, Kit.DIM); l_n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_dots = Kit.hbox(4)
	var sk := Kit.btn("Skip", "", func(): l_end(true); Nb.sfx("ui"), "", 11); sk.flat = true
	lh.add_child(l_n); lh.add_child(l_dots); lh.add_child(sk)
	var lb := Kit.hbox(12)
	l_ico = Kit.icon("m_wave", Kit.GOLD2, 44)
	l_title = Kit.label("", 26, Kit.PAPER, Kit.serif_b)
	lb.add_child(l_ico); lb.add_child(l_title)
	l_keys = Kit.rich("", 20); l_keys.custom_minimum_size.x = 480
	l_sub = Kit.rich("", 16, Kit.DIM); l_sub.custom_minimum_size.x = 480
	var lp := Kit.hbox(8)
	l_bar = Kit.pbar(0, Kit.GOLD2, 6); l_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l_bar_n = Kit.label("", 12, Kit.PAPER)
	lp.add_child(l_bar); lp.add_child(l_bar_n); lp.name = "prog"
	l_why = Kit.label("", 16, Kit.DIM); l_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l_why.custom_minimum_size.x = 480
	for c in [lh, lb, l_keys, l_sub, lp, l_why]: lv.add_child(c)
	lcard.add_child(lv)
	lcard.anchor_left = 0; lcard.anchor_top = 0.24; lcard.anchor_bottom = 0.24; lcard.offset_left = 18   # left, where the tips stand: the wave banners own the middle
	lcard.visible = false
	add_child(lcard)
	# the marker over the world spot, and the ring round a HUD button
	ptr = Control.new(); ptr.mouse_filter = Control.MOUSE_FILTER_IGNORE; ptr.visible = false
	ptr.draw.connect(func():
		var k := 1.0 + 0.12 * sin(clock * 6.0)
		var P := PackedVector2Array([Vector2(-11, -9), Vector2(0, 6), Vector2(11, -9), Vector2(0, -3)])
		for i in P.size(): P[i] = P[i] * 1.3 * k
		ptr.draw_colored_polygon(P, Color("#ffd27a"))
		ptr.draw_polyline(P + PackedVector2Array([P[0]]), Color(0.08, 0.05, 0.02, 0.9), 2, true))
	add_child(ptr)
	spot = Control.new(); spot.mouse_filter = Control.MOUSE_FILTER_IGNORE; spot.visible = false
	spot.draw.connect(func():
		var a := 0.55 + 0.45 * sin(clock * 5.0)
		spot.draw_rect(Rect2(Vector2.ZERO, spot.size), Color(1, 0.82, 0.48, a), false, 3)
		var c := Vector2(spot.size.x / 2, -16 - 4 * sin(clock * 6.0))
		spot.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -8), c + Vector2(0, 6), c + Vector2(10, -8)]), Color("#ffd27a")))
	add_child(spot)
	for ev in [["towerBuilt", "built"], ["villageIn", "castleIn"], ["towerUpgraded", "upgraded"], ["enhance", "enhance"], ["repaired", "repair"],
			["towerFixed", "repair"], ["guardHired", "guard"], ["keepEnter", "keep"], ["relicPicked", "relic"], ["castleUp", "home"], ["gearFound", "gearNew"]]:
		_offs.append(Bus.on(ev[0], func(_a = null, _b = null, _c = null): flag(ev[1])))
	_offs.append(Bus.on("possess", func(t = null, _b = null, _c = null):
		l_flags.possess = 1
		if _pp != null and _pp != t and clock - _pp_t < 3: flag("hop")
		flag("possess")))
	_offs.append(Bus.on("enhance", func(_a = null, _b = null, _c = null): l_flags.enhance = 1))
	_offs.append(Bus.on("upgradedAll", func(_a = null, _b = null, _c = null): l_flags.upall = 1))
	_offs.append(Bus.on("thrown", func(_a = null, _b = null, _c = null): if l_active: l_flags.thrown = int(l_flags.get("thrown", 0)) + 1))
	_offs.append(Bus.on("battleStart", func(_a = null, _b = null, _c = null): reset()))

func _exit_tree() -> void:
	for f in _offs: f.call()

func _panel(edge: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Kit._box(Color(0.055, 0.04, 0.03, 0.92), edge, 1, 12, Vector4(14, 12, 16, 12))
	sb.border_width_left = 3; sb.shadow_color = Color(0, 0, 0, 0.45); sb.shadow_size = 14
	p.add_theme_stylebox_override("panel", sb)
	return p

# ------------------------------------------------------------------ guide
func S() -> Dictionary:
	if not Save.data.get("guide") is Dictionary or not Save.data.guide.get("done") is Dictionary: Save.data.guide = {"done": {}}
	return Save.data.guide
func finished() -> bool:
	var d: Dictionary = S().done
	return tips.all(func(t): return d.has(t.id))
func on() -> bool:
	var st := Save.settings()
	return st.get("hints", true) != false and st.get("tips", true) != false and Nb.v("Battle", "active", false) and Nb.v("Battle", "swordStart", true) and not Nb.v("Battle", "attract", false) and not finished() and not l_active and not _l_pend and not l_want() and not c_want()
func flag(k: String) -> void: flags[k] = 1
func replay() -> void:
	Save.data.guide = {"done": {}}
	if Save.data.get("story") is Dictionary: Save.data.story.lessons = 0; Save.data.story.castleLesson = 0
	Save.settings().tips = true; Save.settings().hints = true
	Save.persist(); reset()
func off_tips() -> void: Save.settings().tips = false; Save.persist(); hide_card()
func reset() -> void:
	flags = {}; snoozed = {}; shows = {}; cur = null; gap_t = 0; start_t = 0; _pp = null
	hide_card()

func hide_card() -> void:
	card.visible = false; ptr.visible = false; _spot(null)

func finish(tip: Dictionary, quiet := false) -> void:
	S().done[tip.id] = 1; Save.persist()
	if cur == tip:
		cur = null; gap_t = GAP
		if not quiet:
			c_ico.texture = Kit.tex("m_check"); ptr.visible = false; _spot(null)
			Nb.sfx("confirm")
			get_tree().create_timer(1.1).timeout.connect(func(): if cur == null: card.visible = false)
		else: hide_card()

func show_tip(tip: Dictionary) -> void:
	cur = tip; shown_t = 0; _k = ""; shows[tip.id] = int(shows.get(tip.id, 0)) + 1
	card.visible = true
	c_ico.texture = Kit.tex(tip.ico); c_title.text = tip.title
	var d: Dictionary = S().done
	c_foot.text = "Tip · %d to go" % tips.filter(func(t): return not d.has(t.id)).size()
	card.modulate.a = 0; card.create_tween().tween_property(card, "modulate:a", 1.0, 0.3)
	render(mode())

func render(m: String) -> void:
	if cur == null: return
	var tx: String = cur.text.call(m)
	var sb: String = cur.sub.call(m) if cur.has("sub") else ""
	if tx + "|" + sb != _k:
		_k = tx + "|" + sb
		c_text.text = Kit.markup(tx, 20); c_sub.text = Kit.markup(sb, 16); c_sub.visible = sb != ""

func _busy() -> bool:
	return UI.mode != "none" or UI.get("pause_open") or get_tree().paused or Nb.v("Battle", "state", "") in ["victory", "defeat"] or (Hud.intro and Hud.intro.hold)

func update(real_dt: float) -> void:
	clock += real_dt
	l_update(real_dt)
	if not on():
		if cur != null: cur = null; hide_card()
		return
	start_t += real_dt
	var m := mode()
	if Nb.v("Possess", "active") != null and Nb.v("Captain", "cmd") == null: _pp = Nb.v("Possess", "active"); _pp_t = clock
	if m == "map": flag("map")
	if castle_open(): flag("castleIn")
	var done: Dictionary = S().done
	scan_t -= real_dt
	if scan_t <= 0:
		scan_t = 0.4
		for t in tips:
			if not done.has(t.id) and t != cur and t.has("done") and t.done.call(): done[t.id] = 1; Save.persist()
	var busy := _busy()
	var fits := func(t): return m in t.modes and (not t.has("when") or t.when.call())
	if cur != null:
		var t: Dictionary = cur
		shown_t += real_dt
		if t.has("done") and t.done.call(): finish(t); return
		if busy or not fits.call(t):
			cur = null; gap_t = 1; snoozed[t.id] = clock + 3; hide_card(); return
		if shown_t > float(t.get("life", LIFE)):
			if t.get("once", false) or int(shows[t.id]) >= 2: finish(t, true)
			else: cur = null; gap_t = GAP; snoozed[t.id] = clock + SNOOZE; hide_card()
			return
		render(m)
		var ui: Variant = t.ui.call(m) if t.has("ui") else null
		_spot(ui)
		point(null if ui != null else (t.target.call(m) if t.has("target") else null))
		return
	if l_active: return
	ptr.visible = false; _spot(null)
	if busy or start_t < FIRST: return
	if gap_t > 0: gap_t -= real_dt; return
	for t in tips:
		if done.has(t.id) or float(snoozed.get(t.id, 0.0)) > clock: continue
		if fits.call(t): show_tip(t); break

func _spot(el: Variant) -> void:
	if el == null or not (el is Control) or not el.is_visible_in_tree():
		spot.visible = false; return
	var r: Rect2 = el.get_global_rect()
	spot.global_position = r.position - Vector2(6, 6); spot.size = r.size + Vector2(12, 12)
	spot.visible = true; spot.queue_redraw()

## the gold marker over the spot (on the screen edge, turned toward it, when it's off screen)
func point(p: Variant) -> void:
	var cam := get_viewport().get_camera_3d()
	if p == null or cam == null: ptr.visible = false; return
	var wp := Vector3(p.x, p.y, p.z)
	var behind := cam.is_position_behind(wp)
	var s := cam.unproject_position(wp)
	var W := size.x; var H := size.y
	if behind: s = Vector2(W, H) - s
	const M := 46.0
	var on_s := not behind and s.x > M and s.x < W - M and s.y > M and s.y < H - M
	var rot := 0.0
	if not on_s:
		var c := Vector2(W, H) / 2
		var d := s - c
		if behind and absf(d.y) < 1: d.y = 1
		var k := minf((W / 2 - M) / maxf(absf(d.x), 1e-6), (H / 2 - M) / maxf(absf(d.y), 1e-6))
		s = c + d * k
		rot = d.angle() - PI / 2
		var cr := card.get_global_rect()
		if card.visible and s.x < cr.end.x + 24 and s.y > cr.position.y - 24 and s.y < cr.end.y + 24:
			s.y = cr.position.y - 30 if s.y < cr.get_center().y else cr.end.y + 30
	ptr.position = s; ptr.rotation = rot; ptr.visible = true; ptr.queue_redraw()

## the weapon in his hand, by the name the weapon card gives it
func _held() -> String:
	var A := Nb.node("Arms")
	return str(A.stage(A.main()).name).to_lower() if A else "sword"

# ------------------------------------------------------------------ lessons ("First steps")
func l_want() -> bool:
	var st: Variant = Save.data.get("story")
	return Nb.v("Battle", "active", false) and Nb.v("Battle", "swordStart", true) and not Nb.v("Battle", "attract", false) and int(Nb.v("Battle", "mapIdx", 0)) == 0 \
		and wave() == 0 and Nb.v("Battle", "state", "") == "prep" and not (st is Dictionary and st.get("lessons")) and Save.settings().get("tips", true) != false \
		and not (Hud.intro and Hud.intro.cur != null)

## the castle chapter's moment: a break between waves, two towers or more, and the gold to upgrade them all. (It asks for the cheap
## things first: this runs every frame.)
func c_want() -> bool:
	if Nb.v("Battle", "state", "") != "between": return false
	var st: Variant = Save.data.get("story")
	if not st is Dictionary: st = {}
	return (st.get("lessons") or int(Nb.v("Battle", "mapIdx", 0)) > 0) and not st.get("castleLesson") and Nb.v("Battle", "active", false) and Nb.v("Battle", "swordStart", true) \
		and not Nb.v("Battle", "attract", false) and Save.settings().get("tips", true) != false and Save.settings().get("hints", true) != false \
		and mode() in ["foot", "tower", "map"] and towers().size() >= 2 and gold() >= bulk_cost() and not (Hud.intro and Hud.intro.cur != null)

func l_begin() -> void:
	var st: Variant = Save.data.get("story")
	if l_active or (st is Dictionary and st.get("lessons")): return
	_l_start(first_steps)

func _l_start(L: Array) -> void:
	lessons = L; l_active = true; _l_busy = false; l_i = 0; l_flags = {}; fire_t = 0; ok_t = 0
	if cur != null: cur = null; hide_card()
	l_show()

func l_show() -> void:
	var L: Dictionary = lessons[l_i]
	lcard.visible = true
	lcard.modulate.a = 0; lcard.create_tween().tween_property(lcard, "modulate:a", 1.0, 0.3)
	l_n.text = "%s · %d OF %d" % ["THE CASTLE" if is_same(lessons, castle_steps) else "FIRST STEPS", l_i + 1, lessons.size()]
	Kit.clear(l_dots)
	for j in lessons.size():
		var d := ColorRect.new(); d.custom_minimum_size = Vector2(8, 8)
		d.color = Kit.GOLD2 if j < l_i else Color("#fff1d6") if j == l_i else Color(1, 1, 1, 0.15)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l_dots.add_child(d)
	l_ico.texture = Kit.tex(L.ico); l_title.text = L.title if L.title is String else L.title.call(); l_why.text = L.why
	_k = ""

func l_render() -> void:
	var L: Dictionary = lessons[l_i]
	var k: String = L.keys.call()
	var sb: String = L.sub.call() if L.has("sub") else ""
	var p: Variant = L.prog.call() if L.has("prog") else null
	var key := k + "|" + sb + "|" + str(p)
	if key == _k: return
	_k = key
	l_keys.text = Kit.markup(k, 20); l_sub.text = Kit.markup(sb, 16); l_sub.visible = sb != ""
	var lp := lcard.find_child("prog", true, false) as Control
	lp.visible = p != null
	if p != null: l_bar.value = float(p[0]) / maxf(1, float(p[1])); l_bar_n.text = "%d / %d" % [p[0], p[1]]

func l_end(skipped: bool) -> void:
	l_active = false
	Nb.node("Battle").set("hold_first", false)
	if not Save.data.get("story") is Dictionary: Save.data.story = {}
	if is_same(lessons, castle_steps):
		Save.data.story.castleLesson = 1; Save.persist(); _l_hide(); return
	Save.data.story.lessons = 1
	var d: Dictionary = S().done
	for id in KsData.table("lesson_covers"): d[id] = 1
	Save.persist()
	_l_hide()
	if not skipped: Hud.banner("First steps", "The valley is yours to hold", "Giants drop relics: carry them home to grow the castle")

func _l_hide() -> void:
	ptr.visible = false; _spot(null)
	var tw := lcard.create_tween(); tw.tween_property(lcard, "modulate:a", 0.0, 0.4); tw.tween_callback(func(): if not l_active: lcard.visible = false)

func l_update(real_dt: float) -> void:
	if not l_active:
		# the realm's name shows first; then the steps start
		var w := l_want()
		Nb.node("Battle").set("hold_first", w or l_active)
		_l_wait = _l_wait + real_dt if w and not _busy() and not Nb.v("Game", "story").on else 0.0
		if w: _l_pend = true
		elif not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false) or wave() > 1: _l_pend = false
		if _l_wait > 4.4 or (_l_pend and wave() == 1 and not _busy()): _l_pend = false; l_begin()   # (or he sounded the drum before they showed)
		elif cur == null and not _busy() and c_want():
			_c_wait += real_dt
			if _c_wait > 1.5: _c_wait = 0.0; _l_start(castle_steps)
		else: _c_wait = 0.0
		return
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false) or (int(Nb.v("Battle", "mapIdx", 0)) != 0 and is_same(lessons, first_steps)) or Nb.v("Battle", "state", "") in ["victory", "defeat"]:
		l_active = false; lcard.visible = false; return
	if Nb.v("Possess", "active") != null and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not get_tree().paused: fire_t += real_dt
	var busy := _busy()
	# out of the way of menus and close-ups, back in full after them (l_show and l_end fade with their own tweens)
	if busy != _l_busy:
		_l_busy = busy
		lcard.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(lcard, "modulate:a", 0.0 if busy else 1.0, 0.25)
	var L: Dictionary = lessons[l_i]
	if ok_t > 0:
		ok_t -= real_dt
		if ok_t <= 0:
			l_i += 1
			if l_i >= lessons.size(): l_end(false); return
			l_show()
		return
	if L.done.call():
		l_ico.texture = Kit.tex("m_check"); ptr.visible = false; _spot(null); Nb.sfx("confirm"); ok_t = 0.9; return
	l_render()
	if busy: ptr.visible = false; _spot(null); return
	var ui: Variant = L.ui.call() if L.has("ui") else null
	_spot(ui)
	point(null if ui != null else (L.target.call() if L.has("target") else null))
