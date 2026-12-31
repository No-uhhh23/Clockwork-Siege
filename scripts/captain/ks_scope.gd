class_name KsScope
## The mouse wheel zooms every sniper rifle while he aims down it: his own long gun, sniper and .50, the automaton's long rifle, the sniper towers and
## his rifle on the keep. Each keeps the zoom he left it at (until the game closes) and starts at its own usual one.
## Who aims asks fov(key, base, lim, dt) every drawn frame and passes wheel notches to turn(). Zoom is counted in "x" of a 75 degree view.

const STEP := 1.25        # one notch
## the furthest out and in, x
const SCOPE := Vector2(2.5, 16.0)    # through his own scope (further out his hand would come into the lens)
const TOWER := Vector2(1.5, 16.0)
const SIGHTS := Vector2(1.5, 6.0)    # over plain sights, where the barrel stays in the picture
const REF := 0.76733      # tan(75 / 2 degrees)

static var _want := {}    # key -> x chosen with the wheel
static var _now := {}     # key -> x shown, easing there
static var turned := 0    # notches so far: the wheel's picture goes away once he knows

static func x_of(fov_: float) -> float: return REF / tan(deg_to_rad(fov_) * 0.5)
static func fov_of(x: float) -> float: return rad_to_deg(2.0 * atan(REF / x))

static func limits(ST: Dictionary) -> Vector2: return SCOPE if ST.get("scope", false) else SIGHTS

## notches of a wheel event, + = in; 0 for anything else (a fine wheel sends parts of a notch)
static func notches(ev: InputEvent) -> float:
	if not (ev is InputEventMouseButton) or not ev.pressed: return 0.0
	var n: float = ev.factor if ev.factor > 0.0 else 1.0
	return n if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -n if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0

static func turn(key: String, n: float, base: float, lim: Vector2) -> void:
	var a: float = _want.get(key, x_of(base))
	var b := clampf(a * pow(STEP, n), lim.x, lim.y)
	turned += 1
	if is_equal_approx(a, b): return
	_want[key] = b
	KsU.sfx("ui")

static func fov(key: String, base: float, lim: Vector2, real_dt: float) -> float:
	if not _want.has(key): return base   # (never touched: exactly the rifle's own zoom)
	var w: float = clampf(_want[key], lim.x, lim.y)
	var x: float = _now.get(key, x_of(base))
	x = w if absf(x / w - 1.0) < 0.002 else x * pow(w / x, 1.0 - exp(-16.0 * real_dt))
	_now[key] = x
	return fov_of(x)

## the least a turn of the mouse (or a kick) is slowed to: `usual` down to a 10 degree view, less beyond, so deep zoom stays steady
static func slow(usual: float, fov_: float) -> float: return minf(usual, usual * fov_ / 10.0)

## "8.0x" with the wheel beside it, left of the crosshair, clear of the foe and of every button
static func draw_tag(ci: Control, c: Vector2, fov_: float) -> void:
	var f: Font = Kit.serif_b
	if f == null: return
	var s := "%.1f×" % x_of(fov_)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var t: Texture2D = Kit.key_tex("wheel") if turned < 6 else null
	var h := 44.0; var tw := h * t.get_width() / float(t.get_height()) + 10.0 if t else 0.0
	var r := Rect2(c + Vector2(-ci.size.y * 0.25 - (w + tw + 24.0) * 0.5, ci.size.y * 0.03), Vector2(w + tw + 24.0, 50.0))
	if _pill == null: _pill = Kit._box(Color(0.055, 0.04, 0.03, 0.62), Color(Kit.GOLD, 0.3), 1, 14, Vector4())
	ci.draw_style_box(_pill, r)
	if t: ci.draw_texture_rect(t, Rect2(r.position + Vector2(12.0, 3.0), Vector2(tw - 10.0, h)), false)
	ci.draw_string(f, r.position + Vector2(12.0 + tw, 35.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#fff3da"))
static var _pill: StyleBox
