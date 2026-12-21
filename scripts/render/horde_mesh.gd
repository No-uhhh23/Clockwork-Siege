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

func _init(parent: Node3D, nm: String, mesh: Mesh, mat: Material) -> void:
	var bb := mesh.get_aabb()
	top = bb.end.y
	for i in 8: rad = maxf(rad if i else 0.0, bb.get_endpoint(i).length())
	rad = rad * 1.1 + 0.2
	var meshes: Array[Mesh] = [mesh]
	meshes.append_array(_far_meshes(mesh))
	tiers = meshes.size()
	if tiers == 3: k2 = maxf(1.6, float(meshes[2].get_meta(&"err")) / maxf(1e-4, float(meshes[1].get_meta(&"err"))))
	for t in tiers:
		slots.append(Slot.new()); slots.append(Slot.new())
		var p := _mmi(parent, nm + ["", "_far", "_far2"][t], meshes[t], mat)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# culled body by body in render(): no bounds to work out
		p.multimesh.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
		pics.append(p)
		var s := _mmi(parent, nm + "_shadow%d" % t, meshes[mini(t + 1, tiers - 1)], mat)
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

func begin() -> void:
	for s in slots: s.n = 0

func clear() -> void:
	begin(); flush()

func flush() -> void:
	for t in tiers:
		var V := slots[t * 2]; var O := slots[t * 2 + 1]
		_send(pics[t], V.buf, V.n)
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

## The distance meshes, coarser and coarser (none, one or two), from the importer's LODs.
static func _far_meshes(mesh: Mesh) -> Array[Mesh]:
	var out: Array[Mesh] = []
	if mesh.get_surface_count() != 1:
		return out
	var sd: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var full := int(sd.get("index_count", 0))
	if full == 0:
		return out
	var isz := 2 if int(sd.vertex_count) <= 65535 else 4
	var want := full * 0.6
	var picks: Array = []
	for l in sd.get("lods", []):
		var c: int = l.index_data.size() / isz
		if c > want: continue
		if c < full * (0.12 if picks.is_empty() else 0.09): break
		picks.append(l)
		if picks.size() == 2: break
		want = c * 0.6
	if picks.is_empty():
		return out
	var arr := mesh.surface_get_arrays(0)
	var fmt: int = mesh.surface_get_format(0) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	for l in picks:
		var raw: PackedByteArray = l.index_data
		var idx := PackedInt32Array()
		if isz == 4: idx = raw.to_int32_array()
		else:
			idx.resize(raw.size() / 2)
			for i in idx.size(): idx[i] = raw.decode_u16(i * 2)
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		am.set_meta(&"err", float(l.edge_length))
		out.append(am)
	return out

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
