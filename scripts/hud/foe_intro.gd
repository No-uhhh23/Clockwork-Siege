extends Control
## V6.2 FoeIntro (batch 35/37/39/45): the first time a kind of foe takes the field it is introduced. At most one CLOSE-UP at a
## time (the camera circles it, letterbox bars, its name, size, traits and lore; the fight holds still; click / Space / Enter /
## Esc skips after 0.6 s): the realm's own boss always, any other great engine / titan / heart warden if FOE_CAM.bossGap s
## have passed since the last close-up, a lone newcomer if FOE_CAM.gap s have. Everyone else gets a CARD that slides in at the
## right for FOE_CAM.card s (at most FOE_CAM.cards at once). Seen kinds go in SAVE.codex.intro. Off with settings.intros.
## Listens to Bus "foeSpawn" (Enemies); lives under the HUD (Hud.intro). While a close-up holds, Battle / Enemies / Captain /
## Towers stop processing (V6.2's Game loop skipped its sim step while FoeIntro.hold) unless a Game autoload handles `hold`.

const TRAITS := {"plated": "Plated", "warded": "Warded", "smoke": "Smoke-veiled", "kite": "Flying", "regen": "Self-winding", "mantlet": "Mantlet", "burst": "Steam-dash", "hopper": "Hopper", "mechanic": "Mechanic", "charger": "Charger"}
const FREEZE := ["Battle", "Enemies", "Captain", "Towers", "Combat", "Units"]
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
var bars: Array[ColorRect] = []
var _frozen: Array = []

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
	_offs.append(Bus.on("foeSpawn", func(e = null, _b = null, _c = null): want(e)))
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

func want(e) -> void:
	if e == null or not on(): return
	var d: Dictionary = Nb.gv(e, "def", {})
	if d.is_empty(): return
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
	if cur != null:
		cur.t += real_dt
		if cur.t > cur.dur or not Nb.v("Battle", "active", false) or Nb.v("Battle", "state", "") in ["breach", "defeat"]: finish()
		return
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
		if not boss_types.has(kind) and (_rk(top) == 3 or gap > float(FC.bossGap)): cam = top
		boss_types[kind] = true
	elif ready.size() == 1 and gap > float(FC.gap): cam = top
	for x in ready:
		queue.erase(x)
		if x != cam: card(x.e)
	if cam != null: cam_at = real_t; start(cam.e)
	else: cam_at = maxf(cam_at, real_t - float(FC.gap) + 15.0)   # cards just went up: no close-up for another 15 s either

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
	UI.preview.get_tex("enemies", d.id, func(t): if is_instance_valid(pic): pic.texture = t)
	h.add_child(pic)
	var v := Kit.vbox(1)
	v.add_child(Kit.label(_kick(e, d).to_upper(), 10, fc))
	v.add_child(Kit.label(str(d.get("name", d.id)), 23 if boss else 19, Color("#fff3da"), Kit.serif))
	var tg := Kit.hbox(4)
	if d.get("size") and d.size != "BOSS": tg.add_child(_tag(d.size, true))
	for t in traits(d).slice(0, 3): tg.add_child(_tag(t))
	if d.get("split"): tg.add_child(_tag("Breaks apart"))
	if tg.get_child_count(): v.add_child(tg)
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
		"spin": 0.78 * minf(1.0, 14.0 / r0) if boss else 1.15, "center": true, "in_s": 0.6}])
	# the title: name, size, traits, a line of lore
	if big: big.queue_free()
	var fc := Color(d.col[2]) if d.get("col") is Array and d.col.size() > 2 else Color("#ff6a3a")
	big = Kit.vbox(2); big.alignment = BoxContainer.ALIGNMENT_CENTER; big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big.anchor_left = 0.5; big.anchor_right = 0.5; big.anchor_top = 0.85; big.anchor_bottom = 0.85
	big.grow_horizontal = Control.GROW_DIRECTION_BOTH; big.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var k := Kit.label(_kick(e, d).to_upper(), 13, Color("#ff9f80")); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_child(k)
	var nm := Kit.label(str(d.get("name", id)), 48, Color("#fff3da"), Kit.serif); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_color_override("font_outline_color", Color(fc, 0.55)); nm.add_theme_constant_override("outline_size", 10)
	big.add_child(nm)
	if boss and d.get("title"):
		var t := Kit.label(str(d.title).to_upper(), 13, Color("#ff9f80")); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(t)
	var tg := Kit.hbox(8); tg.alignment = BoxContainer.ALIGNMENT_CENTER
	if d.get("size") and d.size != "BOSS": tg.add_child(_tag(d.size, true))
	for t in traits(d): tg.add_child(_tag(t))
	if d.get("split"): tg.add_child(_tag("Breaks apart"))
	big.add_child(tg)
	if d.get("lore"):
		var l := Kit.rich("[center]%s[/center]" % d.lore, 15, Color("#efe1ca")); l.custom_minimum_size.x = 600; big.add_child(l)
	var sk := Kit.label("Click to skip", 11, Kit.DIM); sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(sk)
	add_child(big)
	big.modulate.a = 0.0
	big.create_tween().tween_property(big, "modulate:a", 1.0, 0.55)
	Nb.do("Sfx", "play", ["ramVoice", {"x": e.x, "z": e.z, "size": "XXL" if d.get("size") == "BOSS" else d.get("size", "M"), "fam": d.get("fam", ""), "possessed": true}])
	Nb.do("Sfx", "play", ["drum", {"possessed": true}])
	Bus.emit("foeIntro", id)

func finish() -> void:
	if cur == null: return
	cur = null; gap_t = 1.4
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
	queue.clear()
	if cur != null: finish()
	gap_t = 0; boss_seen.clear(); boss_types.clear(); cam_at = -1e9
	Kit.clear(cards)

func _unhandled_input(ev: InputEvent) -> void:
	if cur == null or not hold or cur.t <= 0.6: return
	var skip: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or \
		(ev is InputEventKey and ev.pressed and ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE])
	if skip:
		finish(); get_viewport().set_input_as_handled()
