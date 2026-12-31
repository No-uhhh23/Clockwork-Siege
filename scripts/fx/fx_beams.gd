class_name FxBeams
extends RefCounted
## Every beam that keeps burning (hold) and the rings round every beam (FX.beams). A held beam is drawn once a frame, where it is NOW: down the gun's own
## barrel when it has one, so nothing of it stays behind when the gun turns. Its rings live ON it (metres from the mouth, not places in the world):
## a few, slow, big and small by turns, swaying, and each one bursts on what the beam hits. Noah, Dec 26, 2026: "I want them to stay centered around
## the beam no matter where it goes, and move towards the enemy and undulate"; "there shouldn't be so many", "slower", "of varying size".
##   hold(key, a, b, layers [[width, colour] ...], ring colour, power 0..1.5, {ttl, gun (a Tower), fade, fin, rings}): call it every step the beam burns
##   flash(a, b, colour, power, life): the rings of a beam that is one flash (a ray, a rail shot); they go out with it

const SH := preload("res://shaders/fx/fx_beam_ring.gdshader")
const CAP := 160
const SIZE := [1.0, 0.5, 0.76, 0.38, 0.9, 0.6]   # by turns
const GAP := [1.0, 0.72, 1.2, 0.8, 1.1]
const SPEED := 9.0          # m/s at the mouth, + 4 at full power
const MOST := 5             # rings on one beam
const OUT := 0.11           # s a beam takes to go out

var fx: Node
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var held := {}              # key -> beam
var flashes: Array = []
var n := 0                  # rings drawn this frame
var at := PackedVector3Array()   # where (their middles)

func _init(owner: Node, parent: Node) -> void:
	fx = owner
	var V := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var N := 56
	for i in N + 1:
		for s in [1.0, -1.0]: V.append(Vector3.ZERO); U.append(Vector2(float(i) / N, s))
		if i < N: I.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var box := AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000)); m.custom_aabb = box
	var mat := ShaderMaterial.new(); mat.shader = SH; mat.render_priority = 7
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = CAP; mm.visible_instance_count = 0; mm.custom_aabb = box
	mmi = MultiMeshInstance3D.new(); mmi.name = "BeamRings"; mmi.multimesh = mm; mmi.material_override = mat; mmi.custom_aabb = box
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.visible = false
	parent.add_child(mmi); at.resize(CAP)

func clear() -> void:
	held.clear(); flashes.clear(); n = 0; mm.visible_instance_count = 0; mmi.visible = false

func hold(key: Variant, a: Vector3, b: Vector3, layers: Array, col: Array, power: float, o := {}) -> void:
	var B: Dictionary = held.get(key, {})
	if B.is_empty(): B = {"r": [], "i": randi() % SIZE.size(), "next": 0.0, "t": randf() * 6.0}; held[key] = B
	B.a = a; B.b = b; B.layers = layers; B.col = col; B.p = clampf(power, 0.0, 1.5); B.left = float(o.get("ttl", 0.06)); B.gun = o.get("gun")
	B.fade = float(o.get("fade", 0.0)); B.fin = float(o.get("fin", 0.0)); B.most = int(o.get("rings", MOST))

func flash(a: Vector3, b: Vector3, col: Array, power: float, life: float) -> void:
	var L := a.distance_to(b)
	if L < 2.0 or flashes.size() >= (14 if fx.k < 0.7 else 40): return
	flashes.append({"a": a, "b": b, "L": L, "col": col, "p": power, "life": life, "t": 0.0, "i": randi() % SIZE.size(), "n": clampi(roundi(1.0 + L / 11.0 + power), 1, 4)})

## one frame (FX.update, after everything has moved and aimed)
func update(dt: float) -> void:
	if held.is_empty() and flashes.is_empty():
		if n: n = 0; mm.visible_instance_count = 0; mmi.visible = false
		return
	if dt <= 0.0: return   # held still: last frame's beams stand
	n = 0
	for key in held.keys():
		if not _held(held[key], dt): held.erase(key)
	var keep: Array = []
	for f in flashes:
		f.t += dt
		if f.t >= f.life: continue
		keep.append(f)
		var u: float = f.t / f.life; var d: Vector3 = (f.b - f.a) / f.L; var c: float = minf(1.0, (1.0 - u) * 1.6)
		for i in int(f.n):
			var s: float = f.L * (0.12 + 0.62 * i / f.n) + SPEED * f.t
			if s < f.L: _ring(f.a + d * s, d, (0.2 + SIZE[(f.i + i) % SIZE.size()] * (0.36 + 0.44 * f.p)) * (0.55 + 0.6 * sqrt(u)), 0.03 + 0.024 * f.p, f.t * 9.0 + i * 2.1, f.col, c * 0.7 * FxRibbons.open_at(s, f.L, u))
	flashes = keep
	mm.visible_instance_count = n; mmi.visible = n > 0

func _held(B: Dictionary, dt: float) -> bool:
	B.left -= dt
	var k: float = 1.0 if B.left > 0.0 else 1.0 + B.left / OUT
	if k <= 0.0: return false
	var a: Vector3 = B.a; var b: Vector3 = B.b
	if is_instance_valid(B.gun) and B.gun.bore() and is_instance_valid(B.gun.model.gunG) and B.gun.model.gunG.is_inside_tree():   # the gun may have turned since the step that lit it
		var d0 := a.distance_to(b); a = Vector3(B.gun.muzzle_x, B.gun.muzzle_y, B.gun.muzzle_z); b = B.gun.barrel_pt(d0)
	var L := a.distance_to(b)
	if L < 0.3: return true
	for l in B.layers: fx.beam(a.x, a.y, a.z, b.x, b.y, b.z, l[0] * (0.4 + 0.6 * k), [l[1][0] * k, l[1][1] * k, l[1][2] * k], 0.001, B.fade, B.fin, 1.0 + 0.35 * (1.0 - k))   # out of a point at the mouth; when it goes out, the point runs down it
	var p: float = B.p; var d := (b - a) / L; var w0: float = B.layers[0][0] if B.layers.size() else 0.1
	B.t += dt; B.next -= dt * (SPEED + 4.0 * p)
	if B.next <= 0.0 and k >= 1.0:
		B.next = maxf(6.5, L / float(B.most)) * GAP[B.i % GAP.size()]
		if B.r.size() < B.most and L > 2.0: B.r.append([0.0, SIZE[B.i % SIZE.size()], randf() * TAU])
		B.i += 1
	var end: float = L * (1.0 - 0.6 * B.fade); var keep: Array = []
	for q in B.r:
		q[0] += dt * (SPEED + 4.0 * p) * (1.15 - 0.25 * q[1])   # the big ones roll on a little slower
		if q[0] >= end:
			if B.fade <= 0.0 and k >= 1.0: fx.glow(b.x, b.y, b.z, 0.9 + 1.3 * q[1] * (0.6 + p * 0.5), [B.col[0] * 0.8, B.col[1] * 0.8, B.col[2] * 0.8], 0.14)
			continue
		keep.append(q)
		var s: float = q[0]; var grow := smoothstep(-0.6, 4.0, s); var swell := 1.0 + 0.16 * sin(s * 0.85 - B.t * 5.0 + q[2])   # the wave runs along the beam
		var r: float = (w0 * 1.6 + q[1] * (0.42 + 0.38 * p)) * grow * swell
		_ring(a + d * s, d, r, (0.03 + 0.04 * q[1]) * (0.8 + 0.4 * p), B.t * 4.5 + q[2], B.col, k * clampf((s - 0.35 * L * (1.0 - k)) * 0.8, 0.0, 1.0) * clampf((end - s) / (0.2 * L if B.fade > 0.0 else 0.8), 0.0, 1.0))
	B.r = keep
	return true

func _ring(c: Vector3, d: Vector3, r: float, w: float, ph: float, col: Array, br: float) -> void:
	if n >= CAP or br <= 0.01: return
	mm.set_instance_transform(n, Transform3D(Vector3(c.x, d.x, ph), Vector3(c.y, d.y, 1.0), Vector3(c.z, d.z, br), Vector3(r, w, 0.0)))
	mm.set_instance_color(n, Color(col[0], col[1], col[2], 1.0))
	at[n] = c; n += 1
