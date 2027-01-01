class_name CapRig
extends RefCounted
## The captain's body (V6.2 28a/28: buildCaptainModel's rig, applyRig, CapIK, CapKO; game.js 39069-39216, 41917-42010).
## Loads assets/models/captain/<stage>.glb (one skinned mesh on bones hips, spine, neck, armR.up/fore/hand, legL.thigh/shin/foot...)
## and a weapon from assets/models/weapons/<id>.glb, then poses it from a CapPose every frame: the body by angles, the weapon where
## the pose puts it, and both arms by two-bone IK onto the grip (the body is solid to its own arms: CapKO, batch 52).
## All the math runs in the model's own space ("g space": the skeleton's space, before g's scale), as V6.2 did.

const CR := { HIP = 0.96, SPINE = 0.06, SHO_Y = 0.42, SHO_X = 0.19, UP = 0.28, FORE = 0.26, NECK = 0.49, THIGH = 0.43, SHIN = 0.43, LEG_X = 0.095 }
const POLE_R := Vector3(-0.75, -0.5, -0.4)
const POLE_L := Vector3(0.75, -0.5, -0.4)
## batch 52: the keep-out volume, rows [y in spine space, half width, half depth, depth centre] at build 0 + gain per build
const KO := {
	rows = [[-0.19, 0.152, 0.098, 0], [-0.13, 0.168, 0.106, 0.012], [-0.04, 0.162, 0.112, 0.004], [0.07, 0.104, 0.078, 0.004], [0.16, 0.112, 0.083, 0.004], [0.25, 0.12, 0.087, 0.006], [0.325, 0.124, 0.085, 0.004], [0.395, 0.108, 0.072, -0.004], [0.45, 0.07, 0.055, -0.008]],
	gain = [[0.02, 0.004], [0.022, 0.004], [0.022, 0.006], [0.026, 0.02], [0.05, 0.03], [0.058, 0.045], [0.064, 0.05], [0.056, 0.04], [0.04, 0.012]],
	head = [0, 0.62, 0.02, 0.135], armour = 0.018, bare = 0.008, rUp = 0.034, rFore = 0.03, rHand = 0.032, shoulderY = 0.33, n = 20, maxStep = 0.5, wPole = 0.06, wLast = 0.12 }

var root: Node3D          # the imported scene (holds g)
var g: Node3D             # the model root V6.2 moved and turned (keeps its look's scale)
var skel: Skeleton3D
var weapon: Node3D
var weaponL: Node3D
var gun_l: Node3D         # batch 47: the pairs' left gun (twin miniguns / launchers), laid in his left hand by apply
var quad = null           # the bow line's last form: the two guns over his shoulders (cap_quad.gd)
const Quad := preload("res://scripts/captain/cap_quad.gd")
var w := {}               # wInfo: kind, pole, heavy, twin, twinKat, gR, gL, base, tip, glow
var meta := {}
var look := {}
var stage := 1
var weapon_id := ""
var scl := 1.5
var build := 0.0
var bi := {}              # bone name -> index
var rest := {}            # bone name -> rest position (parent space)
var ko := true
var feet: CapBody = null       # set for one apply(): where the ankles go (his knees bend to it); null = the pose's own leg angles
var _ko_t := []
var _ky := PackedFloat64Array(); var _kx := PackedFloat64Array(); var _kz := PackedFloat64Array(); var _kc := PackedFloat64Array()   # _ko_t's columns, for _deep
var arms := {}            # "R"/"L" -> { up, fore, hand (bone idx), S (shoulder in spine space), koT, pen }
var cape: CapCape = null       # the HD looks' cape (cloth on its own joints)
var spins: Array = []          # their turning gears: [bone, rate, angle]
var spine_t := Transform3D()   # the spine's transform in g space, this frame
var _ko_yaw := 0.0

static var _hero_mat: ShaderMaterial
static var _skin_mat: ShaderMaterial   # the HD captain's own material (shaders/ks_captain.gdshader)
static var from_dir := ""              # tests: load the looks from GLB files here (tools/models/build_captain.js output)

## the armour look nearest each of V6.2's eleven stage looks (menus and a battle without gear)
const STAGE_LOOK := [0, 1, 2, 3, 4, 5, 7, 8, 9, 11, 12]

## the picture of him as he is now ("t5:w7", for UI.preview): his armour look and the weapon in his hand
static func portrait_id(C) -> String:
	if C == null: return "t0:w0"
	return "%s:%s" % [C._look_key if C._look_key != "" else "t%d" % STAGE_LOOK[clampi(C.stage, 0, 10)], C.arms.weapon_id()]

## his gear's tiers [armour, helmet, boots, banner] as a look's name, and back: "t3" when all agree, else "t3-1-2-0"
static func look_id(T: Array) -> String:
	return "t%d" % T[0] if T[1] == T[0] and T[2] == T[0] and T[3] == T[0] else "t%d-%d-%d-%d" % T
static func look_tiers(id: String) -> Array[int]:
	var o: Array[int] = []
	for p in id.trim_prefix("t").split("-"): o.append(clampi(p.to_int(), 0, 12))
	while o.size() < 4: o.append(o[0])
	return o

## Each look is four meshes on one skeleton (body, head, legs, banner: tools/models/captain/build.js). Put the piece of another tier in
## place of this one's; its skin finds the bones by name, so it follows this body.
func _swap_piece(part: String, t: int, sk: Skeleton3D, own: Dictionary) -> void:
	var old := sk.get_node_or_null(part) as MeshInstance3D
	if old: sk.remove_child(old); old.queue_free()
	var got := _get_model("looks", "t%d" % t)
	if got[0] == null: return
	var from: Skeleton3D = got[0].get_node("g/Skeleton3D")
	var mi := from.get_node_or_null(part) as MeshInstance3D
	if mi:
		var sn: Skin = mi.skin.duplicate()   # its joints, looked up on this body
		for i in sn.get_bind_count():
			var n := String(sn.get_bind_name(i))
			if n == "": n = from.get_bone_name(sn.get_bind_bone(i))
			# (a body without a banner has no joint for one)
			if part == "banner" and n.begins_with("hangs.ban") and sk.find_bone(n) < 0:
				var b := from.find_bone(n)
				sk.add_bone(n)
				var k := sk.find_bone(n)
				sk.set_bone_parent(k, sk.find_bone(from.get_bone_name(from.get_bone_parent(b))))
				sk.set_bone_rest(k, from.get_bone_rest(b)); sk.reset_bone_pose(k)
			sn.set_bind_name(i, n if sk.find_bone(n) >= 0 else "hips")   # (a joint only the other body has, a plate or the cape: none of this piece hangs on it)
		mi.owner = null; from.remove_child(mi); mi.name = part
		if part == "banner":   # as far off his back as this body's armour and cape need
			var dz := float(own.get("ban", 0.0)) - float(got[1].get("ban", 0.0))
			for i in sn.get_bind_count(): sn.set_bind_pose(i, sn.get_bind_pose(i) * Transform3D(Basis(), Vector3(0, 0, dz)))
		sk.add_child(mi); mi.skin = sn; mi.skeleton = NodePath("..")
	got[0].free()

## a model and its notes: [node, meta]; from from_dir when a test has put one there
static func _get_model(cat: String, id: String) -> Array:
	var f := from_dir.path_join(id + ".glb")
	if from_dir != "" and FileAccess.file_exists(f):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		doc.append_from_file(f, st)
		return [doc.generate_scene(st), JSON.parse_string(FileAccess.get_file_as_string(from_dir.path_join(id + ".json")))]
	var ps := KsData.model(cat, id)
	return [ps.instantiate() if ps else null, KsData.model_meta(cat, id)]

## the HD captain's own material on every mesh below n
static func skin(n: Node) -> void:
	if _skin_mat == null: _skin_mat = load("res://shaders/ks_captain.tres")
	for mi in n.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).material_override = _skin_mat

func load_look(stage_: int, weapon_id_: String = "", cat := "captain", id := "") -> void:
	stage = clampi(stage_, 1, 10)
	if root:
		root.queue_free()
	if cat == "captain":   # no gear to go by: the armour look nearest his stage
		cat = "looks"
		id = "t%d" % STAGE_LOOK[stage]
	var T: Array[int] = look_tiers(id) if cat == "looks" else ([] as Array[int])
	var got := _get_model(cat, "t%d" % T[0] if T else id)
	root = got[0]
	meta = got[1]
	if T:
		for i in 3: if T[i + 1] != T[0]: _swap_piece(["head", "legs", "banner"][i], T[i + 1], root.get_node("g/Skeleton3D"), meta)
	bi = {}; rest = {}
	if cat == "looks":   # V6.2 KS_HERO: the captain's own cel light, rim and albedo grade (shaders/ks_cel.gdshaderinc)
		if _hero_mat == null:
			_hero_mat = (load("res://shaders/ks_vertex_pbr.tres") as Material).duplicate() as ShaderMaterial
			_hero_mat.set_shader_parameter("hero", true)
		if _skin_mat == null: _skin_mat = load("res://shaders/ks_captain.tres")
		for mi in root.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).material_override = _skin_mat if meta.has("hd") else _hero_mat
	look = meta.get("look", {})
	cape = null; spins = []
	build = float(meta.get("build", 0.0))
	g = root.get_node("g")
	scl = g.scale.x
	skel = g.get_node("Skeleton3D")
	for i in skel.get_bone_count():
		bi[skel.get_bone_name(i)] = i
		rest[skel.get_bone_name(i)] = skel.get_bone_rest(i).origin
	for s in ["R", "L"]:
		arms[s] = { up = bi["arm%s.up" % s], fore = bi["arm%s.fore" % s], hand = bi["arm%s.hand" % s], S = rest["arm%s.up" % s], koT = 0.0, pen = 0.0 }
	if meta.has("cape"): cape = CapCape.new(self)
	for sp in meta.get("spins", []):
		if bi.has(sp.bone): spins.append([bi[sp.bone], float(sp.rate), 0.0])
	weapon = g.get_node("weapon")
	w = meta.get("w", {}).duplicate()
	_ko_t = _ko_table()
	_ky.clear(); _kx.clear(); _kz.clear(); _kc.clear()
	for r in _ko_t: _ky.append(r[0]); _kx.append(r[1]); _kz.append(r[2]); _kc.append(r[3])
	if weapon_id_ != "":
		set_weapon(weapon_id_)

## Swap the weapon in his hand for one from assets/models/weapons (w<N>, evo<N>, hammer<N>, axe<N>, r_<path>_<stage>).
## A twin (twin axes, the Heaven Splitters) gets a second copy in the left hand (weaponL).
func set_weapon(id: String) -> void:
	weapon_id = id
	var got := _get_model("weapons", id)
	if got[0] == null:
		push_error("CapRig: no weapon " + id)
		return
	var m: Dictionary = got[1]
	for c in weapon.get_children():   # out of the tree now, so a twin's copy below doesn't take the old weapon along
		weapon.remove_child(c)
		c.queue_free()
	if weaponL:
		weaponL.queue_free()
		weaponL = null
	if gun_l:
		gun_l.queue_free()
		gun_l = null
	if quad: quad.free_nodes(); quad = null
	var inst: Node3D = got[0]
	if m.has("hd"): skin(inst)
	var src: Node3D = inst.get_child(0)
	var yoke: Node3D = null
	for part in src.get_children():
		if part.name == "weapon" or part.name == "tpa":
			for c in part.get_children():
				c.owner = null
				c.reparent(weapon, false)
		elif part.name == "gunL":
			part.owner = null
			for c in part.get_children(): c.owner = null
			part.reparent(g, false)
			gun_l = part
			gun_l.visible = false
		elif part.name == "yoke": yoke = part
	if yoke: src.remove_child(yoke); quad = Quad.new(self, yoke)
	inst.free()
	if m.has("w"):
		w = m.w.duplicate()
	elif m.has("path"):   # a ranged arm: held like a long gun (grip at the origin)
		w = { kind = "ranged", pole = false, gR = 0.0, gL = 0.34, base = 0.0, tip = 0.9, ranged = true, path = m.path }
	if w.get("twin", false) or w.get("twinKat", false):
		weaponL = weapon.duplicate()
		weaponL.name = "weaponL"; weaponL.visible = true   # (the bow before it may have hidden the hand's weapon)
		g.add_child(weaponL)

## what moves by itself on an HD look, after the pose: the cape and the clockwork
func drift(dt: float) -> void:
	if dt <= 0.0: return
	if cape: cape.step(dt)
	for s in spins:
		s[2] = fposmod(s[2] + s[1] * dt, TAU)
		skel.set_bone_pose_rotation(s[0], Quaternion(Vector3.BACK, s[2]))

## let the cloth come to rest in this pose (portraits, tests)
func settle(t := 1.0) -> void:
	for i in int(t * 60.0): drift(1.0 / 60.0)

# ---------------------------------------------------------------- posing (applyRig)
static func _eul(x: float, y: float, z: float, order := EULER_ORDER_XYZ) -> Basis:
	return Basis.from_euler(Vector3(x, y, z), order)

func _bone(bone: String, rot: Basis, pos = null) -> void:
	var i: int = bi[bone]
	skel.set_bone_pose_rotation(i, rot.get_rotation_quaternion())
	if pos != null:
		skel.set_bone_pose_position(i, pos)

## Place and pose the body. pos / yaw: where he stands; tilt: a lean about X (the leap); flip: {k, kind, yaw} for the air flips;
## extras (TPA): {headYaw, poleR}; hit_jolt / hit_rel: a blow rocking him (batch 42).
func apply(P: CapPose, pos: Vector3, yaw: float, tilt := 0.0, flip := {}, melee := true, hit_jolt := 0.0, hit_rel := 0.0, extras := {}) -> void:
	var gb := _eul(tilt, yaw, 0)
	var gp := pos
	var fk: float = flip.get("k", 0.0)
	if fk > 0.0:   # batch 23/42: the front, back and side flips, all about the hips
		var a := TAU * (fk * fk * (3.0 - 2.0 * fk))
		var hh := (CR.HIP + P.hipY) * scl
		var kind: String = flip.get("kind", "front")
		var fy: float = flip.get("yaw", yaw)
		if kind == "back": gb = _eul(-a, fy, 0, EULER_ORDER_YXZ)
		elif kind == "left" or kind == "right": gb = _eul(0, fy, -a if kind == "left" else a, EULER_ORDER_YXZ)
		else: gb = _eul(a, fy, 0, EULER_ORDER_YXZ)
		var v := gb * Vector3(0, hh, 0)
		gp += Vector3(-v.x, hh - v.y, -v.z)
	var bd := absf(P.bdP) + absf(P.bdR) + absf(P.bdUp) > 0.001   # batch 47: thrown off his feet about the hips
	if bd:
		var hh2 := (CR.HIP + P.hipY) * scl
		gb = _eul(P.bdP, yaw, P.bdR, EULER_ORDER_YXZ)
		var v2 := gb * Vector3(0, hh2, 0)
		gp += Vector3(-v2.x, hh2 - v2.y + P.bdUp, -v2.z)
	g.transform = Transform3D(gb * Basis.from_scale(Vector3.ONE * scl), gp)

	var hips_pos := Vector3(rest.hips.x + P.hipX, CR.HIP + P.hipY, rest.hips.z + P.hipZ)
	var hips_b := _eul(P.hipPitch, P.hipYaw, P.hipRoll)
	_bone("hips", hips_b, hips_pos)
	var sp := Vector3(P.spPitch, P.spYaw - P.hipYaw, P.spRoll)
	if hit_jolt > 0.0:
		var j := hit_jolt * hit_jolt
		sp.x -= j * 0.32 * cos(hit_rel)
		sp.z += j * 0.22 * sin(hit_rel)
	# batch 52: two hands on a hilt held off to one side: the chest turns to face it
	var ko_m := ko and melee
	if ko_m:
		var two := weaponL == null and P.L >= 0.5
		var hx := P.h.x
		var hz := P.h.z - 0.02
		var a2 := atan2(hx, maxf(-0.3, hz)) if two and hx * hx + hz * hz > 0.0025 else 0.0
		var lim := 0.4
		var want := clampf((a2 - signf(a2) * lim) * (0.7 + 0.15 * build), -0.9, 0.9) if absf(a2) > lim else 0.0
		_ko_yaw += (want - _ko_yaw) * 0.35
		if absf(_ko_yaw) > 0.002:
			sp.y += _ko_yaw
	var spine_b := _eul(sp.x, sp.y, sp.z)
	_bone("spine", spine_b)
	spine_t = Transform3D(hips_b, hips_pos) * Transform3D(spine_b, rest.spine)
	_bone("neck", _eul(P.headPitch - P.spPitch * 0.6, -P.spYaw * 0.55 + float(extras.get("headYaw", 0.0)), -P.spRoll * 0.6))
	if feet != null:
		var hips := Transform3D(hips_b, hips_pos)
		_leg("L", hips, feet.out[0], feet.turn[0], feet.pitch[0], P.la)
		_leg("R", hips, feet.out[1], feet.turn[1], feet.pitch[1], -P.ra)
		feet = null
	else:
		_bone("legL.thigh", _eul(-P.lt - P.hipPitch, 0, P.la)); _bone("legL.shin", _eul(P.lk, 0, 0)); _bone("legL.foot", _eul(P.lt - P.lk + P.lf, 0, 0))
		_bone("legR.thigh", _eul(-P.rt - P.hipPitch, 0, -P.ra)); _bone("legR.shin", _eul(P.rk, 0, 0)); _bone("legR.foot", _eul(P.rt - P.rk + P.rf, 0, 0))

	weapon.transform = Transform3D(Basis(P.q), P.h)
	if bd and P.bdW > 0.5:   # the weapon stays where it would be if he stood upright (its head in the ground)
		var up := Transform3D(Basis.from_euler(Vector3(0, yaw, 0)) * Basis.from_scale(Vector3.ONE * scl), pos)
		weapon.transform = g.transform.affine_inverse() * up * weapon.transform
	var gR: float = float(w.get("gR", 0.0)) + P.gr
	var gL: float = w.get("gL", -0.15)
	var planted := bd and P.bdW > 0.5   # (its head is in the ground: nothing may push it about)
	if ko_m and not planted:
		_ko_push(weapon, [gR, P.gl if P.gl != 0.0 else gL] if weaponL == null and P.L >= 0.5 else [gR])
	var ax := weapon.basis.get_rotation_quaternion() * Vector3.UP
	var poleR: Vector3 = extras.get("poleR", POLE_R)
	arm("R", weapon.transform * Vector3(0, gR, 0), ax, poleR)
	var free := P.L < 0.5
	if weaponL == null and not free and arm("L", weapon.transform * Vector3(0, P.gl if P.gl != 0.0 else gL, 0), ax, POLE_L):
		free = true
	if ko_m and weaponL == null and not planted:   # still through the body: bring the hilt out in front of him and reach again
		for it in 2:
			var pe: float = arms.R.pen + (arms.L.pen if not free else 0.0)
			if pe < 0.025:
				break
			_ko_nudge(weapon, minf(0.14, 0.03 + pe * 0.35))
			arm("R", weapon.transform * Vector3(0, gR, 0), ax, poleR)
			if not free:
				arm("L", weapon.transform * Vector3(0, P.gl if P.gl != 0.0 else gL, 0), ax, POLE_L)
	var g_on: bool = gun_l != null and extras.get("gunOn", false)
	if gun_l: gun_l.visible = g_on
	if g_on:   # batch 47: the pairs: the left gun in his left hand
		gun_l.transform = Transform3D(Basis(P.qL), P.free)
		arm("L", P.free, P.qL * Vector3.UP, POLE_L)
	elif weaponL:   # batch 46: the left hand closes on its own weapon
		weaponL.transform = Transform3D(Basis(P.qL), P.free)
		if ko_m:
			_ko_push(weaponL, [0.0])
		arm("L", weaponL.position, weaponL.basis.get_rotation_quaternion() * Vector3.UP, POLE_L)
	elif free:
		arm("L", P.free, extras.get("freeAx", null), POLE_L)
	if bi.has("armR.sho"):   # HD: the shoulder's cap swings with the arm, but takes only a third of its twist (skin and sleeves don't wring)
		for sd in ["R", "L"]:
			var sw := _shoulder(sd)
			skel.set_bone_pose_rotation(bi["arm%s.sho" % sd], sw)
			var sb := "sodes.0" if sd == "R" else "sodes.1"
			if bi.has(sb): skel.set_bone_pose_rotation(bi[sb], Quaternion.IDENTITY.slerp(_swing, 0.55))
	else:
		for s in ["sodes.0", "sodes.1"]:   # the shoulder plates follow their arm a third of the way
			if bi.has(s):
				var side: int = arms.R.up if rest[s].x < 0 else arms.L.up
				skel.set_bone_pose_rotation(bi[s], Quaternion.IDENTITY.slerp(skel.get_bone_pose_rotation(side), 0.35))
	if quad: quad.follow()

var _swing := Quaternion.IDENTITY
## how a shoulder turns for its upper arm: the plain swing from hanging down (kept in _swing) with a third of the arm's own twist.
## An arm bone lies with its biceps toward -Z (the IK's way), half a turn from the way he was modelled.
func _shoulder(sd: String) -> Quaternion:
	var side := -1.0 if sd == "R" else 1.0
	var qn := skel.get_bone_pose_rotation(arms[sd].up) * Quaternion(Vector3.UP, PI)
	var out := Quaternion(Vector3(0, 0, 1), side * 0.6)   # measured from an arm held a little out, so the arc never flips overhead
	var a := out * Vector3.DOWN
	var b := qn * Vector3.DOWN
	_swing = (Quaternion(a, b) if a.dot(b) > -0.9999 else Quaternion.IDENTITY) * out
	var tw := _swing.inverse() * qn
	var ang := wrapf(2.0 * atan2(tw.y, tw.w), -PI, PI)
	return _swing * Quaternion(Vector3.UP, ang * 0.35)

## a leg by two bones: the ankle at A (g space), the foot turned by yaw and tipped by pitch (+ = toes down), the knee the foot's way
func _leg(side: String, hips: Transform3D, A: Vector3, yaw: float, pitch: float, open: float) -> void:
	var H := hips * (rest["leg%s.thigh" % side] as Vector3)
	var d := A - H
	var l := clampf(d.length(), 0.2, CR.THIGH + CR.SHIN - 0.004)
	d = d.normalized()
	var ky := yaw + open * 0.6
	var fwd := d.cross(Vector3(cos(ky), 0, -sin(ky))).normalized()   # square to the leg, so a foot kicked up in front or behind can't flip the knee
	var x := (CR.THIGH * CR.THIGH - CR.SHIN * CR.SHIN + l * l) / (2.0 * l)
	var K := H + d * x + fwd * sqrt(maxf(0.0, CR.THIGH * CR.THIGH - x * x))
	var X := (-d).cross(fwd).normalized()
	var T := _down(H - K, X)
	var S := _down(K - (H + d * l), X)
	var i: int = bi["leg%s.thigh" % side]
	skel.set_bone_pose_rotation(i, (hips.basis.inverse() * T).get_rotation_quaternion())
	skel.set_bone_pose_rotation(bi["leg%s.shin" % side], (T.inverse() * S).get_rotation_quaternion())
	skel.set_bone_pose_rotation(bi["leg%s.foot" % side], (S.inverse() * (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch))).get_rotation_quaternion())

static func _down(up: Vector3, X: Vector3) -> Basis:
	var Y := up.normalized()
	return Basis(X, Y, X.cross(Y).normalized())

## World transform of a point in g space (for blade sweeps, trails, muzzles)
func to_world(p: Vector3) -> Vector3:
	return g.global_transform * p if g.is_inside_tree() else g.transform * p

func hand_pos(side: String) -> Vector3:
	return g.transform * skel.get_bone_global_pose(arms[side].hand).origin

# ---------------------------------------------------------------- CapIK.arm: two bones, the hand closed round the grip axis
## grip / axis in g space (axis null = a free hand reaching for grip). Returns true when the grip is out of reach.
func arm(side: String, grip: Vector3, axis, pole: Vector3) -> bool:
	var A: Dictionary = arms[side]
	var sp_inv := spine_t.affine_inverse()
	var S: Vector3 = A.S
	var T := sp_inv * grip
	if ko and axis == null and _push_out(T, KO.rHand + 0.01) > 0.0:
		T = _last_pushed
	var qs := spine_t.basis.get_rotation_quaternion()
	var ax = null
	if axis != null:
		ax = (qs.inverse() * (axis as Vector3)).normalized()
	var W := T
	var wv := Vector3.ZERO
	if ax != null:
		wv = S - T
		wv -= ax * wv.dot(ax)
		if wv.length_squared() < 1e-6:
			wv = Vector3(0, 1, 0)
		wv = wv.normalized()
		W += wv * 0.05   # the wrist sits a fist-width off the grip, toward the shoulder
	var a: float = CR.UP
	var b: float = CR.FORE
	var d := W - S
	var dl := d.length()
	var reach := a + b - 0.002
	var short := dl > reach
	if dl < 0.06:
		d = Vector3(0, -1, 0); dl = 0.06
	d /= dl
	dl = minf(dl, reach)
	W = S + d * dl
	var x := (a * a - b * b + dl * dl) / (2.0 * dl)
	var h := sqrt(maxf(0.0, a * a - x * x))
	var pp := pole - d * pole.dot(d)
	if pp.length_squared() < 1e-6:
		pp = Vector3(0, -1, 0) + d * d.y
	pp = pp.normalized()
	var E := S + d * x + pp * h
	if ko and h > 0.01:
		E = _keep_out(A, S, E, W, d, x, h, pp)
	if ko:
		A.pen = _arm_pen(S, E, W)
	var u := E - S
	var v := W - E
	var n := u.cross(v)
	if n.length_squared() < 1e-8:
		n = u.cross(pp)
	n = n.normalized()
	var qu := _basis_q(S - E, n)
	var qf := _basis_q(E - W, n)
	skel.set_bone_pose_rotation(A.up, qu)
	skel.set_bone_pose_rotation(A.fore, qu.inverse() * qf)
	if ax != null:
		var Zh := (ax as Vector3).cross(wv).normalized()
		var qh := Basis(ax, wv, Zh).get_rotation_quaternion()
		skel.set_bone_pose_rotation(A.hand, qf.inverse() * qh)
	else:
		skel.set_bone_pose_rotation(A.hand, Quaternion.IDENTITY)
	return short

static func _basis_q(Y: Vector3, n: Vector3) -> Quaternion:
	var Yn := Y.normalized()
	var Z := n.cross(Yn).normalized()
	var X := Yn.cross(Z)
	return Basis(X, Yn, Z).get_rotation_quaternion()

# ---------------------------------------------------------------- CapKO (batch 52): the body is solid to his own arms
func _ko_table() -> Array:
	var pad: float = KO.bare if look.get("bare", 0) else KO.armour
	var t := []
	for i in KO.rows.size():
		var r: Array = KO.rows[i]
		t.append([r[0], r[1] + KO.gain[i][0] * build + pad, r[2] + KO.gain[i][1] * build + pad, r[3]])
	return t

## how deep a ball of radius r at p (spine space) is inside the body; out[0] gets the way out
func _depth(p: Vector3, r: float, out: Array = []) -> float:
	var best := 0.0
	var H: Array = KO.head
	var hv := p - Vector3(H[0], H[1], H[2])
	var hl := hv.length()
	var hd: float = H[3] + r - hl
	if hd > 0.0:
		best = hd
		if out.size(): out[0] = hv / hl if hl > 1e-5 else Vector3(0, 0, 1)
	var T := _ko_t
	if p.y < T[0][0] - r or p.y > T[T.size() - 1][0] + r * 0.5:
		return best
	var i := 0
	while i < T.size() - 2 and p.y > T[i + 1][0]:
		i += 1
	var a: Array = T[i]
	var b: Array = T[i + 1]
	var t := clampf((p.y - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var rx: float = lerpf(a[1], b[1], t) + r
	var rz: float = lerpf(a[2], b[2], t) + r
	var cz: float = lerpf(a[3], b[3], t)
	var dx := p.x
	var dz := p.z - cz
	var e := sqrt((dx / rx) * (dx / rx) + (dz / rz) * (dz / rz))
	if e >= 1.0:
		return best
	var dd := (1.0 - e) * minf(rx, rz)
	if dd > best:
		best = dd
		if out.size():
			var l := Vector2(dx / (rx * rx), dz / (rz * rz)).length()
			out[0] = Vector3(dx / (rx * rx) / l, 0, dz / (rz * rz) / l) if l > 1e-6 else Vector3(0, 0, 1)
	return best

## push p (spine space, modified in place through the returned value) out to the body's surface; returns how far it moved
func _push_out(p: Vector3, r: float) -> float:
	var moved := 0.0
	var dir := [Vector3.ZERO]
	for k in 3:
		var d := _depth(p, r, dir)
		if d < 0.002:
			break
		p += dir[0] * (d + 0.004)
		moved += d
	_last_pushed = p
	return moved
var _last_pushed := Vector3.ZERO

## _depth without the way out, on the table's columns: the elbow search below asks it hundreds of times a frame
const KO_HEAD := Vector3(0, 0.62, 0.02)
const KO_HEAD_R := 0.135
func _deep(p: Vector3, r: float) -> float:
	var best := maxf(0.0, KO_HEAD_R + r - (p - KO_HEAD).length())
	var last := _ky.size() - 1
	var y := p.y
	if y < _ky[0] - r or y > _ky[last] + r * 0.5: return best
	var i := 0
	while i < last - 1 and y > _ky[i + 1]: i += 1
	var t := clampf((y - _ky[i]) / (_ky[i + 1] - _ky[i]), 0.0, 1.0)
	var rx := lerpf(_kx[i], _kx[i + 1], t) + r
	var rz := lerpf(_kz[i], _kz[i + 1], t) + r
	var ex := p.x / rx
	var ez := (p.z - lerpf(_kc[i], _kc[i + 1], t)) / rz
	var e := sqrt(ex * ex + ez * ez)
	return best if e >= 1.0 else maxf(best, (1.0 - e) * minf(rx, rz))

const PEN_UP: Array[float] = [0.45, 0.7, 1.0]
const PEN_FORE: Array[float] = [0.25, 0.5, 0.75, 1.0]
const R_UP := 0.034
const R_FORE := 0.03
## how deep the whole arm is in the body; gives up (any value >= enough) once it is past `enough`
func _arm_pen(S: Vector3, E: Vector3, W: Vector3, enough := INF) -> float:
	var pen := 0.0
	for t in PEN_FORE:
		pen += _deep(E.lerp(W, t), R_FORE)
		if pen >= enough: return pen
	for t in PEN_UP:
		var v := S.lerp(E, t)
		pen += _deep(v, R_UP * (0.55 if v.y > 0.33 else 1.0))
		if pen >= enough: return pen
	return pen

## every elbow on the circle round S->W reaches the same wrist: take the one that keeps the arm out of the body
func _keep_out(A: Dictionary, S: Vector3, E: Vector3, W: Vector3, d: Vector3, x: float, h: float, pp: Vector3) -> Vector3:
	var last: float = A.koT
	if absf(last) < 0.02 and _arm_pen(S, E, W, 0.002) < 0.002:
		A.koT = 0.0
		return E
	var q := d.cross(pp).normalized()
	var C := S + d * x
	var n: int = KO.n
	var best := 0.0
	var bc := INF
	# the pose's own elbow, last frame's, n round the circle, then a touch to either side of the best
	for i in n + 4:
		var th := 0.0
		if i == 1: th = last
		elif i >= n + 2: th = best + (-0.12 if i == n + 2 else 0.12)
		elif i > 1: th = -PI + (i - 1.5) * TAU / n
		var ct := cos(th)
		var turn: float = 0.06 * (1.0 - ct) + 0.12 * (1.0 - cos(th - last))   # KO.wPole, KO.wLast
		if turn >= bc: continue   # already worse than the best, however free the arm is there
		var c := _arm_pen(S, C + pp * (h * ct) + q * (h * sin(th)), W, (bc - turn) / 40.0) * 40.0 + turn
		if c < bc: bc = c; best = th
	var th2 := last + clampf(angle_difference(last, best), -KO.maxStep, KO.maxStep)
	A.koT = th2
	return C + pp * (h * cos(th2)) + q * (h * sin(th2))

## move a held thing so its grip points (local y on it) sit outside the body
func _ko_push(obj: Node3D, gys: Array) -> void:
	var sp_inv := spine_t.affine_inverse()
	var best := Vector3.ZERO
	var bl := 0.0
	for gy in gys:
		var a := sp_inv * (obj.transform * Vector3(0, gy, 0))
		if _push_out(a, KO.rHand) <= 0.0:
			continue
		var mv := _last_pushed - a
		if mv.length_squared() > bl:
			bl = mv.length_squared(); best = mv
	if bl < 1e-7:
		return
	obj.position += spine_t.basis * best

## move a held thing out from his chest (away from the spine's axis, level, always a little forward) by m metres
func _ko_nudge(obj: Node3D, m: float) -> void:
	var a := spine_t.affine_inverse() * obj.position
	var dx := a.x
	var dz := a.z - 0.02
	var l := Vector2(dx, dz).length()
	if l < 0.05: dx = 0.0; dz = 1.0
	else: dx /= l; dz /= l
	dz = maxf(dz, 0.35)
	var l2 := Vector2(dx, dz).length()
	obj.position += spine_t.basis * Vector3(dx / l2 * m, 0, dz / l2 * m)
