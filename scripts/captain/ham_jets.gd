class_name HamJets
extends MeshInstance3D
## Four mini rocket engines in the back of the Great Warhammer (Jan 1, Noah: "rocket fire should shoot out of those 4 back exaust looking things whenever
## it swings"). They light as he coils, roar through the strike and cough out after it; update() is told how hard they burn. Every bit of
## gas keeps the way it was blown, so the plumes sweep round behind the head in an arc. Drawn in the world in one mesh: shaders/fx/ham_jet.gdshader.

const SH := preload("res://shaders/fx/ham_jet.gdshader")
const NOZZLES: Array[Vector3] = [Vector3(-0.0915, 1.354, -0.32), Vector3(0.0915, 1.354, -0.32), Vector3(-0.0915, 1.126, -0.32), Vector3(0.0915, 1.126, -0.32)]   # assets/models/weapons/hammer4, in its own space
const LIFE := 0.13       # s a bit of gas burns
const SPEED := 11.0      # m/s it leaves the nozzle with
const R := 0.1           # m: half the plume's width as it leaves
const SUB := 10          # steps laid between two frames: in a strike the head goes 2 m in one

var power := 0.0
var _im := ImmediateMesh.new()
var _mat := ShaderMaterial.new()
var _gas := []           # oldest first: [time, strength, 4 x nozzle, the way out]
var _was: Variant = null
var _shed := 0.0
var _lit := 0.0

static func fits(rig: CapRig) -> bool: return rig != null and rig.weapon != null and rig.weapon_id == "hammer4"

func _init() -> void:
	mesh = _im; _mat.shader = SH; _mat.render_priority = 6; material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; top_level = true
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))

func clear() -> void:
	_gas.clear(); _was = null; power = 0.0; _im.clear_surfaces()

## the hammer as it is drawn now (world), how hard the engines should burn (0..1), the game's clock and step, the eye. F = FX (sparks, light) or null
func update(W: Transform3D, want: float, now: float, dt: float, eye: Vector3, F: Node = null) -> void:
	if dt > 0.0:
		power = move_toward(power, want, dt * (22.0 if want > power else 14.0))
		if power < 0.01 and _gas.is_empty(): _was = null; _im.clear_surfaces(); return
		var a: Transform3D = _was if _was != null else W
		if a.origin.distance_to(W.origin) > 4.0: a = W; _gas.clear()   # put somewhere else
		_was = W
		var qa := a.basis.get_rotation_quaternion(); var qb := W.basis.get_rotation_quaternion(); var sc := W.basis.get_scale()
		var n := SUB if qa.angle_to(qb) > 0.12 else 3
		if power >= 0.01:
			for i in range(1, n + 1):
				var k := float(i) / n
				var T := Transform3D(Basis(qa.slerp(qb, k)).scaled_local(sc), a.origin.lerp(W.origin, k))
				var g := [now - dt * (1.0 - k), power, T * NOZZLES[0], T * NOZZLES[1], T * NOZZLES[2], T * NOZZLES[3], -T.basis.z.normalized()]
				_gas.append(g)
			_sparks(F, W, dt)
	while _gas.size() and now - _gas[0][0] > LIFE: _gas.pop_front()
	_draw(W, now, eye)

func _draw(W: Transform3D, now: float, eye: Vector3) -> void:
	_im.clear_surfaces(); _mat.set_shader_parameter("now", fposmod(now, 60.0))
	var out := -W.basis.z.normalized(); var s := W.basis.get_scale().x
	for j in 4:
		var seed_ := 0.13 + j * 0.21
		if _gas.size() > 2:
			var P := PackedVector3Array(); P.resize(_gas.size())
			for i in _gas.size():
				var g: Array = _gas[i]; var a: float = now - g[0]
				P[i] = g[2 + j] + g[6] * (SPEED * a * (1.0 - 0.3 * a / LIFE))
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in range(P.size() - 1, -1, -1):
				var u: float = clampf((now - _gas[i][0]) / LIFE, 0.0, 1.0)
				var along := P[maxi(i - 1, 0)] - P[mini(i + 1, P.size() - 1)]
				_pair(P[i], along, eye, R * s * (0.55 + 1.5 * smoothstep(0.0, 0.6, u)) * (0.35 + 0.65 * float(_gas[i][1])), u, 0.0, seed_, _gas[i][1])
			_im.surface_end()
		if power < 0.03: continue
		var p := W * NOZZLES[j]; var l := 0.42 * s * (0.35 + 0.65 * power) * (0.9 + 0.1 * sin(now * 97.0 + j * 2.0))
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 5: _pair(p + out * l * i / 4.0, out, eye, 0.052 * s, i / 4.0, 1.0, seed_, power)
		_im.surface_end()
	if power < 0.03: return
	var c := W * Vector3(0, 1.24, -0.42); var f := (eye - c).normalized(); var side := f.cross(Vector3.UP).normalized(); var up := side.cross(f)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for q in [[-1, 0], [1, 0], [-1, 1], [1, 1]]:
		_im.surface_set_color(Color(1, 1, 1, power)); _im.surface_set_uv(Vector2(q[0], q[1])); _im.surface_set_uv2(Vector2(2, 0))
		_im.surface_add_vertex(c + f * 0.2 + (side * q[0] + up * (q[1] * 2.0 - 1.0)) * 0.85 * s)
	_im.surface_end()

func _pair(p: Vector3, along: Vector3, eye: Vector3, half: float, v: float, kind: float, seed_: float, k: float) -> void:
	var side := along.cross(eye - p); var l := side.length()
	side = side / l if l > 1e-5 else Vector3.UP
	for x in [-1.0, 1.0]:
		_im.surface_set_color(Color(1, 1, 1, k)); _im.surface_set_uv(Vector2(x, v)); _im.surface_set_uv2(Vector2(kind, seed_))
		_im.surface_add_vertex(p + side * half * x)

func _sparks(F: Node, W: Transform3D, dt: float) -> void:
	if F == null or power < 0.35: return
	var out := -W.basis.z.normalized()
	_shed += dt * 55.0 * power
	while _shed > 1.0:
		_shed -= 1.0
		var p := W * NOZZLES[randi() % 4] + out * 0.25; var d := out * randf_range(4.0, 9.0) + Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5) * 2.5
		F.add.add(p.x, p.y, p.z, d.x, d.y, d.z, randf_range(0.18, 0.4), 0.075, 0.02, [4.0, 1.7, 0.45], 1.0, [2.0, 0.4, 0.06], 5.0, 1.5)
	_lit -= dt
	if _lit <= 0.0:
		_lit = 0.045; var c := W * Vector3(0, 1.24, -0.6)
		F.light(c.x, c.y, c.z, 6.0, [2.6 * power, 1.15 * power, 0.35 * power], 0.1)
