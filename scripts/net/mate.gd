class_name KsMate
extends RefCounted
## EXPERIMENT. The other player's captain in this copy: his body (posed bone by bone from what his own copy drew, played a tenth of a second
## late so it is always between two pictures) and, in the host's battle, what foes meet when they reach him (the same contract as Captain.block:
## the foes his copy says he holds stand still).

const LATE := 0.1

var alive := false           # the blocker contract: foes he holds stay held only while he stands
var x := 0.0
var y := 0.0
var z := 0.0
var hp := 1.0
var magnet_r := 5.0
var full := false
var held := {}               # uid -> true, from his copy
var src := Src.new()
var rig: CapRig
var trail: CapTrail
var tag: Label                 # his name over his head, on the screen like the game's other words
var _look := ""
var post: Variant = null       # the tower he is in (or the keep): his name stands over it
var help: KsStorySet           # who drags him home when he falls (CapRescue in his own copy; here only the one with his hands on him)
var _q: Array = []           # [arrival, flags, transform, hips, weapon, weaponL, rotations]
var _t := 0.0
var show := KsMateShow.new()   # his lightning, his engines, his great round
func now() -> float: return _t + LATE

## the damage source of his blows in the host's battle: reads like the captain's, but his kills are told to his own copy
class Src extends RefCounted:
	var kind := "captain"
	var id := "mate"
	var dmg_scale := 1.0
	var dmgScale := 1.0
	var possessed := false
	var over_t := 0.0
	var fx: Variant = null
	var st := {}
	var dealt := 0.0
	func credit(d: float, _e: Variant = null, _dot: Variant = null) -> void: dealt += d

func holds(e) -> bool: return held.has(e.uid)
func release(e) -> void: held.erase(e.uid)
func hurt(_a = 0.0, _e = null) -> void: pass
func knock(e) -> void: release(e)

# ---------------------------------------------------------------- what is sent (this copy's own captain)
static func _qt(b: PackedByteArray, o: int, q: Quaternion) -> void:
	b.encode_s16(o, int(q.x * 32767.0)); b.encode_s16(o + 2, int(q.y * 32767.0)); b.encode_s16(o + 4, int(q.z * 32767.0)); b.encode_s16(o + 6, int(q.w * 32767.0))
static func _rq(b: PackedByteArray, o: int) -> Quaternion:
	var q := Quaternion(b.decode_s16(o) / 32767.0, b.decode_s16(o + 2) / 32767.0, b.decode_s16(o + 4) / 32767.0, b.decode_s16(o + 6) / 32767.0)
	return q.normalized() if q.length_squared() > 0.01 else Quaternion.IDENTITY
static func _v3(b: PackedByteArray, o: int, v: Vector3) -> void:
	b.encode_float(o, v.x); b.encode_float(o + 4, v.y); b.encode_float(o + 8, v.z)
static func _rv(b: PackedByteArray, o: int) -> Vector3: return Vector3(b.decode_float(o), b.decode_float(o + 4), b.decode_float(o + 8))

static func look_of(C: Node) -> String:   # (driving an automaton: that one)
	if C.rig == null: return ""
	return "pilot:%s|" % C.pilot.id if C.pilot != null else "%s|%s" % [str(C._look_key), C.rig.weapon_id]

static func pack(C: Node) -> PackedByteArray:
	var R: CapRig = C.rig
	if R == null or R.skel == null: return PackedByteArray()
	var n := R.skel.get_bone_count()
	var b := PackedByteArray(); b.resize(1 + 1 + 12 + 8 + 12 + 40 + n * 8 + 2)
	var fl := 0
	if R.g.visible and C.mode != "tower" and C.mode != "keep": fl |= 1
	if C.alive() and C.mode in ["idle", "move"]: fl |= 2
	if C.act != null and C.act.kind in ["cut", "seq", "iaiDash", "iaiZan"]: fl |= 4
	if C.rescue and C.rescue.hauled(): fl |= 8
	if C.art:
		if HamJets.fits(R) and C.art.art() == "hammer": fl |= KsShow.burn_i(C.art._throttle(C.act)) << 4
		if C.act != null and C.act.kind in ["cut", "whirl"] and C.art.storm.fits(): fl |= 128
	b[0] = fl; b[1] = clampi(roundi(255.0 * C.hp / maxf(1.0, C.hp_max)), 0, 255)
	var T := R.g.transform
	_v3(b, 2, T.origin); _qt(b, 14, T.basis.get_rotation_quaternion())
	_v3(b, 22, R.skel.get_bone_pose_position(R.bi.hips))
	var wr := R.weapon.transform; var wl := R.weaponL.transform if R.weaponL else Transform3D()
	if C.art and C.art._fly_rig == R:   # thrown axes: the friend sees them out there, not still in his hands
		for f in C.art.fly_ax:
			var at: Transform3D = R.g.global_transform.affine_inverse() * f.g.get_child(0).global_transform
			if f.s < 0: wl = at
			else: wr = at
	_v3(b, 34, wr.origin); _qt(b, 46, wr.basis.get_rotation_quaternion())
	if R.weaponL: _v3(b, 54, wl.origin); _qt(b, 66, wl.basis.get_rotation_quaternion())
	for i in n: _qt(b, 74 + i * 8, R.skel.get_bone_pose_rotation(i))
	var H: Array = C.block.held.filter(func(e): return e is Foe) if C.block else []
	b.encode_u16(74 + n * 8, H.size())
	for e in H: var u := PackedByteArray([0, 0]); u.encode_u16(0, e.uid & 0xffff); b.append_array(u)
	return b

# ---------------------------------------------------------------- what arrives
func take(b: PackedByteArray) -> void:
	if rig == null or b.size() < 76: return
	var n := rig.skel.get_bone_count()
	if b.size() < 76 + n * 8 or b.size() != 76 + n * 8 + b.decode_u16(74 + n * 8) * 2: return   # another body's pose (an automaton has more joints): his new look is not here yet
	var fl := b[0]
	var o := _rv(b, 2)
	if not o.is_finite(): return
	hp = b[1] / 255.0
	x = o.x; y = o.y; z = o.z
	alive = (fl & 2) != 0
	var rot: Array[Quaternion] = []
	for i in n: rot.append(_rq(b, 74 + i * 8))
	var at := 74 + n * 8; var m := mini(b.decode_u16(at), 64)
	held.clear()
	for i in m: if b.size() >= at + 4 + i * 2: held[b.decode_u16(at + 2 + i * 2)] = true
	full = m >= 7
	_q.append([_t, fl, o, _rq(b, 14), _rv(b, 22), _rv(b, 34), _rq(b, 46), _rv(b, 54), _rq(b, 66), rot])
	while _q.size() > 12: _q.pop_front()

func set_look(s: String, parent: Node3D) -> void:
	if s == _look or parent == null: return
	_look = s; show.reset()
	var p := s.split("|")
	if rig == null: rig = CapRig.new()
	_q.clear()
	if p[0].begins_with("pilot:"): rig.load_look(1, "", "pilot", p[0].substr(6))
	elif p[0] != "": rig.load_look(5, p[1], "looks", p[0])
	else: rig.load_look(5, p[1])
	parent.add_child(rig.root); rig.root.name = "Mate"
	if p[0].begins_with("pilot:"): _px(p[0].substr(6).get_slice("@", 0))
	else: _bow = {}
	if help == null or not is_instance_valid(help): help = KsStorySet.new(); parent.add_child(help); help.props(World); help.person("farmer"); help.visible = false
	if trail == null or not is_instance_valid(trail): trail = CapTrail.new(); parent.add_child(trail)
	if tag == null or not is_instance_valid(tag):
		tag = Kit.label("Ally", 19, Color("#9fe8c8")); Kit.on_world(tag); Hud.root.add_child(tag); Hud.root.move_child(tag, 0)

## the parts of an automaton that CapPA moves in his own copy: here the balls burn in a caster's hands and the bow has its string (not drawn, no arrow on it)
var _bow := {}
func _px(arms: String) -> void:
	_bow = {}; var X := {}
	for n: Node3D in rig.g.find_children("PX_*", "", true, false):
		var k := String(n.name).substr(3); X[k] = n
		if k.begins_with("glow_") and KsBall.HAND.has(arms):
			for mi in n.find_children("*", "MeshInstance3D", true, false): mi.visible = false
			var b := KsBall.in_hand(KsBall.HAND[arms], 0.07); b.position = CapPA.BALL - n.position; n.add_child(b)
	if X.has("strA") and rig.meta.get("px", {}).has("bow"): _bow = rig.meta.px.bow.duplicate(); _bow.merge(X); X.root.visible = true; X.arrow.visible = false

func draw(dt: float) -> void:
	_t += dt
	if rig == null or not is_instance_valid(rig.root) or _q.is_empty(): return
	var t := _t - LATE
	while _q.size() > 2 and _q[1][0] <= t: _q.pop_front()
	var a: Array = _q[0]; var b: Array = _q[1] if _q.size() > 1 else a
	var k := clampf((t - a[0]) / maxf(0.001, b[0] - a[0]), 0.0, 1.0) if _q.size() > 1 else 1.0
	if a[2].distance_to(b[2]) > 12.0: k = 1.0   # a leap home: no streak across the field
	rig.g.visible = (a[1] & 1) != 0
	rig.g.transform = Transform3D(Basis(a[3].slerp(b[3], k)).scaled(Vector3.ONE * rig.scl), a[2].lerp(b[2], k))
	rig.weapon.position = a[5].lerp(b[5], k); rig.weapon.basis = Basis(a[6].slerp(b[6], k))
	if rig.weaponL: rig.weaponL.position = a[7].lerp(b[7], k); rig.weaponL.basis = Basis(a[8].slerp(b[8], k))
	for i in a[9].size(): rig.skel.set_bone_pose_rotation(i, a[9][i].slerp(b[9][i], k))
	rig.skel.set_bone_pose_position(rig.bi.hips, a[4].lerp(b[4], k))
	if rig.quad: rig.quad.follow()
	if _bow:
		var wt := rig.weapon.transform; var up := wt * Vector3(0, _bow.LU, -_bow.bh); var lo := wt * Vector3(0, -_bow.LL, -_bow.bh); var mid := up.lerp(lo, 0.5)
		CapPA._rod(_bow.strA, up, mid); CapPA._rod(_bow.strB, lo, mid)
	if help and is_instance_valid(help):
		help.visible = (a[1] & 8) != 0 and rig.g.visible
		if help.visible:
			var gb := rig.g.basis; var f := Vector2(gb.z.x - gb.y.x, gb.z.z - gb.y.z).normalized()   # the way his feet point, however far he leans back
			var hd: Vector3 = rig.g.transform * rig.skel.get_bone_global_pose(rig.bi.hips).origin; var p := Vector2(hd.x, hd.z) - f * 1.69 * rig.scl / 1.5
			CapRescue.bend(help, help.people.farmer, Vector3(p.x, World.floor_y(p.x, p.y, 1.3, hd.y + 0.4), p.y), atan2(f.x, f.y), 1.0, 1.0, _t, _arm("armL.up", 0.03), _arm("armR.up", -0.03))
	if rig.cape: rig.cape.step(minf(dt, 0.05))
	if tag and is_instance_valid(tag):
		var cam := rig.root.get_viewport().get_camera_3d(); var top := rig.g.global_position + Vector3(0, 2.75, 0)
		if post is Tower: top = Vector3(post.x, post.y + post._top() + 1.5, post.z)
		elif post != null: top = Vector3(0, Castle.y + 14.0, 0)
		tag.visible = UI.mode == "none" and not Game.triumph.on and (rig.g.visible or post != null) and cam != null and not cam.is_position_behind(top) and cam.global_position.distance_to(top) < 90.0
		if tag.visible: tag.position = Hud.root.get_global_transform_with_canvas().affine_inverse() * cam.unproject_position(top) - Vector2(tag.size.x * 0.5, tag.size.y)
	if trail and is_instance_valid(trail):
		if (a[1] & 4) and rig.g.visible and not rig.w.get("ranged", false):
			var W := rig.g.global_transform * rig.weapon.transform
			trail.push(W * Vector3(0, float(rig.w.get("base", 0.1)), 0), W * Vector3(0, float(rig.w.get("tip", 0.9)), 0), _t)
		trail.update(_t)
	show.draw(rig, trail, a[1], _t, 0.0 if Game.get_tree().paused else dt)

func _arm(bone: String, dx: float) -> Vector3: return rig.g.transform * (rig.skel.get_bone_global_pose(rig.bi[bone]) * Vector3(dx, -0.05, 0))

func drop() -> void:
	alive = false; held.clear(); _q.clear(); _look = ""; post = null; show.reset()
	if rig and is_instance_valid(rig.root): rig.root.queue_free()
	if trail and is_instance_valid(trail): trail.queue_free()
	if tag and is_instance_valid(tag): tag.queue_free()
	if help and is_instance_valid(help): help.queue_free()
	rig = null; trail = null; tag = null; help = null
