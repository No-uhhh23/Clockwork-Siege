extends MeshInstance3D
## The slash his charged dash throws (Dec 30, Noah: "a lot higher quality looking and wider"). It flies, cuts and is drawn here, so what is seen is
## what is hit: the front is one arc, `front(s)` m behind its middle at s m to the side, and every foe the arc passes over is cut once.
## (Before, it was a Combat shot: a flat white model, and foes more than 1.5 m off its middle were never looked for.)
## Look: shaders/fx/cap_slash.gdshader. The heavenly pair throws two, crossed; only the first of them cuts.

const SH := preload("res://shaders/fx/cap_slash.gdshader")
const A := 1.12              # as in the shader
const OPEN := 0.09           # s in which it opens to its full width
const FADE := 0.32           # s it takes to blow away, still flying
const LOOKS := [             # by the sword's form: heart, body, deep
	[Color(1, 1, 1), Color(0.3, 0.86, 1.0), Color(0.02, 0.27, 0.42)],
	[Color(1, 1, 1), Color(0.3, 0.86, 1.0), Color(0.0, 0.24, 0.42)],
	[Color(1, 0.98, 0.9), Color(1.0, 0.62, 0.1), Color(0.5, 0.17, 0.0)],
	[Color(0.95, 0.98, 1), Color(0.2, 0.46, 1.0), Color(0.02, 0.06, 0.5)],
	[Color(1, 0.96, 0.88), Color(1.0, 0.3, 0.16), Color(0.4, 0.01, 0.03)]]
static var _mesh: ArrayMesh

var C: Node
var o := {}                  # the throw: { x, z, dx, dz, w (half width), range, speed, form, shot (a Combat shot that carries the damage), full (how many foes it cuts before it breaks), skew, pair, lift, cuts }
var t := 0.0
var run := 0.0
var dead := -1.0             # s since it began to blow away
var mat := ShaderMaterial.new()
var _shed := 0.0
var _mark := 0.0
var _n := 0                  # foes cut

static func sheet() -> ArrayMesh:
	if _mesh: return _mesh
	var P := PackedVector3Array(); var U := PackedVector2Array(); var V := PackedVector2Array(); var I := PackedInt32Array()
	for part in [2, 0, 1]:   # (in the order they are drawn)
		var nu := 56; var nv: int = [10, 2, 6][part]; var at0 := P.size()
		for j in nv + 1:
			for i in nu + 1:
				P.append(Vector3.ZERO); U.append(Vector2(sin((float(i) / nu * 2.0 - 1.0) * PI * 0.5), float(j) / nv if part == 0 else j - 1.0 if part == 1 else -0.3 + 1.8 * j / nv)); V.append(Vector2(part, 0))
		for j in nv:
			for i in nu:
				var k := at0 + j * (nu + 1) + i
				I.append_array(PackedInt32Array([k, k + 1, k + nu + 1, k + 1, k + nu + 2, k + nu + 1]))
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = V; a[Mesh.ARRAY_INDEX] = I
	_mesh = ArrayMesh.new(); _mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_mesh.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	return _mesh

func _init(cap: Node = null, throw := {}) -> void:
	C = cap; o = throw
	mesh = sheet(); mat.shader = SH; mat.render_priority = 8; material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = _mesh.custom_aabb
	if o.is_empty(): mat.set_shader_parameter("power", 0.0); return   # (KsWarm: drawn once, unseen)
	var L: Array = LOOKS[clampi(int(o.form), 0, 4)]
	for i in 3: mat.set_shader_parameter(["heart", "body", "deep"][i], L[i])
	mat.set_shader_parameter("seed", randf() * 60.0); mat.set_shader_parameter("dir", Vector2(o.dx, o.dz))
	_draw()

func half_w() -> float: return float(o.w) * (0.35 + 0.65 * sqrt(clampf(t / OPEN, 0.0, 1.0)))
const SAG := 0.82            # how far the horns trail behind the bow, in half widths
static func back_of(s: float, hw: float) -> float:   # m the front at s m to the side trails its middle
	return (1.0 - sqrt(maxf(0.0, 1.0 - pow(clampf(s / hw, -1.0, 1.0) * sin(A), 2.0)))) / (1.0 - cos(A)) * hw * SAG
func front_of(s: float, hw: float) -> float:   # the same for the one he threw: its slant counted in, and of a crossed pair the one that is ahead there
	return back_of(s, hw) - (absf(s * o.skew) if o.get("pair", false) else s * o.skew)

## one step; false once it is gone
func step(dt: float) -> bool:
	if dt <= 0.0: return true
	var r0 := run; var w0 := half_w()
	t += dt; run += float(o.speed) * dt * (1.0 if dead < 0.0 else 0.6)
	if dead >= 0.0:
		dead += dt
		if dead >= FADE and _due.is_empty(): return false
	else:
		if o.cuts: _cut(r0, w0)
		if run >= float(o.range): dead = 0.0
		_leave(run - r0)
	_deal()
	_draw()
	return true

func _draw() -> void:
	var hw := half_w(); var cx: float = o.x + o.dx * run; var cz: float = o.z + o.dz * run; var sk: float = o.skew
	var deep := (1.2 + hw * 0.72) * (0.3 + 0.7 * minf(1.0, t / 0.16))
	var g := PackedFloat32Array(); g.resize(36)
	for i in 9:   # the field under it, as the shader's shape() lays it
		var u := i / 4.0 - 1.0; var s := sin(u * A) / sin(A) * hw; var b := back_of(s, hw) - sk * s; var th := pow(maxf(0.0, 1.0 - u * u), 0.8)
		for j in 4:
			var bk := b + (j * 0.6 - 0.3) * maxf(0.3, th) * deep
			g[j * 9 + i] = C.ground_y(cx - o.dx * bk + o.dz * s, cz - o.dz * bk - o.dx * s)
	mat.set_shader_parameter("at", Vector3(cx, 0, cz)); mat.set_shader_parameter("ground", g)
	mat.set_shader_parameter("half_w", hw); mat.set_shader_parameter("sag", hw * SAG); mat.set_shader_parameter("depth", deep)
	mat.set_shader_parameter("skew", sk); mat.set_shader_parameter("run", run); mat.set_shader_parameter("lift", o.get("lift", 0.5))
	mat.set_shader_parameter("power", minf(1.0, t / 0.04) * (1.0 if dead < 0.0 else 1.0 - pow(minf(1.0, dead / FADE), 2.0))); mat.set_shader_parameter("torn", 0.0 if dead < 0.0 else minf(1.0, dead / FADE))

## the foes the arc passed over in this step, the nearest first. At most AT_ONCE of them are dealt with in one frame: a hundred deaths in the same
## one would be a long frame (10 ms on 400 weak foes); the others follow in the next ones, a blink later
const AT_ONCE := 10
var _due := []
var _wood := {}   # trees it has met
func _cut(r0: float, w0: float) -> void:
	var Cb: Node = C._n("Combat")
	if Cb == null or not Cb.has_method("near"): return
	var had: Dictionary = o.shot.hit; var hw := half_w(); var hits := []
	var ox: float = o.x; var oz: float = o.z; var dx: float = o.dx; var dz: float = o.dz; var sag := hw * (SAG + absf(o.skew))
	var mid := (run + r0) * 0.5 - sag * 0.5
	for e in Cb.near(ox + dx * mid, oz + dz * mid, hw * 1.25 + (run - r0) * 0.5 + 1.0):
		var ex: float = e.x - ox; var ez: float = e.z - oz; var f := ex * dx + ez * dz
		var big: bool = C.ev(e, "big", false)
		if not big and (f > run + 2.0 + hw * 0.1 or f < r0 - sag - 3.0): continue
		if had.has(e) or not C.ev(e, "alive", true) or C.ev(e, "untargetable", false): continue
		if C.ev(e, "smoke", false) and float(C.ev(e, "reveal_t", 0.0)) <= 0.0: continue
		if big: continue   # (below)
		var s := ex * dz - ez * dx
		var s1 := clampf(s, -hw, hw); var bk := front_of(s1, hw); var def = C.ev(e, "def"); var r: float = float(C.ev(def, "rad", 0.8)) * 0.62
		if absf(s) > hw + r or f > run - bk + r + 0.25 or f < r0 - front_of(s1, w0) - r - 0.6: continue
		var hy: float = C.ground_y(e.x, e.z) + 1.0
		if hy < e.y - 0.2 or hy > e.y + float(C.ev(def, "center", 0.6)) * 2.0 + 0.6: continue
		had[e] = true; hits.append([f, e, e.x - dx * r * 0.5, hy, e.z - dz * r * 0.5])
	for e in Cb.bigs:   # the great ones, by their hulls
		if had.has(e) or not e.alive or e.untargetable or (e.smoke and e.reveal_t <= 0.0): continue
		var s := clampf((e.x - ox) * dz - (e.z - oz) * dx, -hw, hw); var bk := front_of(s, hw); var ax := ox + dz * s; var az := oz - dx * s
		var q: Array = Cb.hull_hit(e, ax + dx * (r0 - bk), az + dz * (r0 - bk), ax + dx * (run - bk), az + dz * (run - bk), 0.4)
		if q.is_empty(): continue
		var hy: float = C.ground_y(q[0], q[1]) + 1.0
		if hy < e.y - 0.3 or hy > e.y + float(Cb.hull(e).y1) + 0.5: continue
		had[e] = true; hits.append([run, e, q[0], hy, q[1]])
	var Fl: Variant = C._n("World").get("fell") if C._n("World") else null
	if Fl: var ce := Vector3(ox + dx * run, C.ground_y(ox + dx * run, oz + dz * run) + 0.9, oz + dz * run); var ar := Vector3(dz, 0, -dx) * hw; Fl.cut(ce - ar - Vector3(dx, 0, dz) * sag * 0.5, ce + ar - Vector3(dx, 0, dz) * sag * 0.5, Vector2(dx, dz), 2.5, _wood)
	hits.sort_custom(func(a, b): return a[0] < b[0])
	_due.append_array(hits)

func _deal() -> void:
	if _due.is_empty(): return
	var Cb: Node = C._n("Combat"); var p: Object = o.shot
	var full: float = o.dmg
	var now := _due.slice(0, AT_ONCE); _due = _due.slice(AT_ONCE)
	for h in now:
		if not C.ev(h[1], "alive", true): continue
		p.x = h[2]; p.y = h[3]; p.z = h[4]
		if _n >= int(o.full):   # its force is spent: it breaks up here, and nothing past it is cut
			_due.clear(); if dead < 0.0: dead = 0.0
			return
		p.dmg = full; _n += 1; p.pierce = 99
		Cb.hit_enemy(p, h[1], h[2], h[3], h[4])
		if _n <= 10:   # the cut itself, laid along the arc
			var L: Color = LOOKS[clampi(int(o.form), 0, 4)][1]; var rr := 0.9 + 0.5 * float(C.ev(h[1], "scale", 1.0)); var up := 0.15
			C.fxa(&"rib", [[h[2] - o.dz * rr, h[3] - up, h[4] + o.dx * rr, h[2], h[3] + 0.05, h[4], h[2] + o.dz * rr, h[3] + up, h[4] - o.dx * rr], 0.05, [L.r * 2.6, L.g * 2.6, L.b * 2.6], 0.16, 2])

var _dirt := []
func _dust() -> Array:   # the colour of the field it flies over
	if _dirt.is_empty():
		var G: Node = C._n("Ground"); var c: Variant = G.dirt() if G and G.has_method("dirt") else null
		_dirt = [c[0] * 0.7 + 0.15, c[1] * 0.7 + 0.15, c[2] * 0.7 + 0.14] if c is Array and c.size() >= 3 else [0.6, 0.58, 0.5]
	return _dirt

## what it leaves on its way: grass and dust thrown up behind it, motes torn off its edge, light on the field
func _leave(d: float) -> void:
	var hw := half_w(); var L: Color = LOOKS[clampi(int(o.form), 0, 4)][1]; var F: Node = C._n("FX")
	if F == null or not o.cuts: return
	var own: bool = F.get("pri") != null
	if own: F.pri += 1   # (his own blow: not thinned out in a crowd)
	_shed += d
	while _shed > 0.55:
		_shed -= 0.55
		var u := randf_range(-0.92, 0.92); var s := u * hw; var b := front_of(s, hw) + 0.3
		var px: float = o.x + o.dx * (run - b) + o.dz * s; var pz: float = o.z + o.dz * (run - b) - o.dx * s; var gy: float = C.ground_y(px, pz)
		C.fxa(&"alpha", [px, gy + 0.2, pz, o.dx * 3.0 + o.dz * u * 2.5, 1.0, o.dz * 3.0 - o.dx * u * 2.5, 0.6, 0.6, 2.0, _dust(), 0.13, null, -0.3, 2.5, 0.0, randf() * 6.0, 0.4])
		C.fxa(&"add", [px, gy + 0.5 + randf() * 0.8, pz, o.dx * 7.0 + o.dz * u * 4.0, 0.6 + randf() * 2.0, o.dz * 7.0 - o.dx * u * 4.0, 0.3 + randf() * 0.2, 0.13, 0.02, [L.r * 3.0, L.g * 3.0, L.b * 3.0], 0.9])
	_mark += d
	if _mark > 2.4:
		_mark = 0.0
		var mx: float = o.x + o.dx * run; var mz: float = o.z + o.dz * run
		C.fx(&"light", [mx, C.ground_y(mx, mz) + 1.2, mz, 5.0 + hw * 0.6, [L.r * 2.4, L.g * 2.4, L.b * 2.4], 0.16])
	if own: F.pri -= 1
