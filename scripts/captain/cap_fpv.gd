class_name CapFPV
extends Node3D
## First-person arms (V6.2 FPV, batch 28/31/35/40/47/53, game.js 43857-44582). Aiming a ranged weapon shows the captain's own forearms and
## hands working it: the bow drawn to the corner of the mouth (string bent to the fingers, limbs flexing, an arrow fetched from the quiver
## and nocked), the long guns rammed between shots, the javelin hurled from the ear, the sling whirled and thrust, the slingshot's bands
## stretched, the chistera whipped overhand, the hand mortar fed a fire-pot, the miniguns shaking at the hips.
## Lives under the camera (camera space: -Z ahead, +Y up, like three's). Meshes are V6.2's own, exported by tools/extract/export_fpv.js
## into assets/models/fpv (the arms are ours: tools/models/captain/fpv.js; fingers and thumbs skinned on bones hroot/f<i>_<j>/t0/t1), w_<key>.glb (g = the weapon, ex = loose
## parts placed in rig space, both named after FPV's W.p keys).
## The view guard (V6.2 FPV.guard) eases the whole rig aside when any of it comes near the crosshair; V6.2's separate depth pass is
## the shader's ks_fpv instance flag (the rig's depth squeezed in front of the world, so it never clips into a wall).

const ARM := { up = 0.36, fore = 0.32, shR = Vector3(0.17, -0.27, 0.1), shL = Vector3(-0.17, -0.27, 0.1), grip = Vector3(-0.028, 0, -0.07) }
const TPA_KEYS := { bow = ["bow", "musket", "mini1", "mini", "quad"], sling = ["sling", "slingshot", "chistera", "mortar", "rocket"],
	spear = ["javelin", "arquebus", "longgun", "sniper", "rail50"] }

var A := {}          # R / L: { side, up, fore, hand, skel, wrist, q, hk }
var arms_root: Node3D
var arms_id := ""
var wk := ""
var W: Node3D        # the weapon scene root
var g: Node3D        # the weapon (rig space)
var ex: Node3D       # loose parts
var p := {}          # named parts
var meta := {}
var rise := 0.0
var theta := 0.0
var mz := Vector3.ZERO
var mzL := Vector3.ZERO
var _sx := 0.0
var _sy := 0.0
var _py = null
var _pp = null
var _tq := []
var _gx := 0.0
var _gy := 0.0
var _samp := {}     # MeshInstance3D -> PackedVector3Array: up to ~48 of its vertices (the guard's probes), [] for thin rods

func _init() -> void:
	name = "FPV"   # wear() gives it his arms

## his arms, dressed as his armour is (tools/models/captain/fpv.js); tiers with the same sleeves and guards share a pair
const ARMS := [0, 2, 2, 3, 4, 5, 5, 7, 7, 9, 10, 11, 12]
static func arms_for(tier: int) -> String: return "arms%d" % ARMS[clampi(tier, 0, 12)]
func wear(tier: int) -> void:
	var id := arms_for(tier)
	if id != arms_id: _arms(id)

func _arms(id: String) -> void:
	arms_id = id
	if arms_root:
		remove_child(arms_root)
		arms_root.queue_free()
		_samp.clear()
	var got := CapRig._get_model("fpv", id)
	var s: Node3D = got[0]
	var root: Node3D = s.find_child("R", true, false).get_parent()
	if (got[1] as Dictionary).has("hd"): CapRig.skin(root)
	for c in root.find_children("*", "", true, false): c.owner = null
	for side in ["R", "L"]:
		var n: Node3D = root.get_node(side)
		var kids := n.get_children()
		var a := { side = 1.0 if side == "R" else -1.0, up = kids[0], fore = kids[1], hand = kids[2], wrist = Vector3.ZERO, q = Quaternion.IDENTITY, hk = 1.0 }
		a.skel = (a.hand as Node3D).find_children("*", "Skeleton3D", true, false)[0]
		A[side] = a
	root.owner = null
	root.get_parent().remove_child(root)
	s.free()
	add_child(root)
	move_child(root, 0)   # guard() reads him as the first child
	arms_root = root
	_fpv_mark(root)
	_tq = [q_look(Vector3(-0.32, 0.42, -0.85), Vector3(1, 0, 0)), q_look(Vector3(-0.85, 0.0, -0.55), Vector3(0, 1, 0))]

static func key_for(k: String, si: int) -> String:
	var L: Array = TPA_KEYS.get(k, TPA_KEYS.sling)
	return L[clampi(si, 0, L.size() - 1)]

func build_weapon(k: String) -> void:
	if W: W.queue_free()
	W = null; g = null; ex = null; p = {}; meta = {}
	var path := KsU.mpath("res://assets/models/fpv/w_%s.glb" % CapTPA.SAME.get(k, k))
	if not ResourceLoader.exists(path): return
	var s: Node3D = (load(path) as PackedScene).instantiate()
	W = s
	add_child(s)
	g = s.find_child("g", true, false)
	ex = s.find_child("ex", true, false)
	for n in s.find_children("*", "Node3D", true, false):
		if not p.has(n.name): p[n.name] = n
	if k == "quad": _shoulders()
	_fpv_mark(s)
	_samp.clear()
	var mp := path.get_basename() + ".json"
	if FileAccess.file_exists(mp): meta = JSON.parse_string(FileAccess.get_file_as_string(mp))
	if ex: ex.transform = Transform3D.IDENTITY

# ================================================================= helpers
static func e_io(t: float) -> float: return CapMoves.e_io(clampf(t, 0.0, 1.0))
static func e_out(t: float) -> float: return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)
static func sst(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)

## a quaternion whose -Z looks along fwd with +Y toward upv
static func q_look(fwd: Vector3, upv: Vector3) -> Quaternion:
	var Z := -fwd.normalized()
	var X := upv.cross(Z).normalized()
	var Y := Z.cross(X)
	return Basis(X, Y, Z).get_rotation_quaternion()

## hand orientation from the axis the thumb runs along (d) and where the back of the hand faces (b)
static func hand_q(d: Vector3, b: Vector3, left: bool) -> Quaternion:
	var Y := d.normalized()
	var X := (b - Y * b.dot(Y)).normalized()
	if left: X = -X
	return Basis(X, Y, X.cross(Y)).get_rotation_quaternion()

func grip(a: Dictionary, at: Vector3, d: Vector3, b: Vector3) -> void:
	a.q = hand_q(d, b, a.side < 0.0)
	a.wrist = at - a.q * Vector3(ARM.grip.x * a.side * a.hk, 0, ARM.grip.z * a.hk)

func place(a: Dictionary, at: Vector3, q: Quaternion) -> void:
	a.wrist = at; a.q = q

## finger curl (0 open .. 1 fist) per finger [index, middle, ring, little], thumb (0 out .. 1 across the grip)
func curl(a: Dictionary, c, th := 0.6) -> void:
	var cs: Array = c if c is Array else [c, c, c, c]
	var sk: Skeleton3D = a.skel
	for i in 4:
		var k := clampf(float(cs[i]), -0.15, 1.1)
		var sp := (1.5 - i) * 0.05 * (1.0 - maxf(0.0, k))
		sk.set_bone_pose_rotation(1 + i * 3, Quaternion(Basis.from_euler(Vector3(sp, k * 1.35, 0))))
		sk.set_bone_pose_rotation(2 + i * 3, Quaternion(Basis.from_euler(Vector3(0, k * 1.55, 0))))
		sk.set_bone_pose_rotation(3 + i * 3, Quaternion(Basis.from_euler(Vector3(0, k * 1.0, 0))))
	sk.set_bone_pose_rotation(13, _tq[0].slerp(_tq[1], clampf(th, 0.0, 1.0)))
	sk.set_bone_pose_rotation(14, Quaternion(Basis.from_euler(Vector3(0, th * 0.75, 0))))

## two-bone IK, then lay the meshes on the bones
func solve(a: Dictionary) -> void:
	var S: Vector3 = ARM.shR if a.side > 0.0 else ARM.shL
	var H: Vector3 = a.wrist
	var Au: float = ARM.up; var Bn: float = ARM.fore
	var d := H - S
	var L := clampf(d.length(), absf(Au - Bn) + 0.01, Au + Bn - 0.002)
	var u := d.normalized()
	var ca := clampf((Au * Au + L * L - Bn * Bn) / (2.0 * Au * L), -1.0, 1.0)
	var sa := sqrt(1.0 - ca * ca)
	var pole := Vector3(a.side * 0.75, -1, 0.35)
	pole = (pole - u * pole.dot(u)).normalized()
	var E := S + u * Au * ca + pole * Au * sa
	var Wp := S + u * L
	if Wp.distance_to(H) > 0.003: H = Wp   # out of reach: the hand stays on the arm
	a.up.transform = Transform3D(Basis(Quaternion(Vector3.UP, (E - S).normalized())), S)
	# the forearm rolls with the hand, so the bracer's splints stay on the back of the arm
	var fy := (H - E).normalized()
	var bk: Vector3 = (a.q * Vector3(1, 0, 0)) * a.side
	var fz := (bk - fy * bk.dot(fy)).normalized()
	a.fore.transform = Transform3D(Basis(fy.cross(fz), fy, fz), E)
	a.hand.transform = Transform3D(Basis(a.q) * Basis.from_scale(Vector3(a.side * a.hk, a.hk, a.hk)), H)

## a thin rod (unit length along +Y) stretched from a to b
static func rod(m: Node3D, a: Vector3, b: Vector3) -> void:
	if m == null: return
	var d := b - a
	var l := maxf(d.length(), 1e-4)
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, d / l)) * Basis.from_scale(Vector3(1, l, 1)), a)

func _set_w(o: Node3D, at: Vector3, q: Quaternion) -> void:
	o.transform = Transform3D(Basis(q) * Basis.from_scale(o.transform.basis.get_scale()), at)
func wp(x: float, y: float, z: float) -> Vector3: return g.transform * Vector3(x, y, z)
func wd(x: float, y: float, z: float) -> Vector3: return g.transform.basis.get_rotation_quaternion() * Vector3(x, y, z)
static func eq(x: float, y: float, z: float) -> Quaternion: return Quaternion(Basis.from_euler(Vector3(x, y, z)))
func _pp_(n: String) -> Node3D: return p.get(n)
## a part placed in rig space while it is a child of g
func _in_g(o: Node3D, at: Vector3, q: Quaternion) -> void:
	var gi := g.transform.affine_inverse()
	o.transform = Transform3D(gi.basis.get_rotation_quaternion() * q, gi * at)

# ================================================================= per frame
var home := Vector3.ZERO   # where it hangs when nothing pushes it aside (Captain.view_away)
func update(C, real_dt: float) -> void:
	var arms = C.arms
	var k := key_for(arms.main, arms.stage_idx())
	if k != wk:
		wk = k; build_weapon(k)
	visible = W != null
	if W == null: return
	rise = C.damp(rise, 1.0, 9.0, real_dt)
	# sway: the rig lags the view a touch, bobs with the stride, breathes when still
	var mv: bool = Vector2(C.mvx, C.mvz).length() > 0.5
	var t: float = C.real_t
	var yv: float = (wrapf(C.cam_yaw - (_py if _py != null else C.cam_yaw), -PI, PI)) / maxf(1e-3, real_dt)
	var pv: float = (C.cam_pitch - (_pp if _pp != null else C.cam_pitch)) / maxf(1e-3, real_dt)
	_py = C.cam_yaw; _pp = C.cam_pitch
	_sx = C.damp(_sx, clampf(-yv * 0.006, -0.03, 0.03), 8.0, real_dt); _sy = C.damp(_sy, clampf(-pv * 0.005, -0.03, 0.03), 8.0, real_dt)
	var bob := sin(t * 9.0) * 0.008 if mv else sin(t * 1.5) * 0.003
	var bobx := cos(t * 4.5) * 0.007 if mv else 0.0
	position = Vector3(_sx + bobx, _sy + bob - (1.0 - rise) * 0.3, 0)
	rotation = Vector3((1.0 - rise) * 0.5, 0, 0)
	animate(C, k, real_dt)
	for s in ["R", "L"]: solve(A[s])
	guard(C, real_dt)
	home = position

## every mesh of the rig: no shadow, and drawn in front of the world (the shader's ks_fpv: V6.2's own depth pass)
static func _fpv_mark(n: Node) -> void:
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter(&"ks_fpv", 1.0)

## V6.2 FPV.guard (batch 47, Noah: "nothing should ever block where the user is looking"): the weapon, the hands and what they carry are
## sampled; if any of it comes within a small circle round the crosshair, the whole rig eases aside (down and out) just far enough.
func guard(C, rdt: float) -> void:
	var cam: Camera3D = get_parent() as Camera3D
	if cam == null: return
	var t := tan(deg_to_rad(cam.fov) / 2.0)
	var zone := 0.13
	var st := [0.0, 0.0, 0.0, -0.4]   # worst, dx, dy, dz
	var me := transform   # this rig in camera space
	var inv := global_transform.affine_inverse()
	var roots: Array = []
	if W: roots.append(W)
	roots.append(get_child(0))
	for r in roots:
		for mi in (r as Node).find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree(): continue
			var smp: PackedVector3Array = _samples(mi)
			if smp.is_empty(): continue
			var M: Transform3D = me * (inv * mi.global_transform)
			for v in smp:
				var q: Vector3 = M * v
				if q.z > -0.02: continue
				var nx := q.x / -q.z / t
				var ny := q.y / -q.z / t
				var d := sqrt(nx * nx + ny * ny)
				if d >= zone: continue
				var pen := zone - d
				if pen > st[0]:
					st[0] = pen; st[3] = q.z
					if d > 1e-3: st[1] = nx / d; st[2] = ny / d
					else: st[1] = 0.6; st[2] = -0.8
	var want: float = (st[0] + 0.01) * -st[3] * t if st[0] > 0.0 else 0.0
	_gx = C.damp(_gx, want * st[1], 18.0 if st[0] > 0.0 else 5.0, rdt)
	_gy = C.damp(_gy, want * st[2], 18.0 if st[0] > 0.0 else 5.0, rdt)
	if absf(_gx) + absf(_gy) > 1e-5: position.x += _gx; position.y += _gy

func _samples(mi: MeshInstance3D) -> PackedVector3Array:
	if _samp.has(mi): return _samp[mi]
	var out := PackedVector3Array()
	var m := mi.mesh
	if m != null and m.get_surface_count() > 0:
		var ab := m.get_aabb()
		var thin := minf(ab.size.x, minf(ab.size.y, ab.size.z)) < 0.015 and ab.size.length() > 0.2   # rods and strings: ignored (V6.2 userData.thin)
		if not thin:
			var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var stp := maxi(1, vs.size() / 48)
			for i in range(0, vs.size(), stp): out.append(vs[i])
	_samp[mi] = out
	return out

func muzzle_world(left := false, sh := false) -> Vector3:
	return global_transform * (mz_s[int(left)] if sh else mzL if left else mz)

## the bow line's last form: the two guns over his shoulders come in at the upper corners of the view
var mz_s: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hot: ShaderMaterial
func _shoulders() -> void:
	_hot = null
	for i in 2:
		var o: Node3D = (g if i == 0 else _pp_("gL")).duplicate(); o.name = "gS%d" % i
		ex.add_child(o); p["gS%d" % i] = o

## where the gun throws its empty cases out (meta's "eject", gun space); null if this weapon has no port
func port_world(left := false) -> Variant:
	var m: Dictionary = meta.get("L" if left else "R", {})
	var o: Node3D = p.get("gL") if left else g
	if not m.has("eject") or o == null: return null
	return o.global_transform * _v(m.eject)

func animate(C, k: String, rdt: float) -> void:
	var arms = C.arms
	var RS: Dictionary = arms.ranged_stats()
	var rate := maxf(0.3, float(RS.get("rate", 1.0)))
	var c := clampf(1.0 - arms.fireT * rate, 0.0, 1.0)
	var ts: float = C.sim_t - arms.shot_t
	var dt: float = rdt
	var want: bool = C.inp.get("atk", false) and not arms.is_melee()
	var kick := ts / 0.035 if ts < 0.035 else exp(-(ts - 0.035) * 11.0)
	var AR: Dictionary = A.R; var AL: Dictionary = A.L
	# the throw (R) while aiming: the weapon dips away, the right hand throws, then the weapon comes back
	var dip := 0.0
	var thr = null
	var TA = C.throws.anim if C.throws else null
	if TA != null and TA.fp:
		var tt: float = C.sim_t - TA.t0
		if tt >= 0.0 and tt <= 0.62:
			thr = { kind = TA.kind, id = TA.id, tt = tt }
			dip = sst(0.0, 0.1, tt) * (1.0 - sst(0.42, 0.62, tt))
	_thr_vis(false)
	match k:
		"bow", "yumi":
			var G := Vector3(0.135, -0.165 - dip * 0.25, -0.56)   # low and to the right, its top leaning out: the middle of the view stays free
			_set_w(g, G, eq(0, -0.24, -0.2))   # turned a little, so the string clears his forearm
			var rel := ts < 0.16 and ts >= 0.0
			var reload := c < 0.48
			var drawK := 0.0 if rel else (1.0 if c >= 0.88 else (0.0 if c <= 0.48 else e_io((c - 0.48) / 0.4)))
			var flex := drawK * (0.2 if k == "yumi" else 0.26)
			var lU: Node3D = _pp_("limbU_pv"); var lL: Node3D = _pp_("limbL_pv")
			var mU: Dictionary = meta.get("limbU", { tip = [0, 0.44, 0.06], pv = [0, 0.1, 0] })
			var mL: Dictionary = meta.get("limbL", { tip = [0, -0.44, 0.06], pv = [0, -0.1, 0] })
			if lU: lU.rotation.x = flex
			if lL: lL.rotation.x = -flex
			var nock_rest := wp(0, 0.025, 0.13)
			var anchor := Vector3(0.05, -0.165, -0.17)
			var nock := nock_rest.lerp(anchor, drawK)
			if rel: nock.z += sin(ts * 90.0) * exp(-ts * 22.0) * 0.02
			var tipU := g.transform * (Quaternion(Basis.from_euler(Vector3(flex, 0, 0))) * _v(mU.tip) + _v(mU.pv))
			var tipL := g.transform * (Quaternion(Basis.from_euler(Vector3(-flex, 0, 0))) * _v(mL.tip) + _v(mL.pv))
			rod(_pp_("strA"), tipU, nock); rod(_pp_("strB"), nock, tipL)
			var hook_q := func(at: Vector3) -> Quaternion: return q_look((wp(-0.012, 0.028, 0) - at).normalized(), Vector3(-0.25, 1, 0.1))
			var hp: Vector3
			var hq: Quaternion
			var curlR := 0.82
			if rel:
				var e := e_out(ts / 0.16)
				hp = anchor + Vector3(-0.05 * e, 0.025 * e, 0.07 * e); hq = hook_q.call(anchor); curlR = lerpf(0.82, 0.1, e)
			elif reload:
				var quiv := Vector3(-0.3, -0.38, 0.02)
				var after := anchor + Vector3(-0.05, 0.025, 0.07)
				if c < 0.16:
					var e := e_io(c / 0.16); hp = after.lerp(quiv, e); curlR = lerpf(0.15, 0.7, e)
				elif c < 0.4:
					hp = quiv.lerp(nock_rest + Vector3(-0.01, -0.01, 0.025), e_io((c - 0.16) / 0.24)); curlR = 0.7
				else:
					var e := e_io((c - 0.4) / 0.08)
					hp = nock_rest + Vector3(-0.01, -0.01, 0.025) * (1.0 - e); curlR = lerpf(0.7, 0.82, e)
				hq = hook_q.call(hp)
			else:
				hp = nock; hq = hook_q.call(hp)
				if drawK >= 1.0: hp += Vector3(sin(C.real_t * 23.0) * 0.0006, sin(C.real_t * 17.0) * 0.0006, 0)
			var hook: Vector3 = hq * Vector3(0.026 * AL.hk, 0.012 * AL.hk, -0.104 * AL.hk)
			place(AL, hp - hook, hq)
			curl(AL, [curlR, curlR, curlR + 0.25, curlR + 0.3], 0.95)
			var nocked := not rel and c >= 0.4
			var ar: Node3D = _pp_("arrow"); var ar2: Node3D = _pp_("arrow2")
			if ar:
				ar.visible = nocked
				if nocked: _in_g(ar, nock, q_look(wp(-0.014, 0.03, 0) - nock, Vector3.UP))
			if ar2:
				ar2.visible = not rel and c >= 0.2 and c < 0.4
				if ar2.visible: _in_g(ar2, AL.wrist + AL.q * Vector3(0.03, 0, -0.09), q_look(Vector3(0.3, 0.5, -1), Vector3.UP))
			grip(AR, wp(0, 0, 0.004), wd(0, 1, 0), wd(1, 0, 0.35)); curl(AR, 0.95, 0.85)
			mz = wp(-0.014, 0.03, -0.12)
		"musket", "volley", "arquebus", "longgun":
			var vol := k == "volley"
			var BL := 0.82
			var rl := sst(0.1, 0.24, c) * (1.0 - sst(0.76, 0.9, c)) if not vol and c > 0.1 and c < 0.9 else 0.0
			var kk := kick * (0.8 if vol else 1.0)
			var p0 := Vector3(0.078 + rl * 0.08, -0.122 + kk * 0.008 - rl * 0.2 - dip * 0.25, -0.17 + kk * 0.06 - rl * 0.04)
			_set_w(g, p0, eq(kk * 0.16 + rl * 0.82 - dip * 0.6, 0.035 - rl * 0.2, -0.03 + rl * 0.16))
			var serp: Node3D = _pp_("serp")
			if serp: serp.rotation.x = 0.9 * (1.0 - sst(0.1, 0.3, ts)) if ts >= 0.0 and ts < 0.3 else 0.0
			grip(AL, wp(0, -0.005, -0.34), wd(0, 0, -1), wd(-0.5, -1, 0)); curl(AL, 0.7, 0.5)
			var ram: Node3D = _pp_("ramrod"); var stow: Node3D = _pp_("rodStow")
			if rl > 0.05:
				var m2 := wp(0, 0.032, -BL - 0.04)
				var ax := wd(0, 0, -1)
				var ph := clampf((c - 0.28) / 0.4, 0.0, 1.0)
				var pump := 0.5 - 0.5 * cos(ph * TAU * 2.0) if ph > 0.0 and ph < 1.0 else 0.0
				var top := m2 + ax * (-0.2 + pump * 0.17)
				var hp := wp(0, -0.012, 0.03).lerp(top, sst(0.05, 0.6, rl))
				grip(AR, hp, -ax, wd(1, 0.2, 0)); curl(AR, 0.85, 0.6)
				if ram:
					ram.visible = rl > 0.5
					if ram.visible: rod(ram, hp + ax * 0.02, hp + ax * (-0.55 - (BL - 0.82)))
				if stow: stow.visible = not (ram and ram.visible)
			else:
				grip(AR, wp(0, -0.014, 0.035), wd(0, 0.55, -0.83), wd(1, 0, 0)); curl(AR, [0.35, 0.92, 0.95, 0.97], 0.55)
				if ram: ram.visible = false
				if stow: stow.visible = true
			mz = wp(0, 0.032, -BL - 0.08)
		"spear", "javelin":
			var G := Vector3(0.15, -0.085 - dip * 0.25, -0.27)
			var rel := ts >= 0.0 and ts < 0.14
			var hp := G
			var held := true
			var curlR := 0.86
			if rel:
				var e := e_out(ts / 0.14); hp += Vector3(-0.04 * e, 0.035 * e, -0.3 * e); held = ts < 0.04; curlR = lerpf(0.86, 0.3, e)
			elif c < 0.9 and ts >= 0.0:
				var low := Vector3(0.24, -0.5, -0.12)
				var fwd := G + Vector3(-0.03, 0.04, -0.26)
				if c < 0.45:
					hp = fwd.lerp(low, e_io(c / 0.4)); held = false; curlR = 0.4
				else:
					hp = low.lerp(G, e_io((c - 0.45) / 0.4))
			_set_w(g, hp, eq(0.03 + (0.0 if held else 0.2), -0.08, 0.04))
			g.visible = held
			grip(AR, wp(0, 0, 0), wd(0, 0, 1), wd(0.85, 0.5, 0))
			curl(AR, [curlR, curlR + 0.04, curlR + 0.06, curlR + 0.08] if held else curlR, 0.75 if held else 0.4)
			grip(AL, Vector3(-0.2, -0.52, -0.14), Vector3(0, 1, 0), Vector3(-1, 0, 0)); curl(AL, 0.6, 0.4)
			mz = wp(0, 0, -0.3)
		"mini1":
			var fire: bool = want and arms.spinV > 0.55
			var sh := 0.0035 if fire else 0.0
			var kr := exp(-ts * 26.0) * 0.35 if ts >= 0.0 and fire else 0.0
			g.transform = Transform3D(Basis.from_euler(Vector3(0.06 + kr * 0.03 - dip * 0.5, 0.06, -0.05)) * Basis.from_scale(g.transform.basis.get_scale()),
				Vector3(0.125 + randf_range(-0.5, 0.5) * sh, -0.128 + randf_range(-0.5, 0.5) * sh - dip * 0.25, -0.43 + randf_range(-0.5, 0.5) * sh + kr * 0.03))
			_spin_bar(g, arms, 1.0)
			mz = g.transform * (_v(meta.R.mz) if meta.has("R") and meta.R.has("mz") else Vector3(0, 0, -0.6))
			grip(AR, wp(0, 0, 0), wd(-1, 0, 0), wd(0, 1, 0.25)); curl(AR, [0.72 if want else 0.45, 0.92, 0.95, 0.97], 0.7)
			grip(AL, wp(-0.062, -0.085, -0.13), wd(0.35, -1, 0), wd(-0.7, 0.7, 0)); curl(AL, 0.6, 0.45)
		"mini", "rocket", "quad":
			var rkt := k == "rocket"
			var fire: bool = not rkt and want and arms.spinV > 0.55
			var sh := 0.0035 if fire else 0.0
			var kr := (kick if rkt else (exp(-ts * 26.0) * 0.35 if fire else 0.0)) if ts >= 0.0 else 0.0
			var gL: Node3D = _pp_("gL")
			var four := k == "quad"
			for s in [1.0, -1.0]:
				var o: Node3D = g if s > 0.0 else gL
				if o == null: continue
				var mine := kr if not (rkt or four) or (arms.side_n == 1) == (s < 0.0) else 0.0   # both miniguns kick; of the launchers and of the four, the one that fired
				var dp := dip if s > 0.0 else 0.0
				var sc := o.transform.basis.get_scale()
				if rkt: o.transform = Transform3D(Basis.from_euler(Vector3(0.03 + mine * 0.18 - dp * 0.5, s * 0.075, s * 0.16)) * Basis.from_scale(sc), Vector3(s * 0.205, -0.2 + mine * 0.014 - dp * 0.3, -0.4 + mine * 0.08))
				else: o.transform = Transform3D(Basis.from_euler(Vector3(0.05 + mine * 0.03 - dp * 0.5, s * 0.1, -s * 0.07)) * Basis.from_scale(sc), Vector3(s * 0.185 + randf_range(-0.5, 0.5) * sh, -0.14 + randf_range(-0.5, 0.5) * sh - dp * 0.25, -0.36 + randf_range(-0.5, 0.5) * sh + mine * 0.03))
				if not rkt: _spin_bar(o, arms, s)
				var a2: Dictionary = AR if s > 0.0 else AL
				var ot := o.transform
				var oq := ot.basis.get_rotation_quaternion()
				var pp := ot * Vector3(0, -0.015 if rkt else 0.0, 0)
				var dd: Vector3 = oq * (Vector3(0, 1, -0.12) if rkt else Vector3(-s, 0, 0))
				var bb: Vector3 = oq * (Vector3(s, 0, 0.1) if rkt else Vector3(0, 1, 0.25))
				grip(a2, pp, dd, bb); curl(a2, [0.72 if want else 0.45, 0.92, 0.95, 0.97], 0.7)
				var side_k := "R" if s > 0.0 else "L"
				var mzl: Vector3 = _v(meta[side_k].mz) if meta.has(side_k) and meta[side_k].has("mz") else Vector3(0, 0, -0.5)
				if s > 0.0: mz = ot * mzl
				else: mzL = ot * mzl
				if not four: continue
				var i := 0 if s > 0.0 else 1
				var o2: Node3D = p["gS%d" % i]
				var m2 := kr if (arms.side_n == 1) == (s > 0.0) else 0.0   # (fires with the other hand's)
				var up := 1.0 - smoothstep(0.0, 1.0, clampf(arms.aimK, 0.0, 1.0))   # they swing down into view as he aims
				o2.transform = Transform3D(Basis.from_euler(Vector3(-0.2 + up * 0.7 + m2 * 0.03, s * 0.24, s * 0.35)) * 0.86, Vector3(s * 0.56 + randf_range(-0.5, 0.5) * sh, 0.41 + up * 0.25 + randf_range(-0.5, 0.5) * sh, -0.12 + m2 * 0.035))
				_spin_bar(o2, arms, s)
				mz_s[i] = o2.transform * mzl
				if C.rig and C.rig.quad:   # the barrels glow with the ones on his body, softer: they fill far more of the view
					if _hot == null:
						_hot = C.rig.quad.hot.duplicate()
						for n in ["R_bar", "L_bar"]: for b in W.find_children(n, "", true, false): C.rig.quad.glow(b, _hot)
					_hot.set_shader_parameter(&"heat", C.rig.quad.heat * C.rig.quad.heat * 0.6)
		"sling":
			var rel := ts >= 0.0 and ts < 0.3
			var ready := clampf((c - 0.45) / 0.4, 0.0, 1.0)
			var om := 0.0 if rel else (0.0 if c < 0.45 else lerpf(6.0, 14.0, ready))
			theta = fmod(theta + om * dt, TAU)
			var hand0 := Vector3(0.23, -0.135, -0.42)
			var u1 := Vector3(0, 1, 0); var u2 := Vector3(0.55, 0, -0.84).normalized()
			var Rr := 0.27; var rw := 0.03
			var hp := hand0
			var pouch: Vector3
			var loaded := not rel and c >= 0.3
			var qd: Quaternion
			if rel:
				var s0 := ts / 0.3
				var back := sin(PI * clampf(s0 / 0.25, 0.0, 1.0)) * (1.0 if s0 < 0.25 else 0.0)
				var e := e_out((s0 - 0.2) / 0.5)
				var ret := sst(0.7, 1.0, s0)
				hp = (hand0 + Vector3(0.01, 0.03 * back, 0.05 * back)).lerp(Vector3(0.06, -0.1, -0.66), e * (1.0 - ret * 0.35))
				var ph := lerpf(-0.6, 1.9, e)
				pouch = hp + u1 * cos(ph) * Rr * (1.0 - 0.3 * e) + u2 * sin(ph) * Rr + Vector3(0, -0.12 * ret, 0)
				qd = q_look(Vector3(-0.15, 0.05 - 0.25 * e, -1), Vector3(0.4, 1, 0.1))
			elif c < 0.45:
				hp = Vector3(0.06, -0.1, -0.6).lerp(Vector3(0.24, -0.42, -0.22), e_io(c / 0.2)).lerp(hand0, e_io((c - 0.25) / 0.2))
				pouch = hp + Vector3(0, -0.3, 0.02 * sin(C.real_t * 5.0))
				qd = q_look(Vector3(-0.1, -0.2, -1), Vector3(0.5, 1, 0))
			else:
				var r := Rr * sst(0.45, 0.6, c)
				hp += u1 * cos(theta + 1.57) * rw + u2 * sin(theta + 1.57) * rw
				pouch = hp + u1 * (cos(theta) * r - (1.0 - r / Rr) * 0.3) + u2 * sin(theta) * r
				qd = q_look(Vector3(-0.12 + sin(theta) * 0.125, 0.15 + cos(theta) * 0.25, -1), Vector3(0.45, 1, 0.05))
			place(AR, hp, qd); curl(AR, [0.92, 0.95, 0.95, 0.9], 0.75)
			var hw: Vector3 = AR.wrist + AR.q * Vector3(-0.022, -0.016, -0.06)
			var side := (pouch - hw).cross(Vector3(0, 0, 1)).normalized() * 0.022
			rod(_pp_("cA"), hw, pouch + side); rod(_pp_("cB"), hw, pouch - side)
			var pch: Node3D = _pp_("pouch")
			if pch: pch.transform = Transform3D(Basis(Quaternion(Vector3.UP, (hw - pouch).normalized())), pouch)
			var lp: Node3D = _pp_("loop")
			if lp: lp.position = hw
			var st: Node3D = _pp_("stone")
			if st: st.visible = loaded; st.position = pouch
			var rk := sin(PI * clampf(ts / 0.3, 0.0, 1.0)) if rel else 0.0
			place(AL, Vector3(-0.15, -0.16, -0.46) + Vector3(0.03 * rk, -0.04 * rk, 0.14 * rk), q_look(Vector3(0.15, 0.05, -1), Vector3(-0.6, 1, 0)))
			curl(AL, [0.05 + rk * 0.5, 0.15 + rk * 0.5, 0.3 + rk * 0.4, 0.4 + rk * 0.3], 0.2)
			mz = pouch if rel else hp + Vector3(0, 0.05, -0.3)
		"slingshot":
			_set_w(g, Vector3(-0.07, -0.145 - dip * 0.25, -0.38), eq(0.05, 0.08, -0.12))
			var tipA := wp(-0.043, 0.1, 0); var tipB := wp(0.043, 0.1, 0); var mid := wp(0, 0.1, 0.015)
			var rest := mid + Vector3(0, -0.015, 0.06); var full := Vector3(0.06, -0.11, -0.2)
			var rel := ts >= 0.0 and ts < 0.18
			var reload := c < 0.45
			var drawK := 0.0 if rel or reload else (1.0 if c >= 0.88 else e_io((c - 0.45) / 0.43))
			var pouch: Vector3; var hp: Vector3; var cr := 0.6
			if rel:
				var s := ts / 0.18
				pouch = (mid + Vector3(0, 0, -0.06 * sin(s * PI) * exp(-s * 2.0))).lerp(rest, sst(0.3, 1.0, s)); hp = full + Vector3(0.03, -0.01, 0.04) * e_out(s); cr = 0.25
			elif reload:
				pouch = rest
				hp = (full + Vector3(0.03, -0.01, 0.04)).lerp(Vector3(0.25, -0.4, -0.1), e_io(c / 0.2)).lerp(rest + Vector3(0.02, -0.01, 0.04), e_io((c - 0.22) / 0.2))
			else:
				pouch = rest.lerp(full, drawK); hp = pouch + Vector3(0.02, -0.012, 0.045)
			var q := q_look(mid - hp, Vector3(0.2, 1, 0))
			place(AR, hp - q * Vector3(-0.02 * AR.hk, 0, -0.1 * AR.hk), q); curl(AR, [cr, cr + 0.1, 0.9, 0.95], 0.8)
			rod(_pp_("bA"), tipA, pouch + Vector3(-0.012, 0, 0)); rod(_pp_("bB"), tipB, pouch + Vector3(0.012, 0, 0))
			var pch: Node3D = _pp_("pouch")
			if pch: pch.transform = Transform3D(Basis(q), pouch)
			var st: Node3D = _pp_("stone")
			if st:
				st.visible = not rel and (c >= 0.42 or not reload)
				st.position = hp if reload and c < 0.42 else pouch
			grip(AL, wp(0, -0.04, 0), wd(0, 1, 0), wd(-1, 0, 0.2)); curl(AL, 0.95, 0.85)
			mz = mid
		"chistera":
			var keys := [[Vector3(0.2, -0.3, -0.46), Vector3(0.3, 1, -0.15), Vector3(0.6, 0.15, 0.8)], [Vector3(0.26, 0.0, -0.4), Vector3(0.1, 0.65, -1), Vector3(-0.7, 0.3, 0.6)],
				[Vector3(0.17, -0.15, -0.52), Vector3(-0.12, -0.5, -1), Vector3(-1, 0.3, 0)], [Vector3(-0.13, -0.3, -0.42), Vector3(-0.7, -0.8, -0.2), Vector3(-0.2, 0.4, -1)]]
			var pose := func(s: float) -> Array:
				var i := mini(2, floori(s))
				var f := e_io(s - i)
				return [keys[i][0].lerp(keys[i + 1][0], f), keys[i][1].lerp(keys[i + 1][1], f), keys[i][2].lerp(keys[i + 1][2], f)]
			var s := 3.0 * e_out(ts / 0.26) * 0.999 if ts >= 0.0 and ts < 0.26 else 0.0
			var P3: Array = pose.call(s)
			if not (ts >= 0.0 and ts < 0.26) and c < 0.62 and ts >= 0.0:
				var e := e_io((c - 0.15) / 0.47)
				var A0: Array = pose.call(2.999); var A1: Array = pose.call(0.0)
				P3 = [A0[0].lerp(A1[0], e) + Vector3(0, -0.14 * sin(PI * e), 0), A0[1].lerp(A1[1], e), A0[2].lerp(A1[2], e)]
			place(AR, P3[0], q_look(P3[1], P3[2])); curl(AR, 0.8, 0.6)
			var ces: Node3D = _pp_("cesta")
			if ces: ces.transform = Transform3D(Basis(AR.q) * Basis.from_scale(Vector3.ONE * AR.hk), AR.wrist)
			var tl: Array = meta.get("tipLocal", [-0.08, 0, -0.42])
			var tip: Vector3 = AR.wrist + AR.q * (_v(tl) * AR.hk)
			var ball: Node3D = _pp_("ball")
			if ball:
				ball.visible = not (ts >= 0.0 and ts < 0.26 and s > 1.6) and not (c < 0.62 and ts >= 0.26)
				ball.position = tip
				ball.scale = Vector3.ONE * (e_out((c - 0.62) / 0.12) if c >= 0.62 and c < 0.74 else 1.0)
			var b2: Node3D = _pp_("ball2")
			if b2: b2.visible = false
			place(AL, Vector3(-0.2, -0.33, -0.36), q_look(Vector3(0.3, 0.5, -1), Vector3(-0.5, 1, 0.2))); curl(AL, 0.35, 0.4)
			mz = tip
		"mortar":
			var rl := sst(0.18, 0.3, c) * (1.0 - sst(0.72, 0.85, c)) if c > 0.18 and c < 0.85 else 0.0
			_set_w(g, Vector3(0.15, -0.215 - kick * 0.03 - dip * 0.25 + rl * 0.02, -0.5 + kick * 0.09), eq(0.24 + kick * 0.35 + rl * 0.2 - dip * 0.6, 0.08, -0.05))
			grip(AR, wp(0, -0.075, 0.16), wd(0, 0.93, -0.36), wd(1, 0, 0.25)); curl(AR, 0.92, 0.75)
			var under := wp(0, -0.06, -0.08); var m2 := wp(0, 0, -0.32)
			var ph := clampf((c - 0.25) / 0.45, 0.0, 1.0)
			if rl > 0.05:
				var lp := under.lerp(Vector3(-0.22, -0.42, -0.25), sst(0, 0.35, ph) * (1.0 - sst(0.35, 0.5, ph))).lerp(m2 + Vector3(0, 0.09, 0.02), sst(0.42, 0.65, ph) * (1.0 - sst(0.85, 1.0, ph)))
				place(AL, lp, q_look(Vector3(0.3, -0.6, -0.8), Vector3(0, 1, 0))); curl(AL, 0.55, 0.5)
			else:
				grip(AL, under, wd(-1, 0, 0), wd(0, -1, 0.3)); curl(AL, 0.75, 0.6)
			var pot: Node3D = _pp_("pot")
			if pot:
				pot.visible = rl > 0.05 and ph > 0.3 and ph < 0.75
				if pot.visible: pot.position = AL.wrist + AL.q * Vector3(-0.03, -0.02, -0.08)
			mz = m2
		_:
			_set_w(g, Vector3(0.12, -0.14, -0.4), Quaternion.IDENTITY)
			grip(AR, wp(0, 0, 0), wd(0, 1, 0), wd(1, 0, 0)); curl(AR, 0.9, 0.7)
			place(AL, Vector3(-0.2, -0.5, -0.2), q_look(Vector3(0, 0, -1), Vector3.UP)); curl(AL, 0.4, 0.4)
			mz = wp(0, 0, -0.5)

	if thr != null: throw_hand(thr, AR)

## the right hand throws (bombs lobbed overhand, stars fanned out flat, kunai flicked twice, rings hurled side-arm)
func throw_hand(T: Dictionary, AR: Dictionary) -> void:
	var tt: float = T.tt
	var at: Vector3; var fw: Vector3; var upv: Vector3; var cl := 0.45
	match T.kind:
		"lob":
			var s := clampf((tt - 0.04) / 0.3, 0.0, 1.0); var e := e_io(s)
			at = Vector3(0.2, 0.0, 0.02).lerp(Vector3(0.18, 0.06, -0.12), sst(0, 0.4, s)).lerp(Vector3(0.04, -0.12, -0.6), sst(0.35, 1.0, s))
			fw = Vector3(0.1, 1, 0.6).lerp(Vector3(0, -0.2, -1), e); upv = Vector3(-0.6, 0.3, 0.6).lerp(Vector3(-0.5, 0.8, 0.2), e); cl = 0.7 if s < 0.6 else 0.15
		"hurl":
			var s := clampf((tt - 0.03) / 0.32, 0.0, 1.0); var e := e_io(s)
			at = Vector3(0.28, -0.18, 0.05).lerp(Vector3(0.05, -0.12, -0.5), e).lerp(Vector3(-0.22, -0.2, -0.42), sst(0.75, 1.0, s))
			fw = Vector3(-0.3, 0.1, -1).lerp(Vector3(-1, 0, -0.3), e); upv = Vector3(0, 1, 0.3); cl = 0.6 if s < 0.65 else 0.1
		"flick":
			var s := clampf((tt - 0.02) / 0.4, 0.0, 1.0); var f := fmod(s * 2.0, 1.0); var e := e_out(f)
			at = Vector3(0.12, -0.08, -0.18).lerp(Vector3(0.08, -0.06, -0.6), e); fw = Vector3(-0.1, 0.4, -1).lerp(Vector3(0, -0.2, -1), e); upv = Vector3(-1, 0.4, 0); cl = 0.6 if f < 0.5 else 0.1
		_:
			var s := clampf((tt - 0.03) / 0.3, 0.0, 1.0); var e := e_io(s)
			at = Vector3(-0.1, -0.16, -0.24).lerp(Vector3(0.14, -0.11, -0.55), e).lerp(Vector3(0.26, -0.16, -0.42), sst(0.8, 1.0, s))
			fw = Vector3(-1, 0.05, -0.3).lerp(Vector3(0.6, 0, -1), e); upv = Vector3(0, 1, 0.1).lerp(Vector3(0, 0.6, 0.6), e); cl = 0.25 + 0.4 * (1.0 - sst(0.4, 0.9, s))
	var q := q_look(fw.normalized(), upv)
	place(AR, at, q); curl(AR, [cl, cl, cl + 0.2, cl + 0.25], 0.5)
	var rel := { lob = 0.26, hurl = 0.22, flick = 0.13, fan = 0.16 }
	if float(tt) < float(rel.get(T.kind, 0.16)):
		_thr_model(T.id)
		_thr_vis(true)
		_thr.transform = Transform3D(Basis(q), AR.wrist + q * Vector3(-0.02 * AR.hk, 0.005, -0.08 * AR.hk))

var _thr: Node3D
var _thr_id := ""
func _thr_model(id: String) -> void:
	if _thr and _thr_id == id: return
	if _thr: _thr.queue_free()
	var path := KsU.mpath("res://assets/models/fpv/thr_%s.glb" % id)
	_thr = (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else Node3D.new()
	add_child(_thr); _thr_id = id
	_fpv_mark(_thr)
func _thr_vis(on: bool) -> void:
	if _thr: _thr.visible = on

## where the right hand is in the world right now (the throws leave from it)
func right_hand_world() -> Vector3:
	var a: Dictionary = A.R
	return global_transform * (a.wrist + a.q * Vector3(-0.02 * a.hk, 0, -0.09 * a.hk))

func _spin_bar(o: Node3D, arms, s: float) -> void:
	var bar: Node3D = o.find_child("R_bar" if s > 0.0 else "L_bar", true, false)
	if bar: bar.rotation.z = -s * arms.spinA

static func _v(a) -> Vector3: return Vector3(float(a[0]), float(a[1]), float(a[2]))
