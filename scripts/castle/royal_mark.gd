class_name RoyalMark
extends Node3D
## V6.2 RoyalMark (section 20c, batch 3): the King's banner planted where every squad was called (Units.royal {x, z, t, r, follow}).
## A pole with a gold cap, a gold flag with the red mon that sinks down the pole as the call runs out, and a pulsing gold ring
## on the ground at the call's reach. Castle.update steps it; hidden outside battle or when no call stands.

var ring: MeshInstance3D
var pivot: Node3D
var cur: Variant = null
var t0 := 1.0
var _ring_mat: StandardMaterial3D

func _init() -> void:
	name = "RoyalMark"
	visible = false
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("#3a2414"); wood.roughness = 0.8
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color("#ffd27a"); gold.metallic = 1.0; gold.roughness = 0.3
	gold.emission_enabled = true; gold.emission = Color("#6a4a10")
	var pole := MeshInstance3D.new()
	var cy := CylinderMesh.new(); cy.top_radius = 0.09; cy.bottom_radius = 0.12; cy.height = 6.4; cy.radial_segments = 6
	pole.mesh = cy; pole.material_override = wood; pole.position.y = 3.2; add_child(pole)
	var cap := MeshInstance3D.new()
	var sp := SphereMesh.new(); sp.radius = 0.24; sp.height = 0.48; sp.radial_segments = 10; sp.rings = 8
	cap.mesh = sp; cap.material_override = gold; cap.position.y = 6.5; add_child(cap)
	pivot = Node3D.new(); add_child(pivot)
	var flag := MeshInstance3D.new()
	var pl := QuadMesh.new(); pl.size = Vector2(1.7, 2.5)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#ffd27a"); fm.emission_enabled = true; fm.emission = Color("#6a3f08")
	fm.roughness = 0.7; fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	flag.mesh = pl; flag.material_override = fm; flag.position = Vector3(0.9, 0, 0); pivot.add_child(flag)
	var mon := MeshInstance3D.new()
	var dm := CylinderMesh.new(); dm.top_radius = 0.45; dm.bottom_radius = 0.45; dm.height = 0.002; dm.radial_segments = 20
	var mm := StandardMaterial3D.new(); mm.albedo_color = Color("#b8291f"); mm.emission_enabled = true; mm.emission = Color("#3a0804")
	mon.mesh = dm; mon.material_override = mm; mon.position = Vector3(0.9, 0.2, 0.012); mon.rotation.x = PI / 2; pivot.add_child(mon)
	# the ring: a thin flat torus of radius 1 (scaled to ro.r), unlit, additive-ish like V6.2's MeshBasicMaterial
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.94; tm.outer_radius = 1.0; tm.rings = 72; tm.ring_segments = 3
	_ring_mat = StandardMaterial3D.new(); _ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = Color(1.0, 0.82, 0.48, 0.5); _ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.no_depth_test = false; _ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring.mesh = tm; ring.material_override = _ring_mat; ring.position.y = 0.35; ring.scale = Vector3(1, 0.02, 1)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

func update(sim_t: float, active: bool) -> void:
	var U := KsU.node("Units")
	var ro: Variant = U.get("royal") if U else null
	if not (ro is Dictionary) or not active:
		visible = false; cur = null; return
	if ro != cur:
		cur = ro; t0 = maxf(1.0, float(ro.t))
	var f := clampf(float(ro.t) / t0, 0.0, 1.0)
	visible = true
	position = Vector3(float(ro.x), KsU.ground_y(float(ro.x), float(ro.z)), float(ro.z))
	pivot.position.y = 1.5 + 3.6 * f
	pivot.rotation.y = sin(sim_t * 2.6) * 0.3
	var r := float(ro.get("r", 12.0))
	ring.scale = Vector3(r, 0.02, r)
	_ring_mat.albedo_color.a = (0.3 + 0.3 * (0.5 + 0.5 * sin(sim_t * (9.0 if f < 0.25 else 4.0)))) * (0.5 + 0.5 * f)
