extends RefCounted
## The save files (from the title): six places, each with its own campaign, captain and battle under way (Save.play / create / copy ...).
## Everything here is on the title only: no battle of his runs while the files change hands.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const Up := preload("res://scripts/ui/up.gd")
const W := 514.0

## the title's top right corner: which file this is
static func chip() -> Button:
	var b: Button = UI._tbtn("rs_scroll", Save.title_of(Save.slot, Save.data), "Save %d can't be read. See save files" % Save.trouble if Save.trouble else "Change save file", open)
	b.name = "SaveFiles"
	b.anchor_left = 1; b.anchor_right = 1; b.offset_left = -470; b.offset_right = -70; b.offset_top = 56; b.offset_bottom = 126
	return b

static func open(still := false) -> void:
	var v: VBoxContainer = UI.overlay(1580, 1000, still); _here(UI.title)
	v.add_theme_constant_override("separation", 16)
	v.add_child(Up.title("rs_scroll", "Save files", "Each has its own campaign, captain and castle. Your settings stay the same in all of them.",
		Kit.btn("Back  [Esc]", "", func(): UI.close_choice(), "", 20)))
	var g := GridContainer.new(); g.columns = 3
	g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 18)
	for n in range(1, Save.FILES + 1): g.add_child(_card(n))
	v.add_child(g)

## Esc leads to `back`
static func _here(back: Callable) -> void:
	UI.mode = "choice"; UI.choice_open = true; UI._choice_n = 0; UI.choice_back = back

static func _card(n: int) -> PanelContainer:
	var L: Dictionary = Save.look(n); var now := n == Save.slot
	var v := Kit.vbox(12)
	var p := PanelContainer.new(); p.name = "File%d" % n; p.custom_minimum_size = Vector2(W, 346)
	p.add_theme_stylebox_override("panel", Kit._box(Color(Kit.GOLD.darkened(0.82), 0.75) if now else Color(1, 1, 1, 0.035), Color(Kit.GOLD, 0.9 if now else 0.25), 2 if now else 1, 10, Vector4(14, 14, 14, 14)))
	p.add_child(v)
	if not L.used or L.bad:
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := Kit.icon("m_lock" if L.bad else "rs_scroll", Color(Kit.DIM, 0.55), 64); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		v.add_child(_mid(Up.text("Save %d" % n if L.bad else "Empty", 24, Kit.DIM, true)))
		if L.bad: v.add_child(_mid(Up.text("Another program is using this file" if L.held else "This file can't be read", 17, Kit.BAD)))
		if L.held: return p
		var b := Kit.btn("Erase" if L.bad else "New game", "" if L.bad else "m_play", _erase.bind(n, "Save %d" % n) if L.bad else _new.bind(n), "", 20)
		b.custom_minimum_size = Vector2(220, 52); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
		return p
	var d: Dictionary = L.data; var nm: String = Save.title_of(n, d)
	# the realm he is in: its picture, the file's name, how far he is
	var maps: Array = UI.MAPS
	var won: int = maps.filter(func(m): return d.maps.get(m.id) is Dictionary and d.maps[m.id].get("won", false)).size()
	var run: Variant = d.run if d.run is Dictionary and int(d.run.get("map", -1)) in range(maps.size()) else null
	var at := int(run.map) if run else clampi(int(d.unlocked), 1, maps.size()) - 1
	var pic := TextureRect.new(); pic.texture = load("res://assets/ui/map/realm_%d.webp" % at)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.clip_contents = true; pic.custom_minimum_size = Vector2(0, 150); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func():
		var z := pic.size; var k := Color(0.045, 0.03, 0.022)
		Kit.Paint.quad(pic, Rect2(0, z.y * 0.2, z.x, z.y * 0.8), Color(k, 0), Color(k, 0), Color(k, 0.95), Color(k, 0.95)))
	var cap := Kit.vbox(0, [Up.text(nm, 26, Kit.PAPER, true),
		Up.text("%s · wave %d" % [maps[at].name, int(run.wave) + 1] if run else "Every realm won" if won >= maps.size() else "Next: " + str(maps[at].name), 18, Color("#e6d6b8"))])
	cap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); cap.grow_vertical = Control.GROW_DIRECTION_BEGIN; cap.offset_left = 14; cap.offset_bottom = -8
	pic.add_child(cap)
	if now:
		var t := PanelContainer.new(); t.add_theme_stylebox_override("panel", Kit._box(Color(0.05, 0.03, 0.02, 0.85), Kit.GOLD, 1, 6, Vector4(10, 4, 10, 4))); t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(Up.text("Playing now", 16, Kit.GOLD2)); t.position = Vector2(10, 10); pic.add_child(t)
	v.add_child(pic)
	var facts := GridContainer.new(); facts.columns = 2; facts.add_theme_constant_override("h_separation", 12); facts.add_theme_constant_override("v_separation", 6)
	var ngp := int(d.get("ngp", 0))
	for f in [["m_camp", "%d of %d realms won%s" % [won, maps.size(), " · NG+ %d" % ngp if ngp else ""]], ["rs_helm", "Captain level %d" % UI.cap_level(float(d.capXp)).lv],
			["m_castle", "Castle stage %d" % clampi(1 + d.castle.relics.size(), 1, UI.STAGE_MAX)], ["m_rank", "Rank %d" % int(d.rank)]]:
		var h := Kit.hbox(8, [Kit.icon(f[0], Kit.GOLD2, 24), Up.text(f[1], 18, Kit.PAPER)]); h.custom_minimum_size.x = 226; facts.add_child(h)
	v.add_child(facts)
	v.add_child(Up.text(_when(int(L.time)), 16, Kit.DIM))
	var bt := Kit.hbox(8)
	var go := Kit.btn("Go on" if now else "Play", "m_play", UI.close_choice if now else _play.bind(n), "BtnRed", 19); go.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bt.add_child(go)
	bt.add_child(Kit.btn("Rename", "", _rename.bind(n, nm), "", 17))
	var cp := Kit.btn("Copy", "", _copy.bind(n), "", 17); bt.add_child(cp)
	if Save.free_slot() == 0: cp.disabled = true; cp.tooltip_text = "No empty place left"
	var er := Kit.btn("Erase", "", _erase.bind(n, nm), "", 17); bt.add_child(er)
	if now: er.disabled = true; er.tooltip_text = "Play another file first"
	for b: Button in bt.get_children(): b.custom_minimum_size.y = 48
	v.add_child(bt)
	return p

static func _mid(l: Label) -> Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l

## "Saved today, 14:05", on the player's own clock
static func _when(t: int) -> String:
	if t <= 0: return "Not saved yet"
	var off := int(Time.get_time_zone_from_system().bias) * 60
	var d := Time.get_datetime_dict_from_unix_time(t + off); var days := (int(Time.get_unix_time_from_system()) + off) / 86400 - (t + off) / 86400
	var day := "today" if days == 0 else "yesterday" if days == 1 else "%s %d, %d" % [["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.day, d.year]
	return "Saved %s, %02d:%02d" % [day, d.hour, d.minute]

static func _play(n: int) -> void: _swap(func(): return Save.play(n))
static func _new(n: int) -> void: _swap(func(): return Save.create(n))
static func _swap(f: Callable) -> void:
	if KsNet.co: KsNet.co.leave()   # (hosting ends: his friend was promised the other campaign)
	if not f.call(): Nb.sfx("deny"); open(true); return
	Nb.sfx("confirm"); Meta.sync()
	UI.choice_back = UI.title; UI.close_choice()

static func _copy(n: int) -> void:
	Nb.sfx("confirm" if Save.copy(n) else "deny"); open(true)

static func _erase(n: int, nm: String) -> void:
	UI.confirm("Erase %s? Its campaign, captain and castle are gone for good." % Kit.plain(nm), func(): Nb.sfx("confirm" if Save.erase(n) else "deny"); open(true), open)
	_here(open)

static func _rename(n: int, nm: String) -> void:
	var v: VBoxContainer = UI.overlay(640); _here(open)
	v.add_child(_mid(Up.text("Name this save file", 28, Kit.PAPER, true)))
	var ed := LineEdit.new(); ed.name = "Name"; ed.text = nm; ed.max_length = Save.LABEL_MAX; ed.custom_minimum_size.y = 56; ed.add_theme_font_size_override("font_size", Kit.fs(22))
	for f in ["normal", "focus"]: ed.add_theme_stylebox_override(f, Kit._box(Color(0.02, 0.012, 0.008, 0.85), Color(Kit.GOLD, 0.85 if f == "focus" else 0.4), 1, 6, Vector4(14, 8, 14, 8)))
	var done := func(): Save.rename(n, ed.text); Nb.sfx("confirm"); open()
	ed.text_changed.connect(func(t):   # letters the game has not drawn ahead can't be used (KsGlyphs)
		var k := ed.caret_column; var c: String = Save._letters(t)
		if c != t: ed.text = c; ed.caret_column = maxi(0, k - t.length() + c.length()))
	ed.text_submitted.connect(func(_t): done.call())
	v.add_child(ed); ed.grab_focus.call_deferred(); ed.select_all.call_deferred()
	v.add_child(UI.row([Kit.btn("Save name", "", done, "BtnRed", 20), Kit.btn("Back  [Esc]", "", func(): UI.close_choice(), "", 20)]))
