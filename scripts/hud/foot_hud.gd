extends Control
## V6.2 FootHud (batch 7/17/43/46): on foot, the crosshair with its art gauge (the axes' fury, red, blazing in a Blood Rage; the
## hammer's charge, gold, in three parts), the hit marker (Hud.foot_hit() / Bus "captainHit"), the radar top-right, the captain's
## level badge with his XP and next armour look, the context prompt under the crosshair, the weapon in hand, and "Click to take
## control" while the mouse is free. Shown while Captain.ctl and not inside a tower.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

var radar: Control
var badge: PanelContainer
var lv_l: Label
var lv_name: RichTextLabel
var lv_bar: Control
var _xp := 0.0
var prompt: RichTextLabel
var arms: HBoxContainer
var clickaim: Label
var streak_l: Label
var _hit := 0.0
var _hs := false
var _gauge := 0.0
var _gcol := Color.TRANSPARENT
var _gparts := false
var _storm := -1.0   # the storm axes' charge 0..1 (-1 = other weapons)
var _k := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar = preload("res://scripts/hud/minimap.gd").new()
	radar.radar = true
	radar.custom_minimum_size = Vector2(200, 200); radar.size = radar.custom_minimum_size
	radar.anchor_left = 1; radar.anchor_right = 1; radar.offset_left = -216; radar.offset_right = -16; radar.offset_top = 66; radar.offset_bottom = 266
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radar)
	# level badge (bottom-left, above the vitals)
	badge = PanelContainer.new()
	badge.add_theme_stylebox_override("panel", Kit._box(Color(0.04, 0.03, 0.02, 0.72), Color(1, 0.82, 0.48, 0.4), 1, 26, Vector4(6, 5, 20, 5)))
	var h := Kit.hbox(8)
	lv_l = Kit.label("1", 20, Color("#1b1205"), Kit.serif_b); lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lv_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var coin := PanelContainer.new(); coin.custom_minimum_size = Vector2(42, 42); coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.add_theme_stylebox_override("panel", Kit._box(Color("#d8a33c"), Color("#ffe7a8"), 2, 21, Vector4.ZERO))
	coin.add_child(lv_l)
	var v := Kit.vbox(4)
	lv_name = Kit.rich("", 17, Color("#ffe7c2")); lv_name.autowrap_mode = TextServer.AUTOWRAP_OFF; lv_name.custom_minimum_size.x = 268
	lv_bar = Control.new(); lv_bar.custom_minimum_size = Vector2(268, 15); lv_bar.draw.connect(func(): Kit.Paint.bar(lv_bar, Rect2(3, 4, lv_bar.size.x - 6, 7), _xp, 0.0, Color("#e8b84a")))
	v.add_child(lv_name); v.add_child(lv_bar)
	h.add_child(coin); h.add_child(v)
	badge.add_child(h)
	badge.anchor_top = 1; badge.anchor_bottom = 1; badge.offset_left = 22; badge.offset_top = -126; badge.offset_bottom = -126; badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(badge)
	prompt = Kit.on_world(Kit.rich("", 26, Color("#ffe7c2")))
	prompt.autowrap_mode = TextServer.AUTOWRAP_OFF
	prompt.anchor_left = 0.5; prompt.anchor_right = 0.5; prompt.anchor_top = 0.5; prompt.anchor_bottom = 0.5
	prompt.offset_left = 200; prompt.offset_top = 50   # to the right of the captain: under the crosshair it lay on his back
	add_child(prompt)
	arms = Kit.hbox(8)
	arms.anchor_left = 1; arms.anchor_right = 1; arms.anchor_top = 1; arms.anchor_bottom = 1
	arms.offset_right = -22; arms.offset_bottom = -96; arms.grow_horizontal = Control.GROW_DIRECTION_BEGIN; arms.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(arms)
	clickaim = Kit.on_world(Kit.label("Click to take control", 16, Color("#ffe7c2")))
	clickaim.anchor_left = 0.5; clickaim.anchor_right = 0.5; clickaim.anchor_top = 0.5; clickaim.anchor_bottom = 0.5
	clickaim.offset_left = -120; clickaim.offset_right = 120; clickaim.offset_top = 40; clickaim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(clickaim)
	streak_l = Kit.on_world(Kit.label("", 22, Kit.GOLD2, Kit.serif_b))   # where a tower's crosshair has it too
	streak_l.anchor_left = 0.5; streak_l.anchor_right = 0.5; streak_l.anchor_top = 0.5; streak_l.anchor_bottom = 0.5
	streak_l.offset_left = 60; streak_l.offset_right = 260; streak_l.offset_top = -60; streak_l.pivot_offset = Vector2(0, 16)
	add_child(streak_l)
	_off = Bus.on("streakMark", func(_n = null, _b = null, _c = null): _pop = 1.0)

var _off := Callable()
var _pop := 0.0
func _exit_tree() -> void: if _off.is_valid(): _off.call()

## his streak beside the crosshair: it swells at a mark and fades as its time runs out
func _streak(dt: float) -> void:
	var n: int = Game.feats.live()
	streak_l.visible = n >= 3
	if n < 3: _pop = 0.0; return
	if _k.get("streak") != n: _k.streak = n; streak_l.text = "Streak ×%d" % n
	_pop = maxf(0.0, _pop - dt * 1.6)
	var s := 1.0 + 0.7 * _pop * _pop
	streak_l.scale = Vector2(s, s)
	streak_l.modulate = Color(1, 1, 1, clampf(Game.feats.left() * 2.2, 0.0, 1.0)).lerp(Color(1.6, 1.4, 1.0, 1), _pop)

func hit(head := false, kill := false) -> void:
	_hit = 0.22; _hs = head
	if kill: _kill = 0.4
var _kill := 0.0
var _on := false      # a foe under the crosshair (a ranged weapon in hand)
var _rl := 1.0        # its reload, 0..1
var _tick := 0

## where his shots go on the screen: a gun's kick turns the view, never his aim, so the crosshair stays with the aim
func aim_at() -> Vector2:
	var C := Nb.node("Captain"); var c := size / 2
	if not _gun_up or C.camera == null or C.aim_dir == Vector3.ZERO: return c
	var p: Vector3 = C.camera.global_position + C.aim_dir * 60.0
	if C.camera.is_position_behind(p): return c
	return c + (C.camera.unproject_position(p) / C.camera.get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)) * size
var _gun_up := false

func _draw() -> void:
	var c := aim_at()
	# crosshair
	var ch := Color(1, 0.48, 0.36, 0.95) if _on else Color(1, 0.906, 0.76, 0.85)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(c + d * 8, c + d * 14, ch, 1.6, true)
	draw_circle(c, 1.5, ch)
	if _rl < 0.999:   # the gun is loading: the ring fills
		draw_arc(c, 24, 0, TAU, 48, Color(0, 0, 0, 0.35), 4, true)
		draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * _rl, 48, ch, 3, true)
	# art gauge round the crosshair
	if _gauge > 0.005 or _gcol.a > 0:
		var r := 31.0 * 46.0 / 80.0 * 1.4
		draw_arc(c, r, 0, TAU, 48, Color(0, 0, 0, 0.35), 3, true)
		if _gparts:
			for i in 3: draw_arc(c, r, -PI / 2 + TAU * i / 3 + 0.04, -PI / 2 + TAU * (i + 1) / 3 - 0.04, 16, Color(1, 1, 1, 0.08), 3, true)
		if _gauge > 0.005: draw_arc(c, r, -PI / 2, -PI / 2 + TAU * _gauge, 48, _gcol, 3, true)
	if _storm >= 0.0:   # the storm gathers in the axes: a blue ring outside the red one, bright when it is ready
		var r2 := 31.0 * 46.0 / 80.0 * 1.4 + 6.0; var fl := _storm >= 1.0
		draw_arc(c, r2, 0, TAU, 48, Color(0, 0, 0, 0.3), 3, true)
		if _storm > 0.005: draw_arc(c, r2, -PI / 2, -PI / 2 + TAU * _storm, 48, Color(0.72, 0.92, 1.0) if fl else Color(0.36, 0.66, 1.0, 0.9), 3.5 if fl else 2.5, true)
	Kit.hit_mark(self, c, _hit, _hs, _kill)
	var C := Nb.node("Captain")
	if C and C.has_method("scope_of") and C.scope_k() > 0.62 and C.camera:
		var z: Array = C.scope_of()
		if z.size(): KsScope.draw_tag(self, size / 2, KsScope.fov(z[0], z[1], z[2], 0.0))

func update(dt: float) -> void:
	var C := Nb.node("Captain")
	var on: bool = C != null and bool(Nb.gv(C, "ctl", false)) and str(Nb.gv(C, "mode", "")) != "tower" and Nb.v("Battle", "active", false)
	visible = on
	if not on: return
	_hit = maxf(0.0, _hit - dt); _kill = maxf(0.0, _kill - dt)
	_gun(C); _streak(dt)
	var up := -172.0 if KsNet.co and KsNet.co.live else -126.0   # (his ally's bar stands under his own)
	if badge.offset_bottom != up: badge.offset_top = up; badge.offset_bottom = up
	var down := str(Nb.gv(C, "mode", "")) == "down"
	# art gauge
	var A: Variant = Nb.gv(C, "act", null)
	var art_o: Variant = Nb.gv(C, "art", null)
	var art := ""
	if art_o is Object and art_o.has_method("art") and not down: art = art_o.art()
	_gauge = 0.0; _gparts = false
	_storm = art_o.storm.charge / CapStorm.NEED if art == "axe" and art_o.storm.fits() else -1.0
	if art == "axe":
		_gauge = float(art_o.fury) / 100.0
		_gcol = Color("#ff3a1a") if float(art_o.rage_t) > 0 else Color("#e05a3a")
	elif art == "hammer" and A is Dictionary and A.get("kind") == "hamCharge":
		var T: Array = art_o.HAM.t
		var i := int(A.lv)
		_gauge = 1.0 if i >= 3 else (i + clampf((float(A.t) - (float(T[i - 1]) if i else 0.0)) / (float(T[i]) - (float(T[i - 1]) if i else 0.0)), 0, 1)) / 3.0
		_gcol = Color("#e8c98a"); _gparts = true
	else: _gcol = Color.TRANSPARENT
	queue_redraw()
	# level badge
	var xp := float(Save.data.get("capXp", 0))
	var hk := "%d:%s" % [roundi(xp), str(Save.data.gear.slots.values().map(func(q): return [q.get("u", 0), q.get("tok", 0), q.get("r", -1)]))]
	if _k.get("lv") != hk:
		_k.lv = hk
		var LI: Dictionary = UI.cap_level(xp)
		lv_l.text = str(LI.lv)
		_xp = LI.pct; lv_bar.queue_redraw()
		var nx := _next_look()
		var nm: String = Armory.armor_set_name()
		var ready := Armory.to_forge()   # (upgrades he holds and can use now come first: found ones lay unspent for whole realms)
		lv_name.text = Kit.markup("[b]%s[/b]   [color=#ffd98a]%d gear upgrade%s[/color] [key]U[/key]" % [nm, ready, "" if ready == 1 else "s"], 17) if ready else "[b]%s[/b]" % nm + ("   [color=#cfc2aa]new %s look in %d[/color]" % [nx.name, nx.n] if nx else "")
		lv_name.custom_minimum_size.x = maxf(268.0, lv_name.get_content_width() + 4.0)   # (a long name with two figures)
		badge.tooltip_text = "Captain level %d · %d / %d XP · cut foes with your own blade to level up" % [LI.lv, int(LI.into), int(LI.need)]
	# the prompt under the crosshair
	var pr := ""
	if not down and C.has_method("interact_what") and Nb.v("Possess", "active") == null:
		var w: Dictionary = C.interact_what()
		match w.kind:
			"build": pr = "[key]E[/key] Build a tower" if int(Nb.v("Battle", "rights", 1)) > 0 or not Nb.v("Battle", "sword_start", true) else ""
			"tower": pr = ("Automaton wrecked · back next wave" if bool(Nb.gv(w.t, "auto_dead", false)) else "[key]E[/key] Lead the squad" if str(Nb.gv(w.t, "branch", "")) == "A" else "[key]E[/key] Climb in") + _tower_keys(w.t)
			"":   # a step too far to climb in, near enough for its menu
				var ut: Variant = Nb.do("Game", "u_tower", [], null)
				if ut != null: pr = _tower_keys(ut).strip_edges()
			"castle":
				pr = "[key]E[/key] Enter the castle"
				if C.has_method("r_keep") and C.r_keep(): pr += "     [key]R[/key] Man the keep"
	if pr == "" and _storm >= 1.0 and not (A is Dictionary and A.get("kind") == "storm"): pr = "[key]C[/key] Call the storm"
	if _k.get("pr") != pr: _k.pr = pr; prompt.text = Kit.markup(pr, 26)
	# the weapon in hand
	var ar: Variant = Nb.gv(C, "arms", null)
	if ar is Object:
		var k: String = ar.main
		var ak := k + str(ar.stage(k).get("name")) + str(ar.blade_tier) + str(Nb.gv(C, "pilot", null) != null)
		if _k.get("arms") != ak:
			_k.arms = ak
			Kit.clear(arms)
			var P: Dictionary = ar.paths()[k]
			var S0: Dictionary = ar.stage(k)
			var box := PanelContainer.new()
			box.add_theme_stylebox_override("panel", Kit._box(Color(0.055, 0.04, 0.03, 0.72), Color(Kit.GOLD, 0.35), 1, 12, Vector4(8, 6, 12, 6)))
			var hb := Kit.hbox(8)
			hb.add_child(Kit.icon(str(S0.get("ico", P.ico)), Color(P.col), 38))
			var vb := Kit.vbox(0); vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_child(Kit.label(str(S0.get("name", P.name)), 18, Kit.PAPER, Kit.serif_b))
			var nm := str(S0.get("name", P.name))
			var bits: Array = []
			if nm != P.name and k != "blade": bits.append(P.name)   # (a staff is no katana)
			if ar.paths().keys().filter(func(q): return Arms.has(q)).size() > 1: bits.append("[key]Z[/key] switch")
			if bits.size():
				var sub := Kit.rich("[color=#bdb19b]%s[/color]" % " · ".join(bits), 16); sub.autowrap_mode = TextServer.AUTOWRAP_OFF   # one line, however long
				vb.add_child(sub)
			hb.add_child(vb); box.add_child(hb)
			arms.add_child(box)
	clickaim.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused

## the crosshair of a ranged weapon: red over a foe within reach, and the slow ones' reload
func _gun(C: Node) -> void:
	var ar: Variant = Nb.gv(C, "arms", null)
	var pa: Variant = Nb.gv(C, "pa", null)
	if pa is Object and pa.on():   # the automaton's gun, bow, stars or spells
		_gun_up = true
		_rl = 1.0 if 1.0 / pa.per() > 2.6 else clampf(1.0 - pa.fireT / pa.per(), 0.0, 1.0)
		_tick += 1
		if _tick % 4 == 0: _on = pa.aim_at().e != null
		return
	if not (ar is Object) or Nb.gv(C, "pilot", null) != null or ar.is_melee(): _on = false; _rl = 1.0; _gun_up = false; return
	_gun_up = true
	var RS: Dictionary = ar.ranged_stats()
	_rl = 1.0 if RS.rate > 2.6 else clampf(1.0 - ar.fireT * RS.rate, 0.0, 1.0)
	_tick += 1
	if _tick % 4 == 0: _on = ar.aim_point(C, RS.range).hit != null

## beside a tower: what else can be done with it from here
func _tower_keys(t: Variant) -> String:
	if Nb.do("Game", "u_tower", [], null) != t: return ""
	var up := bool(Nb.do_on(t, "canUpgrade", [], false))
	return "     [key]U[/key] %s" % ("[color=#ffd27a]Evolve[/color]" if up else "Upgrade")

func _next_look() -> Dictionary:
	var best := {}
	for sl in KsData.table("gear_slots"):
		var S: Dictionary = Armory.st(sl[0])
		if Armory.shown_tier(sl[0]) >= 12 or int(S.get("r", -1)) < 0: continue
		var n: int = Armory.to_next_look(sl[0])
		if best.is_empty() or n < best.n: best = {"name": str(sl[1]).to_lower(), "n": n}
	return best
