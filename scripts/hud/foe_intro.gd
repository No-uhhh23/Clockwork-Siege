extends Control
## V6.2 FoeIntro (batch 35/37/39/45): the first time a kind of foe takes the field it is introduced. At most one CLOSE-UP at a
## time (the camera circles it, letterbox bars, its name, size, traits and lore; the fight holds still; click / Space / Enter /
## Esc skips after 0.6 s): the realm's own boss always, any other great engine / titan / heart warden if FOE_CAM.bossGap s
## have passed since the last close-up, a lone newcomer if FOE_CAM.gap s have. Everyone else gets a CARD that slides in at the
## right for FOE_CAM.card s (at most FOE_CAM.cards at once). Seen kinds go in SAVE.codex.intro. Off with settings.intros.
## Listens to Bus "foeSpawn" (Enemies); lives under the HUD (Hud.intro). While a close-up holds, Battle / Enemies / Captain /
## Towers stop processing (V6.2's Game loop skipped its sim step while FoeIntro.hold) unless a Game autoload handles `hold`.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const TRAITS := {"plated": "Plated", "warded": "Warded", "smoke": "Smoke-veiled", "kite": "Flying", "regen": "Self-winding", "mantlet": "Mantlet", "burst": "Steam-dash", "hopper": "Hopper", "mechanic": "Mechanic", "charger": "Charger"}
## what a trait means for him, in plain words: said once, the first time he meets it (a trait he can see for himself has none)
const MEANS := {"plated": "Arrows bounce off its plates", "warded": "Magic slides off it", "smoke": "Most towers can't see it. You can.", "kite": "Your soldiers can't reach it",
	"mantlet": "Its front is shielded. Hit it from behind.", "mechanic": "It repairs the others", "regen": "It heals itself"}
const FREEZE := ["Battle", "Enemies", "Captain", "Towers", "Combat", "Units"]
const Film := preload("res://scripts/bosses/titan_film.gd")
var FC: Dictionary = KsData.table("foe_cam")
var queue: Array = []
var cur: Variant = null
var hold := false
var gap_t := 0.0
var cam_at := -1e9
var real_t := 0.0
var boss_types := {}
var boss_seen := {}
var cards: VBoxContainer
var big: VBoxContainer
var hint: Label              # a titan's entrance: "Click to skip", small, from SKIP_AT on
const SKIP_AT := 2.0
var bars: Array[ColorRect] = []
var _frozen: Array = []
var film: Node               # TitanFilm: a real boss comes up over a hill
var find_node: Node3D       # WeaponFind: the weapon rising out of the ground
var tip_el: Control         # WeaponFind.tip: how to use it (corner card, ~9 s)
var tip_t := 0.0
var tip_f: Variant = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for top in [true, false]:
		var b := ColorRect.new(); b.color = Color.BLACK; b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_right = 1; b.anchor_top = 0.0 if top else 1.0; b.anchor_bottom = b.anchor_top
		b.offset_bottom = 0; b.offset_top = 0
		add_child(b); bars.append(b)
	cards = VBoxContainer.new(); cards.add_theme_constant_override("separation", 8); cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	cards.anchor_left = 1; cards.anchor_right = 1; cards.anchor_top = 0.25; cards.anchor_bottom = 0.25
	cards.offset_right = -18; cards.grow_horizontal = Control.GROW_DIRECTION_BEGIN; cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards)
	film = Film.new(); film.name = "TitanFilm"; add_child(film)
	_offs.append(Bus.on("foeSpawn", func(e = null, _b = null, _c = null): met(e); want(e)))
	_offs.append(Bus.on("battleStart", func(_a = null, _b = null, _c = null): reset()))

var _offs: Array = []
func _exit_tree() -> void:
	_hold(false)
	for f in _offs: f.call()

func on() -> bool:
	return Save.settings().get("intros", true) != false and Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false) and Nb.v("Battle", "swordStart", true)

func _intro() -> Array:
	var cx: Dictionary = Save.data.codex
	if not cx.get("intro") is Array: cx.intro = []
	return cx.intro

## his codex page opens, close-ups on or off; coming foes he knows show their face over the drum (KsNextWave)
func met(e) -> void:
	if e == null or not Battle.active or Battle.attract: return
	var id: String = e.id
	if Save.data.codex.enemies.has(id): return
	if KsData.entry("enemy_defs", id) != null or KsData.table("boss_defs").has(id): Save.codex_add("enemies", id)

func want(e) -> void:
	if e == null or not on(): return
	var d: Dictionary = Nb.gv(e, "def", {})
	if d.is_empty() or d.has("as"): return   # (the golden ram has a word of its own)
	if Nb.gv(e, "boss", false) or int(Nb.gv(e, "heartBoss", 0)) > 0 or Nb.gv(e, "titan", false): want_boss(e); return
	var id: String = d.id
	if _intro().has(id) or (cur != null and cur.get("id") == id): return
	for q in queue:
		if q.id == id:
			if not q.e.alive: q.e = e
			return
	queue.append({"id": id, "e": e})
	_warm(id)

func want_boss(e) -> void:
	var uid: int = int(Nb.gv(e, "uid", e.get_instance_id() if e is Object else 0))
	if boss_seen.has(uid): return
	boss_seen[uid] = true
	queue.push_front({"id": e.def.id, "e": e, "boss": true})
	_warm(e.def.id)

## the card's picture, rendered ahead of the busy moment
func _warm(id: String) -> void:
	UI.preview.get_tex("enemies", id, func(_t): pass)

func _ready_on_field(e) -> bool:
	if film.can(e): return e.alive and film.scouted(e)   # (it comes over a hill beyond the field)
	if not e.alive or float(Nb.gv(e, "spawnT", 1.0)) < 1.0: return false
	var edge := float(KsData.table("play").get("edge", 66))
	var C := Nb.node("Captain")
	return Vector2(e.x, e.z).length() < edge - 2 or (C and Nb.gv(C, "rig") != null and Vector2(e.x - C.x, e.z - C.z).length() < 40)

func _rk(x: Dictionary) -> int:
	var own: Variant = UI.bmap().get("boss")
	return 3 if x.e.def.id == own else 2 if x.get("boss") else 1

func update(real_dt: float) -> void:
	real_t += real_dt
	gap_t -= real_dt
	for b in bars:   # the letterbox slides in and out
		var want_h := size.y * 0.09 if cur != null else 0.0
		var h := lerpf(b.size.y, want_h, 1.0 - exp(-10.0 * real_dt))
		if b.anchor_top == 0.0: b.offset_bottom = h
		else: b.offset_top = -h
	_tip_update(real_dt)
	if cur != null:
		cur.t += real_dt
		if cur.id == "find": _find_step(cur, real_dt)
		if film.boss != null: film.step(real_dt)
		if cur.t > cur.dur or not Nb.v("Battle", "active", false) or Nb.v("Battle", "state", "") in ["breach", "defeat"]: finish()
		return
	# batch 40: a weapon found, once the wave is held and nothing else is on screen
	var A := Nb.node("Arms")
	if A and A.due != null and gap_t <= 0 and Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false) and Nb.v("Battle", "state", "") == "between" \
			and not get_tree().paused and UI.mode == "none" and not UI.get("pause_open") and not Nb.v("UI", "choice_open", false) and not Nb.v("Keep", "active", false):
		if not on(): _give(A)
		elif _in_castle(): pass   # (roofs, lanterns and guns all round him in there: it rises when he steps out)
		elif start_find(): return
	elif A and A.due != null and Nb.v("Battle", "active", false) and Nb.v("Battle", "state", "") == "wave": _give(A)   # he called the next wave first: it is his without the scene
	if queue.is_empty() or gap_t > 0: return
	if not on() or get_tree().paused or UI.mode != "none" or UI.get("pause_open"): return
	if Nb.v("Battle", "state", "") in ["breach", "victory", "defeat"]: return
	queue = queue.filter(func(q): return q.e != null and is_instance_valid(q.e) if q.e is Object else q.e != null)
	var ready := queue.filter(func(x): return x.e.alive and _ready_on_field(x.e))
	if ready.is_empty():
		queue = queue.filter(func(x): return x.e.alive)
		return
	ready.sort_custom(func(a, b): return _rk(a) > _rk(b))
	var top: Dictionary = ready[0]
	var gap := real_t - cam_at
	var cam: Variant = null
	if top.get("boss"):
		var kind: String = str(top.e.def.id) + ("|t" if Nb.gv(top.e, "titan", false) else "|h" if int(Nb.gv(top.e, "heartBoss", 0)) > 0 else "")
		if film.can(top.e): cam = top   # a titan never just appears
		elif not boss_types.has(kind) and (_rk(top) == 3 or gap > float(FC.bossGap)): cam = top
		boss_types[kind] = true
	elif ready.size() == 1 and gap > float(FC.gap): cam = top
	for x in ready:
		if x != cam and film.can(x.e): continue   # (two titans at once: one entrance after the other)
		queue.erase(x)
		if x != cam: card(x.e)
	if cam != null: cam_at = real_t; start(cam.e)
	else: cam_at = maxf(cam_at, real_t - float(FC.gap) + 15.0)   # cards just went up: no close-up for another 15 s either

func _in_castle() -> bool:
	var C := Nb.node("Captain")
	return C != null and C.has_method("in_castle") and (C.in_castle() or C.alive() and C.get("mode") != "tower" and Vector2(C.x, C.z).length() < Castle.wall_r() + 0.2)

## a find without its scene
func _give(A: Node) -> void:
	var f: Dictionary = A.due; A.due = null
	if A.grant(f.id):
		if f.main: A.set_main(f.id)
		tip(f)

func traits(d: Dictionary) -> Array:
	var o := []
	var t: Variant = d.get("traits")
	if t is Dictionary:
		for k in t:
			if TRAITS.has(k): o.append(TRAITS[k])
	return o

func _kick(e, d: Dictionary) -> String:
	if int(Nb.gv(e, "heartBoss", 0)) > 0: return "A heart warden"
	if Nb.gv(e, "titan", false): return "A titan"
	if Nb.gv(e, "boss", false): return "A giant" if d.get("g") or d.id == "kagebo" else "A great engine"
	return "New foe"

## the line for a trait he meets for the first time ("" when there is nothing new)
func _means(d: Dictionary) -> String:
	var t: Variant = d.get("traits")
	if not t is Dictionary: return ""
	var T: Dictionary = Save.data.tutorial
	for k in t:
		if MEANS.has(k) and not T.has("trait_" + k):
			T["trait_" + k] = 1; Save.persist()
			return MEANS[k]
	return ""

static func _tag(t: String, bold := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit._box(Color(1, 1, 1, 0.06), Color(1, 0.59, 0.43, 0.32), 1, 8, Vector4(7, 1, 7, 1)))
	p.add_child(Kit.label(t, 11, Color.WHITE if bold else Color("#ffe0d2"), Kit.serif_b if bold else null))
	return p

func card(e) -> void:
	var d: Dictionary = e.def
	var boss: bool = Nb.gv(e, "boss", false) or Nb.gv(e, "titan", false)
	if not boss and int(Nb.gv(e, "heartBoss", 0)) == 0 and not _intro().has(d.id):
		_intro().append(d.id); Save.persist()
	Bus.emit("foeIntro", d.id)
	var fc := Color(d.col[2]) if d.get("col") is Array and d.col.size() > 2 else Color("#ff6a3a")
	var p := PanelContainer.new()
	var sb := Kit._box(Color(0.055, 0.035, 0.027, 0.93), Color(fc, 0.5), 1, 10, Vector4(6, 6, 15, 6))
	sb.border_width_left = 3; sb.shadow_color = Color(0, 0, 0, 0.5); sb.shadow_size = 10
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.x = 270 if boss else 230
	var h := Kit.hbox(10)
	var pic := TextureRect.new(); var ps := 60 if boss else 52
	pic.custom_minimum_size = Vector2(ps, ps); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.preview.get_tex("enemies", d.id, KsPicSet.to(pic))
	h.add_child(pic)
	var v := Kit.vbox(1)
	v.add_child(Kit.label(_kick(e, d).to_upper(), 10, fc))
	v.add_child(Kit.label(str(d.get("name", d.id)), 23 if boss else 19, Color("#fff3da"), Kit.serif))
	var tg := Kit.hbox(4)
	if d.get("size") and d.size != "BOSS": tg.add_child(_tag(d.size, true))
	for t in traits(d).slice(0, 3): tg.add_child(_tag(t))
	if d.get("split"): tg.add_child(_tag("Breaks apart"))
	if tg.get_child_count(): v.add_child(tg)
	var why := _means(d)
	if why != "": v.add_child(Kit.label(why, 15, Kit.GOLD2))
	h.add_child(v); p.add_child(h)
	cards.add_child(p)
	while cards.get_child_count() > int(FC.cards):
		var old := cards.get_child(0); cards.remove_child(old); old.queue_free()
	p.modulate.a = 0.0; p.position.x += 40
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.45)
	tw.tween_interval(float(FC.card) + cards.get_child_count() * 0.35)
	tw.tween_property(p, "modulate:a", 0.0, 0.45)
	tw.tween_callback(p.queue_free)
	Nb.do("Sfx", "play", ["ramVoice", {"x": e.x, "z": e.z, "size": "XXL" if d.get("size") == "BOSS" else d.get("size", "M"), "fam": d.get("fam", "")}])

func start(e) -> void:
	var d: Dictionary = e.def
	var id: String = d.id
	if not _intro().has(id): _intro().append(id); Save.persist()
	var boss: bool = Nb.gv(e, "boss", false) or int(Nb.gv(e, "heartBoss", 0)) > 0 or Nb.gv(e, "titan", false)
	cur = {"id": id, "e": e, "t": 0.0, "dur": 3.6 if boss else 2.7}
	_hold(true)
	if film.can(e) and film.scouted(e): cur.dur = film.DUR; film.start(e); _title(e, d, id, boss, film.HILL + film.CLIMB + 1.1); Bus.emit("foeIntro", id); return
	# the shot is sized to the WHOLE foe (batch 39): its height and width fit the 42 degree view with a margin
	var sc := float(Nb.gv(e, "scale", 1.0))
	var rad := maxf(0.5, float(d.get("rad", 1.0)) * sc)
	var cy := float(d.get("center", 0.6)) * sc
	var kp: Variant = d.get("keyPos")
	var H := maxf(maxf(2 * cy, (float(kp[1]) + 1) * sc if kp is Array else 0.0), rad * 1.6)
	var fit_d := (maxf(H, rad * 2.2) * 0.62) / tan(deg_to_rad(21))
	var r0 := maxf(5 + rad * (2.5 if boss else 3.3), fit_d)
	var y := float(Nb.gv(e, "y", 0.0))
	if Nb.v("Cam", "camera") != null: Nb.do("Cam", "show_spot", [{"x": e.x, "y": y, "z": e.z, "r": r0, "cy": y + H * 0.55 + 1.2, "ly": y + H * 0.48, "fov": 42.0,
		"spin": 0.78 * minf(1.0, 14.0 / r0) if boss else 1.15, "center": true, "in_s": 0.6, "secs": cur.dur + 0.4}])
	_title(e, d, id, boss)
	Nb.do("Sfx", "play", ["ramVoice", {"x": e.x, "z": e.z, "size": "XXL" if d.get("size") == "BOSS" else d.get("size", "M"), "fam": d.get("fam", ""), "possessed": true}])
	Nb.do("Sfx", "play", ["drum", {"possessed": true}])
	Bus.emit("foeIntro", id)

## the title: name, size, traits, a line of lore. wait > 0 = a titan's entrance: only the name, large, once it has roared
func _title(e, d: Dictionary, id: String, boss: bool, wait := 0.0) -> void:
	if big: big.queue_free()
	var fc := Color(d.col[2]) if d.get("col") is Array and d.col.size() > 2 else Color("#ff6a3a")
	big = Kit.vbox(2); big.alignment = BoxContainer.ALIGNMENT_CENTER; big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big.anchor_left = 0.5; big.anchor_right = 0.5; big.anchor_top = 0.85 if wait <= 0.0 else 0.975; big.anchor_bottom = big.anchor_top
	big.grow_horizontal = Control.GROW_DIRECTION_BOTH; big.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var k := Kit.label(_kick(e, d).to_upper(), 13, Color("#ff9f80")); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wait <= 0.0: big.add_child(k)
	var nm := Kit.label(str(d.get("name", id)), 64 if wait > 0.0 else 48, Color("#fff3da"), Kit.serif); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_child(nm)
	if boss and d.get("title"):
		var t := Kit.label(str(d.title).to_upper(), 13, Color("#ff9f80")); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(t)
	if wait <= 0.0:
		var tg := Kit.hbox(8); tg.alignment = BoxContainer.ALIGNMENT_CENTER
		if d.get("size") and d.size != "BOSS": tg.add_child(_tag(d.size, true))
		for t in traits(d): tg.add_child(_tag(t))
		if d.get("split"): tg.add_child(_tag("Breaks apart"))
		big.add_child(tg)
		var why := _means(d)
		if why != "":
			var wl := Kit.label(why, 22, Kit.GOLD2); wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(wl)
		if d.get("lore"):
			var l := Kit.rich("[center]%s[/center]" % d.lore, 17, Color("#fbf0dc")); l.custom_minimum_size.x = 720; big.add_child(l)
	var sk := Kit.label("Click to skip", 12, Color("#e5d9c0")); sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wait <= 0.0: big.add_child(sk)
	else:
		if is_instance_valid(hint): hint.queue_free()
		hint = sk; sk.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(sk); Kit.on_world(sk, false)
		sk.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); sk.grow_horizontal = Control.GROW_DIRECTION_BEGIN; sk.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sk.offset_right = -28; sk.offset_bottom = -20; sk.modulate.a = 0.0
		var ht := sk.create_tween(); ht.tween_interval(SKIP_AT); ht.tween_property(sk, "modulate:a", 0.8, 0.3)
	add_child(big)
	for c in big.get_children():
		if c is Label or c is RichTextLabel: Kit.on_world(c, false)
	back(big)
	big.modulate.a = 0.0
	var tw := big.create_tween()
	if wait > 0.0: tw.tween_interval(wait)
	tw.tween_property(big, "modulate:a", 1.0, 0.25 if wait > 0.0 else 0.55)

## one soft dark plate behind the whole title: it stands on the bare picture
func back(v: Control) -> void:
	var p := Control.new(); p.show_behind_parent = true; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.get_child(0).add_child(p)   # (under the first line: a box would lay it out as a line of its own)
	p.draw.connect(func(): Kit.Paint.ribbon(p, p.size, Kit.Paint.DARK, Kit.SHU2))
	var fit := func(): p.position = Vector2(-160, -22); p.size = v.size + Vector2(320, 44); p.queue_redraw()
	v.sort_children.connect(fit); fit.call()

func finish() -> void:
	if cur == null: return
	var was: Dictionary = cur
	cur = null; gap_t = 1.4
	if was.id == "find": _find_done(was)
	film.finish()
	if is_instance_valid(hint): hint.queue_free()
	hint = null
	_hold(false)
	if Nb.v("Cam", "camera") != null: Nb.do("Cam", "end_show")
	if big:
		var b := big; big = null
		var tw := b.create_tween(); tw.tween_property(b, "modulate:a", 0.0, 0.45); tw.tween_callback(b.queue_free)

## V6.2's Game loop skipped the sim while FoeIntro.hold; with no Game port yet, the sim's nodes stop processing instead
func _hold(on: bool) -> void:
	hold = on
	if Nb.node("Game") != null: return
	if on:
		for n in FREEZE:
			var o := Nb.node(n)
			if o and o.is_processing(): o.set_process(false); _frozen.append(o)
	else:
		for o in _frozen:
			if is_instance_valid(o): o.set_process(true)
		_frozen.clear()

func reset() -> void:
	if find_node: find_node.queue_free(); find_node = null
	if tip_el: tip_el.queue_free(); tip_el = null
	queue.clear()
	if cur != null: finish()
	film.forget()
	gap_t = 0; boss_seen.clear(); boss_types.clear(); cam_at = -1e9
	Kit.clear(cards)

func _unhandled_input(ev: InputEvent) -> void:
	if cur == null or not hold or cur.t <= 0.6: return
	var hit: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or \
		(ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_SPACE, KEY_ENTER])
	var skip: bool = hit or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE)
	if hit and film.boss != null:   # he may still be swinging his sword: only a press after a pause counts, and none before "Click to skip" shows
		var calm: bool = cur.t - float(cur.get("hit", -9.0)) > 0.5
		cur.hit = cur.t
		if cur.t < SKIP_AT or (not calm and cur.t < SKIP_AT + 1.5): skip = false; get_viewport().set_input_as_handled()
	if skip:
		finish(); get_viewport().set_input_as_handled()

# ------------------------------------------------------------------------------------------------- WeaponFind (V6.2 batch 40)
## After the wave in ARMS_FIND, at the start of the break: the ground cracks in front of the captain, the weapon rises out of
## the dirt glowing and turning, then flies into his hand (3.4 s, held like a foe close-up, Space / click skips). Then a small
## card in the corner says how to use it. What rises is the very thing he gets (find_model), never a stand-in.
func start_find() -> bool:
	var A := Nb.node("Arms")
	var f: Variant = A.due if A else null
	if A: A.due = null
	if not (f is Dictionary) or A.has(f.id): return false
	var C := Nb.node("Captain")
	var foot: bool = C != null and C.has_method("alive") and C.alive() and C.get("mode") != "tower"
	var base: Variant = C if foot else (C.get("in_tower") if C and C.get("in_tower") else Nb.v("Possess", "active"))
	var bx: float = float(base.x) if base != null else 0.0; var bz: float = float(base.z) if base != null else 6.0
	var fy: float = float(C.get("yaw")) if foot and C.get("yaw") != null else atan2(-bx, -bz)
	if base != null:
		var way := find_way(Vector2(bx, bz), fy, 2.2 if foot else 4.0, base)
		if foot and not _in_sight(bx + sin(way) * 2.2, bz + cos(way) * 2.2): A.due = f; gap_t = 0.5; return false   # (deep among tall stones: it waits until he steps out)
		if foot and way != fy: C.yaw = way   # (he turns to it)
		fy = way
	var x := bx + sin(fy) * (2.2 if foot else 4.0); var z := bz + cos(fy) * (2.2 if foot else 4.0); var y := KsU.ground_y(x, z)
	var tgt := Vector3(C.x, C.y + 1.3, C.z) if foot else Vector3(bx, (float(base.y) if base != null and base.get("y") != null else KsU.ground_y(bx, bz)) + 4.0, bz)
	var sc: float = {"fuuma": 3.2, "chakram": 2.3, "spear": 1.35, "bow": 1.6, "sling": 2.2, "hammer": 1.4, "axe": 1.7, "kunai": 2.2}.get(f.id, 1.6)
	if tip_el: tip_el.queue_free(); tip_el = null   # the last find's card
	find_node = find_model(f.id)
	if find_node:
		(Nb.node("World").get("root") if Nb.node("World") and Nb.node("World").get("root") else get_tree().root).add_child(find_node)
		find_node.position = Vector3(x, y - 0.5, z); find_node.scale = Vector3.ONE * sc
	var col: String = A.find_col(f.id)
	cur = {"id": "find", "find": f, "e": null, "t": 0.0, "dur": 3.4, "x": x, "y": y, "z": z, "tgt": tgt, "sc": sc, "col": col}
	_hold(true)
	# the circle starts a good way round from him (he stands behind the find, at fy + PI) and turns further off, so he never hides it
	if Nb.v("Cam", "camera") != null: Nb.do("Cam", "show_spot", [{"a": fy + PI + 1.2, "x": x, "y": y, "z": z, "r": 6.5, "cy": y + 2.6, "ly": y + 0.9, "fov": 40.0, "spin": 0.55, "center": true, "in_s": 0.55, "secs": 3.6, "off": fy + PI}])
	if big: big.queue_free()
	big = Kit.vbox(2); big.alignment = BoxContainer.ALIGNMENT_CENTER; big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big.anchor_left = 0.5; big.anchor_right = 0.5; big.anchor_top = 0.85; big.anchor_bottom = 0.85
	big.grow_horizontal = Control.GROW_DIRECTION_BOTH; big.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var role := "A new weapon line · " + str({"bow": "bow to musket to minigun", "sling": "sling to mortar to rockets", "spear": "spear to javelins to sniper",
		"axe": "axe to masakari to twin war axes", "hammer": "club to mallet to great warhammer"}.get(f.id, "")) if A.PATHS.has(f.id) else "A new throwable"
	var k := Kit.label("WEAPON FOUND", 13, Color(col)); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(k)
	var nm := Kit.label(A.find_name(f.id), 48, Color("#fff3da"), Kit.serif); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_child(nm)
	var rl := Kit.label(role, 15, Color("#efe1ca")); rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(rl)
	var sk := Kit.label("Space · skip", 11, Kit.DIM); sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(sk)
	add_child(big); back(big)
	big.modulate.a = 0.0; big.create_tween().tween_property(big, "modulate:a", 1.0, 0.55)
	Nb.do("Sfx", "play", ["quake", {"x": x, "z": z, "possessed": true}])
	return true

## is that spot free, and can an eye 6.5 m off see it past the stones and houses, from somewhere and for a little while (two neighbouring angles of 24)?
func _in_sight(x: float, z: float) -> bool:
	var S: Object = World.solids
	if S == null: return true
	var y := KsU.ground_y(x, z); var was := false
	if S.deep(x, z, 0.5, y) > 0.2: return false   # (it would rise in a stone)
	for i in 25:
		var a := i * TAU / 24.0; var d := Vector2(sin(a), cos(a)); var e := Vector2(x, z) + d * 6.5
		var free: bool = S.cam_back(x, y + 0.9, z, d.x, d.y, 6.5, 1.7 / 6.5) >= 6.5 and S.deep(e.x, e.y, 0.3, y + 2.6) <= 0.0
		if free and was: return true
		was = free
	return false

## the way nearest to fy in which the ground r metres from p is free: a find rises out of the earth, not inside a boulder, a house, a tower or the castle's wall
func find_way(p: Vector2, fy: float, r: float, from: Object = null) -> float:
	var S: Object = World.solids; var l := p.length(); var wr: float = Castle.wall_r(); var ring: float = Castle.outer_r()
	var best := fy; var least := INF; var y0 := KsU.ground_y(p.x, p.y)
	for i in 24:
		var a := fy + (i + 1) / 2 * (1 if i % 2 else -1) * TAU / 24.0; var d := Vector2(sin(a), cos(a)); var q := p + d * r; var m := p + d * r * 0.5
		var y := KsU.ground_y(q.x, q.y); var bad := i * 0.01
		if S != null: bad += 4.0 * minf(1.0, S.deep(q.x, q.y, 0.9, y)) + minf(1.0, S.deep(m.x, m.y, 0.2, y0))
		for t in Towers.list: if not is_same(t, from) and q.distance_to(Vector2(t.x, t.z)) < 3.9: bad += 3.0
		var k := q.length()
		if l > wr: bad += 4.0 * clampf(wr + 1.5 - k, 0.0, 1.0) + 2.0 * clampf(1.0 - absf(k - ring), 0.0, 1.0)   # (the wall, and the outer ring with its spikes)
		else: bad += 4.0 * clampf(k - wr + 1.2, 0.0, 1.0) + clampf(minf(l, wr * 0.72) - k, 0.0, 1.0)   # (in the courtyard: between keep and wall)
		if absf(y - y0) > 1.2: bad += 1.0
		if World.wet_k(q.x, q.y) > 0: bad += 0.8   # (out of a river or lava only if all else is taken)
		if bad < least: least = bad; best = a
		if bad < 0.01 * i + 0.02: break
	return best

## the find as it stands in the air, centred on its own middle: a weapon line's first form is the model he will hold (weapons/, tpa/ for the
## bow and the sling, whose string and cords are laid here), a throwable the one he throws (finds/). Discs and the kunai stand up to be seen.
static func find_model(id: String) -> Node3D:
	var src := find_src(id)
	var ps := KsData.model(src[0], src[1])
	if ps == null: return null
	var top := Node3D.new(); var n: Node3D = ps.instantiate(); top.add_child(n)
	if KsData.model_meta(src[0], src[1]).has("hd"): CapRig.skin(n)
	match id:
		"bow":
			var M := KsData.model_meta("tpa", "bow"); var tips := []
			for k in ["limbU", "limbL"]: tips.append(Vector3(M[k].pv[0] + M[k].tip[0], M[k].pv[1] + M[k].tip[1], M[k].pv[2] + M[k].tip[2]))
			var nock := Vector3(0, 0.0, tips[0].z)
			_rod(n, "strA", nock, tips[0]); _rod(n, "strB", nock, tips[1])
			_part(n, "arrow").position = nock
		"sling":
			_rod(n, "cA", Vector3(0, 0, 0.055), Vector3(0, 0.62, 0.17), 1.6); _rod(n, "cB", Vector3(0, 0, -0.055), Vector3(0, 0.62, -0.17), 1.6)
			_part(n, "stone").position = Vector3(0, 0.03, 0)
		"chakram", "fuuma": n.rotation.x = PI / 2
		"kunai": n.rotation.x = -PI / 2
	for k in ["arrow2", "hips", "spine"]:   # what hangs on his body, not on the weapon
		var o := _part(n, k)
		if o: o.get_parent().remove_child(o); o.free()
	var box := AABB(); var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY; var q: Node = mi
		while q != top: t = (q as Node3D).transform * t; q = q.get_parent()
		if mi.name == &"arrow": continue   # the bow turns about its own middle
		var b := t * mi.get_aabb()
		box = b if first else box.merge(b); first = false
	n.position -= box.get_center()
	return top

## which model a find is: [category, id]
static func find_src(id: String) -> Array:
	match id:
		"axe", "hammer": return ["weapons", id + "0"]
		"spear": return ["weapons", "r_spear_0"]
		"bow", "sling": return ["tpa", id]
	return ["finds", id]

static func _part(n: Node, nm: String) -> Node3D: return n.find_child(nm, true, false) as Node3D
## a cord 1 long along Y, laid from a to b
static func _rod(n: Node, nm: String, a: Vector3, b: Vector3, thick := 1.0) -> void:
	var d := b - a
	_part(n, nm).transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(thick, d.length(), thick)), a)

static func _sat(v: float) -> float: return clampf(v, 0.0, 1.0)
static func _out_cubic(t: float) -> float: return 1.0 - pow(1.0 - t, 3)
static func _in_out_cubic(t: float) -> float: return 4 * t * t * t if t < 0.5 else 1.0 - pow(-2 * t + 2, 3) / 2

## the rise: 0-0.45 s the ground cracks; to 1.5 s it climbs out turning; it hangs and shines; from 2.5 s it flies to his hand
func _find_step(c: Dictionary, dt: float) -> void:
	var t: float = c.t
	var colv := KsU.lin(c.col); var col := [colv.x * 2.4, colv.y * 2.4, colv.z * 2.4]
	if not c.get("cr") and t > 0.05:
		c.cr = true
		KsU.fx(&"sparks", [c.x, c.y + 0.1, c.z, 26, 4.0, [0.5, 0.4, 0.3], 0.7, 0.14, 1.0]); KsU.fx(&"ring", [c.x, c.y + 0.1, c.z, 1.6, [1.2, 0.9, 0.6], 0.5])
		KsU.fx(&"dust", [c.x, c.y, c.z, 14])
		if Nb.v("Cam", "camera") != null: KsU.shake(0.12)
	var up := _out_cubic(_sat((t - 0.3) / 1.2)); var fly := _in_out_cubic(_sat((t - 2.5) / 0.6))
	var p := Vector3(c.x, c.y - 0.5 + up * 1.7 + sin(t * 3) * 0.06 * up, c.z).lerp(c.tgt, fly)
	if find_node:
		find_node.position = p
		find_node.rotation = Vector3(lerpf(0.9, 0.15, up), t * (1.6 + up * 1.2), lerpf(0.6, 0.0, up))
		find_node.scale = Vector3.ONE * c.sc * (1 - fly * 0.6)
	c.fx = float(c.get("fx", 0.0)) - dt
	if c.fx <= 0 and t > 0.3 and fly < 1:
		c.fx = 0.07; KsU.fx(&"glow", [p.x, p.y, p.z, 0.5 + up * 0.35, [col[0] * 0.6, col[1] * 0.6, col[2] * 0.6], 0.16, 0.7])
		if t < 1.6: KsU.fx(&"sparks", [c.x, c.y + 0.2, c.z, 3, 2.5, [0.45, 0.36, 0.26], 0.5, 0.1, 0.8])
	if not c.get("shine") and t > 1.5: c.shine = true; KsU.fx(&"ring", [p.x, p.y, p.z, 2.2, col, 0.6, 1.4]); Nb.do("Sfx", "play", ["unlock", {"possessed": true}])
	if not c.get("got") and t > 3.05:
		c.got = true
		if find_node: find_node.visible = false
		KsU.fx(&"glow", [c.tgt.x, c.tgt.y, c.tgt.z, 3.0, col, 0.35]); KsU.fx(&"sparks", [c.tgt.x, c.tgt.y, c.tgt.z, 22, 5.0, col, 0.5, 0.1])

## the weapon is his (skipped or not): it goes in hand, and the tip comes up
func _find_done(c: Dictionary) -> void:
	if find_node: find_node.queue_free(); find_node = null
	var A := Nb.node("Arms")
	var f: Dictionary = c.find
	if not A or not A.grant(f.id): return
	if f.main: A.set_main(f.id)
	tip(f)

func tip(f: Dictionary) -> void:
	var A := Nb.node("Arms")
	if tip_el: tip_el.queue_free()
	var col := Color(A.find_col(f.id))
	var p := Kit.panel(0, "Strip")
	var sb: StyleBoxFlat = Kit.sbox(p); sb.border_color = col; sb.set_corner_radius_all(8); p.add_theme_stylebox_override("panel", sb)
	var how: String = str(f.get("how", "")).replace('<span class="key">', "[key]").replace("</span>", "[/key]")
	var body := Kit.vbox(2, [Kit.label(A.find_name(f.id), 17, Color("#fff3da")), Kit.rich(how, 13), Kit.rich("[color=#bdb19b]Level it up in Weapons [key]I[/key][/color]", 12)])
	if f.main and A.top_idx(f.id) > 0: body.add_child(Kit.rich("[color=#bdb19b]It has grown to your level: already the [b]%s[/b][/color]" % A.stage(f.id).name, 12))   # (Arms.line_floor)
	body.custom_minimum_size.x = 300
	p.add_child(Kit.hbox(10, [Kit.icon(A.find_ico(f.id), col, 40), body]))
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.68; p.anchor_bottom = 0.68
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	tip_el = p; tip_t = 9.0; tip_f = f

## the tip fades after 9 s, or 1.5 s after he uses the thing (R for a throwable, a shot / Z for a weapon line)
func _tip_update(real_dt: float) -> void:
	if tip_el == null: return
	tip_t -= real_dt
	if tip_t > 1.5 and tip_f is Dictionary:
		var A := Nb.node("Arms")
		if tip_f.main and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and A and A.main() == tip_f.id: tip_t = 1.5
		elif not tip_f.main and Input.is_physical_key_pressed(KEY_R): tip_t = 1.5
	if tip_t <= 0:
		var el := tip_el; tip_el = null
		var tw := el.create_tween(); tw.tween_property(el, "modulate:a", 0.0, 0.4); tw.tween_callback(el.queue_free)
