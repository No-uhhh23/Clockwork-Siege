extends VBoxContainer
## V6.2 Vitals (batch 31/37b/50): bottom-left on the field. The captain's hearts (rubies; one lost each time he falls), then
## bars for You (or the Automaton when he pilots), the Tower you are in, and the Castle. A bar's white "ghost" trails the
## real value; a hit shakes its row; damage to you or the castle pulses a red/orange vignette (off with reduceFlash).
## Reads Captain (hp, hp_max, mode, down_t, pilot), Possess.active (dur, dur_max, branch), Battle (gate, gate_max, hearts).

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

var HEART_ON: Texture2D = load("res://assets/ui/hud/heart_on.svg")
var HEART_OFF: Texture2D = load("res://assets/ui/hud/heart_off.svg")
const ROWS := [["you", "You", "#46c06c"], ["ally", "Ally", "#4fb8a0"], ["twr", "Tower", "#3f97ea"], ["cas", "Castle", "#4fc48a"]]   # (the castle's row is never shown: its bar is in the strip at the top. A hit on it still pulses the edge of the view)
var rows := {}
var prev := {}
var hearts: HBoxContainer
var flash: ColorRect
var _hn := -1
var _lost_t := -9.0
var _gain_t := -9.0
var _ft := 0.0
var _t := 0.0
var _flash_mat: ShaderMaterial
var loss := {}   # share of each life lost in about the last half second

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts = HBoxContainer.new(); hearts.add_theme_constant_override("separation", 6)
	add_child(hearts)
	for r in ROWS:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Kit._box(Color(0.04, 0.03, 0.02, 0.72), Color(1, 1, 1, 0.14), 1, 12, Vector4(8, 6, 12, 6)))
		var h := Kit.hbox(10)
		var l := Kit.label(r[1], 18, Color("#fff1d6"), Kit.serif_b); l.custom_minimum_size.x = 62
		var bar := Control.new(); bar.custom_minimum_size = Vector2(250, 26)
		bar.set_meta("k", r[0]); bar.draw.connect(_draw_bar.bind(bar))
		var n := Kit.label("", 18, Color.WHITE, Kit.serif_b); n.custom_minimum_size.x = 100; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l); h.add_child(bar); h.add_child(n)
		p.add_child(h); p.visible = false
		add_child(p)
		rows[r[0]] = {"p": p, "l": l, "bar": bar, "n": n, "f": 1.0, "ghost": 1.0, "hold": 0.0, "hit": 0.0, "low": false, "col": r[2]}
	_off = Bus.on("heartRegained", func(_a = null, _b = null, _c = null): _gain_t = _t; _hn = -1)

var _off := Callable()
func _exit_tree() -> void: if _off.is_valid(): _off.call()

## the full-screen vignette lives on the HUD root (behind everything else there)
func make_flash(host: Control) -> void:
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform vec4 col : source_color; uniform float inner = 0.45; void fragment(){ vec2 d = (UV - 0.5) * 2.0; float r = length(d) / 1.414; COLOR = vec4(col.rgb, COLOR.a * col.a * smoothstep(inner, 1.0, r)); }   // (COLOR.a: how strong the blow was; left out, every blow showed whole)"
	_flash_mat.shader = sh
	flash.material = _flash_mat
	flash.modulate.a = 0.0
	host.add_child(flash); host.move_child(flash, 0)

func set_row(k: String, show: bool, v: float, mx: float, label: String) -> void:
	var R: Dictionary = rows[k]
	R.p.visible = show
	if not show: prev[k] = null; return
	var f := clampf(v / mx, 0.0, 1.0) if mx > 0 else 0.0
	var key := str(roundi(f * 1000)) + label
	var p: Variant = prev.get(k)
	if p != null and p.key == key: return
	R.n.text = label
	R.low = f < 0.3
	if p != null and f < p.f: loss[k] = float(loss.get(k, 0.0)) + p.f - f
	if p != null and f < p.f - 0.004: hurt(k, p.f - f)
	if p == null or f > R.ghost: R.ghost = f
	R.hold = 0.25
	R.f = f
	prev[k] = {"key": key, "f": f}

func hurt(k: String, amt: float) -> void:
	rows[k].hit = 0.38
	if k == "twr": Nb.do("Sfx", "play", ["towerHurt", {"possessed": true, "amt": amt}])
	if k == "cas" and Nb.v("Hud", "field", false): pulse("cas", force(loss.get(k, amt), is_low(k)))
	if k == "you": pulse("you", force(loss.get(k, amt), is_low(k)))

func is_low(k: String) -> bool: return bool(rows[k].low)
## how strong the edge glows for the share of the life lost in the last moments: a scratch a fifth, a tenth of his life the whole of it
static func force(amt: float, low: bool) -> float: return maxf(0.7 if low else 0.0, clampf(0.17 + amt * 8.3, 0.2, 1.0))

func pulse(kind: String, k := 1.0) -> void:
	if Save.settings().get("reduceFlash", false) or flash == null or k < flash.modulate.a: return   # (a stronger one is still fading)
	_flash_mat.set_shader_parameter("col", Color(0.86, 0.08, 0.04, 0.6) if kind == "you" else Color(1, 0.43, 0.08, 0.5))
	_flash_mat.set_shader_parameter("inner", 0.45 if kind == "you" else 0.55)
	flash.modulate.a = k; _ft = 0.09

func heart_lost() -> void:
	_lost_t = _t; _hn = -1
	Nb.do("Sfx", "play", ["capHurt", {"possessed": true}])

func _draw_hearts(n: int, total: int) -> void:
	if _hn == n: return
	_hn = n
	Kit.clear(hearts)
	for i in total:
		var c := TextureRect.new(); c.custom_minimum_size = Vector2(38, 38); c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.texture = HEART_ON if i < n else HEART_OFF
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		c.tooltip_text = "%d of %d hearts: the captain loses one each time he falls. With none left %s." % [n, total, Nb.do("Battle", "last_heart_words", [], "the map starts over")]
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.pivot_offset = Vector2(19, 19)
		hearts.add_child(c)
		if i == n and _t - _lost_t < 1.5:   # the one just lost goes out with a flash
			c.modulate = Color(4, 2.4, 2.0); c.scale = Vector2(1.5, 1.5)
			var tw := c.create_tween().set_parallel(); tw.tween_property(c, "modulate", Color.WHITE, 0.8); tw.tween_property(c, "scale", Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		elif i == n - 1 and _t - _gain_t < 0.5 and _gain_t > 0.0:
			c.scale = Vector2(0.3, 0.3); c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _draw_bar(bar: Control) -> void:
	var R: Dictionary = rows[bar.get_meta("k")]
	var col: Color = Kit.BAD.lerp(Color("#ff9a7a"), 0.5 + 0.5 * sin(_t * 9.0)) if R.low else Color(R.col)
	Kit.Paint.bar(bar, Rect2(4, 5, bar.size.x - 8, bar.size.y - 10), R.f, R.ghost, col)

static func hp_txt(v: float, mx: float) -> String:
	var M := maxi(1, roundi(mx))
	var c := roundi(minf(v, mx))
	if v < mx - 1e-6 and c >= M: c = M - 1
	if v > 0 and c < 1: c = 1
	return "%d / %d" % [c, M]

func update(dt: float) -> void:
	_t += dt
	for k in loss: loss[k] *= exp(-dt / 0.5)
	if flash:
		_ft -= dt
		if _ft <= 0.0: flash.modulate.a = maxf(0.0, flash.modulate.a - dt / 0.6)
	var on: bool = Nb.v("Battle", "active", false) and Nb.v("Hud", "field", false) and not Nb.v("Battle", "attract", false)
	visible = on
	if not on: return
	var C := Nb.node("Captain")
	var t: Variant = Nb.v("Possess", "active")
	var in_tower: bool = t != null and t is Object and str(Nb.gv(t, "branch", "")) != "A"
	var total := int(Nb.v("Battle", "capHearts", 3))
	var hn := int(Nb.v("Battle", "hearts", total))
	if _hn >= 0 and hn < _hn: heart_lost()
	_draw_hearts(hn, total)
	hearts.visible = KsNet.rival == null or KsNet.rival is KsBossRun or KsNet.rival is KsTrial   # (no hearts to lose in Rival Castles)
	if C:
		var P: Variant = Nb.gv(C, "pilot", null)
		var yr: Dictionary = rows.you
		var auto := P != null and P is Object
		yr.l.text = "Automaton" if auto else "You"
		if auto:
			var ph := float(Nb.gv(P, "hp", 0.0)); var pm := float(Nb.gv(P, "hpMax", 1.0))
			set_row("you", not in_tower, ph, pm, hp_txt(ph, pm))
		else:
			var hp := float(Nb.gv(C, "hp", 0.0)); var hm := float(Nb.gv(C, "hpMax", 1.0))
			var down := str(Nb.gv(C, "mode", "")) == "down"
			set_row("you", not in_tower, 0.0 if down else hp, hm, "Up in %ds" % ceili(float(Nb.gv(C, "downT", 0.0))) if down else hp_txt(hp, hm))
	if in_tower:
		var dm := float(Nb.gv(t, "durMax", 0.0))
		set_row("twr", true, float(Nb.gv(t, "dur", 1.0)) if dm > 0 else 1.0, dm if dm > 0 else 1.0, hp_txt(float(Nb.gv(t, "dur", 0.0)), dm) if dm > 0 else "—")
	else: set_row("twr", false, 0, 1, "")
	if KsNet.co and KsNet.co.live:
		var m: KsMate = KsNet.co.mate
		set_row("ally", true, m.hp, 1.0, "in a tower" if m.post is Tower else "in the keep" if m.post != null else "fallen" if m.hp <= 0.0 else "%d%%" % ceili(m.hp * 100.0))
	else: set_row("ally", false, 0, 1, "")
	var g := float(Nb.v("Battle", "gate", 0.0)); var gm := float(Nb.v("Battle", "gateMax", 1.0))
	set_row("cas", true, g, gm, hp_txt(g, gm)); rows.cas.p.visible = false
	for k in rows:
		var R: Dictionary = rows[k]
		if not R.p.visible: continue
		R.hold -= dt
		if R.hold <= 0.0 and R.ghost > R.f: R.ghost = maxf(R.f, R.ghost - dt * 1.6)
		if R.hit > 0.0:
			R.hit -= dt
			R.p.position.x = sin(R.hit * 60.0) * 4.0 * (R.hit / 0.38)
		var sb: StyleBoxFlat = R.p.get_theme_stylebox("panel")
		sb.border_color = Color(1, 0.24, 0.16, 0.7) if R.low else Color(1, 1, 1, 0.14)
		var look := [R.f, R.ghost, R.low]
		if R.low or R.get("look") != look: R.look = look; R.bar.queue_redraw()
