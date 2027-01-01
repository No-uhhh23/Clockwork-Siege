extends RefCounted
## The day goes by while a realm is defended: wave 1 in the long light of morning, the realm's own light (data/regions.json) through the middle, gold from
## wave 36 on, and the last boss walks out of a blood-red dusk, the sun standing low behind the gate he comes through. Past the last wave night falls, with the
## moon and the stars, and a new day breaks. The fire realms have no day: there the sky grows redder and the moon turns to blood.
## The sun only moves in the quiet: each break carries it on a little way, so shadows never crawl while he fights.
## World owns one of these for each realm it builds (World.day); everything here is a few uniforms and the sun, set only while the hour changes.

const KsU := preload("res://scripts/combat/ks.gd")
const KsLook := preload("res://scripts/fx/look.gd")
const DAY := 100.0        # hours run as waves do: 1 the first, 50 the last of a realm, 101 = 1 the next morning
## a closed sky: what each colour goes towards, by the realm's base; the sun's share that is left, the sky's
const STORM := {
	"": {"top": "#56677c", "hor": "#8b9aa8", "env_hor": "#8795a4", "sun": "#b4bcc6", "light": "#c3cfdd", "hs": "#a3b4c8", "hg": "#5c6658", "fog": "#8796a4", "lit": "#a9b3c0", "dark": "#4b5766", "mid": "#6c7c8e", "moon": "#8fa0c0"},
	"winter": {"top": "#8496ac", "hor": "#c9d5e0", "env_hor": "#b9c6d4", "sun": "#d4dde6", "light": "#cfdbea", "hs": "#b4c4d8", "hg": "#8e9aa8", "fog": "#c4d0dc", "lit": "#cfd9e4", "dark": "#8a99ad", "mid": "#9fafc2", "moon": "#a9b9d0"},
	"ash": {"top": "#140b0e", "hor": "#4a2018", "env_hor": "#4a2018", "sun": "#8a4430", "light": "#c08070", "hs": "#5a4448", "hg": "#33282a", "fog": "#3a1c18", "lit": "#58403c", "dark": "#171013", "mid": "#2a1618", "moon": "#a85038"}}
const PACE := 1.1         # hours a second, at most
const SUN_LOW := 0.44     # the light never comes in flatter than this (sine of its height): lower, and the field lies in the dark. The sun in the sky does sink

## hour; then how the realm's own light is turned. Each colour: [towards, how far]. el = height of the sun in the sky (sine; 0 = the realm's own), side = where it stands:
## 1 behind the last boss's gate, -1 across the field from it, 0 the realm's own place. i = strength of its light; fill = of the sky's (least = never under this, for the realms with a thin sky)
const HOURS := [
	{"h": 1.0, "top": ["#3f7fd6", 0.4], "hor": ["#ffd6ac", 0.6], "sun": ["#ffd596", 0.7], "light": ["#ffd09a", 0.7], "hs": ["#b4c4ec", 0.5], "hg": ["#7a6444", 0.3], "fog": ["#eccdb2", 0.4], "lit": ["#ffe6cc", 0.7], "dark": ["#9aa6cc", 0.5], "mid": ["#8fc0e4", 0.75], "mid_k": 0.8, "el": 0.26, "side": -1.0, "i": 0.97, "fill": 1.0},
	{"h": 13.0}, {"h": 29.0},
	{"h": 41.0, "top": ["#3a5fae", 0.6], "hor": ["#ec8632", 0.88], "sun": ["#ffb050", 0.85], "light": ["#ffb668", 0.85], "hs": ["#a8a4cc", 0.45], "hg": ["#6e4c2c", 0.4], "fog": ["#e08e50", 0.66], "lit": ["#ffd59c", 0.9], "dark": ["#94809c", 0.6], "mid": ["#d8935f", 0.85], "mid_k": 0.85, "el": 0.28, "side": 0.62, "i": 1.05, "fill": 0.95, "lamps": 0.35},
	{"h": 50.0, "top": ["#15163a", 0.94], "hor": ["#f0561e", 0.94], "sun": ["#ff5a26", 1.0], "light": ["#ff9a68", 0.92], "hs": ["#8c78ac", 0.75], "hg": ["#5c3230", 0.6], "fog": ["#a05446", 0.65], "lit": ["#f46a38", 0.95], "dark": ["#34202e", 0.94], "mid": ["#7c1c1e", 0.94], "mid_k": 0.8, "el": 0.2, "side": 1.0, "i": 1.12, "fill": 1.2, "least": 0.85, "lamps": 1.0},
	{"h": 53.0, "top": ["#101a40", 0.95], "hor": ["#c2683a", 0.92], "sun": ["#ff7a3c", 1.0], "light": ["#d09a8c", 0.95], "hs": ["#6a76b0", 0.85], "hg": ["#3c3242", 0.7], "fog": ["#584a5c", 0.85], "lit": ["#a8684c", 0.95], "dark": ["#1f2038", 0.95], "mid": ["#2c3050", 0.94], "mid_k": 0.85, "el": 0.10, "side": 1.0, "i": 0.8, "fill": 1.1, "least": 0.9, "lamps": 1.0},
	{"h": 57.0, "top": ["#0d1d48", 0.95], "hor": ["#34507f", 0.92], "sun": ["#8fb0ff", 1.0], "light": ["#a6bdff", 1.0], "hs": ["#6484c8", 0.9], "hg": ["#2a3450", 0.7], "fog": ["#22355f", 0.9], "lit": ["#7f95c8", 0.95], "dark": ["#1f2c50", 0.95], "mid": ["#22396c", 0.9], "el": 0.52, "side": -0.8, "i": 0.8, "fill": 1.1, "least": 1.0, "night": 1.0, "lamps": 1.0},
	{"h": 92.0, "as": 57.0},
	{"h": 101.0, "as": 1.0},
]
## the fire realms: a night without a morning
const FIRE := [
	{"h": 1.0}, {"h": 20.0},
	{"h": 41.0, "top": ["#1a0a10", 0.5], "hor": ["#8e2412", 0.6], "sun": ["#ff6a34", 0.6], "light": ["#ff9a6c", 0.45], "hs": ["#5a3438", 0.4], "fog": ["#54190e", 0.5], "lit": ["#a05040", 0.5], "dark": ["#2a1012", 0.5], "mid": ["#5a1a14", 0.6], "moon": ["#ff8a5a", 0.6], "el": 0.0, "side": 0.5, "i": 1.0, "fill": 1.02},
	{"h": 50.0, "top": ["#180408", 0.85], "hor": ["#a8200e", 0.85], "sun": ["#ff4018", 0.9], "light": ["#ff8660", 0.7], "hs": ["#6c3034", 0.6], "fog": ["#6e180c", 0.7], "lit": ["#c0503a", 0.8], "dark": ["#300c10", 0.8], "mid": ["#4e0f0c", 0.85], "moon": ["#ff4a22", 1.0], "el": 0.40, "side": 1.0, "i": 1.05, "fill": 1.05},
	{"h": 57.0}, {"h": 75.0, "as": 50.0}, {"h": 92.0, "as": 50.0},
	{"h": 101.0, "as": 1.0},
]

var W: Node
var hour := -1.0          # what is on the screen now
var _nth := -1             # the battle it belongs to
var _fresh := 0.0         # s it has just begun: the modes set their waves a moment later
var _pace := 0.0
const WET := {"spring": Vector3(0.12, 0.15, 0.19), "winter": Vector3.ZERO, "ash": Vector3(0.46, 0.155, 0.045)}   # the light on wet foes in a storm (ks_mob)
var gloom := 0.0          # bad weather (KsWeather): 0 clear .. 1 a closed grey sky
var spark := 0.0          # lightning, for a few frames
var held := false         # the opening story has the light
var _keys: Array = []     # HOURS as this realm sees them: linear colours, directions, ambient
var _sky: ShaderMaterial
var _env: Environment
var _grey := {}            # STORM for this realm
var _wx := Vector4.ZERO; var _veil := 0.0
var _ridges: Array = []
var _air := Vector2.ZERO
var _hills: GeometryInstance3D   # far_0
static var _zon: Array = []   # [top, horizon, ground below, sun]: their light as harmonics round one axis

func _init(world: Node) -> void:
	W = world; _env = W.env.environment; _sky = _env.sky.sky_material
	for mi: MeshInstance3D in W.root.find_children("ridge_*", "MeshInstance3D", true, false):
		if mi.material_override is ShaderMaterial and not mi.material_override in _ridges: _ridges.append(mi.material_override)
	for c: String in STORM[""]: _grey[c] = KsU.lin(STORM[W.region.base if STORM.has(W.region.base) else ""][c])
	_wx = _sky.get_shader_parameter("weather"); _veil = _sky.get_shader_parameter("veil")
	_hills = W.root.get_node_or_null("far_0"); CastleView.lamps = 0.0
	_air = Vector2(W.region.fog.near, W.region.fog.far)
	var own := _own(); var rows: Array = FIRE if W.region.base == "ash" else HOURS
	for r: Dictionary in rows:
		var k := own.duplicate()
		var q: Dictionary = r if not r.has("as") else rows.filter(func(x): return x.h == r.as)[0]
		for c in ["top", "hor", "sun", "light", "hs", "hg", "fog", "lit", "dark", "mid", "moon"]:
			if q.has(c): k[c] = (own[c] as Vector3).lerp(KsU.lin(q[c][0]), q[c][1])
		k.env_hor = (own.env_hor as Vector3).lerp(KsU.lin(q.hor[0]), q.hor[1] * 0.85) if q.has("hor") else own.env_hor
		k.i = own.i * q.get("i", 1.0); k.fill = maxf(q.get("fill", 1.0), q.get("least", 0.0) / float(W.region.light.hemiI)); k.night = maxf(own.night, q.get("night", 0.0)); k.h = r.h; k.mid_k = q.get("mid_k", own.mid_k); k.lamps = q.get("lamps", 0.0)
		if q.has("side"): k.merge(_where(own, q.side, q.el), true)
		k.sh = _light(k)
		for i in 9: k.sh[i] = k.sh[i] - own.sh[i]
		k.own_el = own.el; _keys.append(k)

## the realm as regions.json has it
func _own() -> Dictionary:
	var r: Dictionary = W.region; var L: Dictionary = r.light
	var d := Vector3(r.sky.sunDir[0], r.sky.sunDir[1], r.sky.sunDir[2]).normalized()
	var o := {"top": KsU.lin(r.sky.zenith), "hor": KsU.lin(r.fog.color), "env_hor": KsU.lin(r.sky.horizon), "sun": KsU.lin(r.sky.sun), "light": KsU.lin(L.sun), "hs": KsU.lin(L.hemiSky), "hg": KsU.lin(L.hemiGround),
		"fog": KsU.lin(r.fog.color), "lit": _sky.get_shader_parameter("cloud_lit"), "dark": _sky.get_shader_parameter("cloud_dark"), "mid": _sky.get_shader_parameter("c_mid"),
		"moon": _sky.get_shader_parameter("c_moon") if _sky.get_shader_parameter("c_moon") != null else Vector3(0.75, 0.82, 1.0),
		"i": float(L.sunI), "fill": 1.0, "night": float(_sky.get_shader_parameter("night")), "az": atan2(d.z, d.x), "el": d.y, "h": 0.0, "mid_k": float(_sky.get_shader_parameter("mid_k"))}
	o.sh = _light(o)
	return o

## side 1 = behind the gate the last boss comes through, -1 = across the field, between: on the way there from the realm's own place
func _where(own: Dictionary, side: float, el: float) -> Dictionary:
	var g: float = W.map.gates[Waves.boss_gate(W.map_index, int(W.map.get("waves", 50)))].a
	var to := g if side > 0.0 else g + PI
	return {"az": own.az + angle_difference(own.az, to) * absf(side), "el": el if el > 0.0 else own.el}

static func _dir(az: float, el: float) -> Vector3:
	var c := sqrt(maxf(0.0, 1.0 - el * el)); return Vector3(cos(az) * c, el, sin(az) * c)

## the sky's light on a surface, as KsLook.ambient sums it up, here in closed form: every part of that sky is round about one axis
func _light(k: Dictionary) -> Array:
	if _zon.is_empty(): _zon = _zones()
	var up := KsLook._sh9(Vector3.UP); var at := KsLook._sh9(_dir(k.az, k.el)); var out := []
	const LV := [0, 1, 1, 1, 2, 2, 2, 2, 2]; const A := [1.0, 2.0 / 3.0, 0.25]
	for i in 9:
		var l: int = LV[i]
		out.append((k.top * _zon[0][l] * up[i] + k.env_hor * _zon[1][l] * up[i] + KsU.lin(W.region.sky.get("ground", "#5d7a52")) * _zon[2][l] * up[i] + k.sun * _zon[3][l] * at[i]) * A[l])
	return out

static func _zones() -> Array:
	var z := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]; const N := 400
	for j in N:
		var t := -1.0 + (j + 0.5) * 2.0 / N; var P := [1.0, t, 1.5 * t * t - 0.5]; var se := maxf(t, 0.0)
		var a := pow(t, 0.6) if t > 0.0 else 0.0; var b := pow(-t, 0.4) if t < 0.0 else 0.0
		var f := [a, 1.0 - a - b, b, pow(se, 64.0) * 6.0 + pow(se, 6.0) * 0.6]
		for q in 4: for l in 3: z[q][l] += f[q] * P[l] * TAU * 2.0 / N
	return z

## the hour a wave is fought in (0 = before the first)
func of_wave(w: int, total: int) -> float:
	w = maxi(1, w); total = maxi(2, total)
	if w <= total: return 1.0 + 49.0 * (w - 1) / (total - 1)
	return 56.0 + (w - total)   # (night has fallen since the last of them: step)

## every frame: on towards the hour of the wave that is fought, or comes next. At once only where a battle begins (or is joined far along); a Trial's waves lie ten
## hours apart, and the break between them is eight seconds: so much faster goes the sun there
func step(dt: float, B: Node) -> void:
	if held or B == null or not B.active or B.attract: return
	if B.nth != _nth: _nth = B.nth; _fresh = 1.0
	if B.state == "defeat": return   # (a lost day stays as it is)
	var to: float = of_wave(B.wave + (1 if B.state == "prep" or B.state == "between" else 0), B.day_waves()) if B.state != "victory" else 57.0
	var far := absf(to - hour)
	if hour < 0.0 or _fresh > 0.0 or far > 12.5: _fresh -= dt; _pace = 0.0; show(to); return
	if is_equal_approx(hour, to): _pace = 0.0; return
	_pace = maxf(_pace, clampf(far / 4.5, PACE, 2.4)) if B.state != "victory" else PACE   # (the last light is still there when the people run out to him: KsTriumph)
	show(move_toward(hour, to, minf(dt, 0.05) * minf(_pace, 0.12 + far * 0.9)))

func again() -> void:
	held = false
	if hour > 0.0: show(hour)

func show(h: float) -> void:
	hour = h; var t := h if h <= 101.0 else 1.0 + fmod(h - 1.0, DAY)
	var n := 1
	while n < _keys.size() - 1 and t > _keys[n].h: n += 1
	var a: Dictionary = _keys[n - 1]; var b: Dictionary = _keys[n]; var k := smoothstep(0.0, 1.0, clampf((t - a.h) / (b.h - a.h), 0.0, 1.0))
	var nk: float = lerpf(a.night, b.night, k) if W.region.base != "ash" else 0.0
	var V := func(c: String) -> Vector3:
		var v := (a[c] as Vector3).lerp(b[c], k)
		if gloom > 0.0 and _grey.has(c): v = v.lerp((_grey[c] as Vector3) * lerpf(1.0, 0.16, nk), gloom * 0.92)   # (a storm by night is dark)
		return v + (Vector3(0.5, 0.56, 0.7) * spark if spark > 0.0 and c in ["lit", "dark", "mid"] else Vector3.ZERO)
	# between sun and moon: one goes down dimming, the other comes up in its own place
	var turn: bool = a.night != b.night; var dim := lerpf(0.15, 1.0, smoothstep(0.0, 0.5, absf(k - 0.5))) if turn else 1.0
	var az: float = (a.az if k < 0.5 else b.az) if turn else a.az + angle_difference(a.az, b.az) * k
	var el: float = lerpf(a.el, 0.04, minf(1.0, k * 2.0)) if turn and k < 0.5 else lerpf(0.04, b.el, k * 2.0 - 1.0) if turn else lerpf(a.el, b.el, k)
	var night: float = lerpf(a.night, b.night, k); var dir := _dir(az, el)
	_sky.set_shader_parameter("c_top", V.call("top")); _sky.set_shader_parameter("c_hor", V.call("hor")); _sky.set_shader_parameter("c_env_hor", V.call("env_hor")); _sky.set_shader_parameter("c_mid", V.call("mid"))
	_sky.set_shader_parameter("c_sun", V.call("sun") * dim * (1.0 if W.region.base == "ash" else lerpf(1.0, 0.3, night))); _sky.set_shader_parameter("sun_dir", dir); _sky.set_shader_parameter("c_moon", V.call("moon"))
	_sky.set_shader_parameter("mid_k", lerpf(a.mid_k, b.mid_k, k)); _sky.set_shader_parameter("night", night); _sky.set_shader_parameter("ember", 1.0 if W.region.base == "ash" else 0.0)
	_sky.set_shader_parameter("cloud_lit", V.call("lit")); _sky.set_shader_parameter("cloud_dark", V.call("dark"))
	_sky.set_shader_parameter("weather", Vector4(_wx.x, lerpf(_wx.y, 0.05, gloom), _wx.z, _wx.w)); _sky.set_shader_parameter("closed", minf(1.0, gloom * (1.8 if W.region.base == "ash" else 1.0))); _sky.set_shader_parameter("murk", gloom * 0.95 if W.region.base == "winter" else 0.0); _sky.set_shader_parameter("veil", lerpf(_veil, 1.0, gloom))
	var fog: Vector3 = V.call("fog"); _env.fog_light_color = _srgb(fog); var snow: bool = W.region.base == "winter"
	var near: float = _air.x * (1.0 - gloom * (0.97 if snow else 0.6)); var far: float = _air.y * (1.0 - gloom * (0.92 if snow else 0.62)); W.air(fog, near, far, lerpf(0.62, 0.86, gloom)); _env.fog_depth_begin = near; _env.fog_depth_end = far
	var light: Vector3 = V.call("light"); var i: float = lerpf(a.i, b.i, k) * dim * (1.0 - 0.5 * gloom) * (1.0 + spark * 0.9)
	var low := maxf(el, minf(SUN_LOW, _keys[0].own_el))
	W.sun.light_color = _srgb(light); W.sun.light_energy = i; W.sun.look_at_from_position(_dir(az, low) * 160.0, Vector3.ZERO)
	# a low sun throws the shadows of the first hills (a point every 4 m) on their own far slopes in big jagged steps: they shade by their slope alone then
	if _hills: _hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if low > _keys[0].own_el - 0.02 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	CastleView.lamps = lerpf(a.lamps, b.lamps, k); W.flora_mat.set_shader_parameter("dusk", CastleView.lamps); CastleView.lamp(W.region.base)
	for m in W.get_tree().get_nodes_in_group(&"hearth_smoke"): m.material_override.set_shader_parameter(&"day", light.lerp(Vector3.ONE, 0.4) * clampf(i / float(W.region.light.sunI), 0.25, 1.0))
	for r: ShaderMaterial in _ridges: r.set_shader_parameter("haze", fog.lerp(V.call("hor"), 0.3)); r.set_shader_parameter("storm", gloom * (0.8 if snow else 0.4)); r.set_shader_parameter("sun_dir", dir); r.set_shader_parameter("sun_col", light * i / float(W.region.light.sunI) * (0.45 if W.region.base == "ash" else 1.0))
	var dull: float = gloom * (0.06 if W.region.base in ["ash", "winter"] else 0.18)   # how much darker the shade gets
	var fill := lerpf(a.fill, b.fill, k); var hk: float = float(W.region.light.hemiI) * fill; var own: Vector3 = KsLook.DARK_FILL if W.region.base == "ash" else Vector3.ZERO
	for q in 9: RenderingServer.global_shader_parameter_set("ks_sh%d" % q, (KsLook.sh_realm[q] + (a.sh[q] as Vector3).lerp(b.sh[q], k)) * (1.0 - dull + 0.35 * spark))
	var hs: Vector3 = V.call("hs") * hk * (1.0 - dull + 0.3 * spark); var hg: Vector3 = V.call("hg") * hk * (1.0 - dull)
	RenderingServer.global_shader_parameter_set("ks_hemi_sky", hs + own); RenderingServer.global_shader_parameter_set("ks_hemi_gnd", hg + own * 0.7)
	RenderingServer.global_shader_parameter_set("ks_storm", WET.get(W.region.base, WET.spring) * gloom * (1.0 + spark))
	_env.ambient_light_color = _srgb(hg.lerp(hs, 0.75))

static func _srgb(c: Vector3) -> Color: return Color(c.x, c.y, c.z).linear_to_srgb()
