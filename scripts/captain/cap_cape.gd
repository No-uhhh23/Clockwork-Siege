class_name CapCape
extends RefCounted
## The captain's cape / war coat as real cloth: a grid of joints (cape.<row>.<col>, tools/models/captain/drape.js) that hang from his
## shoulders, fall, trail behind him, and slide over his back and legs instead of through them. Verlet points in world space, a fixed
## 60 steps a second; CapCloth steps it after the pose.

const STEP := 1.0 / 60.0
const GRAV := 11.0
const DAMP := 0.965
const FOLLOW := 0.76     # how much of his own movement the cloth is carried along with (the rest it trails by): at a run it streams, it doesn't fly flat
const TELEPORT := 2.5   # moved further than this in a frame: hang it afresh

var rig
var cols := 5
var rows := 6
var n := 0
var ids := PackedInt32Array()
var rp := PackedVector3Array()      # the points at rest, in g space
var pin := PackedVector3Array()     # the top row, in the spine's space
var p := PackedVector3Array()       # now and a step ago, in the world
var q := PackedVector3Array()
var con := PackedInt32Array()       # pairs held at their distance
var con_l := PackedFloat32Array()
var fall := PackedFloat32Array()    # how far a point may ever be from its pin
var inv0: Array[Basis] = []
var half_w := 0.2                   # his trunk: an ellipse (half width, half depth) in the spine's space
var half_d := 0.2
var hip_w := 0.0                   # and lower down, over the hip plates
var hip_d := 0.0
var arm_r := 0.075
var _was := Transform3D()
var acc := 0.0
var t := 0.0
var live := false

func _init(r) -> void:
	rig = r
	var m: Dictionary = r.meta.get("cape", {})
	if m.is_empty(): return
	cols = int(m.cols); rows = int(m.rows); n = cols * rows
	half_w = float(m.a); half_d = float(m.b)
	hip_w = maxf(half_w + 0.05, float(m.get("a2", 0.0))); hip_d = maxf(half_d + 0.03, float(m.get("b2", 0.0)))
	for j in rows:
		for i in cols:
			var b := "cape.%d.%d" % [j, i]
			if not r.bi.has(b): n = 0; return
			ids.append(r.bi[b]); rp.append(r.skel.get_bone_global_rest(r.bi[b]).origin)
	var sp: Vector3 = r.skel.get_bone_global_rest(r.bi["spine"]).origin
	for i in cols: pin.append(rp[i] - sp)
	for j in rows:
		for i in cols:
			var k := j * cols + i
			if i + 1 < cols and j > 0: _link(k, k + 1)
			if j + 1 < rows: _link(k, k + cols)
			if i + 1 < cols and j + 1 < rows: _link(k, k + cols + 1); _link(k + 1, k + cols)
			fall.append((rp[k] - rp[i]).length() * 1.03)
			inv0.append(_frame(rp, k).inverse())
	live = true

func _link(a: int, b: int) -> void:
	con.append(a); con.append(b); con_l.append((rp[a] - rp[b]).length())

## how the cloth lies at a point: across, up, out of his back
func _frame(a: PackedVector3Array, k: int) -> Basis:
	var i := k % cols
	var x := (a[k + 1] if i + 1 < cols else a[k]) - (a[k - 1] if i > 0 else a[k])
	var y := (a[k - cols] if k >= cols else a[k]) - (a[k + cols] if k + cols < n else a[k])
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, z.cross(x), z)

func _hang(gt: Transform3D, st: Transform3D) -> void:
	var sp: Vector3 = rig.skel.get_bone_global_rest(rig.bi["spine"]).origin
	p.resize(n)
	for k in n: p[k] = gt * (st * (rp[k] - sp))
	q = p.duplicate()
	_was = gt * st
	acc = 0.0

func step(dt: float) -> void:
	if not live: return
	var skel: Skeleton3D = rig.skel
	var gt: Transform3D = skel.global_transform
	var st: Transform3D = skel.get_bone_global_pose(rig.bi["spine"])
	if p.size() != n or p[0].distance_to(gt * (st * pin[0])) > TELEPORT: _hang(gt, st)
	acc = minf(acc + dt, STEP * 3.0)
	var now := gt * st
	var by := now * _was.affine_inverse()
	_was = now
	for k in range(cols, n):
		var d := (by * p[k] - p[k]) * FOLLOW
		p[k] += d; q[k] += d
	while acc >= STEP:
		acc -= STEP
		t += STEP
		_sub(gt, st)
	# back to the bones
	var gi := gt.affine_inverse()
	var a := PackedVector3Array()
	a.resize(n)
	for k in n: a[k] = gi * p[k]
	for i in cols: a[i] = st * pin[i]
	for k in n:
		skel.set_bone_pose_position(ids[k], a[k])
		skel.set_bone_pose_rotation(ids[k], (_frame(a, k) * inv0[k]).orthonormalized().get_rotation_quaternion())

func _sub(gt: Transform3D, st: Transform3D) -> void:
	var sc: float = gt.basis.get_scale().x
	var g := GRAV * sc * STEP * STEP * 0.62
	var w := (0.5 + 0.5 * sin(t * 0.9)) * 0.0011 * sc
	for k in range(cols, n):
		var v := (p[k] - q[k]) * DAMP
		var l := v.length()
		if l > 0.35: v *= 0.35 / l
		q[k] = p[k]
		p[k] += v + Vector3(w * sin(t * 2.3 + k * 0.7), -g, w * cos(t * 1.9 + k))
	for i in cols:
		p[i] = gt * (st * pin[i]); q[i] = p[i]
	# his trunk, legs and arms, in the space of the bones
	var tw := gt * st
	var ti := tw.affine_inverse()
	var hw_: Transform3D = gt * rig.skel.get_bone_global_pose(rig.bi["hips"])   # below the belt he turns with his hips
	var hi: Transform3D = hw_.affine_inverse()
	var legs: Array = []
	for s in ["legL", "legR"]:
		var a: Vector3 = gt * rig.skel.get_bone_global_pose(rig.bi[s + ".thigh"]).origin
		var b: Vector3 = gt * rig.skel.get_bone_global_pose(rig.bi[s + ".shin"]).origin
		var c: Vector3 = gt * rig.skel.get_bone_global_pose(rig.bi[s + ".foot"]).origin
		legs.append([a, b - a, 0.15 * sc]); legs.append([b, c - b, 0.115 * sc])
	for s in ["L", "R"]:   # and his elbows, when he draws them back
		var a: Vector3 = gt * rig.skel.get_bone_global_pose(rig.arms[s].up).origin
		var b: Vector3 = gt * rig.skel.get_bone_global_pose(rig.arms[s].fore).origin
		legs.append([a, b - a, arm_r * sc])
	for it in 3:
		for k in con_l.size():
			var a := con[k * 2]
			var b := con[k * 2 + 1]
			var d := p[b] - p[a]
			var l := d.length()
			if l < 1e-6: continue
			var f := d * ((l - con_l[k] * sc) / l)
			if a < cols: p[b] -= f
			else: p[a] += f * 0.5; p[b] -= f * 0.5
		if it == 1: continue
		for k in range(cols, n):
			var x: Vector3 = ti * p[k]   # the spine's space: +z is his front
			if x.y > -0.34 and x.y < 0.5:
				var low := x.y < 0.04
				if low: x = hi * p[k]
				var hw := hip_w if low else half_w
				var hd := hip_d if low else half_d
				var e := x.x * x.x / (hw * hw) + x.z * x.z / (hd * hd)
				if e < 1.0 or (x.z > 0.0 and absf(x.x) < hw):
					if x.z > -0.02: x.z = -hd * sqrt(maxf(0.05, 1.0 - minf(1.0, x.x * x.x / (hw * hw))))
					else: x *= Vector3(1, 1, 1) + Vector3(1, 0, 1) * (1.0 / sqrt(maxf(e, 1e-4)) - 1.0)
					p[k] = hw_ * x if low else tw * x
			for L in legs:
				var r: Vector3 = p[k] - L[0]
				var ax: Vector3 = L[1]
				var c: Vector3 = r - ax * clampf(r.dot(ax) / ax.length_squared(), 0.0, 1.0)
				var l := c.length()
				if l < L[2] and l > 1e-5: p[k] += c * (L[2] / l - 1.0)
	for k in range(cols, n):   # never longer than it is
		var o := p[k] - p[k % cols]
		var l := o.length()
		var mx := fall[k] * sc
		if l > mx: p[k] = p[k % cols] + o * (mx / l)
