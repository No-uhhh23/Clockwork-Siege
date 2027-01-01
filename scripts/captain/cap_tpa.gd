class_name CapTPA
extends RefCounted
## V6.2 TPA (batch 32-53): the captain WORKS his ranged weapon in third person. The bow is drawn to the cheek (a fresh arrow from
## the quiver), the sling whirled and slung on its cords, the slingshot's bands stretched, the chistera whipped overhand, the
## javelin thrown in one whip, the guns kick and are reloaded (rammed, the bolt worked, a fire-pot dropped in, a rocket fed).
## update() builds the aim pose (tp) and the carry pose (cy) before Captain blends them by ready_k; post() lays the props
## (assets/models/tpa/<key>.glb, exported by tools/extract/export_tpa.js) on the solved hands. All positions in g space.

@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")

const Track := preload("res://scripts/captain/cap_track.gd")
const KEYS := { bow = ["bow", "musket", "mini1", "mini", "quad"], sling = ["sling", "slingshot", "chistera", "mortar", "rocket"],
	spear = ["javelin", "arquebus", "longgun", "sniper", "rail50"] }
const POLE_R := Vector3(-0.75, -0.5, -0.4)
const POLE_DRAW := Vector3(-0.45, 0.32, -0.83)    # the drawing elbow rides up and back (spine space)
const POLE_SLING := Vector3(-0.9, 0.25, -0.25)    # the whirling arm's elbow points out to the side
const CHI_BALL := Vector3(0, 0.684, 0.204)
const RAIL50_S := 1.16
const KK := { musket = 1.0, volley = 0.8, mini = 0.0, mini1 = 0.0, quad = 0.0, mortar = 1.3, rocket = 1.1, arquebus = 1.0, longgun = 1.05, sniper = 0.9, rail50 = 1.1 }
const MZ_OFF := { musket = [0, 1.02, -0.04], volley = [0, 1.02, -0.04], mortar = [0, 0.6, 0], arquebus = [0, 1.02, -0.04], longgun = [0, 1.26, -0.04],
	sniper = [0, 1.4, -0.026], rail50 = [0, 1.62, -0.035], spear = [0, 0.3, 0], javelin = [0, 0.22, 0] }

var C
var key := ""
var root: Node3D          # "tpa" under rig.g
var att := {}             # "hips"/"spine" -> BoneAttachment3D holding the worn pieces
var M := {}               # the props by TPA M name; plus the json meta
var tp := CapPose.new()
var cy := CapPose.new()
var st := {}
var rel_t := -99.0
var pend0 := -99.0
var pend_d0 := 0.0
var p_th0 := 0.0
var p_dth := 0.0
var theta := 0.0
var draw_k := 0.0
var hold := 0.3
var pw := 0.0
var sp_k := 0.0
var pend_sp := 1.0
var pend_ch := 0.0
var head_yaw := 0.0
var free_ax = null
var pole_r = null
var left_held := false
var track := Track.new()   # the point the crosshair is on, as his body sees it
var F := Vector3(0, 0, 1)
var U := Vector3(0, 1, 0)
var pp = null
var ppv := Vector3.ZERO
var mz_w := Vector3.ZERO
var mz_t := -9.0
var rod_a = null
var rod_b := Vector3.ZERO
var ldir := Vector3.UP
var stab_t0 := -9.0
var _hid_weapon := false; var _hid_rig = null   # (whose weapon: his, or the automaton's he drives)
var _carry := {}
var ej_w := Vector3.ZERO    # the miniguns' ports, where the empty cases leave (right, left gun)
var ej_wl := Vector3.ZERO
var mz_s: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # the guns over his shoulders: muzzles and ports (right, left)
var ej_s: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var mz_wl := Vector3.ZERO
var belts := []
var belt_ph := 0.0
const BELT_N := 34
const SAME := { quad = "mini" }   # the four miniguns wear the pair's pack and belts
const TWIN_S := { mini = 1.08, quad = 1.08, mini1 = 1.12, rocket = 1.04 }

func _init(captain) -> void:
	C = captain

static func e_in(t: float) -> float: return t * t * t
static func e_out(t: float) -> float: return 1.0 - pow(1.0 - t, 3.0)
static func e_io(t: float) -> float: return t * t * (3.0 - 2.0 * t)

func wkey() -> String:
	var L: Array = KEYS.get(C.arms.main, KEYS.sling)
	return L[clampi(C.arms.stage_idx(), 0, L.size() - 1)]

func per() -> float: return 1.0 / maxf(0.3, C.arms.ranged_stats().rate)

## where the shot cycle stands: pend = the release is still coming; rel = 0..1 through the release; q = 0..1 through the reload
func cyc(per_: float, rel_dur: float) -> Dictionary:
	var tr: float = C.sim_t - rel_t
	var rl := minf(rel_dur, per_ * 0.35)
	cy_r = rel_t; cy_span = maxf(0.05, per_ - rl); cy_q = 0.0   # batch 37: ReloadSfx reads the reload off this clock
	if tr < 0.0: return { pend = true, rel = -1.0, q = 0.0 }
	if tr < rl: return { pend = false, rel = tr / rl, q = 0.0 }
	cy_q = clampf((tr - rl) / maxf(0.05, per_ - rl), 0.0, 1.0)
	return { pend = false, rel = -1.0, q = cy_q }
var cy_r := -1e9
var cy_q := 0.0
var cy_span := 1.0

## how steeply a lobbed shell leaves for that point (Combat.fire's arc): the mortar's barrel lies along it
func lob_pitch(rs: Dictionary, arc: float) -> float:
	var m: Vector3 = mz_w if C.sim_t - mz_t < 0.2 else Vector3(C.x, C.y + 2.1, C.z)
	var d := maxf(0.5, Vector2(track.far.x - m.x, track.far.z - m.z).length())
	var v := Vector3(0, C.ground_y(track.far.x, track.far.z) - m.y, 0)   # (it comes down on the ground there, also when he looks at the sky)
	var t := maxf(0.35, d / float(rs.speed)) * arc
	return clampf(atan2(v.y / t + 0.5 * G_SHELL * t, d / t), Track.DOWN, Track.UP)
const G_SHELL := preload("res://scripts/combat/combat.gd").G_SHELL

## +Y along up, +Z along back
static func basis(up: Vector3, back: Vector3) -> Quaternion:
	var Y := up.normalized()
	var Z := (back - Y * back.dot(Y)).normalized()
	var X := Y.cross(Z).normalized()
	return Basis(X, Y, Z).get_rotation_quaternion()

static func rod(m: Node3D, a: Vector3, b: Vector3) -> void:
	if m == null: return
	var d := b - a
	var l := maxf(d.length(), 1e-4)
	var q := _arc(Vector3.UP, d / l)
	m.transform = Transform3D(Basis(q).scaled(Vector3(1, l, 1)), a)

static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	if a.dot(b) < -0.9999:
		return Quaternion(Vector3(1, 0, 0) if absf(a.x) < 0.9 else Vector3(0, 0, 1), PI)
	return Quaternion(a, b)

## the carry poses (V6.2 Arms.carry): bow and sling hang at his side, guns held low across the body
func carry_pose() -> CapPose:
	if _carry.is_empty():
		var mk := func(o: Dictionary) -> CapPose:
			var d := { spPitch = 0.02 }
			d.merge(o, true)
			return CapPose.make(d)
		_carry = {
			bow = mk.call({ h = [-0.3, 0.98, 0.1], b = [0.04, 0.95, 0.3], e = [0, 0, -1], L = 0, free = [0.27, 0.9, 0.02] }),
			gun = mk.call({ h = [-0.2, 1.0, 0.2], b = [0.4, 0.55, 0.75], e = [0, -1, 0], gl = 0.34 }),
			mini = mk.call({ h = [-0.36, 0.95, 0.1], b = [0.02, -0.28, 1], e = [0, -1, -0.28], L = 0, free = [0.36, 0.95, 0.1], bL = [-0.02, -0.28, 1], eL = [0, -1, -0.28] }),
			sling = mk.call({ h = [-0.29, 0.94, 0.06], b = [0.05, -1, 0.12], e = [0, 0, -1], L = 0, free = [0.27, 0.9, 0.02] }),
			basket = mk.call({ h = [-0.3, 0.96, 0.08], b = [0.05, -0.5, 0.85], e = [0, 0.7, -0.7], L = 0, free = [0.27, 0.9, 0.02] }),
			mortar = mk.call({ h = [-0.22, 1.0, 0.18], b = [0.15, -0.2, 1], e = [0, 0, -1], gl = 0.25 }),
			rocket = mk.call({ h = [-0.35, 1.14, 0.2], b = [0, 1, 0.3], e = [0, -0.3, 1], L = 0, free = [0.35, 1.14, 0.2], bL = [0, 1, 0.3], eL = [0, -0.3, 1] }),
			spear = mk.call({ h = [-0.28, 0.98, 0.1], b = [0.03, 1, 0.16], e = [0, 0, 1], L = 0, free = [0.27, 0.9, 0.02] }),
		}
	var k: String = C.arms.main
	var s: int = C.arms.stage_idx()
	if k == "spear": return _carry.spear if s <= 0 else _carry.gun
	if k == "bow": return _carry.bow if s <= 0 else (_carry.gun if s <= 2 else _carry.mini)
	return _carry.sling if s <= 1 else (_carry.basket if s == 2 else (_carry.mortar if s == 3 else _carry.rocket))

# ---------------------------------------------------------------- the props
func build(k: String) -> void:
	dispose()
	key = k; rel_t = -99.0; hold = 0.3; draw_k = 0.0
	var R = C.rig
	var path := KsU.mpath("res://assets/models/tpa/%s.glb" % SAME.get(k, k))
	if R == null or not ResourceLoader.exists(path): return
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	var top: Node3D = inst.get_child(0) if inst.get_child_count() == 1 and inst.get_child(0).name.begins_with("tpa_") else inst
	root = top.get_node("tpa")
	root.owner = null
	top.remove_child(root)
	R.g.add_child(root)
	for b in ["hips", "spine"]:
		var src: Node3D = top.get_node_or_null(b)
		if src == null or src.get_child_count() == 0: continue
		var a := BoneAttachment3D.new()
		a.bone_name = b
		R.skel.add_child(a)
		for c in src.get_children():
			c.owner = null
			src.remove_child(c)
			a.add_child(c)
			M[String(c.name)] = c
		att[b] = a
	inst.free()
	_index(root)
	var js := "res://assets/models/tpa/%s.json" % SAME.get(k, k)
	if FileAccess.file_exists(js):
		var meta = JSON.parse_string(FileAccess.get_file_as_string(js))
		if meta is Dictionary: M.meta = meta
	belts = []
	for c in root.get_children():   # the ammo belts (V6.2 AmmoBelt) came out as one link each: lay them as a MultiMesh of links
		if c is MeshInstance3D and not String(c.name) in ["strA", "strB", "arrow", "arrow2", "cA", "cB", "pouch", "stone", "bA", "bB", "rod", "pot", "rocket", "arm1", "arm2", "armR", "elbow"]:
			c.visible = false
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = (c as MeshInstance3D).mesh
			mm.instance_count = BELT_N
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			root.add_child(mi)
			belts.append(mi)
	if k == "quad":   # and one to each gun over his shoulders
		for i in belts.size():
			var mi: MultiMeshInstance3D = belts[i].duplicate(); mi.multimesh = belts[i].multimesh.duplicate()
			root.add_child(mi); belts.append(mi)
	var fj := "res://assets/models/fpv/w_%s.json" % SAME.get(k, k)   # the pairs' muzzles and feeds (gun space, from the FPV export)
	if TWIN_S.has(k) and FileAccess.file_exists(fj):
		var tw = JSON.parse_string(FileAccess.get_file_as_string(fj))
		if tw is Dictionary: M.twin = tw

func _index(n: Node) -> void:
	for c in n.get_children():
		var nm := String(c.name)
		if not nm.begins_with("@") and not M.has(nm): M[nm] = c
		_index(c)

func dispose() -> void:
	if root and is_instance_valid(root): root.queue_free()
	for a in att.values():
		if is_instance_valid(a): a.queue_free()
	root = null; att = {}; M = {}; key = ""; pp = null

func hide() -> void:
	if root and is_instance_valid(root): root.visible = false
	for a in att.values():
		if is_instance_valid(a): a.visible = false
	left_held = false
	if _hid_weapon and _hid_rig and is_instance_valid(_hid_rig.weapon): _hid_rig.weapon.visible = true
	_hid_weapon = false; _hid_rig = null

func _v(o: Dictionary, k: String, d := Vector3.ZERO) -> Vector3:
	var a = o.get(k)
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array else d

func _thr_anim() -> bool: return C.throws != null and C.throws.anim != null

# ---------------------------------------------------------------- per frame, before the pose blend (TPA.update)
func update(dt: float, real_dt: float) -> void:
	var k := wkey()
	if k != key or root == null or not is_instance_valid(root) or root.get_parent() != C.rig.g: build(k)
	var T: float = C.sim_t
	var pr := per()
	var want: bool = C.ctl and C.inp.atk
	var A = C.arms
	tp.copy_from(A.aim_pose()); cy.copy_from(carry_pose())
	head_yaw = 0.0; free_ax = null; pole_r = null
	track.step(C, A.ranged_stats().range, real_dt)
	var ap := track.pitch
	F = Track.ray(ap, track.yaw)
	var breathe := sin(T * 1.7) * 0.006
	var sway := sin(T * 1.1) * 0.005
	var rk: float = C.ready_k
	st = { attach = false, nocked = false, inHand = false, loaded = true, ball = true, pot = false, rocket = false, rod = false, gone = false }
	if k == "bow" or k == "yumi" or k == "slingshot":
		var sh := k == "slingshot"
		var DL := 0.44 if sh else (0.58 if k == "yumi" else 0.54)
		var An := Vector3(-0.065, 1.575, 0.035)                      # the anchor at the cheek (full draw)
		F = track.from(An)
		var Bg := An + F * DL; Bg.x += 0.012                         # the bow hand's fist
		U = Vector3(-0.08 if sh else -0.27, 1, 0); U = (U - F * U.dot(F)).normalized()
		var bh: float = 0.035 if sh else float(M.get("meta", {}).get("bh", 0.14))
		var Nb := Bg + U * (0.13 if sh else 0.035) - F * bh          # the nock on the braced string (slingshot: the pouch at rest)
		var FT := An + Vector3(-0.06, 0.035, -0.13)                  # the follow-through, past the ear
		var Q0 := Vector3(-0.28, 1.02, 0.08) if sh else Vector3(-0.285, 1.14, -0.2)
		var Q1 := Vector3(-0.2, 1.3, 0.25) if sh else Vector3(-0.33, 1.42, -0.32)
		var c := cyc(pr, 0.1 if sh else 0.16)
		var hp := Vector3.ZERO
		var d := 0.0
		if c.pend:   # a click from a light draw: a quick full draw, the arrow leaves at rel_t
			var s := clampf((T - pend0) / maxf(0.02, rel_t - pend0), 0.0, 1.0)
			d = lerpf(pend_d0, 1.0, e_out(s)); st.attach = true; st.nocked = true; hold = d
		elif c.rel >= 0.0:
			hp = An.lerp(FT, e_out(c.rel)); st.loaded = false
		else:
			var q: float = c.q
			if q < 0.26: hp = FT.lerp(Q0, e_io(q / 0.26)); st.loaded = false
			elif q < 0.42: hp = Q0.lerp(Q1, e_io((q - 0.26) / 0.16)); st.inHand = true
			elif q < 0.66: hp = Q1.lerp(Nb, e_io((q - 0.42) / 0.24)); st.inHand = true
			else:
				st.attach = true; st.nocked = true
				var e := e_io(clampf((q - 0.7) / 0.3, 0.0, 1.0))
				if q < 1.0: hold = e
				else: hold = C.damp(hold, 1.0 if want else (0.2 if sh else 0.3), 16.0 if want else 3.2, dt)
				d = e if q < 1.0 else hold
		if _thr_anim():   # a throw: the bow rides in the right hand meanwhile
			st.attach = false; st.nocked = false; st.inHand = false; d = 0.0; hp = Vector3(-0.25, 1.1, 0.22)
		if st.attach: hp = Nb.lerp(An, d)
		if st.attach and d >= 0.98: hp += Vector3(sin(T * 23) * 0.0012, sin(T * 17) * 0.0012, 0)   # a held full draw trembles
		draw_k = d if st.attach else 0.0
		tp.L = 0; tp.free = Bg; tp.free.y += breathe * 0.5; tp.h = hp; tp.h.y += breathe * 0.5
		tp.q = CapPose.quat(U, F)
		tp.spYaw = (-0.32 if sh else -0.5) + track.yaw * 0.6; tp.hipYaw = -0.08 if sh else -0.12; tp.spPitch = 0.02 - ap * 0.25; tp.spRoll = 0.03; tp.headPitch = -ap * 0.55; tp.gl = 0
		head_yaw = 0.15 if sh else 0.24
		pw = C.damp(pw, 1.0 if st.attach or c.rel >= 0.0 else 0.0, 9.0, dt)
		cy.L = 0; cy.free = Vector3(0.255, 0.93, 0.07); cy.h = Vector3(-0.27, 0.95, 0.05); cy.q = CapPose.quat(Vector3(0, 1, 0.15), Vector3(0, 0, 1))
		free_ax = Vector3(0, 1, 0.1).lerp(U, rk).normalized()
		pole_r = POLE_R.lerp(POLE_DRAW, pw * rk)
		if sh and st.inHand: st.loaded = true
	elif k == "sling":
		var c := cyc(pr, 0.26)
		var Rc := 0.62
		var Hc := Vector3(-0.13, 1.88, 0.04)
		var Hr := track.round_(Vector3(-0.1, 1.5, 0.5))
		var Hb := Vector3(-0.28, 1.02, 0.1)
		var hp := Vector3.ZERO
		var kin := false
		var om := 0.0
		var r := Rc
		var thrust := 0.0
		if c.pend:   # the last turn: the stone is whipped round to the release point
			var s := clampf((T - pend0) / maxf(0.02, rel_t - pend0), 0.0, 1.0)
			theta = p_th0 - p_dth * (0.45 * s + 0.55 * s * s); kin = true; hp = Hc; hp.z += 0.05 * s; hp.y -= 0.03 * s
		elif c.rel >= 0.0:   # the thrust: the arm drives forward and down, the cords go slack
			thrust = e_out(clampf(c.rel / 0.55, 0.0, 1.0)); hp = Hc.lerp(Hr, thrust); st.loaded = false
		else:
			var q: float = c.q
			if q < 0.42:   # down to the bag, a stone in the pouch, back up
				if q < 0.18: hp = Hr.lerp(Hb, e_io(q / 0.18))
				elif q < 0.24: hp = Hb
				else: hp = Hb.lerp(Hc, e_io((q - 0.24) / 0.18))
				st.loaded = q >= 0.2
			else:   # the wind-up: the cords swing out and the whirl speeds as the shot readies
				var w := (q - 0.42) / 0.58
				om = (15.0 if want else 9.5) if q >= 1.0 else lerpf(6.0, 15.0, e_io(w))
				r = Rc if q >= 1.0 else Rc * smoothstep(0.0, 0.3, w)
				kin = true; hp = Hc
		if rk < 0.6: kin = false
		if kin and not c.pend: theta -= om * dt
		var th := theta
		if kin:
			var t2 := th - PI / 2
			hp.x += cos(t2) * 0.05; hp.z += sin(t2) * 0.05   # the fist leads the stone
		tp.L = 0; tp.h = hp; tp.q = CapPose.quat(Vector3(0, 1, thrust * 0.8), Vector3(0, -thrust * 0.6, 1))
		tp.free = track.round_(Vector3(0.24, 1.3 + breathe, 0.42)); tp.spYaw = -0.2 - 0.25 * thrust + track.yaw * 0.5; tp.spPitch = 0.03 + 0.12 * thrust - ap * 0.25; tp.headPitch = -ap * 0.5; tp.gl = 0
		cy.L = 0; cy.h = Vector3(-0.27, 0.96, 0.06); cy.q = CapPose.quat(Vector3(0, 1, 0.1), Vector3(0, 0, 1))
		pole_r = POLE_R.lerp(POLE_SLING, rk * (1.0 - thrust))
		# the pouch: driven round the whirl, a pendulum on its cords otherwise
		var anc: Vector3 = cy.h.lerp(hp, rk)
		if pp == null:
			pp = anc - Vector3(0, Rc, 0); ppv = pp
		if kin and dt > 0.0:
			ppv = pp
			pp = Vector3(hp.x + cos(th) * r, Hc.y - 0.08 - 0.07 * sin(th) - (Rc - r) * 1.15, hp.z + sin(th) * r)
		elif dt > 0.0:
			var kd := 0.93 if c.rel >= 0.0 else 0.975
			var vel: Vector3 = (pp - ppv) * kd
			ppv = pp
			pp = pp + vel + Vector3(0, -6.5 * dt * dt, 0)
			var dd: Vector3 = pp - anc
			var L := maxf(dd.length(), 1e-4)
			if L > Rc: pp = anc + dd / L * Rc
	elif k == "chistera":
		var c := cyc(pr, 0.32)
		const KH := [[-0.2, 1.7, -0.2], [-0.15, 1.96, 0.05], [-0.08, 1.55, 0.5], [0.1, 1.06, 0.33]]
		const KB := [[0.1, 0.45, -0.88], [0.05, 0.92, 0.38], [0, -0.15, 1], [0.45, -0.8, 0.35]]
		const KE := [[0, 0.9, 0.4], [0, -0.3, 0.95], [0, -1, -0.1], [0.3, 0.3, -0.9]]
		var a := 0
		var b := 0
		var f := 0.0
		if c.pend or c.rel >= 0.0:
			var s: float = (0.3 * clampf((T - pend0) / maxf(0.02, rel_t - pend0), 0.0, 1.0)) if c.pend else 0.3 + 0.7 * c.rel
			if s < 0.35: a = 0; b = 1; f = e_in(s / 0.35)
			elif s < 0.6: a = 1; b = 2; f = (s - 0.35) / 0.25
			else: a = 2; b = 3; f = e_out((s - 0.6) / 0.4)
			st.ball = s < 0.32
		else:
			var q: float = c.q
			st.ball = q >= 0.4
			if q < 0.45: a = 3; b = 0; f = e_io(q / 0.45)
		var v3 := func(x: Array) -> Vector3: return Vector3(x[0], x[1], x[2])
		var h: Vector3 = v3.call(KH[a]).lerp(v3.call(KH[b]), f)
		var bd: Vector3 = v3.call(KB[a]).lerp(v3.call(KB[b]), f)
		var ed: Vector3 = v3.call(KE[a]).lerp(v3.call(KE[b]), f)
		tp.L = 0; tp.h = track.round_(h); tp.h.y += breathe; tp.q = track.turn() * CapPose.quat(bd, ed)
		var tw := 0.0
		if c.pend or c.rel >= 0.0: tw = 0.0 if a == 0 else (0.5 * f if a == 1 else 0.5 + 0.5 * f)
		elif a == 3: tw = 1.0 - f
		tp.free = track.round_(Vector3(0.25, 1.28 + breathe, 0.42)); tp.spYaw = -0.22 + 0.4 * tw + track.yaw * 0.5; tp.spPitch = 0.02 + 0.09 * tw - ap * 0.25; tp.headPitch = -ap * 0.5
		if rk < 0.3: st.ball = true
	elif k == "spear" or k == "javelin":
		_spear(T, pr, ap, breathe, dt)
	elif k == "mini" or k == "rocket" or k == "quad":
		var rkt := k == "rocket"
		var ts: float = T - A.shot_t
		var kick := smoothstep(0.0, 0.025, ts) * exp(-ts * (6.5 if rkt else 22.0)) if ts >= 0.0 and ts < 0.6 else 0.0
		var firing: bool = not rkt and want and A.spinV > 0.55
		var at := -1.0 if A.side_n == 1 else 1.0
		for s in [1.0, -1.0]:   # his right hand, his left
			var mine: float = kick if at == s else 0.0
			var p: Vector3 = tp.h if s > 0 else tp.free
			if rkt: p = p.lerp(track.round_(p), 0.6)   # (the miniguns only tip in his hands at the hip: a friend's copy reads from where they are held whether he is ready, CapQuad.follow)
			var to := track.from(p)
			to = to.rotated(Vector3(-to.z, 0, to.x).normalized(), mine * (0.3 if rkt else 0.04))
			var over := Vector3.UP - to * to.y
			if over.length_squared() < 1e-4: over = Vector3(0, 0, -1)
			over = over.normalized()
			var q := CapPose.quat(over, to) if rkt else CapPose.quat(to, -over)
			p.z -= mine * (0.12 if rkt else 0.03); p.y += mine * (0.03 if rkt else 0.006) + breathe; p.x += sway
			if firing: p += Vector3(randf() - 0.5, randf() - 0.5, (randf() - 0.5) * 0.86) * 0.014
			if s > 0: tp.h = p; tp.q = q
			else: tp.free = p; tp.qL = q
		tp.L = 0; cy.L = 0; tp.spYaw += track.yaw * 0.5 - at * kick * (0.16 if rkt else 0.02); tp.spPitch -= kick * (0.09 if rkt else 0.0) + ap * 0.25; tp.headPitch = -ap * 0.5
		if firing: tp.spPitch += 0.07; tp.lk += 0.16; tp.rk += 0.16; tp.hipY -= 0.04; tp.la += 0.06; tp.ra += 0.06; belt_ph = fmod(belt_ph + dt * 9.0, 1.0)
	else:
		_guns(k, T, pr, want, breathe, sway)

## batch 35/36: the javelin: ONE WHIP. Held, drawn right back at shoulder height; let go, the hips open, the chest follows, the
## hand comes through over the shoulder and the spear leaves ahead of his head; then he reaches over his shoulder for the next
func _spear(T: float, pr: float, ap: float, breathe: float, dt: float) -> void:
	var c := cyc(pr, 0.3)
	var sk := stab_k()
	var ch: float = pend_ch if c.pend else C.arms.throw_charge   # (the charge is spent when the shot is called: the whip keeps the draw it had)
	tp.h = tp.h.lerp(track.round_(tp.h), 0.5); tp.q = track.lay(tp.q, track.from(tp.h))
	var h0: Vector3 = tp.h
	var q0: Quaternion = tp.q
	var cock := track.round_(Vector3(-0.34, 1.66 + 0.03 * ch, -0.4 - 0.12 * ch), 0.6)
	var apex := track.round_(Vector3(-0.27, 1.93, -0.04), 0.6)
	var relP := track.round_(Vector3(-0.12, 1.72, 0.42), 0.6)
	var fol := track.round_(Vector3(0.1, 1.14, 0.45), 0.4)
	var back := Vector3(-0.2, 1.76, -0.3)
	var qCock := track.lay(CapPose.quat(Vector3(0, 0, 1), Vector3(0, -1, 0)), (track.from(cock) + Vector3(0, 0.05, 0)).normalized())
	var qFol := CapPose.quat(Vector3(0.25, -0.45, 0.86), Vector3(0, -0.88, -0.47))
	var qBack := CapPose.quat(Vector3(0.15, 1, -0.25), Vector3(0, 0, 1))
	var bez := func(a: Vector3, b: Vector3, c2: Vector3, u: float) -> Vector3:
		var w := 1.0 - u
		return a * (w * w) + b * (2.0 * w * u) + c2 * (u * u)
	var ph := 0.0
	var fade := 1.0
	var lh := -1.0
	st.inHand = true
	if c.pend:
		var s := clampf((T - pend0) / maxf(0.02, rel_t - pend0), 0.0, 1.0)
		var sC := 0.0 if pend_sp >= 0.8 else 0.42
		if s < sC:
			var e := maxf(pend_sp, e_io(s / sC)); tp.h = h0.lerp(cock, e); tp.q = q0.slerp(qCock, e); ph = -e
		else:
			var u := e_in(clampf((s - sC) / (1.0 - sC), 0.0, 1.0)); tp.h = bez.call(cock, apex, relP, u); tp.q = qCock; ph = -1.0 + u; lh = u
		sp_k = 1.0
	elif c.rel >= 0.0:
		var e := e_out(c.rel); tp.h = relP.lerp(fol, e); tp.q = qCock.slerp(qFol, smoothstep(0.0, 0.6, c.rel)); st.inHand = false; sp_k = 0.0; ph = e; lh = 1.0
	elif c.q < 1.0:
		var q: float = c.q
		sp_k = 0.0
		if q < 0.42:
			var e := e_io(q / 0.42); tp.h = fol.lerp(back, e); tp.q = qFol.slerp(qBack, e); st.inHand = false
		else:
			var e := e_io(clampf((q - 0.42) / 0.5, 0.0, 1.0)); tp.h = back.lerp(h0, e); tp.q = qBack.slerp(q0, e)
		ph = 1.0; fade = 1.0 - e_io(clampf(q / 0.7, 0.0, 1.0))
		tp.L = 0; tp.free = Vector3(0.24, 1.08 + breathe, 0.22).lerp(Vector3(0.28, 1.04, 0.1), fade)
	else:
		var rdy: bool = C.arms.sp_ready and C.ctl
		sp_k = C.damp(sp_k, 1.0 if rdy else 0.0, 11.0 if rdy else 9.0, dt)
		var e := e_io(sp_k)
		if e > 0.002: tp.h = h0.lerp(cock, e); tp.q = q0.slerp(qCock, e)
		ph = -e
	if ph < -0.01 or c.pend or c.rel >= 0.0:   # the left hand: off the shaft and pointing as he draws back, pulled down to the hip through the whip
		tp.L = 0
		var dk := minf(1.0, -ph * 4.0 + (1.0 if lh >= 0.0 else 0.0))
		tp.free = Vector3(0.22, 1.08, 0.22).lerp(Vector3(0.22, 1.52, 0.52), maxf(0.0, dk)).lerp(Vector3(0.28, 1.04, 0.1), maxf(0.0, lh))
	# the body: the hips lead, the chest follows, the weight goes back onto the rear foot and rolls forward through the throw
	var hy: float; var sy0: float; var spP: float; var lt: float; var lk: float; var rt: float; var rkk: float
	if ph <= 0.0:
		var whip: bool = c.pend and lh >= 0.0
		var m := 1.0 if whip else -ph
		var u := ph + 1.0 if whip else 0.0
		var a := smoothstep(0.0, 0.6, u)
		var b := smoothstep(0.15, 1.0, u)
		var cc := smoothstep(0.3, 1.0, u)
		hy = lerpf(-0.22, 0.2, a) * m; sy0 = lerpf(-0.55, 0.12, b) * m; spP = lerpf(-0.07, 0.12, cc) * m
		lt = lerpf(0.28, 0.32, u) * m; lk = lerpf(0.12, 0.3, u) * m; rt = lerpf(-0.22, -0.32, u) * m; rkk = lerpf(0.36, 0.12, u) * m
	else:
		var f := ph
		hy = 0.2 + 0.05 * f; sy0 = 0.12 + 0.3 * f; spP = 0.12 + 0.08 * f; lt = 0.32; lk = 0.3 + 0.06 * f; rt = -0.32 - 0.06 * f; rkk = 0.12 + 0.22 * f
	tp.hipYaw += hy * fade; tp.spYaw += sy0 * fade; tp.spPitch += spP * fade
	tp.lt += lt * fade; tp.lk += lk * fade; tp.rt += rt * fade; tp.rk += rkk * fade; tp.hipY -= 0.035 * absf(ph) * fade
	tp.headPitch = -ap * 0.5; tp.spPitch -= ap * 0.25; tp.spYaw += track.yaw * 0.5
	if sk != 0.0:   # the shaft slides through the front hand
		tp.h += F * (0.5 * sk); tp.gl = (tp.gl if tp.gl != 0.0 else 0.5) - 0.34 * maxf(0.0, sk); tp.spYaw += 0.3 * sk; tp.spPitch += 0.05 * sk; tp.headPitch -= 0.02 * sk
	tp.h.y += breathe
	st.gone = not st.inHand

## the guns, the mortar and the rocket tube stay in the right hand; the shot kicks, the off hand reloads
func _guns(k: String, T: float, pr: float, want: bool, breathe: float, sway: float) -> void:
	var c := cyc(pr, 0.05 if k == "mini1" else 0.25)
	var rammed := k == "musket" or k == "arquebus" or k == "longgun"
	var kick := exp(-c.rel * 3.5) * smoothstep(0.0, 0.12, c.rel) if c.rel >= 0.0 else 0.0
	# the butt stays at his shoulder, the barrel lies on what the crosshair is on (the mortar's where its shell leaves for it)
	tp.h = track.round_(tp.h, 0.5 if k == "mini1" else 1.0)
	var to := track.from(tp.h)
	if k == "mortar": to = Track.ray(lob_pitch(C.arms.ranged_stats(), float(C.arms.stage().arc)), track.yaw); tp.h.y -= 0.04
	tp.q = track.lay(tp.q, to); F = to
	tp.headPitch -= track.pitch * 0.5; tp.spPitch -= track.pitch * 0.25; tp.spYaw += track.yaw * 0.5
	var ax: Vector3 = tp.q * Vector3.UP
	var kk: float = KK.get(k, 1.0)
	tp.h += ax * (-0.075 * kick * kk); tp.h.y += 0.02 * kick * kk
	var side_a := ax.cross(Vector3.UP)
	if side_a.length_squared() > 1e-6: tp.q = Quaternion(side_a.normalized(), 0.22 * kick * kk) * tp.q
	tp.spPitch -= 0.07 * kick * kk; tp.headPitch += 0.03 * kick * kk
	tp.h.y += breathe; tp.h.x += sway
	var sk := stab_k()
	if sk != 0.0: tp.h += F * (0.44 * sk); tp.spYaw += 0.22 * sk; tp.spPitch += 0.04 * sk
	var grip := func(at: float) -> Vector3: return tp.q * Vector3(0, at, 0) + tp.h
	if k == "mini1":
		var firing: bool = want and C.arms.spinV > 0.55
		tp.gl = 0.17   # the left hand on the body, not the turning barrels
		if firing: tp.h.x += (randf() - 0.5) * 0.016; tp.h.y += (randf() - 0.5) * 0.016; tp.spPitch += 0.06; tp.lk += 0.14; tp.rk += 0.14; tp.hipY -= 0.03; belt_ph = fmod(belt_ph + 0.016 * 9.0, 1.0)
		if want: tp.la += 0.05; tp.ra += 0.05
	elif c.rel < 0.0 and not c.pend and c.q > 0.06 and c.q < 0.93:
		var q: float = c.q
		var gp: Vector3 = grip.call(tp.gl if tp.gl != 0.0 else 0.3)
		var mzOff := 1.03 if k == "musket" or k == "arquebus" else (1.27 if k == "longgun" else (1.36 if k == "sniper" else (0.5 if k == "mortar" else 0.88)))
		if k == "rail50":   # a fresh charge: the left hand drops to the cell under the receiver, draws it half out and slams it home
			var cell: Vector3 = tp.q * Vector3(0, 0.13 * RAIL50_S, 0.15 * RAIL50_S) + tp.h
			var dn: Vector3 = tp.q * Vector3(0, 0, 1)
			var pull := sin((q - 0.3) / 0.32 * PI) if q > 0.3 and q < 0.62 else 0.0
			tp.L = 0; tp.free = gp.lerp(cell + dn * (0.02 + 0.07 * pull), smoothstep(0.06, 0.26, q) * (1.0 - smoothstep(0.7, 0.9, q)))
		elif k == "sniper":   # the bolt, worked back and home beside the grip
			var bolt: Vector3 = tp.q * Vector3(0.064, 0.05, -0.02) + tp.h
			var bdir: Vector3 = tp.q * Vector3.UP
			var pull := sin((q - 0.3) / 0.4 * PI) if q > 0.3 and q < 0.7 else 0.0
			tp.L = 0; tp.free = gp.lerp(bolt + bdir * (-0.1 * pull), smoothstep(0.06, 0.28, q) * (1.0 - smoothstep(0.72, 0.92, q)))
		elif rammed:   # port arms: the gun swings up across the chest, the left hand rams the ball home twice
			var pa := smoothstep(0.06, 0.2, q) * (1.0 - smoothstep(0.8, 0.93, q))
			tp.h = tp.h.lerp(Vector3(-0.24, 1.0, 0.2), pa)
			tp.q = tp.q.slerp(CapPose.quat(Vector3(0.36, 0.93, 0.05), Vector3(0, -0.1, 1)), pa)
			var mz: Vector3 = tp.q * Vector3(0, mzOff, 0) + tp.h
			var bdir: Vector3 = tp.q * Vector3.UP
			var ph := clampf((q - 0.24) / 0.5, 0.0, 1.0)
			var pump := 0.5 - 0.5 * cos(ph * TAU * 2.0) if ph > 0.0 and ph < 1.0 else 0.0
			var lh := mz + bdir * (0.07 + 0.2 * (1.0 - pump))
			tp.L = 0; tp.free = gp.lerp(lh, smoothstep(0.12, 0.24, q) * (1.0 - smoothstep(0.74, 0.86, q)))
			st.rod = q > 0.22 and q < 0.76; rod_a = lh; rod_b = lh + bdir * (-0.82 if k == "longgun" else -0.62)
		else:
			var mz: Vector3 = tp.q * Vector3(0, mzOff, 0.04) + tp.h
			var bdir: Vector3 = tp.q * Vector3.UP
			var hip := Vector3(0.27, 1.04, 0.04)
			var above := mz + bdir * (0.34 if k == "rocket" else 0.16)
			var into := mz + bdir * 0.04
			var lh: Vector3
			if q < 0.26: lh = gp.lerp(hip, e_io((q - 0.06) / 0.2))
			elif q < 0.5: lh = hip.lerp(above, e_io((q - 0.26) / 0.24))
			elif q < 0.68: lh = above.lerp(into, e_io((q - 0.5) / 0.18))
			else: lh = into.lerp(gp, e_io(minf(1.0, (q - 0.68) / 0.25)))
			tp.L = 0; tp.free = lh
			if k == "mortar": st.pot = q > 0.24 and q < 0.6
			else: st.rocket = q > 0.24 and q < 0.66
			ldir = bdir

## batch 35: the thrust's envelope (Arms.stab sets stab_t0)
func stab_k() -> float:
	var t: float = C.sim_t - stab_t0
	if t < 0.0 or t > 0.36: return 0.0
	if t < 0.07: return -0.22 * e_in(t / 0.07)
	if t < 0.12: return lerpf(-0.22, 1.0, e_out((t - 0.07) / 0.05))
	if t < 0.19: return 1.0
	return 1.0 - e_io((t - 0.19) / 0.17)

## the extras the pose blend can't carry, scaled by how far he's at the ready (CapRig.apply reads them)
func extras() -> Dictionary:
	var o := { headYaw = head_yaw * C.ready_k }
	if free_ax != null: o.freeAx = free_ax
	if pole_r != null: o.poleR = pole_r
	o.gunOn = C.rig != null and C.rig.gun_l != null and not _thr_anim()
	return o

## when the shot is clicked: how long until it leaves the weapon (third person only)
func shot_delay() -> float:
	var k := wkey()
	var T: float = C.sim_t
	var d := 0.0
	if root and key == k and C.ready_k > 0.2:
		if k == "bow" or k == "yumi" or k == "slingshot":
			pend_d0 = draw_k; d = 0.0 if draw_k >= 0.85 else 0.06 + 0.12 * (1.0 - draw_k)
		elif k == "sling":   # the stone must come round to the release point: a fast last turn
			var dth := fposmod(theta - (PI + 0.35), TAU)
			if dth < 0.5: dth += TAU
			p_th0 = theta; p_dth = dth; d = clampf(dth / 26.0, 0.06, 0.2)
		elif k == "chistera": d = 0.1
		elif k == "spear" or k == "javelin":
			pend_sp = sp_k; pend_ch = C.arms.throw_charge; d = 0.085 if pend_sp > 0.8 else 0.17
	pend0 = T; rel_t = T + d
	return d

# ---------------------------------------------------------------- after the rig is solved (TPA.post)
func _bone_pt(bone: String, node: Node3D, p: Vector3) -> Vector3:
	var R = C.rig
	return R.skel.get_bone_global_pose(R.bi[bone]) * (node.transform * p)

func post() -> void:
	var R = C.rig
	if root == null or not is_instance_valid(root) or R == null: return
	var rk: float = C.ready_k
	root.visible = true
	for a in att.values(): a.visible = true
	var k := key
	left_held = k == "bow" or k == "yumi" or k == "slingshot"
	var fistL: Vector3 = R.skel.get_bone_global_pose(R.arms.L.hand) * Vector3(0, -0.05, 0)
	var gripR: Vector3 = R.weapon.position
	var own := k == "bow" or k == "yumi" or k == "sling" or k == "slingshot"
	var show_w: bool = not own and not st.get("gone", false)
	if R.weapon.visible != show_w:
		R.weapon.visible = show_w
	if _hid_rig and _hid_rig != R and is_instance_valid(_hid_rig.weapon): _hid_rig.weapon.visible = true
	_hid_weapon = not show_w; _hid_rig = R if _hid_weapon else null
	var mz = null
	if left_held:
		var sh := k == "slingshot"
		var obj: Node3D = M.get("fork") if sh else M.get("bow")
		if obj == null: return
		var thr := _thr_anim()
		var at: Vector3 = R.skel.get_bone_global_pose(R.arms.R.hand) * Vector3(0, -0.05, 0) if thr else fistL
		var qa := basis(U, -F)
		var qc := basis(Vector3(0, 1, 0.12), Vector3(-0.35, 0, -1))
		obj.transform = Transform3D(Basis(qc.slerp(qa, 0.0 if thr else rk)), at)
		var live: bool = st.attach and not thr and rk > 0.3
		if not sh:
			var meta: Dictionary = M.get("meta", {})
			var flex := draw_k * rk * (0.24 if k == "yumi" else 0.3)
			var pu: Node3D = M.limbU_pv
			var pl: Node3D = M.limbL_pv
			pu.rotation.x = flex; pl.rotation.x = -flex
			var tU := pu.transform * _v(meta.get("limbU", {}), "tip")
			var tL := pl.transform * _v(meta.get("limbL", {}), "tip")
			var rr := (tU.y - 0.035) / maxf(0.1, tU.y - tL.y)
			var rest := tU.lerp(tL, rr)
			tU = obj.transform * tU; tL = obj.transform * tL; rest = obj.transform * rest
			var nock := gripR if live else rest
			rod(M.strA, tU, nock); rod(M.strB, nock, tL)
			var restA := obj.transform * Vector3(-0.024, 0.04, 0)
			var dir := restA - nock
			if dir.length_squared() < 0.002: dir = F
			dir = dir.normalized()
			if live: dir = dir.slerp(F, 0.75)   # a light draw is too short a line to point by: the arrow itself lies on the aim
			var AL: float = float(meta.get("AL", 0.64))
			var ar: Node3D = M.arrow
			ar.visible = st.nocked and live
			if ar.visible:
				ar.transform = Transform3D(Basis(_arc(Vector3(0, 0, -1), dir)), nock)
				mz = nock + dir * (AL + 0.06)
			if mz == null: mz = restA + dir * 0.08   # batch 53: the arrows come from the bow
			var a2: Node3D = M.arrow2
			a2.visible = st.inHand and rk > 0.3 and not thr
			if a2.visible:
				var d2 := (F + U * 0.9).normalized()
				a2.transform = Transform3D(Basis(_arc(Vector3(0, 0, -1), d2)), gripR - d2 * 0.12)
		else:
			var meta: Dictionary = M.get("meta", {})
			var tA := obj.transform * _v(meta, "tipA", Vector3(-0.068, 0.18, 0))
			var tB := obj.transform * _v(meta, "tipB", Vector3(0.068, 0.18, 0))
			var restP := obj.transform * Vector3(0, 0.17, 0.05)
			var ps := gripR if live else restP
			rod(M.bA, tA, ps); rod(M.bB, tB, ps)
			(M.pouch as Node3D).transform = Transform3D(obj.transform.basis, ps)
			var stn: Node3D = M.stone
			stn.visible = st.loaded and (live or st.inHand)
			stn.position = gripR if st.inHand and not live else ps
			if live:
				var dir := restP - ps
				if dir.length_squared() < 1e-4: dir = F
				mz = ps + dir.normalized() * 0.12
	elif k == "sling":
		var top := gripR - Vector3(0, 0.03, 0)
		var p: Vector3 = pp if pp != null else top - Vector3(0, 0.6, 0)
		var cd := p - top
		var L := maxf(cd.length(), 1e-3)
		cd /= L
		var side := cd.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 1e-4 else Vector3(1, 0, 0)
		rod(M.cA, top, p + side * 0.05); rod(M.cB, top, p - side * 0.05)
		(M.pouch as Node3D).transform = Transform3D(Basis(basis(cd, side)), p)
		var stn: Node3D = M.stone
		stn.visible = st.loaded; stn.position = p + cd * 0.012
		mz = p
	elif k == "chistera":
		mz = R.weapon.transform * CHI_BALL
	elif TWIN_S.has(k):
		var tw: Dictionary = M.get("twin", {})
		var S: float = TWIN_S[k]
		var rkt := k == "rocket"
		var on_gun := func(wg: Node3D, a, d := Vector3(0, 0.9, 0)) -> Vector3:
			if not a is Array: return wg.transform * d
			var o := Vector3(a[0], a[1], a[2]) * S
			o = Vector3(-o.x, o.y, -o.z) if rkt else Vector3(-o.x, -o.z, -o.y)
			return wg.transform * o
		mz = on_gun.call(R.weapon, tw.get("R", {}).get("mz"))
		var gl: Node3D = R.gun_l if R.gun_l and R.gun_l.visible else R.weapon
		mz_wl = R.to_world(on_gun.call(gl, tw.get("L", tw.get("R", {})).get("mz")))
		if not rkt:
			ej_w = R.to_world(on_gun.call(R.weapon, tw.get("R", {}).get("eject")))
			ej_wl = R.to_world(on_gun.call(gl, tw.get("L", tw.get("R", {})).get("eject")))
		if belts.size() and M.has("back"):   # a belt from each drum on his back to its gun's feed
			var o: Array = M.get("meta", {}).get("packP", {}).get("out", [0.235, 0, -0.135])
			for i in mini(2, belts.size()):
				var sg := 1.0 if i else -1.0   # i = 0: his right (char -x)
				var wg: Node3D = gl if i else R.weapon
				var feed = tw.get("L" if i else "R", {}).get("feed")
				var a := _bone_pt("spine", M.back, Vector3(sg * float(o[0]), float(o[1]), float(o[2])))
				var d: Vector3 = on_gun.call(wg, feed, Vector3(0, 0.2, 0))
				var b := a + Vector3(sg * 0.2, -0.2, 0.02)
				var c := d + Vector3(sg * 0.2, -0.22, -0.1)
				belts[i].visible = i == 0 or (R.gun_l != null and R.gun_l.visible)
				_lay(belts[i], a, b, c, d, belt_ph, Vector3(0, 0, 1))
		if R.quad: _shoulders(R, tw, S)
	else:
		if MZ_OFF.has(k):
			var o: Array = MZ_OFF[k]
			mz = R.weapon.transform * Vector3(o[0], o[1], o[2])
		if M.has("arm1"): _harness()
		if M.has("rod"):
			var rd: Node3D = M.rod
			rd.visible = st.rod and rk > 0.5
			if rd.visible and rod_a != null: rod(rd, rod_b, rod_a)
		if M.has("pot"):
			var pt: Node3D = M.pot
			pt.visible = st.pot and rk > 0.5
			if pt.visible: pt.position = fistL
		if M.has("rocket"):
			var rr: Node3D = M.rocket
			rr.visible = st.rocket and rk > 0.5
			if rr.visible: rr.transform = Transform3D(Basis(_arc(Vector3.UP, ldir)), fistL)
	if mz != null:
		mz_w = R.to_world(mz); mz_t = C.sim_t
	if not TWIN_S.has(k): mz_wl = mz_w

## the bow line's last form: the guns over his shoulders are laid on his aim, their muzzles read, their belts hung from the drums
func _shoulders(R, tw: Dictionary, S: float) -> void:
	var A = C.arms
	var dt := clampf(C.sim_t - _sh_t, 0.0, 0.1); _sh_t = C.sim_t
	var ts: float = C.sim_t - A.shot_t
	var k := exp(-ts * 22.0) * smoothstep(0.0, 0.02, ts) if ts >= 0.0 and ts < 0.5 else 0.0
	var firing: bool = C.ctl and C.inp.atk and A.spinV > 0.55
	# (left hand and right shoulder fire together, then the other two: CapArms.QUAD)
	R.quad.aim(C.ready_k, track, [k if A.side_n == 1 else 0.0, k if A.side_n == 0 else 0.0], A.spinA, firing, dt)
	if not firing and R.quad.heat > 0.3 and randf() < dt * 16.0:   # let go, the hot barrels steam
		var v: Vector3 = A.muzzle(C, randf() < 0.5, randf() < 0.5)
		C.fx("steam", [v.x, v.y, v.z, 0.3 if A.aimK <= 0.5 else 0.12])
	var o: Array = M.get("meta", {}).get("packP", {}).get("out", [0.235, 0, -0.135])
	for i in 2:
		var T: Dictionary = tw.get("L" if i else "R", {})
		var pt := func(k2: String) -> Vector3:
			var a := _v(T, k2) * S
			return R.quad.on_gun(i, Vector3(-a.x, -a.z, -a.y))
		mz_s[i] = R.to_world(pt.call("mz")); ej_s[i] = R.to_world(pt.call("eject"))
		if belts.size() < 4 or not M.has("back"): continue
		var sg := 1.0 if i else -1.0
		var a := _bone_pt("spine", M.back, Vector3(sg * float(o[0]), float(o[1]) + 0.06, float(o[2]) - 0.03))
		var d: Vector3 = pt.call("feed")
		_lay(belts[2 + i], a, a + Vector3(sg * 0.17, 0.06, -0.05), d + Vector3(sg * 0.15, -0.12, -0.06), d, belt_ph, Vector3(0, 0, 1))
var _sh_t := 0.0

## V6.2 AmmoBelt.lay: the links along a cubic from a (the drum) to d (the gun), controls b and c; ph: how far they have crept on
func _lay(mi: MultiMeshInstance3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ph: float, nose: Vector3) -> void:
	const K := 31
	var p := PackedVector3Array()
	var l := PackedFloat32Array()
	p.resize(K + 1); l.resize(K + 1)
	for i in K + 1:
		var u := float(i) / K
		var w := 1.0 - u
		p[i] = a * (w * w * w) + b * (3.0 * w * w * u) + c * (3.0 * w * u * u) + d * (u * u * u)
		l[i] = l[i - 1] + p[i].distance_to(p[i - 1]) if i else 0.0
	var L := l[K]
	var mm := mi.multimesh
	var step := 0.0275
	var j := K - 1
	var cnt := 0
	for i in BELT_N:
		var s := L - (i + 1 - ph) * step
		if s < 0.0: break
		while j > 0 and l[j] > s: j -= 1
		var u := clampf((s - l[j]) / maxf(1e-5, l[j + 1] - l[j]), 0.0, 1.0)
		var Y := (p[j + 1] - p[j]).normalized()
		var Z := -nose
		Z -= Y * Z.dot(Y)
		Z = Z.normalized() if Z.length_squared() > 1e-4 else Vector3(1, 0, 0)
		mm.set_instance_transform(cnt, Transform3D(Basis(Y.cross(Z), Y, Z), p[j].lerp(p[j + 1], u)))
		cnt += 1
	mm.visible_instance_count = cnt

## batch 50: the Siegebreaker's harness arm, from the pivot at his hip to the ball mount under the gun: two links folding at an elbow
func _harness() -> void:
	var R = C.rig
	var L1 := 0.34
	var L2 := 0.3
	var A := _bone_pt("hips", M.bag, Vector3(-0.03, 0.075, 0))
	var Bm: Vector3 = R.weapon.transform * Vector3(0, 0.29 * RAIL50_S, 0.1 * RAIL50_S)
	var u := Bm - A
	var d := maxf(1e-3, u.length())
	u /= d
	var dd := clampf(d, absf(L1 - L2) + 0.02, L1 + L2 - 0.005)
	var a := (L1 * L1 - L2 * L2 + dd * dd) / (2.0 * dd)
	var hh := sqrt(maxf(0.0, L1 * L1 - a * a))
	var w := Vector3(-1, -0.45, -0.25)
	w -= u * w.dot(u)
	w = w.normalized() if w.length_squared() > 1e-6 else Vector3(-1, 0, 0)
	var E := A + u * a + w * hh
	rod(M.arm1, A, E); (M.arm1 as Node3D).scale = Vector3.ONE
	(M.elbow as Node3D).position = E
	rod(M.armR, E, Bm)
	rod(M.arm2, E, Bm); (M.arm2 as Node3D).scale = Vector3.ONE
