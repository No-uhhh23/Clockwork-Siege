class_name CapBlade
extends MeshInstance3D
## One line of light cut by a blade (Jan 1, Noah: "thinner ... no abrupt endings, only trail off to fine points"): shaders/fx/cap_blade.gdshader draws it
## from N points, so a line costs nothing once it is laid. CapTipLine (the swing) and CapWaves (the cuts that fly out) keep a few of these each.

const SH := preload("res://shaders/fx/cap_blade.gdshader")
const N := 32
const HAIRS := 4
const TURN := 0.25             # m of path over which a blade's heading is felt ...
const CORNER := 0.55           # ... and how far (cosine) it may turn from it before that is a corner, not a curve
const ALONG := 96
const HEART := [Color(1, 1, 1), Color(1, 1, 1), Color(1, 0.98, 0.9), Color(0.95, 0.98, 1), Color(1, 0.97, 0.92)]   # by the sword's form (the rim: CapSlash.LOOKS)
static var _mesh: ArrayMesh

var mat := ShaderMaterial.new()
var _form := -9

static func sheet() -> ArrayMesh:
	if _mesh: return _mesh
	var P := PackedVector3Array(); var U := PackedVector2Array(); var V := PackedVector2Array(); var I := PackedInt32Array()
	for h in HAIRS + 1:
		for i in ALONG + 1:
			var at := P.size()
			for sd in [-1.0, 0.0, 1.0]:
				P.append(Vector3.ZERO); U.append(Vector2(float(i) / ALONG, sd)); V.append(Vector2(h, 0))
			if i < ALONG:
				for q in 2: I.append_array(PackedInt32Array([at + q, at + q + 1, at + q + 3, at + q + 1, at + q + 4, at + q + 3]))
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = V; a[Mesh.ARRAY_INDEX] = I
	_mesh = ArrayMesh.new(); _mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_mesh.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	return _mesh

func _init() -> void:
	mesh = sheet(); mat.shader = SH; mat.render_priority = 9; material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = _mesh.custom_aabb
	mat.set_shader_parameter("power", 0.0)   # (KsWarm: drawn once, unseen)

func look(form: int) -> void:   # (-1: plain pale light, for the dash's lines of speed)
	if form == _form: return
	_form = form
	mat.set_shader_parameter("deep", CapArms.Slash.LOOKS[clampi(form, 0, 4)][2] if form >= 0 else Color(0.2, 0.25, 0.4))
	mat.set_shader_parameter("heart", HEART[clampi(form, 0, 4)]); mat.set_shader_parameter("body", CapArms.Slash.LOOKS[clampi(form, 0, 4)][1] if form >= 0 else Color(0.84, 0.89, 1.0))

func path(pts: PackedVector3Array, ins: PackedVector3Array, length: float) -> void:
	mat.set_shader_parameter("pts", pts); mat.set_shader_parameter("ins", ins); mat.set_shader_parameter("len", length)

## n points evenly along a path, its corners eased `ease` times first: [points, the same of `other`, its length]
static func even(P: PackedVector3Array, other: PackedVector3Array, ease_ := 0) -> Array:
	P = P.duplicate(); var m := P.size()   # (the caller's own points stay as they are)
	for k in ease_:
		var Q := P.duplicate()
		for i in range(1, m - 1): P[i] = Q[i] * 0.4 + (Q[i - 1] + Q[i + 1]) * 0.3
	var S := PackedFloat32Array(); S.resize(m); S[0] = 0.0
	for i in range(1, m): S[i] = S[i - 1] + P[i].distance_to(P[i - 1])
	var L := S[m - 1]
	var A := PackedVector3Array(); A.resize(N); var B := PackedVector3Array(); B.resize(N)
	var j := 0
	for i in N:
		var s := L * i / (N - 1)
		while j < m - 2 and S[j + 1] < s: j += 1
		var t := clampf((s - S[j]) / maxf(1e-5, S[j + 1] - S[j]), 0.0, 1.0)
		A[i] = P[j].lerp(P[j + 1], t); B[i] = other[j].lerp(other[j + 1], t)
	return [A, B, L]

## the longest clean sweep in a blade's path: what comes before or after a corner (the blade brought round, its hook at the end) left out
static func sweep_of(P: PackedVector3Array) -> PackedVector3Array:
	var best := PackedVector3Array(); var bl := 0.0; var now := PackedVector3Array(); var l := 0.0; var dir := Vector3.ZERO
	for p in P:
		if now.size():
			var d := p - now[now.size() - 1]; var k := d.length()
			if k < 0.015: continue
			d /= k
			if dir != Vector3.ZERO and d.dot(dir) < CORNER:
				if l > bl: best = now; bl = l
				now = PackedVector3Array([now[now.size() - 1]]); l = 0.0; dir = d
			else: dir = d if dir == Vector3.ZERO else (dir + (d - dir) * (1.0 - exp(-k / TURN))).normalized()
			l += k
		now.append(p)
	return now if l > bl else best

## of a path made even() (n points, L m long) the longest stretch that bends no tighter than a blade's swing does (TIGHT m of radius), made even again:
## a hook at its end, however round, would fly out as a great "7"
const TIGHT := 0.8
static func unhook(P: PackedVector3Array, other: PackedVector3Array, L: float) -> Array:
	var n := P.size(); var h := L / (n - 1); var k := clampi(ceili(0.3 / maxf(h, 1e-4)), 1, n / 4)   # (felt over 0.3 m each way)
	var b0 := 0; var b1 := 0; var from := 0
	for i in range(k, n - k):
		var a := P[i] - P[i - k]; var b := P[i + k] - P[i]
		if a.angle_to(b) > k * h / TIGHT:
			if i - from > b1 - b0: b0 = from; b1 = i
			from = i
	if n - 1 - from > b1 - b0: b0 = from; b1 = n - 1
	if b0 == 0 and b1 == n - 1: return [P, other, L]
	if b1 - b0 < 3: return [P, other, 0.0]
	return even(P.slice(b0, b1 + 1), other.slice(b0, b1 + 1))
