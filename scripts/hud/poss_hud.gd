extends Control
## V6.2 Possess.buildHud / updateHud: the view from inside a tower. Crosshair (gold on a weak point, red on a foe), hit marker
## (Bus possessHit(weak): red on a weak point or a head, no word, as Noah asked in batch 39; larger on a kill), the reload ring, the overdrive bar (Possess.res 0-100; Space when full; the wave's charges as diamonds;
## "Remote" for an engineer's link), the tower's durability, the strip "Evolve U · Upgrade G", heat / spin-up, the red "castle
## under attack" alert, the kill streak (Bus possessKill), "Click to aim", and the radar centred on the tower.
## Shown while Possess.active (not for a barracks squad led on foot). Reached as Hud.poss.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const OD_NAME := {"charge": "Kakare! · Spirit Charge", "senjin": "Senjin · Thousand Blades", "overclock": "Kōdō · Overclock", "meteor": "Kagutsuchi’s Rain",
	"storm": "Raikiri · Lightning Cutter", "parade": "Hyakki Yakō · Night Parade", "volley": "Sandan-uchi · Triple Volley", "barrage": "Province-Breaker Barrage", "arrows": "Kamikaze · Arrow Storm"}
const SPIRIT := Color("#74d9ff")
var radar: Control
var od_box: PanelContainer
var od_k: Label
var od_c: HBoxContainer
var od_bar: Control
var od_key: RichTextLabel
var up_l: RichTextLabel
var alert: Label
var streak_l: Label
var clickaim: Label
var hop: RichTextLabel   # over the tower (or castle) under the crosshair: what F would do
var dur_bar: ProgressBar
var heat_bar: ProgressBar
var _hit := 0.0
var _hs := false
var _ch := SPIRIT
var _res := 0.0
var _full := false
var _k := {}
var _warn := 0.0
var _offs: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar = preload("res://scripts/hud/minimap.gd").new()
	radar.radar = true; radar.follow = "Possess"
	radar.anchor_left = 1; radar.anchor_right = 1; radar.offset_left = -216; radar.offset_right = -16; radar.offset_top = 66; radar.offset_bottom = 266
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radar)
	# the overdrive bar, bottom centre
	od_box = PanelContainer.new()
	od_box.add_theme_stylebox_override("panel", Kit._box(Color(0.024, 0.055, 0.086, 0.55), Color(SPIRIT, 0.35), 1, 16, Vector4(14, 8, 14, 8)))
	var h := Kit.hbox(12)
	od_k = Kit.label("OVERDRIVE", 15, SPIRIT, Kit.serif_b)
	od_c = Kit.hbox(4)
	od_bar = Control.new(); od_bar.custom_minimum_size = Vector2(250, 20); od_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	od_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	od_bar.draw.connect(_draw_od)
	od_key = Kit.rich("[key]Space[/key]", 20); od_key.custom_minimum_size.x = 72; od_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	od_k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c in [od_k, od_c, od_bar, od_key]: h.add_child(c)
	od_box.add_child(h)
	od_box.anchor_left = 0.5; od_box.anchor_right = 0.5; od_box.anchor_top = 1; od_box.anchor_bottom = 1
	od_box.offset_left = -235; od_box.offset_right = 235; od_box.offset_top = -64; od_box.offset_bottom = -24
	add_child(od_box)
	up_l = Kit.on_world(Kit.rich("", 20, Kit.GOLD2)); up_l.custom_minimum_size.x = 680
	up_l.anchor_left = 0.5; up_l.anchor_right = 0.5; up_l.anchor_top = 1; up_l.anchor_bottom = 1
	up_l.offset_left = -340; up_l.offset_right = 340; up_l.offset_top = -109; up_l.offset_bottom = -72
	add_child(up_l)
	dur_bar = Kit.pbar(1.0, Color("#47a8ff"), 6, 240)
	dur_bar.anchor_left = 0.5; dur_bar.anchor_right = 0.5; dur_bar.anchor_top = 0.5; dur_bar.anchor_bottom = 0.5
	dur_bar.offset_left = -120; dur_bar.offset_right = 120; dur_bar.offset_top = 90; dur_bar.offset_bottom = 96
	add_child(dur_bar)
	heat_bar = Kit.pbar(0.0, Color("#ff9a50"), 5, 120)
	heat_bar.anchor_left = 0.5; heat_bar.anchor_right = 0.5; heat_bar.anchor_top = 0.5; heat_bar.anchor_bottom = 0.5
	heat_bar.offset_left = -60; heat_bar.offset_right = 60; heat_bar.offset_top = 44; heat_bar.offset_bottom = 49
	add_child(heat_bar)
	alert = Kit.on_world(Kit.label("城  Castle under attack!", 20, Color("#ff5a3a"), Kit.serif_b))
	alert.anchor_left = 0.5; alert.anchor_right = 0.5; alert.offset_left = -200; alert.offset_right = 200; alert.offset_top = 96
	alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(alert)
	streak_l = Kit.on_world(Kit.label("", 22, Kit.GOLD2, Kit.serif_b))
	streak_l.anchor_left = 0.5; streak_l.anchor_right = 0.5; streak_l.anchor_top = 0.5; streak_l.anchor_bottom = 0.5
	streak_l.offset_left = 60; streak_l.offset_right = 260; streak_l.offset_top = -60
	add_child(streak_l)
	clickaim = Kit.on_world(Kit.label("Click to aim", 16, Color("#e8fbff")))
	clickaim.anchor_left = 0.5; clickaim.anchor_right = 0.5; clickaim.anchor_top = 0.5; clickaim.anchor_bottom = 0.5
	clickaim.offset_left = -120; clickaim.offset_right = 120; clickaim.offset_top = 40; clickaim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(clickaim)
	hop = Kit.on_world(Kit.rich("", 26, Color("#e8fbff"))); hop.custom_minimum_size.x = 480; hop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hop)
	_offs.append(Bus.on("possessHit", func(w = false, _b = null, _c = null): _hit = 0.22; _hs = bool(w)))
	_offs.append(Bus.on("possessKill", func(n = 0, _b = null, _c = null):
		_kill = 0.4
		if int(n) in [10, 25, 50, 100]: Nb.sfx("unlock")
		streak_l.scale = Vector2(1.25, 1.25); streak_l.create_tween().tween_property(streak_l, "scale", Vector2.ONE, 0.2)))

func _exit_tree() -> void:
	for f in _offs: f.call()

func _draw_od() -> void:
	var W := od_bar.size.x; var H := od_bar.size.y
	od_bar.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.6))
	var f := clampf(_res / 100.0, 0, 1)
	var n := 16
	for i in n:
		var x0 := W * f * i / n; var x1 := W * f * (i + 1) / n
		od_bar.draw_rect(Rect2(x0, 0, x1 - x0 + 0.5, H), Color("#1e6a8a").lerp(Color("#bff0ff"), float(i) / n))
	for i in range(1, 10): od_bar.draw_rect(Rect2(W * i / 10.0 - 1, 0, 2, H), Color(0, 0, 0, 0.45))
	od_bar.draw_rect(Rect2(0, 0, W, H), Color(SPIRIT, 0.9 if _full else 0.6), false, 2)

var _far := false
var _kill := 0.0
var _rl := 1.0
func _draw() -> void:
	var c := size / 2
	draw_arc(c, 9, 0, TAU, 24, Color(_ch, 0.9), 1.6, true)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(c + d * 13, c + d * 20, Color(_ch, 0.9), 1.6, true)
	draw_circle(c, 1.6, _ch)
	if _far:   # V6.2 .far .ch::after: past the tower's reach, shots die in the air
		draw_string(Kit.serif_b if Kit.serif_b else get_theme_default_font(), c + Vector2(-120, 46), "OUT OF RANGE", HORIZONTAL_ALIGNMENT_CENTER, 240, 18, Color("#ff8a7a"))
	if _rl < 0.999:   # the gun is loading: the ring fills
		draw_arc(c, 26, 0, TAU, 48, Color(0, 0, 0, 0.35), 4, true)
		draw_arc(c, 26, -PI / 2, -PI / 2 + TAU * _rl, 48, Color(_ch, 0.9), 3, true)
	Kit.hit_mark(self, c, _hit, _hs, _kill)
	if Possess.scoped() and Possess.zoom > 0.6: KsScope.draw_tag(self, c, Possess.snipe_fov)

func update(dt: float) -> void:
	var P := Nb.node("Possess")
	var t: Variant = P.active if P else null
	var on: bool = t != null and Nb.v("Battle", "active", false) and not (str(Nb.gv(t, "branch", "")) == "A" and not P.remote)
	visible = on
	if not on: return
	_hit = maxf(0.0, _hit - dt); _kill = maxf(0.0, _kill - dt)
	_rl = P.reload()
	var remote: bool = P.remote
	var od_t: float = P.od_t
	var md := float(Meta.overdrive_mul()) * (1.0 + float(Armory.power("odDur")) / 100.0)
	_res = 100.0 if remote else (100.0 * od_t / (8.0 * md) if od_t > 0 else float(P.res))
	var lim: bool = Nb.v("Battle", "swordStart", true) and not Nb.v("Battle", "attract", false) and not remote
	var left := int(Nb.v("Battle", "odLeft", 1)) if lim else 1
	_full = not remote and P.res >= 100 and od_t <= 0 and left > 0
	var ok := "%s:%d:%d:%s" % [remote, left, int(Nb.v("Battle", "wave", 1)), P.get("od_kind")]
	if _k.get("od") != ok:
		_k.od = ok
		od_k.text = "REMOTE" if remote else "OVERDRIVE"
		od_k.add_theme_color_override("font_color", Color("#9fe8c8") if remote else SPIRIT)
		od_box.tooltip_text = "Engineer’s link: normal power, no Overdrive · go there in person for full power" if remote else "%s: linked towers fire where you aim" % OD_NAME.get(str(P.get("od_kind")), "Overdrive")
		Kit.clear(od_c)
		if lim:
			var mx := clampi(floori(maxi(1, int(Nb.v("Battle", "wave", 1))) / 5.0), 1, 5)
			for i in mx:
				var d := ColorRect.new(); d.custom_minimum_size = Vector2(8, 8); d.rotation = PI / 4; d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				d.color = Color("#3fb4ff") if i < left else Color(1, 1, 1, 0.15)
				od_c.add_child(d)
	od_key.modulate.a = 1.0 if _full else 0.35
	od_box.modulate.a = 0.5 if lim and left <= 0 and od_t <= 0 else 1.0
	od_bar.queue_redraw()
	# durability
	var f: float = t.dur / t.dur_max if t.dur_max > 0 else 1.0
	dur_bar.value = f; dur_bar.visible = f < 0.995
	# the upgrade strip
	var can_up: bool = t.can_upgrade()
	var ec: float = t.enhance_cost()
	var uk := "%s:%s:%d" % [can_up, Loot.gold >= ec, ec]
	if _k.get("up") != uk:
		_k.up = uk
		up_l.text = "[center]%s[key]U[/key]     [ico=m_up] Upgrade [b]%s[/b] [key]G[/key][/center]" % ["[color=#ffd27a]▲ Evolve ready[/color] " if can_up else "[color=#bdb19b]▲ Evolve[/color] ", Kit.fmt(ec)]
		up_l.text = Kit.markup(up_l.text, 20)
		up_l.modulate.a = 1.0 if Loot.gold >= ec or can_up else 0.6
	# heat / spin-up
	var spin: bool = bool(t.st.get("spin", false))
	heat_bar.visible = spin
	if spin: heat_bar.value = float(t.spin_up)
	# crosshair tint
	_far = bool(P.get("far"))
	_ch = Color("#ff5a4a") if _far else Color("#ffd27a") if P.weak else Color("#ff9a7a") if P.aim_target != null else Color("#e8fbff")
	queue_redraw()
	_hop_tag(P, t)
	# the castle is being battered
	_warn -= dt
	var near := 0
	for e in Nb.v("Enemies", "list", []):
		if e.alive and Nb.gv(e, "path") != null and float(e.path.L) - float(e.s) < 18.0: near += 1; break
	if float(Nb.v("Battle", "leakFlash", 0.0)) > 0.9: _warn = 1.5
	alert.visible = near > 0 or _warn > 0
	alert.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 8.0)
	# streak
	if P.streak and P.elapsed - P.last_kill_t > 2.2: P.streak = 0; P.streak_mul = 1.0
	var sn: int = maxi(P.streak, Game.feats.live())   # the one he brought along from the field goes on up here
	streak_l.visible = sn >= 3
	if streak_l.visible: streak_l.text = "Streak ×%d" % sn
	clickaim.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused and UI.mode == "none"

func _hop_tag(P: Node, _t: Variant) -> void:
	var txt := ""; var at: Variant = null
	if Captain.cmd != null and not P.remote:   # leading a squad he is on foot: only what he stands next to
		var w: Dictionary = Captain.interact_what()
		if w.kind == "tower":
			txt = "[key]E[/key] Lead this squad" if str(w.t.branch) == "A" else "[key]E[/key] Climb in"
			at = Cam.to_screen(w.t.x, w.t.y + w.t._top() + 1.5, w.t.z)
		elif w.kind == "castle":
			txt = "[key]E[/key] Enter the castle"; at = Cam.to_screen(0, float(Castle.y) + float(Castle.top) + 2, 0)
		_show_hop(txt, at); return
	var tt: Variant = P.aim_tower() if not P.remote else null
	if tt != null:
		txt = "[key]E[/key] Leap here" if P.in_leap(tt) else "[color=#bdb19b]Too far to leap[/color]"
		at = Cam.to_screen(tt.x, tt.y + tt._top() + 1.5, tt.z)
	elif not P.remote and P.aim_castle():
		txt = "[key]E[/key] Enter the castle" if P.castle_in_leap() else "[color=#bdb19b]Castle too far to leap[/color]"
		at = Cam.to_screen(0, float(Castle.y) + float(Castle.top) + 2, 0)
	_show_hop(txt, at)

func _show_hop(txt: String, at: Variant) -> void:
	hop.visible = txt != "" and at != null
	if not hop.visible: return
	if _k.get("hop") != txt: _k.hop = txt; hop.text = Kit.markup("[center]%s[/center]" % txt, 26)
	hop.position = Vector2(clampf(at.x, 260, size.x - 260) - 240, clampf(at.y, 120, size.y * 0.42) - 26)
