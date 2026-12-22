extends VBoxContainer
## V6.2 Vitals (batch 31/37b/50): bottom-left on the field. The captain's hearts (rubies; one lost each time he falls), then
## bars for You (or the Automaton when he pilots), the Tower you are in, and the Castle. A bar's white "ghost" trails the
## real value; a hit shakes its row; damage to you or the castle pulses a red/orange vignette (off with reduceFlash).
## Reads Captain (hp, hp_max, mode, down_t, pilot), Possess.active (dur, dur_max, branch), Battle (gate, gate_max, hearts).

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const ROWS := [["you", "You", ["#1f8a4c", "#4fe08a"]], ["twr", "Tower", ["#1d5fa8", "#47a8ff"]], ["cas", "Castle", ["#a3260f", "#ff6a2a"]]]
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

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts = HBoxContainer.new(); hearts.add_theme_constant_override("separation", 6)
	add_child(hearts)
	for r in ROWS:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Kit._box(Color(0.04, 0.03, 0.02, 0.72), Color(1, 1, 1, 0.14), 1, 12, Vector4(8, 6, 12, 6)))
		var h := Kit.hbox(10)
		var l := Kit.label(r[1].to_upper(), 13, Color("#fff1d6")); l.custom_minimum_size.x = 64
		var bar := Control.new(); bar.custom_minimum_size = Vector2(220, 20)
		bar.set_meta("k", r[0]); bar.draw.connect(_draw_bar.bind(bar))
		var n := Kit.label("", 15, Color.WHITE, Kit.serif_b); n.custom_minimum_size.x = 86; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l); h.add_child(bar); h.add_child(n)
		p.add_child(h); p.visible = false
		add_child(p)
		rows[r[0]] = {"p": p, "l": l, "bar": bar, "n": n, "f": 1.0, "ghost": 1.0, "hold": 0.0, "hit": 0.0, "low": false, "cols": r[2]}
	_off = Bus.on("heartRegained", func(_a = null, _b = null, _c = null): _gain_t = _t; _hn = -1)

var _off := Callable()
func _exit_tree() -> void: if _off.is_valid(): _off.call()

## the full-screen vignette lives on the HUD root (behind everything else there)
func make_flash(host: Control) -> void:
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform vec4 col : source_color; uniform float inner = 0.45; void fragment(){ vec2 d = (UV - 0.5) * 2.0; float r = length(d) / 1.414; COLOR = vec4(col.rgb, col.a * smoothstep(inner, 1.0, r)); }"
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
	if p != null and f < p.f - 0.004: hurt(k, p.f - f)
	if p == null or f > R.ghost: R.ghost = f
	R.hold = 0.25
	R.f = f
	prev[k] = {"key": key, "f": f}

func hurt(k: String, amt: float) -> void:
	rows[k].hit = 0.38
	if k == "twr": Nb.do("Sfx", "play", ["towerHurt", {"possessed": true, "amt": amt}])
	if k == "cas" and Nb.v("Hud", "field", false): pulse("cas")
	if k == "you": pulse("you")

func pulse(kind: String) -> void:
	if Save.settings().get("reduceFlash", false) or flash == null: return
	_flash_mat.set_shader_parameter("col", Color(0.86, 0.08, 0.04, 0.6) if kind == "you" else Color(1, 0.43, 0.08, 0.5))
	_flash_mat.set_shader_parameter("inner", 0.45 if kind == "you" else 0.55)
	flash.modulate.a = 1.0; _ft = 0.09

func heart_lost() -> void:
	_lost_t = _t; _hn = -1
	Nb.do("Sfx", "play", ["capHurt", {"possessed": true}])

func _draw_hearts(n: int, total: int) -> void:
	if _hn == n: return
	_hn = n
	Kit.clear(hearts)
	for i in total:
		var c := Control.new(); c.custom_minimum_size = Vector2(30, 28)
		var on := i < n
		var lost := i == n and _t - _lost_t < 1.5
		c.draw.connect(func():
			var P := PackedVector2Array()
			for j in 33:
				var a := TAU * j / 32.0
				# a heart curve, 30x28 box
				var x := 16.0 * pow(sin(a), 3); var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
				P.append(Vector2(15 + x * 0.88, 13 + y * 0.88))
			if on:
				c.draw_colored_polygon(P, Color("#e3183a"))
				c.draw_polyline(P, Color("#ffd27a"), 2.2, true)
				c.draw_circle(Vector2(10, 9), 3.2, Color(1, 0.7, 0.75, 0.6))
			else:
				c.draw_colored_polygon(P, Color(0.09, 0.05, 0.05, 0.6))
				c.draw_polyline(P, Color(1, 0.88, 0.7, 0.32 if not lost else 0.9), 1.8, true))
		c.tooltip_text = "%d of %d hearts: the captain loses one each time he falls. With none left the map starts over." % [n, total]
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		hearts.add_child(c)

func _draw_bar(bar: Control) -> void:
	var R: Dictionary = rows[bar.get_meta("k")]
	var W := bar.size.x; var H := bar.size.y
	bar.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.65))
	bar.draw_rect(Rect2(0, 0, W * R.ghost, H), Color(1, 0.96, 0.88, 0.85))
	var c0 := Color(R.cols[0]); var c1 := Color(R.cols[1])
	if R.low:
		var k := 0.5 + 0.5 * sin(_t * 9.0)
		c0 = Color("#7a0d0a"); c1 = Color("#ff2a1f").lerp(Color("#ff8a6a"), k * 0.4)
	var w: float = W * R.f
	var steps := 12
	for i in steps:
		var x0 := w * i / steps; var x1 := w * (i + 1) / steps
		bar.draw_rect(Rect2(x0, 0, x1 - x0 + 0.5, H), c0.lerp(c1, float(i) / steps))
	bar.draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 0.18), false, 1)

static func hp_txt(v: float, mx: float) -> String:
	var M := maxi(1, roundi(mx))
	var c := roundi(minf(v, mx))
	if v < mx - 1e-6 and c >= M: c = M - 1
	if v > 0 and c < 1: c = 1
	return "%d / %d" % [c, M]

func update(dt: float) -> void:
	_t += dt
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
	if C:
		var P: Variant = Nb.gv(C, "pilot", null)
		var yr: Dictionary = rows.you
		var auto := P != null and P is Object
		yr.l.text = "AUTOMATON" if auto else "YOU"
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
	var g := float(Nb.v("Battle", "gate", 0.0)); var gm := float(Nb.v("Battle", "gateMax", 1.0))
	set_row("cas", true, g, gm, hp_txt(g, gm))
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
		R.bar.queue_redraw()
