class_name KsStorySet
extends Node3D
## The stage of the opening story (scripts/game/story.gd): its people and the clockwork lamb, the lanterns, the houses, the lord's
## castle on the horizon, and the light of each hour. Everything here lives under one node and goes away with it; the battlefield's
## own sun, sky and fog are put back by restore(). Models: assets/models/story (tools/models/build_story.js).

const DIR := "res://assets/models/story/"
const SCL := 1.5              # the valley's people beside the captain (his model stands 1.5 times life size)
const GOLD := Color(1.0, 0.62, 0.16)
const RED := Color(1.0, 0.05, 0.02)
const LAMP := Color(1.0, 0.46, 0.13)
const GLOW := preload("res://shaders/fx/story_glow.gdshader")
const HALO := preload("res://shaders/fx/story_halo.gdshader")

## the hours: sky (zenith, horizon, sun colour, sun direction, night), sunlight, sky and ground light, fog, far ridges
const MOODS := {
	"dawn": {"sat": 0.84, "top": "#4f7fc0", "hor": "#ffd2a0", "sun": "#ffd08a", "dir": [-0.62, 0.2, -0.45], "night": 0.0, "ember": 0.0, "sunc": "#ffc27e", "suni": 2.1, "hs": "#b9b4d8", "hg": "#7a684a", "hi": 0.8, "env": 0.75, "fog": "#f0c9a4", "near": 60.0, "far": 900.0, "ridge": "#e8b58e"},
	"day": {"sat": 0.95, "top": "#2f78cf", "hor": "#d9e8f2", "sun": "#fff4dc", "dir": [-0.35, 0.6, 0.5], "night": 0.0, "ember": 0.0, "sunc": "#fff0d4", "suni": 1.9, "hs": "#a8ccff", "hg": "#4a5a34", "hi": 0.74, "env": 1.0, "fog": "#b9d3e6", "near": 160.0, "far": 1700.0, "ridge": "#ffffff"},
	"sunset": {"sat": 0.64, "top": "#4a5a9c", "hor": "#ffb27c", "sun": "#ff9040", "dir": [0.72, 0.24, -0.5], "night": 0.0, "ember": 0.0, "sunc": "#ff8a3c", "suni": 1.7, "hs": "#8f86c0", "hg": "#5a4632", "hi": 0.6, "env": 0.6, "fog": "#e0a284", "near": 30.0, "far": 620.0, "ridge": "#cfa096"},
	"night": {"sat": 0.5, "top": "#0b1a42", "hor": "#2b4272", "sun": "#8fb0ff", "dir": [-0.5, 0.55, 0.42], "night": 1.0, "ember": 0.0, "sunc": "#9db6ff", "suni": 0.62, "hs": "#4d6cb8", "hg": "#1c2740", "hi": 0.5, "env": 0.7, "fog": "#16244a", "near": 30.0, "far": 700.0, "ridge": "#1b2a52"},
	"fire": {"sat": 0.42, "top": "#141a34", "hor": "#6e4038", "sun": "#ff9a5a", "dir": [0.1, 0.2, 0.97], "night": 1.0, "ember": 0.35, "sunc": "#ff8a58", "suni": 0.75, "hs": "#6c78a8", "hg": "#4c3a36", "hi": 0.9, "env": 0.85, "fog": "#4a3238", "near": 30.0, "far": 560.0, "ridge": "#3a1618"},
	"sunrise": {"sat": 0.62, "top": "#6f86b0", "hor": "#ffd9a6", "sun": "#ffd08a", "dir": [-0.62, 0.16, 0.74], "night": 0.0, "ember": 0.0, "sunc": "#ffd09a", "suni": 1.35, "hs": "#aab0cc", "hg": "#5c5040", "hi": 0.62, "env": 0.75, "fog": "#dcc3a8", "near": 8.0, "far": 130.0, "ridge": "#d8bfa6"},
	"ashdawn": {"sat": 0.46, "top": "#7f8898", "hor": "#b9b4b4", "sun": "#ffc890", "dir": [-0.5, 0.12, 0.8], "night": 0.0, "ember": 0.0, "sunc": "#ffd2a8", "suni": 0.7, "hs": "#93a4c4", "hg": "#4c4a48", "hi": 0.6, "env": 0.7, "fog": "#a3a6b0", "near": 4.0, "far": 78.0, "ridge": "#a3a6b0"},
}

var MOODS_RT := {}            # hours made at run time: the realm's own ("realm")
var W: Node                   # World
var lamps: Array = []         # [{n: Node3D, paper, halo, light, on: 0..1, want, seed}]
var people := {}
var lambs: Array = []
var castle: Node3D            # the lord's castle
var houses: Node3D
var mood_now := {}
var _sh := {}                 # mood -> its nine ambient coefficients
var _sky0 := {}
var _env0 := {}
var _sun0 := {}
var _ridges: Array = []
var _ridge0 := {}
var _ridge_mi: Array = []
var _paper_mat: ShaderMaterial
var _eye_mat: ShaderMaterial
var _halo_mat: ShaderMaterial
var _quad: QuadMesh
var _t := 0.0
var _ink: ShaderMaterial      # the ink lines: they go into the mist with what they outline
static var _skin: ShaderMaterial

## what people and lanterns are made of (all that CapRescue needs of this stage)
func props(world: Node) -> void:
	W = world
	_paper_mat = ShaderMaterial.new(); _paper_mat.shader = GLOW; _paper_mat.set_shader_parameter("ribs", 7.0)
	_eye_mat = ShaderMaterial.new(); _eye_mat.shader = GLOW; _eye_mat.set_shader_parameter("eye", 1.0)
	_halo_mat = ShaderMaterial.new(); _halo_mat.shader = HALO; _halo_mat.render_priority = 2
	_quad = QuadMesh.new(); _quad.size = Vector2(2, 2)
	_skin = load("res://shaders/ks_captain.tres")

func setup(world: Node) -> void:
	if world.get("day"): world.day.held = true   # (the story's own hours)
	props(world)
	_ink = Nb.node("FX").look._ink_mat if Nb.node("FX") and Nb.node("FX").get("look") else null
	for mi: MeshInstance3D in W.root.find_children("ridge_*", "MeshInstance3D", true, false): 
		_ridge_mi.append(mi)
		if not mi.material_override in _ridges: _ridges.append(mi.material_override)
	for k in ["haze", "sun_dir", "sun_col"]: if _ridges.size(): _ridge0[k] = _ridges[0].get_shader_parameter(k)
	var e: Environment = W.env.environment; var sm: ShaderMaterial = e.sky.sky_material
	for k in ["c_top", "c_hor", "c_env_hor", "c_sun", "sun_dir", "night", "ember", "mid_k", "cloud_lit", "cloud_dark"]: _sky0[k] = sm.get_shader_parameter(k)
	_env0 = {"fog_light_color": e.fog_light_color, "fog_depth_begin": e.fog_depth_begin, "fog_depth_end": e.fog_depth_end, "adjustment_saturation": e.adjustment_saturation}
	_sun0 = {"light_color": W.sun.light_color, "light_energy": W.sun.light_energy, "transform": W.sun.transform}

	_puddles(0.0)

func _puddles(v: float) -> void:
	for mi: MeshInstance3D in W.root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m and m.shader == W.GROUND_SHADER: m.set_shader_parameter("puddles", v)

func gy(x: float, z: float) -> float: return W.ground_y(x, z)

# ---------------------------------------------------------------- the hour
func _m(n: String) -> Dictionary: return MOODS_RT[n] if MOODS_RT.has(n) else MOODS[n]

## a mood, or the way from one to another (k 0..1)
func mood(a: String, b := "", k := 0.0) -> void:
	var A: Dictionary = _m(a); var Z: Dictionary = _m(b) if b != "" else A
	var key := [a, b, snappedf(k, 0.002)]
	if mood_now.get("key") == key: return
	mood_now = {"key": key}
	var L := func(n: String) -> Color: return Color.html(A[n]).srgb_to_linear().lerp(Color.html(Z[n]).srgb_to_linear(), k)
	var N := func(n: String) -> float: return lerpf(A[n], Z[n], k)
	var V := func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
	var d0 := Vector3(A.dir[0], A.dir[1], A.dir[2]).normalized(); var d1 := Vector3(Z.dir[0], Z.dir[1], Z.dir[2]).normalized()
	var dusk: bool = Z.night > A.night and d0.dot(d1) < 0.0   # the sun goes down, and the moon comes up on the other side
	var dir := (d0 if k < 0.5 else d1) if dusk else d0.slerp(d1, k); var gone := lerpf(0.22, 1.0, smoothstep(0.0, 0.5, absf(k - 0.5))) if dusk else 1.0
	var e: Environment = W.env.environment; var sm: ShaderMaterial = e.sky.sky_material
	sm.set_shader_parameter("c_top", V.call(L.call("top"))); sm.set_shader_parameter("c_hor", V.call(L.call("hor"))); sm.set_shader_parameter("c_env_hor", V.call(L.call("hor")))
	sm.set_shader_parameter("c_sun", V.call(L.call("sun")) * lerpf(1.0, 0.3, N.call("night")) * gone); sm.set_shader_parameter("sun_dir", dir)
	sm.set_shader_parameter("night", N.call("night")); sm.set_shader_parameter("ember", N.call("ember"))
	var day := 1.0 - 0.72 * float(N.call("night")); var cl: Color = (L.call("hor") as Color).lerp(L.call("sunc"), 0.6) * day; var cd: Color = (L.call("top") as Color).lerp(L.call("hor"), 0.45) * day   # the clouds take the hour's colours
	sm.set_shader_parameter("mid_k", 0.0); sm.set_shader_parameter("cloud_lit", V.call(cl)); sm.set_shader_parameter("cloud_dark", V.call(cd))
	e.fog_light_color = (L.call("fog") as Color).linear_to_srgb(); e.fog_depth_begin = N.call("near"); e.fog_depth_end = N.call("far")
	mist(N.call("far"))
	e.adjustment_saturation = N.call("sat")
	W.sun.light_color = (L.call("sunc") as Color).linear_to_srgb(); W.sun.light_energy = N.call("suni") * gone
	W.sun.look_at_from_position(dir * 160.0, Vector3.ZERO)
	for r: ShaderMaterial in _ridges: r.set_shader_parameter("tint", V.call(L.call("ridge"))); r.set_shader_parameter("tint_k", 1.0); r.set_shader_parameter("haze", V.call(L.call("hor"))); r.set_shader_parameter("sun_dir", dir); r.set_shader_parameter("sun_col", V.call(L.call("sunc")) * N.call("suni") * 0.5)
	for r in _ridge_mi: if is_instance_valid(r): r.visible = N.call("far") > 300.0   # (nothing past the mist)
	var s0: Array = _coef(a); var s1: Array = _coef(b if b != "" else a)
	for i in 9: RenderingServer.global_shader_parameter_set("ks_sh%d" % i, (s0[i] as Vector3).lerp(s1[i], k))
	RenderingServer.global_shader_parameter_set("ks_hemi_sky", V.call(L.call("hs")) * N.call("hi")); RenderingServer.global_shader_parameter_set("ks_hemi_gnd", V.call(L.call("hg")) * N.call("hi"))

## the far mountains, off while mist should hide them (call after mood())
func ridges(v: bool) -> void:
	for r in _ridge_mi: if is_instance_valid(r): r.visible = v

## how far you see; the ink lines go with it
func mist(far: float) -> void:
	var e: Environment = W.env.environment; e.fog_depth_end = far; var c := e.fog_light_color.srgb_to_linear()
	W.air(Vector3(c.r, c.g, c.b), e.fog_depth_begin, far, 1.0)
	if _ink: _ink.set_shader_parameter("ink_far", Vector2(minf(28.0, far * 0.3), minf(72.0, far * 0.75)))

## the sky's light on a surface as spherical harmonics: KsLook.ambient's sum on a coarser grid (a millisecond or two, once a mood)
func _coef(n: String) -> Array:
	if _sh.has(n): return _sh[n]
	var M: Dictionary = _m(n)
	var top := KsU.lin(M.top); var hor := KsU.lin(M.hor); var bot := KsU.lin(M.hg); var sun := KsU.lin(M.sun) * float(M.env); var sd := Vector3(M.dir[0], M.dir[1], M.dir[2]).normalized()
	var sh := []; sh.resize(9); sh.fill(Vector3.ZERO)
	for i in 14:
		var th := (i + 0.5) / 14.0 * PI
		for j in 28:
			var ph := (j + 0.5) / 28.0 * TAU
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)); var y := d.y
			var e: Vector3 = hor.lerp(top, pow(y, 0.6)) if y > 0.0 else hor.lerp(bot, pow(-y, 0.4))
			e = e * float(M.env) + sun * pow(maxf(d.dot(sd), 0.0), 6.0) * 0.7
			var b := KsLook._sh9(d); var dw := sin(th) * (PI / 14.0) * (TAU / 28.0)
			for q in 9: sh[q] += e * b[q] * dw
	var A := [1.0, 2.0 / 3.0, 2.0 / 3.0, 2.0 / 3.0, 0.25, 0.25, 0.25, 0.25, 0.25]
	for q in 9: sh[q] *= A[q]
	_sh[n] = sh
	return sh

func restore() -> void:
	if W == null or not W.get("built_ok") or W.env == null: return
	var e: Environment = W.env.environment; var sm: ShaderMaterial = e.sky.sky_material
	for k in _sky0: sm.set_shader_parameter(k, _sky0[k] if _sky0[k] != null else {"night": 0.0, "ember": 1.0}.get(k))
	for k in _env0: e.set(k, _env0[k])
	W.air(KsU.lin(W.region.fog.color), W.region.fog.near, W.region.fog.far)
	for k in _sun0: W.sun.set(k, _sun0[k])
	for r: ShaderMaterial in _ridges:
		r.set_shader_parameter("tint_k", 0.0)
		for k in _ridge0: r.set_shader_parameter(k, _ridge0[k])
	if _ink: _ink.set_shader_parameter("ink_far", Vector2(28.0, 72.0))
	for r in _ridge_mi: if is_instance_valid(r): r.visible = true   # (gone when another battle was started mid-story)
	_puddles(1.0)
	KsLook.ambient(W.region)
	if W.day: W.day.again()

# ---------------------------------------------------------------- lanterns
## a paper lantern hung at p. post: on its own bamboo pole. lit = how much of a real light it carries (metres of reach, 0 = none)
func lamp(p: Vector3, size := 0.32, post := false, reach := 0.0, parent: Node3D = null) -> Dictionary:
	var n := Node3D.new(); (parent if parent else self).add_child(n); n.position = p
	var paper := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.25; sm.radial_segments = 20; sm.rings = 12
	paper.mesh = sm; paper.material_override = _paper_mat; paper.scale = Vector3.ONE * size; paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(paper)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("#1c1310"); wood.roughness = 0.8
	for s in [-1.0, 1.0]:
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.24; cm.bottom_radius = 0.24; cm.height = 0.14; cm.radial_segments = 16
		c.mesh = cm; c.material_override = wood; c.position.y = s * 0.6 * size; c.scale = Vector3.ONE * size; n.add_child(c)
	if post:
		for q in [[Vector3(0, -p.y + gy(p.x, p.z), 0), Vector3(0, 0.95 * size + 0.12, 0), Vector3(0.34, 0, 0)], [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]]:
			if q[0] == q[1]: continue
			var a: Vector3 = q[0] + q[2]; var b: Vector3 = q[1] + q[2]
			var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.045; cm.bottom_radius = 0.055; cm.height = a.distance_to(b); cm.radial_segments = 10
			c.mesh = cm; c.material_override = wood; c.position = (a + b) / 2.0; n.add_child(c)
			var arm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.44, 0.05, 0.05); arm.mesh = bm; arm.material_override = wood; arm.position = Vector3(0.16, 0.95 * size + 0.1, 0); n.add_child(arm)
	else:
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.012; cm.bottom_radius = 0.012; cm.height = 0.24; cm.radial_segments = 6
		c.mesh = cm; c.material_override = wood; c.position.y = 0.62 * size + 0.12; n.add_child(c)
	var h := _halo(n, size * 3.0)
	var li: OmniLight3D = null
	if reach > 0.0:
		li = OmniLight3D.new(); li.light_color = Color(1.0, 0.7, 0.42); li.omni_range = reach; li.omni_attenuation = 1.3; li.light_energy = 0.0; n.add_child(li)
	var L := {"n": n, "paper": paper, "halo": h, "light": li, "on": 0.0, "want": 0.0, "seed": randf() * 99.0, "power": 1.3}
	lamps.append(L); _lamp_show(L)
	return L

func _halo(parent: Node3D, r: float) -> MeshInstance3D:
	var h := MeshInstance3D.new(); h.mesh = _quad; h.material_override = _halo_mat; h.scale = Vector3.ONE * r; h.extra_cull_margin = r * 2.0
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(h); return h

func _lamp_show(L: Dictionary) -> void:
	var f: float = L.on * (0.9 + 0.1 * sin(_t * 9.0 + L.seed) * sin(_t * 5.3 + L.seed * 2.0))
	L.paper.set_instance_shader_parameter("glow", Color(LAMP.r, LAMP.g, LAMP.b, f))
	L.halo.set_instance_shader_parameter("glow", Color(1.0, 0.6, 0.28, f * 0.55)); L.halo.visible = f > 0.01
	if L.light: L.light.light_energy = f * L.power; L.light.visible = f > 0.01

func lit(L: Dictionary, on: bool, now := false) -> void:
	L.want = 1.0 if on else 0.0
	if now: L.on = L.want; _lamp_show(L)

# ---------------------------------------------------------------- the cast
class Puppet extends RefCounted:
	var n: Node3D; var sk: Skeleton3D; var bi := {}; var rest := {}; var scl := 1.0
	var eyes: Array = []; var lids: Array = []; var drop: Array = []; var gape: Array = []
	func b(bone: String, e := Vector3.ZERO, p := Vector3.ZERO, s := Vector3.ONE) -> void:
		var i: int = bi[bone]
		sk.set_bone_pose_rotation(i, Quaternion.from_euler(e)); sk.set_bone_pose_position(i, rest[bone] + p); sk.set_bone_pose_scale(i, s)
	func at(p: Vector3, yaw: float, tilt := Vector3.ZERO) -> void:
		n.transform = Transform3D(Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)) * Basis.from_scale(Vector3.ONE * scl), p)
	func world(bone: String, off := Vector3.ZERO) -> Vector3: return sk.global_transform * (sk.get_bone_global_pose(bi[bone]) * off)
	func clear() -> void:
		for k in bi: b(k)

func _puppet(id: String, scl: float) -> Puppet:
	var ps: PackedScene = KsData.model("story", id)
	var P := Puppet.new(); P.n = ps.instantiate(); P.scl = scl; add_child(P.n)
	P.sk = P.n.find_child("Skeleton3D", true, false)
	for mi: MeshInstance3D in P.n.find_children("*", "MeshInstance3D", true, false): mi.material_override = _skin; mi.extra_cull_margin = 2.0
	for i in P.sk.get_bone_count(): P.bi[P.sk.get_bone_name(i)] = i; P.rest[P.sk.get_bone_name(i)] = P.sk.get_bone_rest(i).origin
	return P

func person(id: String, key := "") -> Puppet:
	var k := key if key != "" else id
	if not people.has(k):
		people[k] = _puppet(id, SCL)
		_lids(people[k]); face(people[k], "calm")
	return people[k]

## a straw hat, so two farmers are not the same farmer
func hat(P: Puppet, wide := 1.0) -> void:
	var br: Vector3 = P.rest.browL; var R := br.x / 0.4
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#c39a55"); m.roughness = 0.95
	var c := CylinderMesh.new(); c.top_radius = R * 0.06; c.bottom_radius = R * 1.75 * wide; c.height = R * 0.85; c.radial_segments = 28; c.rings = 1; c.material = m
	var a := BoneAttachment3D.new(); P.sk.add_child(a); a.bone_name = "head"
	var mi := MeshInstance3D.new(); mi.mesh = c; mi.position = Vector3(0, br.y + R * 0.72, -R * 0.12) ; mi.rotation.x = -0.1; a.add_child(mi)

## closed eyes: two soft dark arcs, shown while the eyes themselves are folded away
func _lids(P: Puppet) -> void:
	var br: Vector3 = P.rest.browL; var R := br.x / 0.4
	var dark := StandardMaterial3D.new(); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dark.albedo_color = Color("#1d110c")
	var ball := SphereMesh.new(); ball.radius = R * 0.034; ball.height = R * 0.068; ball.radial_segments = 8; ball.rings = 4; ball.material = dark
	for s in [-1.0, 1.0]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ball; mm.instance_count = 13
		for i in 13:
			var a := PI * (0.1 + 0.8 * i / 12.0); mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * R * 0.16, -sin(a) * R * 0.09, 0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; P.sk.add_child(mi)
		P.lids.append([mi, Transform3D(Basis(Vector3.UP, s * 0.42), Vector3(s * R * 0.37, br.y - R * 0.44, br.z + R * 0.06))])

## a tear down her left cheek: k 0 = welling at the eye .. 1 = at the chin; below 0 there is none
func tear(P: Puppet, k: float) -> void:
	if P.drop.is_empty():
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.88, 0.95, 1.0, 0.62); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.03; m.metallic_specular = 1.0; m.emission_enabled = true; m.emission = Color(0.6, 0.78, 0.95); m.emission_energy_multiplier = 0.25
		var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 16; s.rings = 8; s.material = m
		var mi := MeshInstance3D.new(); mi.mesh = s; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; P.sk.add_child(mi); P.drop = [mi, Transform3D()]
	P.drop[0].visible = k >= 0.0
	var br: Vector3 = P.rest.browL; var R := br.x / 0.4; var q := clampf(k, 0.0, 1.0); var g := minf(1.0, 0.3 + q * 5.0); q = q * q * (1.6 - 0.6 * q)
	P.drop[1] = Transform3D(Basis.from_scale(Vector3(0.034, 0.05 + 0.05 * sin(q * PI), 0.02) * R * g), Vector3(R * (0.40 + 0.03 * sin(q * 3.0) - 0.10 * q * q), br.y - R * (0.60 + 0.56 * q), br.z + R * (0.045 + 0.02 * sin(q * PI) - 0.13 * q * q)))

func lamb() -> Puppet:
	var P := _puppet("lamb", 1.42)
	for s in [-1.0, 1.0]:
		var e := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.023; sm.height = 0.046; sm.radial_segments = 20; sm.rings = 10
		e.mesh = sm; e.material_override = _eye_mat; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; P.sk.add_child(e)
		var h := _halo(P.sk, 0.1)
		P.eyes.append([e, h, Vector3(s * 0.05, 0.045, 0.158), s])
	lambs.append(P); eyes(P, GOLD, 1.0)
	return P

## a lamb's eyes: colour and strength (0 = dark), open 0..1
func eyes(P: Puppet, c: Color, k: float, open := 1.0, right := -1.0) -> void:   # right: the second eye, if it does something else
	for q in P.eyes:
		q[0].set_instance_shader_parameter("glow", Color(c.r, c.g, c.b, k)); q[1].set_instance_shader_parameter("glow", Color(c.r, c.g, c.b, k * 0.3)); q[1].visible = k > 0.02
		var o := open if right < 0.0 or q[3] > 0.0 else right
		q[0].scale = Vector3(1, maxf(0.08, o), 0.55); if o < 0.1: q[1].visible = false

## faces: calm (a small smile), happy, sad, asleep, afraid
func face(P: Puppet, f: String, blink := 0.0) -> void:
	var ey := {"calm": 1.0, "happy": 0.9, "sad": 0.86, "afraid": 1.18}.get(f, 1.0) as float
	var shut := f == "asleep" or blink > 0.5
	for q in P.lids: q[0].visible = shut
	if not P.gape.is_empty(): P.gape[0].visible = false
	P.b("eyes", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001 if shut else Vector3(1.0 if f != "afraid" else 1.08, ey, 1.0))
	var sad := f in ["sad", "afraid"]
	P.b("mouthA", Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1) if f == "asleep" else Vector3.ONE * (0.001 if sad else (1.7 if f == "happy" else 1.0))); P.b("mouthB", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * (1.0 if sad else 0.001))
	var br := 0.42 if sad else (-0.12 if f == "happy" else 0.0)
	P.b("browL", Vector3(0, 0, -br), Vector3(0, 0.006 if sad else 0.0, 0.0)); P.b("browR", Vector3(0, 0, br), Vector3(0, 0.006 if sad else 0.0, 0.0))

## between two faces: hope (k 0, brows high, a small smile) falling into tears (k 1)
func hope(P: Puppet, k: float, blink := 0.0) -> void:
	face(P, "sad", blink)
	var a := 1.0 - smoothstep(0.0, 0.55, k); var z := smoothstep(0.45, 1.0, k)
	if blink <= 0.5: P.b("eyes", Vector3.ZERO, Vector3.ZERO, Vector3(1.0, lerpf(1.12, 0.84, k), 1.0))
	P.b("mouthA", Vector3.ZERO, Vector3.ZERO, Vector3(1.0 + 0.5 * a, 1.0, 1.0) * maxf(0.001, 0.4 + 0.9 * a if a > 0.02 else 0.001)); P.b("mouthB", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * maxf(0.001, 1.15 * z))
	var br := lerpf(0.16, 0.5, k); P.b("browL", Vector3(0, 0, -br), Vector3(0, lerpf(0.011, 0.005, k), 0)); P.b("browR", Vector3(0, 0, br), Vector3(0, lerpf(0.011, 0.005, k), 0))

## a cry: a dark open mouth (k 0 = none)
func cry(P: Puppet, k: float) -> void:
	if P.gape.is_empty():
		var m := StandardMaterial3D.new(); m.albedo_color = Color("#4a1512"); m.roughness = 0.8
		var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 20; s.rings = 10; s.material = m
		var mi := MeshInstance3D.new(); mi.mesh = s; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; P.sk.add_child(mi); P.gape = [mi, Transform3D()]
	P.gape[0].visible = k > 0.02
	if k <= 0.02: return
	var br: Vector3 = P.rest.browL; var R := br.x / 0.4
	P.gape[1] = Transform3D(Basis.from_scale(Vector3(0.12, 0.05 + 0.10 * k, 0.03) * R), Vector3(0, br.y - R * 0.84, br.z - R * 0.015))
	P.b("mouthB", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001)

## legs and arms of a walk (ph in steps) or a run; amp 1 = a walk
func stride(P: Puppet, ph: float, amp := 1.0, arms := true) -> void:
	var s := sin(ph * PI); var c := cos(ph * PI)
	P.b("legL", Vector3(-0.5 * s * amp, 0, 0)); P.b("legR", Vector3(0.5 * s * amp, 0, 0))
	P.b("shinL", Vector3(maxf(0.0, c) * 0.9 * amp, 0, 0)); P.b("shinR", Vector3(maxf(0.0, -c) * 0.9 * amp, 0, 0))
	P.b("hips", Vector3(0.05 * amp, 0.1 * s * amp, 0), Vector3(0, absf(s) * 0.022 * amp - 0.01, 0))
	if arms:
		P.b("uarmL", Vector3(0.55 * s * amp, 0, 0.1)); P.b("uarmR", Vector3(-0.55 * s * amp, 0, -0.1))
		P.b("farmL", Vector3(-0.35 * amp, 0, 0)); P.b("farmR", Vector3(-0.35 * amp, 0, 0))

## a lamb's trot (ph in steps) with a bounce, or standing (amp 0) and breathing
func trot(P: Puppet, ph: float, amp := 1.0) -> void:
	var s := sin(ph * PI)
	P.b("body", Vector3(0.06 * cos(ph * PI) * amp, 0, 0.03 * s * amp), Vector3(0, absf(cos(ph * PI)) * 0.045 * amp, 0))
	P.b("legFL", Vector3(-0.6 * s * amp, 0, 0)); P.b("legBR", Vector3(-0.6 * s * amp, 0, 0)); P.b("legFR", Vector3(0.6 * s * amp, 0, 0)); P.b("legBL", Vector3(0.6 * s * amp, 0, 0))
	P.b("earL", Vector3(0, 0, 0.35 * absf(s) * amp)); P.b("earR", Vector3(0, 0, -0.35 * absf(s) * amp))
	P.b("tail", Vector3(0, 0.5 * sin(ph * PI * 2.0) * amp, 0)); P.b("bell", Vector3(0.5 * s * amp, 0, 0.4 * cos(ph * PI) * amp))

## a gallop: the front pair reaches while the back pair gathers (ph in bounds)
func gallop(P: Puppet, ph: float) -> void:
	var s := sin(ph * TAU); var c := cos(ph * TAU)
	P.b("body", Vector3(0.2 * c, 0, 0), Vector3(0, 0.05 * maxf(0.0, s), 0))
	for q in [["legFL", -0.95, 0.0], ["legFR", -0.95, 0.35], ["legBL", 0.95, 0.0], ["legBR", 0.95, 0.35]]: P.b(q[0], Vector3(q[1] * sin(ph * TAU + q[2]) - 0.1, 0, 0))
	P.b("earL", Vector3(0, 0, 0.5 * s)); P.b("earR", Vector3(0, 0, -0.5 * s)); P.b("tail", Vector3(0, 0.5 * sin(ph * TAU * 2.0), 0)); P.b("bell", Vector3(0.6 * s, 0, 0.3 * c))

## lying down, legs folded under
func lie(P: Puppet) -> void:
	P.b("body", Vector3.ZERO, Vector3(0, -0.2, 0))
	for l in ["legFL", "legFR"]: P.b(l, Vector3(-1.45, 0, 0), Vector3(0, 0.035, -0.02))
	for l in ["legBL", "legBR"]: P.b(l, Vector3(-1.5, 0, 0), Vector3(0, 0.03, -0.03))

# ---------------------------------------------------------------- scenery
## farmhouses (tools/models/story/house.js) at the given spots [x, z, yaw, scale]; each one's paper windows shine while a lantern of its burns
const HOUSE := 1.12           # the model's size at scale 1
const WINDOWS := [[Vector3(-1.94, 1.2, 1.53), 0.0, 0.72, 1.46], [Vector3(-1.18, 1.2, 1.55), 0.0, 0.72, 1.46], [Vector3(-0.39, 1.2, 1.55), 0.0, 0.7, 1.46], [Vector3(0.56, 1.2, 1.5), 0.0, 1.0, 1.46],
	[Vector3(2.38, 1.62, 0.0), PI / 2, 0.8, 0.62], [Vector3(-2.38, 1.62, 0.0), -PI / 2, 0.8, 0.62], [Vector3(0.0, 1.62, -1.58), PI, 1.3, 0.62]]
var _panes: Array = []        # [house's spot, its windows' own material]
func village(spots: Array) -> void:
	houses = Node3D.new(); add_child(houses)
	var ps: PackedScene = KsData.model("story", "house")
	if ps == null: return
	var src := ps.instantiate(); var mesh: Mesh = src.find_children("*", "MeshInstance3D", true, false)[0].mesh; src.free()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in WINDOWS:
		var q := QuadMesh.new(); q.size = Vector2(w[2], w[3]); st.append_from(q, 0, Transform3D(Basis(Vector3.UP, w[1]), w[0]))
	var panes := st.commit()
	for s in spots:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = _skin
		mi.transform = Transform3D(Basis(Vector3.UP, s[2]).scaled(Vector3.ONE * s[3] * HOUSE), Vector3(s[0], W.height(s[0], s[1]) - 0.1, s[1])); houses.add_child(mi)
		var m := StandardMaterial3D.new(); m.albedo_color = Color("#cbbfa4"); m.roughness = 0.95; m.emission_enabled = true; m.emission = Color(1.0, 0.56, 0.2); m.emission_energy_multiplier = 0.0
		var p := MeshInstance3D.new(); p.mesh = panes; p.material_override = m; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.add_child(p); _panes.append([s, m])

## the lord's castle: the player's own castle as it may one day stand (stage 30), far off on its hill
func lords_castle(ps: PackedScene, p: Vector3, yaw: float, k: float) -> void:
	castle = ps.instantiate(); add_child(castle)
	castle.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k), p)

func update(dt: float) -> void:
	_t += dt
	for L in lamps:
		if not L.n.is_visible_in_tree(): continue
		L.on = move_toward(L.on, L.want, dt * (2.2 if L.want > L.on else 5.0)); _lamp_show(L)
	if houses and houses.visible:
		for q in _panes:
			var on := 0.0
			for L in lamps: if is_same(L.get("house"), q[0]): on = maxf(on, L.on)
			q[1].emission_energy_multiplier = on * 1.5
	for k in people:
		var Q: Puppet = people[k]
		if Q.n.visible and Q.lids[0][0].visible:
			var hq := Q.sk.get_bone_global_pose(Q.bi.head)
			for q in Q.lids: q[0].transform = hq * q[1]
	for k in people:
		var Q: Puppet = people[k]
		if not Q.gape.is_empty() and Q.gape[0].visible: Q.gape[0].transform = Q.sk.get_bone_global_pose(Q.bi.head) * Q.gape[1]
		if not Q.drop.is_empty() and Q.drop[0].visible: Q.drop[0].transform = Q.sk.get_bone_global_pose(Q.bi.head) * Q.drop[1]
	for P: Puppet in lambs:   # the eyes ride on the head (set here, after the pose: an attachment would trail a frame)
		if not P.n.visible: continue
		var hp := P.sk.get_bone_global_pose(P.bi.head)
		for q in P.eyes:
			q[0].transform = Transform3D(hp.basis * Basis(Vector3.UP, q[3] * 0.42) * Basis.from_scale(q[0].scale), hp * q[2]); q[1].position = hp * (q[2] + Vector3(0, 0, 0.01))
