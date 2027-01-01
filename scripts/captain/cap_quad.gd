extends RefCounted
## The bow line's last form (Noah, Dec 31: "2 more miniguns that go over your shoulders ... melting enemies"): the two guns on steel arms
## over his shoulders. CapRig.set_weapon makes one when the model has a "yoke" (tools/models/quad_miniguns.gd), so a friend's captain and
## every picture of him carry them too. The arms ride on his spine; the guns turn in their forks and look where his hands' guns look
## (follow, from every CapRig.apply); while he works them himself CapTPA.post aims them (aim): they stand up when he rests and swing down as he
## readies, kick, spin and heat up. Index 0 = over his right shoulder, 1 = his left.

const PIVOT := Vector3(0.405, 0.6, -0.03)   # spine space, his left (tools/models/quad_miniguns.gd)
const AXIS := Vector3(0, -0.06, 0.1274)       # gun space: the point of the barrels' axis that lies in the fork
const REST := 0.7                            # how steeply they stand while he rests, rad
const HEAT_UP := 2.2                          # s of fire to glow, s to cool
const COOL := 1.7

var rig
var att: BoneAttachment3D
var guns: Array[Node3D] = []
var bars: Array[Node3D] = []     # the turning barrels: shoulders right, left, then the hands'
var hot: ShaderMaterial          # their own copy of the models' material, for the glow
var heat := 0.0
var _a := REST
var _v := 0.0

func _init(r, yoke: Node3D) -> void:
	rig = r
	att = BoneAttachment3D.new(); att.name = "yoke"; att.bone_name = "spine"
	rig.skel.add_child(att)
	var ring: Node3D = yoke.get_node("ring")
	for n in ["armR", "armL"]:
		var m: Node3D = yoke.get_node(n); m.owner = null; m.reparent(att, false)
	for i in 2:
		var o := Node3D.new(); o.name = "shoulder%d" % i
		var gun: Node3D = (rig.weapon if i == 0 else rig.gun_l).get_child(0).duplicate()
		gun.position -= AXIS
		o.add_child(gun); o.add_child(ring.duplicate())
		rig.g.add_child(o)
		guns.append(o); bars.append(_bar(gun))
	yoke.free()
	bars.append(_bar(rig.weapon.get_child(0))); bars.append(_bar(rig.gun_l.get_child(0)))
	hot = (load("res://shaders/ks_vertex_pbr.tres") as ShaderMaterial).duplicate()
	for b in bars: glow(b)

## the part of a gun that turns: the node beside its body's mesh
static func _bar(gun: Node3D) -> Node3D:
	for c in gun.get_children(): if not c is MeshInstance3D: return c
	return null

func glow(b: Node3D, mat := hot) -> void:
	if b: for m in b.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = mat

func free_nodes() -> void:
	if is_instance_valid(att): att.queue_free()
	for o in guns: if is_instance_valid(o): o.queue_free()

func pivot(i: int) -> Vector3: return rig.skel.get_bone_global_pose(rig.bi.spine) * Vector3(PIVOT.x * (-1.0 if i == 0 else 1.0), PIVOT.y, PIVOT.z)

func _lay(i: int, a: float, back := 0.0, side := 0.0) -> void:
	var t := Basis(Vector3.UP, side)
	var F := t * Vector3(0, sin(a), cos(a))
	guns[i].transform = Transform3D(Basis(CapPose.quat(F, t * Vector3(0, -cos(a), sin(a)))), pivot(i) - F * back)

## nobody works them: they look the way the gun in his hand does, and stand up as he draws it back to his side (CapTPA's mini carry pose)
func follow() -> void:
	var y: Vector3 = rig.weapon.basis.y.normalized()
	var a := asin(clampf(y.y, -1.0, 1.0))
	a = lerpf(REST, a, smoothstep(0.11, 0.18, rig.weapon.position.z))
	for i in 2: _lay(i, a)

## rk: how far he is at the ready; track: what he aims at (cap_track.gd); kick: 0..1 of each gun; spin: the barrels' angle
func aim(rk: float, track, kick: Array, spin: float, firing: bool, dt: float) -> void:
	# a weight on a spring: they drop into line, dip a little past it and settle
	var h := minf(dt, 0.1); var n := maxi(1, ceili(h / 0.017))
	var to := lerpf(REST, asin(track.from((pivot(0) + pivot(1)) * 0.5).y), smoothstep(0.0, 1.0, rk))
	for k in n:
		_v += ((to - _a) * 260.0 - _v * 21.0) * h / n
		_a += _v * h / n
	for i in 2:
		var sh := Vector3.ZERO
		var f: Vector3 = track.from(pivot(i))
		if firing and dt > 0.0: sh = Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.008
		_lay(i, _a + float(kick[i]) * 0.03, float(kick[i]) * 0.035, atan2(f.x, f.z) * rk)
		guns[i].position += sh
	for i in bars.size(): if bars[i]: bars[i].rotation.z = spin * (1.0 if i % 2 else -1.0)
	warm(firing, dt)

func warm(firing: bool, dt: float) -> void:
	heat = clampf(heat + (dt / HEAT_UP if firing else -dt / COOL), 0.0, 1.0)
	hot.set_shader_parameter(&"heat", heat * heat * 1.1)

## a point of shoulder gun i, given in its own space as CapTPA has it for the hands' guns, in g space
func on_gun(i: int, p: Vector3) -> Vector3: return guns[i].transform * (p - AXIS)
