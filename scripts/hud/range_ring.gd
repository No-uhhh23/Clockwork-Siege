extends Node3D
## V6.2 RangeRing (game.js ~28537, batch 42): the reach of the selected tower (strategic view) or of the tower you are in, drawn
## on the ground: a band at the edge, a faint fill, a dashed inner band for a minimum range. Depth-tested, so towers, walls
## and hills in front hide it, plus a faint copy drawn on top (RANGE_GHOST) so the hidden part still reads.
## Hud owns one (Hud.ring, a child of the Hud autoload: a Node3D there draws in the root viewport's 3D world) and calls
## update() every frame.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const N := 160
const RANGE_GHOST := 0.1
var mesh: MeshInstance3D       # the band at the reach
var inner: MeshInstance3D      # a dashed band at the minimum range (mortars...)
var fill: MeshInstance3D       # the faint disc
var ghost: MeshInstance3D      # the band drawn through everything (RANGE_GHOST)
var ghost_in: MeshInstance3D
var key := ""
var shown: Variant = null      # the tower whose reach is drawn (tests read it)

func _init() -> void:
	name = "RangeRing"
	mesh = _mi(true, 0.6, 6); inner = _mi(true, 0.45, 6); fill = _mi(true, 0.08, 5)
	ghost = _mi(false, RANGE_GHOST, 4); ghost_in = _mi(false, RANGE_GHOST, 4)
	for m in [mesh, inner, fill, ghost, ghost_in]: add_child(m)
	visible = false

func _mi(depth: bool, a: float, prio: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.no_depth_test = not depth
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.albedo_color = Color(1, 1, 1, a)
	mat.render_priority = prio
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 16384   # V6.2 frustumCulled = false
	return m

## where a tower really reaches: {x, z, r, min_r} (V6.2 RangeRing.reach)
static func reach(t: Variant) -> Dictionary:
	var st: Dictionary = t.st if t.get("st") is Dictionary else {}
	if st.get("kind") == "units" and Nb.node("Units"):
		var c: Variant = Nb.do("Units", "area_center", [t], null)
		if c == null: c = {"x": t.x, "z": t.z}
		return {"x": float(Nb.gv(c, "x", t.x)), "z": float(Nb.gv(c, "z", t.z)), "r": float(Nb.do("Units", "area_r", [t], _range(t))), "min_r": 0.0}
	var r := _range(t)
	if t.get("possessed") and Nb.v("Possess", "active") == t and st.get("kind") == "beam": r = r * 1.3 + 2
	return {"x": float(t.x), "z": float(t.z), "r": r, "min_r": float(st.get("minR", 0.0))}

static func _range(t: Variant) -> float:
	if t is Object and t.has_method("range_"): return float(t.range_())
	return float(Nb.gv(t, "range", 10.0))

## in a tower: is the aim point inside the reach? (V6.2 RangeRing.inReach)
static func in_reach(t: Variant, pt: Variant) -> bool:
	if t == null or pt == null: return true
	var R := reach(t)
	var d := Vector2(float(pt.x) - R.x, float(pt.z) - R.z).length()
	return d <= R.r + 2.5 and d >= R.min_r - 0.5

## which tower's reach shows now: the one you are in (not a barracks you lead on foot), else the selected one in the map view
func pick() -> Variant:
	var P: Variant = Nb.v("Possess", "active")
	var t: Variant = null
	if P != null and not (str(P.get("branch")) == "A" and Nb.v("Captain", "cmd") == P): t = P
	else:
		var s: Variant = Nb.v("Hud", "sel")
		if s is Object and s is Tower and str(Nb.v("Cam", "mode", "strategic")) in ["strategic", "castle"]: t = s
	if t != null and (not t.get("form") or t.get("broken") or not Nb.v("Battle", "active", false)): t = null
	return t

static func _gy(x: float, z: float, up: float) -> float:
	var W := Nb.node("World")
	if W == null: return up
	return maxf(float(W.height(x, z)), float(W.get("water_y"))) + up

func _band(cx: float, cz: float, r: float, w: float, dash: bool) -> ArrayMesh:
	var v := PackedVector3Array(); v.resize((N + 1) * 2)
	for i in N + 1:
		var a := float(i) / N * TAU
		var on := not dash or (i % 8) < 5
		for j in 2:
			var rr := (r + (w if j else -w)) if on else r
			var x := cx + cos(a) * rr; var z := cz + sin(a) * rr
			v[i * 2 + j] = Vector3(x, _gy(x, z, 0.25), z)
	var idx := PackedInt32Array()
	for i in N:
		var a := i * 2; var b := a + 1; var c := a + 2; var d := a + 3
		idx.append_array([a, c, b, b, c, d])
	return _mesh(v, idx)

func _disc(cx: float, cz: float, r: float) -> ArrayMesh:
	var v := PackedVector3Array([Vector3(cx, _gy(cx, cz, 0.2), cz)])
	for i in N + 1:
		var a := float(i) / N * TAU
		var x := cx + cos(a) * r; var z := cz + sin(a) * r
		v.append(Vector3(x, _gy(x, z, 0.2), z))
	var idx := PackedInt32Array()
	for i in N: idx.append_array([0, i + 1, i + 2])
	return _mesh(v, idx)

static func _mesh(v: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func update(real_t: float) -> void:
	var t: Variant = pick()
	shown = t
	if t == null:
		visible = false; key = ""; return
	var R := reach(t)
	var r: float = R.r
	var k := "%.1f,%.1f,%.2f,%s" % [R.x, R.z, r, R.min_r]
	var hasin: bool = R.min_r > 0.5
	if k != key:
		key = k
		var w := 0.28 + r * 0.006
		mesh.mesh = _band(R.x, R.z, r, w, false); ghost.mesh = mesh.mesh
		if hasin: inner.mesh = _band(R.x, R.z, R.min_r, w * 0.7, true); ghost_in.mesh = inner.mesh
		fill.mesh = _disc(R.x, R.z, r)
		var pal: Variant = t.get("model").get("palette") if t.get("model") is Dictionary else null
		var g := Color(str(pal.get("glow"))).srgb_to_linear() if pal is Dictionary and pal.get("glow") else Color(1, 0.8, 0.5)
		var m := maxf(maxf(g.r, g.g), maxf(g.b, 0.01))
		var col := Color(0.45 + 0.55 * g.r / m, 0.45 + 0.55 * g.g / m, 0.45 + 0.55 * g.b / m)
		for o in [mesh, inner, fill, ghost, ghost_in]:
			var mat: StandardMaterial3D = o.material_override
			mat.albedo_color = Color(col, mat.albedo_color.a)
	visible = true
	inner.visible = hasin; ghost_in.visible = hasin
	var P: bool = Nb.v("Possess", "active") != null
	(mesh.material_override as StandardMaterial3D).albedo_color.a = (0.5 if P else 0.66) + 0.1 * sin(real_t * 2.4)
	(inner.material_override as StandardMaterial3D).albedo_color.a = 0.45
	(fill.material_override as StandardMaterial3D).albedo_color.a = 0.035 if P else 0.075
