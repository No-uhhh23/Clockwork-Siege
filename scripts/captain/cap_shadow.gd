class_name CapShadow
extends RefCounted
## V6.2 CapShadow (batch 43/50): a soft contact shadow under the captain so he stays grounded in any light. A Decal with a
## radial falloff, sized by his scale (x1.9 while piloting the automaton) and his stride, fading as he rises (gone at 2.5 m),
## laid on the ground's slope (flat on a plot's pad), turned with him. One faint pool under the body and a small dark one under each foot,
## that fades as the foot lifts: a single dark oval looked like a stain he dragged along.

var C
var d: Decal
var fd: Array = []        # one a foot, left then right
var always := false   # show it outside a battle too (the captain test scene)

func _init(captain) -> void:
	C = captain

func _spot(nm: String) -> Decal:
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 0.82, 1.0])
	gr.colors = PackedColorArray([0.85, 0.66, 0.30, 0.08, 0.0].map(func(a): return Color(0.04, 0.03, 0.02, a)))
	var tx := GradientTexture2D.new()
	tx.gradient = gr; tx.width = 64; tx.height = 64
	tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	var o := Decal.new()
	o.name = nm
	o.texture_albedo = tx
	o.cull_mask = ~0
	o.upper_fade = 0.3; o.lower_fade = 0.3
	o.top_level = true
	C.add_child(o)
	return o

func _hide() -> void:
	if d: d.visible = false
	for o in fd: o.visible = false

func update() -> void:
	var g: Node3D = C.rig.g if C.rig else null
	var on: bool = g != null and g.visible and C.alive() and C.mode != "tower"
	var B := KsU.node("Battle")
	if not always and B and "active" in B and not B.active: on = false
	if not on:
		_hide()
		return
	var x: float = C.x
	var z: float = C.z
	var W := KsU.node("World")
	var pT := -1e9
	if W and W.has_method("pad_top_at"): pT = float(W.pad_top_at(x, z))
	var gy := maxf(C.ground_y(x, z), pT)
	var k := 1.0 - clampf(maxf(0.0, C.y - gy) / 2.5, 0.0, 1.0)
	if k <= 0.01:
		_hide()
		return
	if d == null: d = _spot("CapShadow"); fd = [_spot("CapShadowL"), _spot("CapShadowR")]
	var sc: float = g.scale.x / 1.5 * (1.9 if C.pilot != null else 1.0)
	var r: float = (1.15 + 0.25 * C.move_k) * sc * (0.6 + 0.4 * k)
	var n := Vector3.UP
	if pT < -1e8:
		var e := 0.5
		n = Vector3(C.ground_y(x - e, z) - C.ground_y(x + e, z), 2.0 * e, C.ground_y(x, z - e) - C.ground_y(x, z + e)).normalized()
	var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, C.vyaw)
	d.visible = true
	d.global_transform = Transform3D(b, Vector3(x, gy + 0.04, z))
	d.size = Vector3(r, 0.6, r * 1.12)
	d.modulate = Color(1, 1, 1, 0.34 * k / 0.85)
	var sk: Skeleton3D = C.rig.skel if "skel" in C.rig and C.pilot == null else null
	for i in 2:
		var o: Decal = fd[i]; var bi: int = C.rig.bi.get(["legL.foot", "legR.foot"][i], -1) if sk else -1
		o.visible = bi >= 0 and sk.is_visible_in_tree()
		if not o.visible: continue
		var ft := sk.global_transform * sk.get_bone_global_pose(bi).origin; var up := clampf((ft.y - gy - 0.14 * sc) / (0.42 * sc), 0.0, 1.0)
		if up > 0.98: o.visible = false; continue
		o.global_transform = Transform3D(b, Vector3(ft.x, gy + 0.04 + (n.x * (x - ft.x) + n.z * (z - ft.z)) / n.y, ft.z) + b.z * 0.06 * sc)
		o.size = Vector3(0.40, 0.5, 0.62) * sc * (1.0 + 0.35 * up); o.modulate = Color(1, 1, 1, 0.85 * k * (1.0 - up))
