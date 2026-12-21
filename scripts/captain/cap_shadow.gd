class_name CapShadow
extends RefCounted
## V6.2 CapShadow (batch 43/50): a soft contact shadow under the captain so he stays grounded in any light. A Decal with a
## radial falloff, sized by his scale (x1.9 while piloting the automaton) and his stride, fading as he rises (gone at 2.5 m),
## laid on the ground's slope (flat on a plot's pad), turned with him.

var C
var d: Decal
var always := false   # show it outside a battle too (the captain test scene)

func _init(captain) -> void:
	C = captain

func _make() -> void:
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gr.colors = PackedColorArray([Color(0.04, 0.03, 0.02, 0.85), Color(0.04, 0.03, 0.02, 0.5), Color(0.04, 0.03, 0.02, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = gr; tx.width = 64; tx.height = 64
	tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	d = Decal.new()
	d.name = "CapShadow"
	d.texture_albedo = tx
	d.cull_mask = ~0
	d.upper_fade = 0.3; d.lower_fade = 0.3
	d.top_level = true
	C.add_child(d)

func update() -> void:
	var g: Node3D = C.rig.g if C.rig else null
	var on: bool = g != null and g.visible and C.alive() and C.mode != "tower"
	var B := KsU.node("Battle")
	if not always and B and "active" in B and not B.active: on = false
	if not on:
		if d: d.visible = false
		return
	var x: float = C.x
	var z: float = C.z
	var W := KsU.node("World")
	var pT := -1e9
	if W and W.has_method("pad_top_at"): pT = float(W.pad_top_at(x, z))
	var gy := maxf(C.ground_y(x, z), pT)
	var k := 1.0 - clampf(maxf(0.0, C.y - gy) / 2.5, 0.0, 1.0)
	if k <= 0.01:
		if d: d.visible = false
		return
	if d == null: _make()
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
	d.modulate = Color(1, 1, 1, 0.62 * k / 0.85)
