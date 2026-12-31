class_name Meadow
extends RefCounted
## V6.2's Meadow (batch 46, game.js ~8182-8235): real grass round the view. ONE MultiMesh of small clumps (curved blades, dark at
## the root, the ground's own colour at the tip, here and there a flower) on a tile that wraps round the camera, so there is grass
## wherever you look and none is spent where you aren't. The shader (shaders/world/ks_meadow.gdshader) plants each clump on the
## heightfield, thins it on mud, pads, water and steep ground, bends it in gusts and parts it round the captain.
## World makes one per map (World.meadow) and calls frame() every frame; tier(key) sets how much grows.

@warning_ignore("shadowed_global_identifier") const KsMath := preload("res://scripts/world/ks_math.gd")

const TILE := 58.0
const H := 0.5
const N := {"lite": 0, "low": 0, "medium": 7000, "high": 14000, "ultra": 24000}   # clumps; a fifth as many places may flower
## per region base: how much grows (k), flowers (colour, how rare: 0.94 = 6 clumps in 100), a dry tint and its share
const LOOK := {
	"spring": {"k": 1.0, "fl": "#ffe3ee", "fr": 0.93, "tint": "#d8d878", "tk": 0.12},
	"autumn": {"k": 0.95, "fl": "#e0402a", "fr": 0.93, "tint": "#c8a850", "tk": 0.35},
	"winter": {"k": 0.4, "fl": "#e8f0ff", "fr": 2.0, "tint": "#8f7030", "tk": 1.5},
	"jungle": {"k": 1.0, "fl": "#ff9a4a", "fr": 0.96, "tint": "#4a9030", "tk": 0.15},
	"ruins": {"k": 0.85, "fl": "#d8d0ff", "fr": 0.95, "tint": "#b0a860", "tk": 0.3},
	"ash": {"k": 0.35, "fl": "#ff6a30", "fr": 0.985, "tint": "#5a4a3c", "tk": 0.5},
}
const SHADER := preload("res://shaders/world/ks_meadow.gdshader")

var mmi: MultiMeshInstance3D
var mat: ShaderMaterial
var on := true

## the clump mesh (drawn blades, single blades, flowers) and V6.2's random numbers (mulberry32(77)), which the scatter goes on drawing from
static func _mesh(flowers := false) -> Array:
	var r := KsMath.mulberry32(77)
	var P := PackedVector3Array(); var C := PackedVector2Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
	var v := func(x: float, y: float, z: float, c: Color, uv := Vector2(-1, -1)) -> void:
		P.append(Vector3(x, y, z)); C.append(Vector2(c.r, 2.0 if c.b > 0.5 else c.g)); U.append(uv)   # (not as vertex colours: the Compatibility renderer multiplies those by an instance colour we don't send)
	var o := 0
	for b in 8:   # (always 8 rounds of 6 numbers: the scatter goes on from there)
		var a: float = b * 2.4 + r.call() * 0.7
		var d: float = 0.05 + 0.75 * sqrt(r.call())
		var h: float = 0.62 + r.call() * 0.7
		var w: float = 0.034 + r.call() * 0.016
		var lean: float = 0.08 + r.call() * 0.42
		var ca := cos(a); var sa := sin(a); var tint: float = r.call()
		o = P.size()
		if flowers: pass
		elif b < 2:   # a fan of forty drawn blades (the leaf atlas), crossed with another
			var hw := 0.78
			for q in [[-1.0, 0.0], [1.0, 0.0], [1.0, 1.0], [-1.0, 1.0]]:
				v.call(cos(b * 1.6) * q[0] * hw, q[1] * 0.92, sin(b * 1.6) * q[0] * hw, Color(q[1], tint, 0.0), Vector2(0.875 + q[0] * 0.122, 0.6653 - q[1] * 0.3267))
			I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		elif b < 4:   # single blades that stand out of it
			for q in [[0.0, -w, 0.0], [0.0, w, 0.0], [0.55, -w * 0.8, lean * 0.32], [0.55, w * 0.8, lean * 0.32], [1.0, 0.0, lean]]:
				v.call(ca * (d + q[2]) - sa * q[1], q[0] * h, sa * (d + q[2]) + ca * q[1], Color(q[0], tint, 0.0))
			I.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3, o + 2, o + 4, o + 3])
		if flowers and (b == 2 or b == 3):   # five petals round a heart (a mesh of their own: most clumps have none)
			var q0 := P.size(); var cx := ca * (d + lean); var cz := sa * (d + lean); var rr := 0.13 if b == 2 else 0.09
			v.call(cx, h, cz, Color(0.55, 1, 1))
			for k in 10:
				var t := k / 10.0 * TAU; var q := rr * (1.0 if k % 2 == 0 else 0.55)
				v.call(cx + cos(t) * q, h + (0.03 if k % 2 == 0 else 0.0), cz + sin(t) * q, Color(1, 1, 1))
			for k in 10: I.append_array([q0, q0 + 1 + k, q0 + 1 + (k + 1) % 10])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	var nor := PackedVector3Array(); nor.resize(P.size()); nor.fill(Vector3.UP)
	arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = nor; arr[Mesh.ARRAY_TEX_UV2] = C; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return [m, r]

## what the shader knows of the field: heights, the ground's colours and where grass grows (V6.2 Meadow.build)
## g = the terrain grid {n, h: PackedFloat32Array, c: PackedByteArray (sRGB rgb + mud), ny: PackedFloat32Array (normal.y)}
func build(W, g: Dictionary, parent: Node3D) -> void:
	var L: Dictionary = LOOK.get(W.region.base, LOOK.spring)
	var n: int = g.n
	var nat := KsMath.nat()
	var A: PackedByteArray = nat.meadow(W, g.c, g.ny, n, L.k, W.map_seed * 7919, W.CASTLE_PLATEAU + 3.5) if nat else _field_gd(W, g, L)
	var img_h := Image.create_from_data(n, n, false, Image.FORMAT_RF, g.h.to_byte_array())
	var img_a := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, A)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = -99   # after the ink (-100), before every effect
	W.land_mat(mat); mat.set_shader_parameter("leaves", load("res://assets/world/flora/leaves.png"))
	mat.set_shader_parameter("mh", ImageTexture.create_from_image(img_h))
	mat.set_shader_parameter("ma", ImageTexture.create_from_image(img_a))
	var fl := KsMath.lin(L.fl); var tc := KsMath.lin(L.tint)
	mat.set_shader_parameter("u_mf", Vector4(fl.r, fl.g, fl.b, L.fr))
	mat.set_shader_parameter("u_mt", Vector4(tc.r, tc.g, tc.b, L.tk))
	mat.set_shader_parameter("u_mc", Vector4(0, 0, TILE, H))
	mmi = MultiMeshInstance3D.new()
	mmi.name = "meadow"
	mmi.multimesh = _clumps()
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 16384.0
	var fl_mi: MultiMeshInstance3D = mmi.duplicate(); fl_mi.name = "flowers"; fl_mi.multimesh = _mmf; mmi.add_child(fl_mi)
	parent.add_child(mmi)
	tier("high")

## the field's texture. KsLoad.meadow (native/src/ks_load.cpp) does the same: change both, then load_test
static func _field_gd(W, g: Dictionary, L: Dictionary) -> PackedByteArray:
	var n: int = g.n
	var A := PackedByteArray(); A.resize(n * n * 4)
	var noise := KsMath.Noise2D.new(W.map_seed * 7919)
	var c: PackedByteArray = g.c
	for j in n:
		for i in n:
			var k := j * n + i
			var x := -112.0 + i; var z := -112.0 + j
			var r := sqrt(x * x + z * z)
			var d: float = L.k * (1.0 - KsMath.sstep(0.1, 0.42, c[k * 4 + 3] / 255.0)) * KsMath.sstep(0.8, 0.92, g.ny[k]) \
				* (0.35 + 0.65 * KsMath.sstep(0.36, 0.6, KsMath.fbm2(noise, x * 0.06 + 9, z * 0.06 - 4, 2)))
			if r < W.CASTLE_PLATEAU + 3.5 or W.wet_at(x, z, 1.2):
				d = 0.0
			if d > 0.0:
				for p in W.plots:
					var q := Vector2(p.x - x, p.z - z).length()
					if q < 5.0:
						d *= KsMath.sstep(3.3, 5.0, q)
			for ch in 3:   # 255 * sqrt(linear colour)
				var s := c[k * 4 + ch] / 255.0
				var lin := s / 12.92 if s <= 0.04045 else pow((s + 0.055) / 1.055, 2.4)
				A[k * 4 + ch] = int(255.0 * sqrt(lin))
			A[k * 4 + 3] = int(255.0 * clampf(d, 0.0, 1.0))
	return A

## the clumps are the same on every map, so they are scattered once
static var _mm: MultiMesh
static var _mmf: MultiMesh   # their flowers, at the first fifth of the same places
static func _clumps() -> MultiMesh:
	if _mm: return _mm
	var res := _mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = res[0]
	mm.instance_count = N.ultra
	var nat := KsMath.nat()
	mm.buffer = nat.scatter(77, 48, N.ultra, TILE) if nat else _scatter_gd(res[1], N.ultra)   # (the blades drew 48 numbers)
	mm.custom_aabb = AABB(Vector3(-1e4, -500, -1e4), Vector3(2e4, 1000, 2e4))
	_mm = mm
	_mmf = mm.duplicate(); _mmf.instance_count = 0; _mmf.mesh = _mesh(true)[0]; _mmf.instance_count = N.ultra / 5; _mmf.buffer = mm.buffer.slice(0, N.ultra / 5 * 16)
	return mm

## one MultiMesh buffer: an identity transform and the offset (x, z, turn, random) per clump (the R2 sequence)
static func _scatter_gd(r: Callable, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize(n * 16)
	for i in n:
		var o := i * 16
		out[o] = 1.0; out[o + 5] = 1.0; out[o + 10] = 1.0
		out[o + 12] = fmod(i * 0.7548776662466927, 1.0) * TILE; out[o + 13] = fmod(i * 0.5698402909980532, 1.0) * TILE
		out[o + 14] = r.call() * TAU; out[o + 15] = r.call()
	return out

## how much grows on this quality tier (none on lite and low)
func tier(key: String) -> void: grow(N.get(key, 0))

var n_on := 0
func grow(n: int) -> void:
	n_on = n
	on = n > 0
	mmi.multimesh.visible_instance_count = maxi(1, n); _mmf.visible_instance_count = maxi(1, n / 5)
	mmi.visible = on

## each frame: the tile sits ahead of the camera (round what a bird's-eye camera looks at); none from high up.
## part = where the grass parts (the captain): Vector3(x, z, 1 if he stands in it).
func frame(W, cam: Camera3D, part := Vector3.ZERO) -> void:
	if not on or cam == null:
		return
	var p := cam.global_position
	var up: float = p.y - W.ground_y(p.x, p.z)
	mmi.visible = up < 46.0
	if not mmi.visible:
		return
	var f := -cam.global_basis.z
	var l := Vector2(f.x, f.z).length()
	if l == 0.0: l = 1.0
	var ah := minf(TILE * 0.42, up * l / -f.y) if f.y < -0.15 else TILE * 0.36
	mat.set_shader_parameter("u_mc", Vector4(p.x + f.x / l * ah, p.z + f.z / l * ah, TILE, H))
	mat.set_shader_parameter("u_mp", Vector4(part.x, part.y, part.z, 0.0))
