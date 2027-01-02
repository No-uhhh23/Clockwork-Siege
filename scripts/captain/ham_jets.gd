class_name HamJets
extends Node3D
## Four mini rocket engines in the back of the Great Warhammer (Jan 1, Noah: "rocket fire should shoot out of those 4 back exaust looking things whenever
## it swings"; Jan 2: blue, powerful and high definition, "but keep the trails they look awesome"). Two layers, both blue:
## the jets: short and hard, on the hammer itself, a hull round each and the gas inside followed by the shader (ham_jet.gdshader), round from every side;
## the trails: every bit of gas keeps the way it was blown, so four long plumes sweep round behind the head (ham_trail.gdshader), laid in the world.
## update() is told how hard they burn.

const SH := preload("res://shaders/fx/ham_jet.gdshader")
const NOZZLES: Array[Vector3] = [Vector3(-0.0915, 1.354, -0.32), Vector3(0.0915, 1.354, -0.32), Vector3(-0.0915, 1.126, -0.32), Vector3(0.0915, 1.126, -0.32)]   # assets/models/weapons/hammer4, in its own space
const MID := Vector3(0, 1.24, -0.4)
const LEN := 0.5         # a jet at full power, in the hammer's space (he is 1.5 times as big)
const RAD := 0.115       # the hull round it
const LEAN := 0.16       # the most its tip may hang back
const LIFE := 0.13       # s a bit of gas burns in the trails
const SPEED := 11.0      # m/s it leaves the nozzle with
const R := 0.1           # m: half a trail's width as it leaves
const RINGS := 48        # the trails' rings (as in ham_trail.gdshader)
const SIDES := 12
const SUB := 10          # steps laid between two frames: in a strike the head goes 2 m in one

static var _hull: ArrayMesh
static var _tube: ArrayMesh
var power := 0.0
var kick := 0.0          # 1 as they catch, gone in a tenth of a second: the jets leap out longer and brighter
var _mat := ShaderMaterial.new()
var _glow := ShaderMaterial.new()
var _plume := ShaderMaterial.new()
var _trails := MeshInstance3D.new()
var _gas := []           # oldest first: [time, strength, 4 x nozzle, the way out]
var _was: Variant = null
var _before := 0.0       # the power a frame ago: the gas swells and dies evenly, so a trail has no cut end
var _lean := Vector2.ZERO
var _shed := 0.0
var _lit := 0.0

static func fits(rig: CapRig) -> bool: return rig != null and rig.weapon != null and rig.weapon_id == "hammer4"

func _init() -> void:
	top_level = true; visible = false
	if _hull == null: _hull = _build(); _tube = _tubes()
	_mat.shader = SH; _mat.render_priority = 6; _glow.shader = preload("res://shaders/fx/ham_glow.gdshader"); _glow.render_priority = 5
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	for d in [[q, _glow], [_hull, _mat]]:
		var m := MeshInstance3D.new(); m.mesh = d[0]; m.material_override = d[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-1.5, -0.5, -2.0), Vector3(3, 3, 3)); add_child(m)
	_plume.shader = preload("res://shaders/fx/ham_trail.gdshader"); _plume.render_priority = 5
	_trails.mesh = _tube; _trails.visible = false; _trails.material_override = _plume; _trails.top_level = true; _trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trails.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000)); add_child(_trails)

## the four hulls in one mesh: CUSTOM-free, UV = the jet's own axis on the hammer, UV2.x = its seed
static func _build() -> ArrayMesh:
	var S := SurfaceTool.new(); S.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		var n := NOZZLES[j]
		var P := func(a: int, u: float, r: float) -> void:
			S.set_uv(Vector2(n.x, n.y)); S.set_uv2(Vector2(0.13 + j * 0.21, u)); S.add_vertex(Vector3(n.x + cos(a * TAU / 10.0) * r, n.y + sin(a * TAU / 10.0) * r, n.z))
		for a in 10:
			for t in [[a, 0.0, 1], [a + 1, 0.0, 1], [a, 1.0, 1], [a + 1, 0.0, 1], [a + 1, 1.0, 1], [a, 1.0, 1], [0, 0.0, 0], [a + 1, 0.0, 1], [a, 0.0, 1], [0, 1.0, 0], [a, 1.0, 1], [a + 1, 1.0, 1]]:
				P.call(t[0], t[1], RAD / cos(PI / 10.0) * t[2])
	return S.commit()

func clear() -> void: _gas.clear(); _trails.visible = false; _was = null; power = 0.0; _before = 0.0; kick = 0.0; _lean = Vector2.ZERO; visible = false

## the hammer as it is drawn now (world), how hard the engines should burn (0..1), the game's clock and step, the eye. F = FX (sparks, light) or null
func update(W: Transform3D, want: float, now: float, dt: float, eye: Vector3, F: Node = null) -> void:
	if dt > 0.0:
		if want > 0.9 and power < 0.5 and kick <= 0.0: kick = 1.0
		power = move_toward(power, want, dt * (30.0 if want > power else 11.0)); kick = move_toward(kick, 0.0, dt * 8.0)
		var to := Vector2.ZERO
		if _was != null and _was.origin.distance_to(W.origin) < 4.0:   # the gas blown out a moment ago still goes the way it was blown
			var v: Vector3 = (W * (MID + Vector3(0, 0, -LEN * 0.5)) - _was * (MID + Vector3(0, 0, -LEN * 0.5))) / dt
			var l := W.basis.inverse() * v * -0.012; to = Vector2(l.x, l.y).limit_length(LEAN)
		_lay(W, now, dt)
		_lean = _lean.lerp(to, 1.0 - exp(-dt * 26.0)); _was = W
		if power >= 0.35: _sparks(F, W, dt)
	while _gas.size() and now - _gas[0][0] > LIFE: _gas.pop_front()
	visible = power >= 0.01 or _gas.size() > 2
	if not visible: _trails.visible = false; return
	_draw(now, eye, W.basis.get_scale().x)
	global_transform = W
	var t := fposmod(now, 60.0); var l2 := LEN * (0.3 + 0.7 * power) * (1.0 + 0.35 * kick)
	_mat.set_shader_parameter("now", t); _mat.set_shader_parameter("power", power); _mat.set_shader_parameter("kick", kick)
	_mat.set_shader_parameter("len", l2); _mat.set_shader_parameter("lean", _lean * power)
	_glow.set_shader_parameter("power", power * (0.92 + 0.08 * sin(t * 83.0)) + kick * 0.6)

## the gas blown out since the last frame, in steps along the way the head came
func _lay(W: Transform3D, now: float, dt: float) -> void:
	var a: Transform3D = _was if _was != null else W
	if a.origin.distance_to(W.origin) > 4.0: a = W; _gas.clear()   # put somewhere else
	var p0 := _before; _before = power
	if maxf(power, p0) < 0.01: return
	var qa := a.basis.get_rotation_quaternion(); var qb := W.basis.get_rotation_quaternion(); var sc := W.basis.get_scale()
	var n := SUB if qa.angle_to(qb) > 0.12 else 3
	for i in range(1, n + 1):
		var k := float(i) / n
		var T := Transform3D(Basis(qa.slerp(qb, k)).scaled_local(sc), a.origin.lerp(W.origin, k))
		_gas.append([now - dt * (1.0 - k), lerpf(p0, power, k), T * NOZZLES[0], T * NOZZLES[1], T * NOZZLES[2], T * NOZZLES[3], -T.basis.z.normalized()])

func _draw(now: float, _eye: Vector3, s: float) -> void:
	var n := _gas.size(); _trails.visible = n > 3
	if n < 4: return
	var out := PackedVector4Array(); var refs := PackedVector3Array()
	for j in 4:
		var P := PackedVector3Array(); P.resize(RINGS); var W := PackedFloat32Array(); W.resize(RINGS)
		for i in RINGS:   # newest first, as many steps whatever the frame rate
			var f := (1.0 - float(i) / (RINGS - 1)) * (n - 1); var i0 := mini(int(f), n - 2); f -= i0
			var g: Array = _gas[i0]; var h: Array = _gas[i0 + 1]
			var ag := now - float(g[0]); var ah := now - float(h[0]); var age := lerpf(ag, ah, f)
			P[i] = (g[2 + j] + g[6] * (SPEED * ag * (1.0 - 0.3 * ag / LIFE))).lerp(h[2 + j] + h[6] * (SPEED * ah * (1.0 - 0.3 * ah / LIFE)), f)
			W[i] = floorf(clampf(age / LIFE, 0.0, 1.0) * 1000.0) + 0.99 * clampf(lerpf(g[1], h[1], f), 0.0, 1.0)
		for t in 5:   # the head's way is known only once a frame: round off its corners
			var q := P[0]
			for i in range(1, RINGS - 1):
				var o := P[i]; P[i] = o * 0.5 + (q + P[i + 1]) * 0.25; q = o
		var ref := Vector3.ZERO   # square to the plane the trail bends in
		for i in range(4, RINGS - 4, 4): ref += (P[i] - P[i - 4]).cross(P[i + 4] - P[i])
		if ref.length_squared() < 1e-9: ref = (P[RINGS - 1] - P[0]).cross(Vector3(0.3, 1.0, 0.2))
		refs.append(ref.normalized() if ref.length_squared() > 1e-12 else Vector3.UP)
		for i in RINGS: out.append(Vector4(P[i].x, P[i].y, P[i].z, W[i]))
	_plume.set_shader_parameter("path", out); _plume.set_shader_parameter("square", refs)
	_plume.set_shader_parameter("now", fposmod(now, 60.0)); _plume.set_shader_parameter("size", R * s)

## four tubes, bent by ham_trail.gdshader along the gas: VERTEX = (round about, ring, trail)
static func _tubes() -> ArrayMesh:
	var S := SurfaceTool.new(); S.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		for i in RINGS:
			for a in SIDES + 1: S.add_vertex(Vector3(TAU * a / SIDES, i, j))
		for i in RINGS - 1:
			for a in SIDES:
				var o := (j * RINGS + i) * (SIDES + 1) + a
				for k: int in [o, o + 1, o + SIDES + 1, o + 1, o + SIDES + 2, o + SIDES + 1]: S.add_index(k)
	return S.commit()

func _sparks(F: Node, W: Transform3D, dt: float) -> void:
	if F == null: return
	var out := -W.basis.z.normalized(); var s := W.basis.get_scale().x
	_shed += dt * 46.0 * power + (10.0 if kick == 1.0 else 0.0)
	while _shed > 1.0:
		_shed -= 1.0
		var p := W * NOZZLES[randi() % 4] + out * LEN * s * randf_range(0.2, 0.8); var d := out * randf_range(5.0, 11.0) + Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5) * 3.0
		F.add.add(p.x, p.y, p.z, d.x, d.y, d.z, randf_range(0.08, 0.2), 0.05, 0.012, [1.6, 3.0, 5.0], 1.0, [0.15, 0.6, 3.0], 3.0, 1.5)
	_lit -= dt
	if _lit <= 0.0:
		_lit = 0.045; var c := W * (MID + Vector3(0, 0, -0.25)); var k := power * (1.0 + kick)
		F.light(c.x, c.y, c.z, 7.0, [0.5 * k, 1.5 * k, 3.4 * k], 0.1)
