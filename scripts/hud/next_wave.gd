extends HBoxContainer
## The break's look ahead, over the drum: a small picture and a count of each kind of foe in the coming wave, great ones first. A kind he has not
## met yet is only a dark shape. minimap.gd marks the camps they come from. Pictures: one atlas (tools/ui/foe_atlas.gd), so a new wave loads nothing.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const PX := 76
const MOST := 5

var _w := -1
static var _atlas: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	if _atlas == null: _atlas = load("res://assets/ui/foes/atlas.png")

## the coming wave as [id, count, great], great ones first, then the kinds that weigh most
static func kinds(wd: Dictionary) -> Array:
	var out: Array = []; var at := {}
	var add := func(id: String, n: int, great: bool):
		var k := id + ("*" if great else "")
		if not at.has(k): at[k] = out.size(); out.append([id, 0, great])
		out[at[k]][1] += n
	if wd.get("boss") != null: add.call(str(wd.boss), 1, true)
	if wd.get("warlord") != null: add.call(str(wd.warlord.id), 1, true)
	if wd.get("giants") != null:
		for g in wd.giants: add.call(str(g.get("id", "kagebo")), 1, true)
	for k in ["titans", "brutes"]:
		if wd.get(k) != null:
			for g in wd[k]: add.call(str(g.id), 1, true)
	if wd.get("dread") != null: add.call(str(wd.dread.id), int(wd.dread.n), true)
	var great := out.size()
	for g in wd.get("groups", []): add.call(str(g.id), int(g.count), false)
	var small := out.slice(great)
	small.sort_custom(func(a, b): return a[1] * Waves.total_hp(a[0]) > b[1] * Waves.total_hp(b[0]))
	great_n = great
	return out.slice(0, great) + small
static var great_n := 0

func show_for(w: int, wd: Variant) -> void:
	if w == _w: return
	_w = w
	Kit.clear(self)
	if not (wd is Dictionary) or wd.is_empty(): return
	var T: Dictionary = KsData.table("foe_atlas")
	var met: Array = Save.data.codex.enemies
	var ks := kinds(wd)
	if great_n > MOST - 2: ks = ks.slice(0, MOST - 2) + ks.slice(great_n)   # room for the horde itself
	for k in ks.slice(0, MOST):
		if T.at.has(k[0]): add_child(_chip(T, k[0], k[1], k[2], met.has(k[0])))

## a foe's small picture (null when the atlas has none)
static func face(id: String) -> Texture2D:
	var T: Dictionary = KsData.table("foe_atlas")
	if not T.at.has(id): return null
	if _atlas == null: _atlas = load("res://assets/ui/foes/atlas.png")
	var a := AtlasTexture.new(); a.atlas = _atlas
	var i := int(T.at[id]); var cell := int(T.cell); var cols := int(T.cols)
	@warning_ignore("integer_division") a.region = Rect2(i % cols * cell, i / cols * cell, cell, cell)
	return a

func _chip(T: Dictionary, id: String, n: int, great: bool, met: bool) -> Control:
	var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Kit._box(Color(0.36, 0.29, 0.2, 0.82), Color("#ff6a4a") if great else Color(Kit.GOLD, 0.5), 2 if great else 1, 10, Vector4(3, 3, 3, 3)))
	var c := Control.new(); c.custom_minimum_size = Vector2(PX, PX); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := TextureRect.new(); r.texture = face(id); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.size = Vector2(PX, PX); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not met: r.modulate = Color(0, 0, 0, 0.88)
	c.add_child(r)
	if n > 1:
		var l := Kit.on_world(Kit.label(str(n), 20, Kit.PAPER, Kit.serif_b), false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.size = Vector2(PX - 2, 26); l.position = Vector2(0, PX - 25)
		c.add_child(l)
	if KsData.entry("enemy_defs", id) is Dictionary and KsData.entry("enemy_defs", id).get("traits") is Dictionary and KsData.entry("enemy_defs", id).traits.has("kite"):   # it flies
		var f := Kit.on_world(Kit.label("▲", 17, Color("#9fe0ff")), false); f.position = Vector2(3, -2); c.add_child(f)
	p.add_child(c)
	return p
