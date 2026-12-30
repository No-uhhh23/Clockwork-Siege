class_name KsHordeMesh extends RefCounted
## How one kind of foe or troop is drawn in a horde (used by Enemies.render and Units.render). Three distance meshes, all from the
## importer's own LODs (same vertices, so legs still walk), and separate shadow casters:
##   tier 0 near = the full mesh, tier 1 = its first LOD with <= 60% of the triangles, tier 2 = the next one at about half of that.
##   The switch to tier 2 sits where its error looks no larger on screen than tier 1's does at its own switch (`k2`).
## Only bodies in view go to the picture. Shadows are drawn by their own MultiMeshes (one per tier, a mesh step lower, bodies just
## off screen included), whose bounds fit the bodies, so the sun's four shadow cascades each draw only the part they cover.
## render() writes each body once, into slots[tier * 2 + (0 in view, 1 out of view)]; flush() builds the shadow lists by joining them.

const STRIDE := 20     # floats a body: 12 transform, 4 colour, 4 custom
const CAP0 := 16

## One list of bodies being filled this frame.
class Slot:
	var n := 0
	var cap := CAP0
	var buf := PackedFloat32Array()
	func _init() -> void: _white(0)
	func grow() -> void:
		cap *= 2; _white(cap / 2)
	## new rows start with a white colour (Enemies never writes it, Units writes its vow tint)
	func _white(from: int) -> void:
		buf.resize(cap * STRIDE)
		for i in range(from, cap):
			for c in 4: buf[i * STRIDE + 12 + c] = 1.0

var slots: Array[Slot] = []
var tiers := 1                     # how many distance meshes this kind has
var k2 := 2.0                      # tier 2 starts at k2 x the distance tier 1 starts at
var rad := 1.0                     # reach of the model from its origin (scale 1), with room for its moving parts
var top := 1.0                     # height of the model
var casts := true                  # this kind casts shadows at the current quality
var pics: Array[MultiMeshInstance3D] = []
var shads: Array[MultiMeshInstance3D] = []
var hands: MultiMeshInstance3D = null   # what burns in the hands of the near ones (magi: Units._kind, KsBall)

func _init(parent: Node3D, nm: String, mesh: Mesh, mat: Material) -> void:
	var bb := mesh.get_aabb()
	top = bb.end.y
	for i in 8: rad = maxf(rad if i else 0.0, bb.get_endpoint(i).length())
	rad = rad * 1.1 + 0.2
	var meshes: Array[Mesh] = [mesh]
	meshes.append_array(_far_meshes(mesh))
	tiers = meshes.size()
	var hd := mesh.has_meta(&"far")
	if hd: _full = mesh; _far1 = meshes[1]; meshes[0] = _far1 if light else mesh
	if tiers == 3: k2 = clampf(float(meshes[2].get_meta(&"err")) / maxf(1e-4, float(meshes[1].get_meta(&"err"))), 1.6, 2.2 if hd else 1e9)
	for t in tiers:
		slots.append(Slot.new()); slots.append(Slot.new())
		var p := _mmi(parent, nm + ["", "_far", "_far2"][t], meshes[t], mat)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# culled body by body in render(): no bounds to work out
		p.multimesh.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
		pics.append(p)
		# an HD kind has a light shape made for its shadow (else its coarsest mesh is still a good one)
		var s := _mmi(parent, nm + "_shadow%d" % t, mesh.get_meta(&"shadow") if mesh.has_meta(&"shadow") else meshes[tiers - 1 if hd else mini(t + 1, tiers - 1)], mat)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.extra_cull_margin = rad   # moving parts and leaning bodies
		shads.append(s)

func _mmi(parent: Node3D, nm: String, mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # foes write white; without it the Compatibility renderer feeds the custom data in as COLOR
	mm.mesh = mesh
	mm.instance_count = CAP0
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm; mmi.multimesh = mm; mmi.material_override = mat; mmi.visible = false
	parent.add_child(mmi)
	return mmi

## balls in their hands, drawn with the same rows as the near bodies
func hold(parent: Node3D, nm: String, mesh: Mesh, mat: Material) -> void:
	hands = _mmi(parent, nm + "_hands", mesh, mat); hands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hands.multimesh.custom_aabb = pics[0].multimesh.custom_aabb

func begin() -> void:
	for s in slots: s.n = 0

func clear() -> void:
	begin(); flush()

func flush() -> void:
	for t in tiers:
		var V := slots[t * 2]; var O := slots[t * 2 + 1]
		_send(pics[t], V.buf, V.n)
		if t == 0 and hands: _send(hands, V.buf, V.n)
		if not casts or V.n + O.n == 0:
			shads[t].visible = false
			continue
		var b := V.buf.slice(0, V.n * STRIDE)
		if O.n: b.append_array(O.buf.slice(0, O.n * STRIDE))
		# fill the rest with copies of real bodies: the renderer takes the bounds from the whole buffer
		var cap := CAP0
		while cap < V.n + O.n: cap *= 2
		while b.size() < cap * STRIDE: b.append_array(b.slice(0, mini(b.size(), cap * STRIDE - b.size())))
		_send(shads[t], b, V.n + O.n)

func _send(mmi: MultiMeshInstance3D, b: PackedFloat32Array, n: int) -> void:
	mmi.visible = n > 0
	if n == 0: return
	var mm := mmi.multimesh
	var cap := b.size() / STRIDE
	if mm.instance_count != cap: mm.instance_count = cap
	mm.visible_instance_count = n
	RenderingServer.multimesh_set_buffer(mm.get_rid(), b)

## The distance meshes, coarser and coarser (none, one or two), from the importer's LODs. HD models (tools/models) step down faster:
## about 28% and 13% of their triangles, so a far horde costs no more than it did with V6.2's shapes.
static func _far_meshes(mesh: Mesh, bake := false, piece := 0.015) -> Array[Mesh]:
	var out: Array[Mesh] = []
	if mesh.has_meta(&"far"):   # baked by models_pack.gd: nothing to read back from the GPU
		for m: Mesh in mesh.get_meta(&"far"): out.append(m)
		return out
	var ls := _lods(mesh)
	if ls.is_empty(): return out
	var full: int = ls[0]
	var hd := full > HD_IDX
	var want := full * (0.3 if hd else 0.6)
	var picks: Array = []
	for i in range(1, ls.size()):
		var c: int = ls[i][0]
		if c > want: continue
		if c < full * ((0.12 if picks.is_empty() else 0.09) if not hd else 0.05): break
		picks.append(i)
		if picks.size() == 2: break
		want = c * 0.6
	var arr := mesh.surface_get_arrays(0)
	for n in picks.size(): out.append(_lod_mesh(mesh, picks[n], arr, bake, picks[n - 1] if n else 0, piece))
	return out

const HD_IDX := 7000 * 3     # more indices than this = an HD model

## [full index count, [index count, error] of LOD 1, 2, ...] (empty: more than one surface, or no LODs)
static func _lods(mesh: Mesh) -> Array:
	if mesh == null or mesh.get_surface_count() != 1: return []
	var sd: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var full := int(sd.get("index_count", 0))
	if full == 0 or (sd.get("lods", []) as Array).is_empty(): return []
	var isz := 2 if int(sd.vertex_count) <= 65535 else 4
	var out: Array = [full]
	for l in sd.lods: out.append([l.index_data.size() / isz, float(l.edge_length)])
	return out

## The model with LOD i's triangles, holding only the vertices they use.
static func _lod_mesh(mesh: Mesh, i: int, src: Array = [], bake := false, finer := 0, piece := 0.015) -> ArrayMesh:
	var sd: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var l: Dictionary = sd.lods[i - 1]
	var idx := _lod_idx(sd, i)
	var arr: Array = (src if src.size() else mesh.surface_get_arrays(0)).duplicate()
	var fmt: int = mesh.surface_get_format(0)
	if not bake: fmt &= ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	if bake and finer > 0: idx = _keep_parts(mesh, arr, idx, _lod_idx(sd, finer), piece)
	if bake: idx = _keep_glow(mesh, arr, idx)
	var am := _subset(arr, idx, fmt)
	am.set_meta(&"err", float(l.edge_length))
	return am

## A mesh of the triangles `idx`, holding only the vertices they use.
static func _subset(arr: Array, idx: PackedInt32Array, fmt: int) -> ArrayMesh:
	var nv: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var to := PackedInt32Array(); to.resize(nv); to.fill(-1)
	var used := PackedInt32Array()
	for k in idx.size():
		var v := idx[k]
		if to[v] < 0: to[v] = used.size(); used.append(v)
		idx[k] = to[v]
	for a in Mesh.ARRAY_MAX:
		if a == Mesh.ARRAY_INDEX or arr[a] == null or arr[a].size() == 0: continue
		var st: int = arr[a].size() / nv
		var o: Variant = arr[a].duplicate(); o.resize(used.size() * st)
		for k in used.size():
			for c in st: o[k * st + c] = arr[a][used[k] * st + c]
		arr[a] = o
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return am

static func _lod_idx(sd: Dictionary, i: int) -> PackedInt32Array:
	var raw: PackedByteArray = sd.lods[i - 1].index_data
	if int(sd.vertex_count) > 65535: return raw.to_int32_array()
	var idx := PackedInt32Array(); idx.resize(raw.size() / 2)
	for k in idx.size(): idx[k] = raw.decode_u16(k * 2)
	return idx

## The coarsest LOD can lose whole limbs or a head of a foe made of separate pieces (its shadow too). A piece worth seeing that lost most
## of its surface gets the finer distance mesh's triangles back.
static func _keep_parts(mesh: Mesh, arr: Array, idx: PackedInt32Array, fine: PackedInt32Array, piece := 0.015) -> PackedInt32Array:
	var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var up := PackedInt32Array(); up.resize(P.size())   # union-find: vertices at one place or in one triangle are one piece
	var at := {}
	for v in P.size():
		var k := (P[v] * 2000.0).round()
		up[v] = at.get_or_add(k, v)
	var root := func(v: int) -> int:
		while up[v] != v: up[v] = up[up[v]]; v = up[v]
		return v
	var full: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	for t in range(0, full.size(), 3):
		var a: int = root.call(full[t])
		for c in [1, 2]:
			var b: int = root.call(full[t + c])
			if b != a: up[b] = a
	var areas := func(ix: PackedInt32Array) -> Dictionary:
		var d := {}
		for t in range(0, ix.size(), 3):
			var r: int = root.call(ix[t]); d[r] = d.get(r, 0.0) + (P[ix[t + 1]] - P[ix[t]]).cross(P[ix[t + 2]] - P[ix[t]]).length()
		return d
	var af: Dictionary = areas.call(fine)
	var ac: Dictionary = areas.call(idx)
	var sum := 0.0
	for r in af: sum += af[r]
	var back := {}
	for r in af:
		if af[r] > sum * piece and ac.get(r, 0.0) < af[r] * 0.5: back[r] = true
	if back.is_empty(): return idx
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if not back.has(root.call(idx[t])): out.append_array(idx.slice(t, t + 3))
	for t in range(0, fine.size(), 3):
		if back.has(root.call(fine[t])): out.append_array(fine.slice(t, t + 3))
	return out

## The importer drops small round things first: eyes, furnace mouths and the wind-up key's red heart (the weak spot). Put them back.
static func _keep_glow(mesh: Mesh, arr: Array, idx: PackedInt32Array) -> PackedInt32Array:
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var lit := func(a: PackedInt32Array, want: bool) -> PackedInt32Array:
		var o := PackedInt32Array()
		for t in range(0, a.size(), 3):
			if (u[a[t]].x > 0.25 and u[a[t + 1]].x > 0.25 and u[a[t + 2]].x > 0.25) == want: o.append(a[t]); o.append(a[t + 1]); o.append(a[t + 2])
		return o
	var g: PackedInt32Array = lit.call(mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX], true)
	if g.is_empty() or g.size() > idx.size() * 0.25: return idx
	var out: PackedInt32Array = lit.call(idx, false)
	out.append_array(g)
	return out

## The finest version of a model with at most `tris` triangles (the model itself when it is light enough or has no LODs).
static func lod_upto(mesh: Mesh, tris: int, bake := false) -> Mesh:
	var ls := _lods(mesh)
	if ls.is_empty() or ls[0] <= tris * 3: return mesh
	for i in range(1, ls.size()):
		if ls[i][0] <= tris * 3.8: return _lod_mesh(mesh, i, [], bake)
	return mesh

## For models_pack.gd: works out an HD model's distance meshes and keeps them in the file (meta "far").
## piece: a separate part of at least this share of the surface may not vanish from the coarsest one (troops are many small plates and limbs)
static func bake_far(mesh: Mesh, piece := 0.015) -> void:
	var ls := _lods(mesh)
	if mesh.has_meta(&"far") or ls.is_empty() or ls[0] <= HD_IDX: return
	var far: Array = []
	for m in _far_meshes(mesh, true, piece): far.append(m)
	if far.size(): mesh.set_meta(&"far", far)

## For models_pack.gd: a very light shape for the shadow alone (meta "shadow"). Colours, glow and hard edges don't show in a shadow, so
## vertices at one place that move together count as one here and the shape can go far below what the importer's LODs reach.
static func bake_shadow(mesh: Mesh) -> void:
	if not mesh.has_meta(&"far"): return
	mesh.remove_meta(&"shadow")
	var src: Mesh = (mesh.get_meta(&"far") as Array)[0]
	var arr := src.surface_get_arrays(0)
	var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var U: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var C: Variant = arr[Mesh.ARRAY_CUSTOM0]
	var st: int = C.size() / P.size() if C else 0
	var at := {}
	var rep := PackedInt32Array()
	var to := PackedInt32Array(); to.resize(P.size())
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in P.size():
		var k: Array = [(P[v] * 1000.0).round(), U[v].y, C.slice(v * st, v * st + st) if st else 0]
		if not at.has(k): at[k] = rep.size(); rep.append(v); tool.add_vertex(P[v])
		to[v] = at[k]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		var a := to[ix[t]]; var b := to[ix[t + 1]]; var c := to[ix[t + 2]]
		if a != b and b != c and a != c: tool.add_index(a); tool.add_index(b); tool.add_index(c)
	var far: Array = mesh.get_meta(&"far")
	var most: int = (far.back() as Mesh).surface_get_array_index_len(0)
	var area := func(tr: PackedInt32Array, own: bool) -> float:
		var sum := 0.0
		for t in range(0, tr.size(), 3):
			var p := P[rep[tr[t]] if own else tr[t]]
			sum += (P[rep[tr[t + 1]] if own else tr[t + 1]] - p).cross(P[rep[tr[t + 2]] if own else tr[t + 2]] - p).length()
		return sum
	# many thin pieces (scales, plates) shrink to slivers: keep more triangles until most of the surface is still there
	var need: float = area.call(ix, false) * 0.72
	var want := clampi(mesh.surface_get_array_index_len(0) / 25, 900 * 3, 1800 * 3)
	var low := PackedInt32Array()
	while true:
		low = tool.generate_lod(0.2, want)
		if low.is_empty() or low.size() >= most: return
		if area.call(low, true) >= need: break
		want = int(want * 1.3) / 3 * 3
	for i in low.size(): low[i] = rep[low[i]]
	mesh.set_meta(&"shadow", _subset(arr, low, src.surface_get_format(0)))

## Lower quality tiers (Enemies._on_tier) draw HD models with their first distance mesh even up close.
static var light := false
var _full: Mesh = null       # an HD kind's whole mesh
var _far1: Mesh = null
func set_near() -> void:
	if _full: pics[0].multimesh.mesh = _far1 if light else _full

## What a camera sees, for culling bodies one by one: a body whose origin is `off(p)` metres outside the view cone is off screen
## when that is more than its reach. Written out in render() loops (a call a body costs more than the sum):
##   rel = p - cp; d = rel.dot(fw); out = maxf(absf(rel.dot(rt)) * cx - d * sx, absf(rel.dot(up)) * cy - d * sy)
class View:
	var on := false
	var cp := Vector3.ZERO
	var fw := Vector3.FORWARD
	var rt := Vector3.RIGHT
	var up := Vector3.UP
	var cx := 1.0
	var sx := 0.0
	var cy := 1.0
	var sy := 0.0
	func _init(cam: Camera3D) -> void:
		if cam == null: return
		cp = cam.global_position
		if cam.projection != Camera3D.PROJECTION_PERSPECTIVE or cam.keep_aspect != Camera3D.KEEP_HEIGHT: return
		on = true
		var b := cam.global_basis.orthonormalized()
		fw = -b.z; rt = b.x; up = b.y
		var sz := cam.get_viewport().get_visible_rect().size
		var ay := deg_to_rad(cam.fov) * 0.5
		var ax := atan(tan(ay) * sz.x / maxf(1.0, sz.y))
		cx = cos(ax); sx = sin(ax); cy = cos(ay); sy = sin(ay)

const VIEW_PAD := 1.0       # metres past the edge that still count as in view (camera shake)
const SHADOW_PAD := 24.0    # a body this far past the edge can't throw a shadow into the picture (lowest sun: 1.8 m a metre of height)

## Calls render() once a frame, after every system has moved the camera and the bodies and before Game's Interp puts the bodies
## back (priority 100000). Bodies out of view aren't in the picture's lists, so a camera that moves while the game is paused or
## over (a foe's close-up, the end of a battle) draws them again too; with a still camera the paused picture is left alone.
class LateDraw extends Node:
	var draw: Callable
	var live: Callable      # () -> bool: draw every frame
	var _seen: Array = []
	func _init(draw_: Callable, live_: Callable) -> void:
		draw = draw_; live = live_
		name = "LateDraw"; process_priority = 90000; process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		var now: Array = [cam.get_instance_id(), cam.global_transform, cam.fov, get_viewport().get_visible_rect().size] if cam else []
		if (not get_tree().paused and live.call()) or now != _seen: draw.call()
		_seen = now
