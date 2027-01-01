class_name KsLook
extends Node
## The render look of V6.2's section 04 RENDER (game.js 5991-6300): its composite pass, ported onto Godot's own pipeline.
##   * Tone + grade: V6.2 renders linear HDR and its composite does exposure -> ACES (Narkowicz fit) -> saturation -> vibrance ->
##     split tone (cool shade, warm light) -> contrast -> tint + lift -> sRGB. Godot's tonemappers differ (Filmic/ACES are darker,
##     Godot's ACES is the Hill fit), so the Environment runs the LINEAR tonemapper at exposure 1/HDR_RANGE and the whole V6.2 curve
##     is baked into the colour-correction 3D LUT (one per realm grade, 65^3, built when a map is built). Same numbers, no extra pass.
##   * Bloom: off on every tier, as in V6.2 since batch 47 (Noah: "I dont really like this kind of glow anywhere").
##   * Ink silhouettes (medium and up): V6.2's second difference of reciprocal depth, as a full-screen quad that multiplies the
##     scene with a warm brush-brown line before the effects draw (shaders/fx/ink.gdshader).
##   * Screen overlays (shaders/fx/screen.gdshader): vignette, possession spirit edge, overdrive, hurt flash, white flash, fade, grain.
##     Systems drive them like V6.2's R.uni: FX.look.possess / over / hurt / flash / fade (0..1), FX.look.desat.
## World._build_env calls KsLook.env(e, region) and FX.look.attach(world_root) once a map's environment exists.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const HDR_RANGE := 12.0
const LUT_N := 65
const DARK_FILL := Vector3(0.55, 0.55, 0.7)   # linear light added to the ambient of the ash realms
const INK_SH := preload("res://shaders/fx/ink.gdshader")
const SCREEN_SH := preload("res://shaders/fx/screen.gdshader")

var possess := 0.0
var over := 0.0
var hurt := 0.0
var flash := 0.0
var fade := 0.0
var aberr := 0.0
var desat := 0.0
var vignette := 0.32
var grain := 0.025
var ink_on := true

var _ink: MeshInstance3D
var _ink_mat: ShaderMaterial
var _layer: CanvasLayer
var _scr: ColorRect
var _env: Environment
var _sat0 := 1.0
static var _luts := {}
static var sh_realm: Array = []   # ks_sh0..8 as the realm last built has them (World.day goes from there)

## the realm's grade on an Environment (V6.2 R.uni from World.applyGrade, game.js 8348)
static func env(e: Environment, region: Dictionary) -> void:
	var gr: Dictionary = region.get("grade", {})
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0 / range_()
	e.glow_enabled = false
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = 1.0
	e.adjustment_saturation = 1.0
	e.adjustment_color_correction = lut(gr)

## V6.2's ambient on every MAT surface: its hemisphere light (legacy units: mix(ground, sky, n.y * 0.5 + 0.5) * I) plus its studio
## env map's diffuse term (R.buildEnv's sphere, read at roughness 1: the mean radiance around the normal). Godot's own sky ambient
## (a GGX-filtered radiance lobe) came out ~0.3x of that and the env's horizon is sky.horizon, not the fog colour, so the lit
## shaders write IRRADIANCE from these globals instead (ks_cel.gdshaderinc ks_ambient): hemi colours + the env as L2 spherical
## harmonics, pre-convolved with the cosine lobe and divided by PI. ks_amb_on = 1 once a map is built (else Godot's ambient).
static func ambient(region: Dictionary) -> void:
	var sky: Dictionary = region.sky; var L: Dictionary = region.light
	var top := KsU.lin(sky.zenith); var hor := KsU.lin(sky.horizon); var bot := KsU.lin(sky.get("ground", "#5d7a52"))
	var sun := KsU.lin(sky.sun); var sd := Vector3(sky.sunDir[0], sky.sunDir[1], sky.sunDir[2]).normalized()
	var sh: Array[Vector3] = []; sh.resize(9); sh.fill(Vector3.ZERO)
	var NT := 48; var NP := 96
	for i in NT:
		var th := (i + 0.5) / NT * PI
		for j in NP:
			var ph := (j + 0.5) / NP * TAU
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var dw := sin(th) * (PI / NT) * (TAU / NP)
			var y := d.y
			var e: Vector3 = hor.lerp(top, pow(y, 0.6)) if y > 0.0 else hor.lerp(bot, pow(-y, 0.4))
			var se := maxf(d.dot(sd), 0.0)
			e += sun * (pow(se, 64.0) * 6.0 + pow(se, 6.0) * 0.6)
			e += Vector3.ONE * 0.8 * smoothstep(0.92, 0.99, 1.0 - absf(d.x)) * smoothstep(0.1, 0.4, y)
			var b := _sh9(d)
			for k in 9: sh[k] += e * b[k] * dw
	var A := [1.0, 2.0 / 3.0, 2.0 / 3.0, 2.0 / 3.0, 0.25, 0.25, 0.25, 0.25, 0.25]   # cosine lobe A_l / PI
	sh_realm = []
	for k in 9: sh_realm.append(sh[k] * A[k]); RenderingServer.global_shader_parameter_set("ks_sh%d" % k, sh_realm[k])
	var hk: float = L.hemiI
	# the volcano's shade swallowed the captain and the castle whole: a cool sky fill keeps shapes readable against the red
	var fill: Vector3 = DARK_FILL if region.get("base", "") == "ash" else Vector3.ZERO
	RenderingServer.global_shader_parameter_set("ks_hemi_sky", KsU.lin(L.hemiSky) * hk + fill)
	RenderingServer.global_shader_parameter_set("ks_hemi_gnd", KsU.lin(L.hemiGround) * hk + fill * 0.7); RenderingServer.global_shader_parameter_set("ks_storm", Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("ks_amb_on", 1.0)

static func _sh9(d: Vector3) -> PackedFloat32Array:
	return PackedFloat32Array([0.282095, 0.488603 * d.y, 0.488603 * d.z, 0.488603 * d.x, 1.092548 * d.x * d.y, 1.092548 * d.y * d.z,
		0.315392 * (3.0 * d.z * d.z - 1.0), 1.092548 * d.x * d.z, 0.546274 * (d.x * d.x - d.y * d.y)])

## exposure -> ACES -> grade -> sRGB, as V6.2's composite fragment shader, baked over sRGB(x / HDR_RANGE)
static func lut(gr: Dictionary) -> ImageTexture3D:
	var rg := range_()
	var key := JSON.stringify(gr) + str(rg)
	if _luts.has(key): return _luts[key]
	var ex := float(gr.get("exposure", 1.0)); var sat := float(gr.get("sat", 1.05)); var con := float(gr.get("contrast", 1.04))
	var ti: Array = gr.get("tint", [1, 1, 1]); var li: Array = gr.get("lift", [0, 0, 0])
	var tint := Vector3(ti[0], ti[1], ti[2]); var lift := Vector3(li[0], li[1], li[2])
	var N := LUT_N
	var lin := PackedFloat32Array(); lin.resize(N)
	for i in N:
		var u := (float(i) + 0.5) / N   # Godot samples the LUT at the raw colour (no half-texel remap): texel i sits at (i + 0.5) / N
		# Forward+ looks the LUT up with the sRGB-encoded colour; Compatibility (checked on screen) with the LINEAR colour
		lin[i] = (u if rg <= 1.0 else (u / 12.92 if u <= 0.04045 else pow((u + 0.055) / 1.055, 2.4))) * rg * ex
	var imgs: Array[Image] = []
	var nat := KsMath.nat()
	var slices: Array = nat.lut(lin, sat, con, tint, lift) if nat else _slices_gd(lin, sat, con, tint, lift)
	for data: PackedByteArray in slices: imgs.append(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, data))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBA8, N, N, N, false, imgs)
	_luts[key] = t
	return t

## KsLoad.lut (native/src/ks_load.cpp) does the same: change both, then load_test
static func _slices_gd(lin: PackedFloat32Array, sat: float, con: float, tint: Vector3, lift: Vector3) -> Array:
	var N := lin.size()
	var out: Array = []
	for bz in N:
		var data := PackedByteArray(); data.resize(N * N * 4)
		var o := 0
		for gy in N:
			for rx in N:
				var c := _grade(Vector3(lin[rx], lin[gy], lin[bz]), sat, con, tint, lift)
				data[o] = c.r8; data[o + 1] = c.g8; data[o + 2] = c.b8; data[o + 3] = 255; o += 4
		out.append(data)
	return out

## Forward+ tonemaps from a float buffer, so the LUT can span HDR_RANGE; Compatibility stores 8 bits before it, so there the
## LUT spans 0..1 (highlights clip a little early) and is indexed by the linear colour (lut() above)
static func range_() -> float:
	return 1.0 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else HDR_RANGE

static func _aces(x: float) -> float:
	return clampf((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0)

static func _srgb(c: float) -> float:
	c = clampf(c, 0.0, 1.0)
	return c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055

static func _toe(v: float, t: float) -> float: return v if v > t else t * exp((v - t) / t)

## KsLoad.lut in native/src/ks_load.cpp must match, or the game (which uses the C++ one) won't show a change made here
static func _grade(x: Vector3, sat: float, con: float, tint: Vector3, lift: Vector3, toe := 0.03) -> Color:
	var col := Vector3(_aces(x.x), _aces(x.y), _aces(x.z))
	var l := col.dot(Vector3(0.2126, 0.7152, 0.0722))
	col = Vector3(l, l, l).lerp(col, sat)
	var mx := maxf(col.x, maxf(col.y, col.z)); var mn := minf(col.x, minf(col.y, col.z))
	var vib := clampf(1.0 - (mx - mn) * 2.2, 0.0, 1.0)
	var l2 := col.dot(Vector3(0.2126, 0.7152, 0.0722))
	col = Vector3(l2, l2, l2).lerp(col, 1.0 + 0.22 * vib)
	col += (1.0 - smoothstep(0.0, 0.35, l2)) * Vector3(-0.006, 0.002, 0.022) + smoothstep(0.35, 0.9, l2) * Vector3(0.018, 0.010, -0.012)
	col = (col - Vector3(0.5, 0.5, 0.5)) * con + Vector3(0.5, 0.5, 0.5)
	# V6.2 let the contrast push the darks below zero (pure black, or one channel left glowing); here they roll off softly instead
	col = Vector3(_toe(col.x, toe), _toe(col.y, toe), _toe(col.z, toe))
	col = col * tint + lift
	return Color(_srgb(col.x), _srgb(col.y), _srgb(col.z))

## the ink quad and the screen overlay, under the world's root (rebuilt with every map)
func attach(root: Node, e: Environment = null) -> void:
	_env = e
	if e: _sat0 = e.adjustment_saturation
	if is_instance_valid(_ink): _ink.queue_free()
	var q := QuadMesh.new(); q.size = Vector2(2, 2); q.flip_faces = true
	_ink_mat = ShaderMaterial.new(); _ink_mat.shader = INK_SH; _ink_mat.render_priority = -100
	_ink = MeshInstance3D.new(); _ink.name = "Ink"; _ink.mesh = q; _ink.material_override = _ink_mat
	_ink.extra_cull_margin = 16384.0; _ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_ink)
	if not is_instance_valid(_layer):
		_layer = CanvasLayer.new(); _layer.layer = -1; _layer.name = "Screen"; add_child(_layer)
		_scr = ColorRect.new(); _scr.set_anchors_preset(Control.PRESET_FULL_RECT); _scr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = SCREEN_SH; _scr.material = m
		_layer.add_child(_scr)
	tier()

## the tier's ink (V6.2 QUALITY.ink: medium and up; the outlines setting can turn it off)
func tier() -> void:
	var P := get_node_or_null("/root/Perf")
	var k: float = P.look.ink if P and P.get("look") else 1.0   # (it fades in and out between two tiers)
	var want := ink_on and k > 0.0
	var S := get_node_or_null("/root/Save")
	if S and S.has_method("settings"): want = want and S.settings().get("outlines", true) != false
	if is_instance_valid(_ink):
		_ink.visible = want; _ink_mat.set_shader_parameter("ink_k", k)

## the white flash (overdrive) and the hurt flash (blows on him) are raised by one event and fade here, everywhere and in real time,
## as in V6.2 (game loop, uFlash and uHurt). Without this one overdrive left the whole picture washed out for good.
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS   # a pause must not hold a flash on the screen

func _process(delta: float) -> void:
	if flash == 0.0 and hurt == 0.0: return
	var dt := minf(0.1, delta / maxf(Engine.time_scale, 1e-3))
	flash = KsU.damp(flash, 0.0, 6.0, dt); hurt = KsU.damp(hurt, 0.0, 3.0, dt)
	if flash < 0.002: flash = 0.0
	if hurt < 0.002: hurt = 0.0
	if is_instance_valid(_scr):
		var m: ShaderMaterial = _scr.material
		m.set_shader_parameter("flash", flash); m.set_shader_parameter("hurt", hurt)

func update(_dt: float) -> void:
	if is_instance_valid(_ink) and _ink.visible:
		_ink_mat.set_shader_parameter("ink_px", maxf(1.0, get_viewport().get_visible_rect().size.y / 900.0))
	if is_instance_valid(_scr):
		var m: ShaderMaterial = _scr.material
		m.set_shader_parameter("vignette", vignette); m.set_shader_parameter("possess", possess); m.set_shader_parameter("over", over)
		m.set_shader_parameter("hurt", hurt); m.set_shader_parameter("flash", flash); m.set_shader_parameter("fade", fade)
		m.set_shader_parameter("grain", grain)
	if _env and is_instance_valid(_env): _env.adjustment_saturation = _sat0 * (1.0 - desat)
