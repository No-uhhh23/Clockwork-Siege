class_name CapTipLine
extends Node3D
## The line the katana's tip leaves (V6.2 TipLine, batch 36; redrawn Jan 1, Noah: "thinner", "no abrupt endings, only trail off to fine points"). Every cut is a
## stroke of its own, drawn by a CapBlade: it hangs in the air a moment, whole, then drains from its old end into its tip. Where the blade turns
## back on itself a new stroke starts, so a corner is two points meeting and never a bend. Longer, brighter and wider with a finer blade
## (Captain.trail_samples sets life / w / form). Two per captain (the right hand's and, with twin katanas, the left's), and one for the dash's lines of speed.

const MOST := 8               # strokes at once
const RAW := 120              # points to a stroke
const SHORT := 1.6            # m: what is shorter than this is no cut but the blade turning, and is not drawn

var pts: Array = []           # the last points laid, { p, at } (tests)
var life := 0.34
var w := 0.03
var form := 1
var power := 1.0
var peel := 0.22
var _on := []                 # strokes: { P, I, at, key, dir, done, blade, dirty, L, w, life, form, power, peel }
var _free: Array[CapBlade] = []

func push(p: Vector3, now: float, inward := Vector3.ZERO, key: Variant = null) -> void:
	var S: Variant = null
	for i in range(_on.size() - 1, -1, -1):
		if not _on[i].done and is_same(_on[i].key, key): S = _on[i]; break
	if S != null and now - S.at > 0.07: S.done = true; S = null
	if S != null:
		var d: Vector3 = p - S.P[S.P.size() - 1]; var l := d.length()
		if l < 0.015: return
		d /= l
		if S.P.size() > 1 and d.dot(S.dir) < CapBlade.CORNER:   # it turns back: a corner
			var q: Vector3 = S.P[S.P.size() - 1]; var qi: Vector3 = S.I[S.I.size() - 1]
			S.done = true; S = _open(key); S.P.append(q); S.I.append(qi); S.dir = d
		else: S.dir = (S.dir + (d - S.dir) * (1.0 - exp(-l / CapBlade.TURN))).normalized()
	else:
		S = _open(key)
	S.P.append(p); S.I.append(inward); S.at = now; S.dirty = true
	if S.P.size() == 2 and S.dir == Vector3.ZERO: S.dir = (S.P[1] - S.P[0]).normalized()
	if S.P.size() >= RAW: S.done = true
	pts.append({ p = p, at = now })
	while pts.size() > 260: pts.pop_front()

func _open(key: Variant) -> Dictionary:
	if _on.size() >= MOST: _drop(0)
	var b: CapBlade = _free.pop_back() if _free.size() else null
	if b == null: b = CapBlade.new(); add_child(b)
	b.visible = false; b.look(form); b.mat.set_shader_parameter("seed", randf() * 50.0)
	var S := { P = PackedVector3Array(), I = PackedVector3Array(), at = 0.0, key = key, dir = Vector3.ZERO, done = false, blade = b, dirty = false, L = 0.0, w = w, life = life, power = power, peel = peel }
	_on.append(S)
	return S

func _drop(i: int) -> void:
	var S: Dictionary = _on[i]; _on.remove_at(i)
	S.blade.visible = false; _free.append(S.blade)

## the cut is over: its line no longer hangs on the blade
func end(key: Variant = null) -> void:
	for S in _on: if key == null or is_same(S.key, key): S.done = true

func clear() -> void:
	pts.clear()
	while _on.size(): _drop(0)

func update(now: float) -> void:
	while pts.size() and now - pts[0].at > life: pts.pop_front()
	for i in range(_on.size() - 1, -1, -1):
		var S: Dictionary = _on[i]; var age: float = now - S.at
		if age > 0.05: S.done = true
		if age >= S.life or age < -1.0: _drop(i); continue
		if S.P.size() < 3: continue
		var b: CapBlade = S.blade
		if S.dirty:
			S.dirty = false
			var R := CapBlade.even(S.P, S.I, 2); R = CapBlade.unhook(R[0], R[1], R[2])
			if float(R[2]) > SHORT: R = CapBlade.even(R[0], R[1], 4)
			S.L = R[2]; b.path(R[0], R[1], S.L)
		var L: float = S.L
		if L < SHORT: b.visible = false; continue
		b.visible = true
		var f := clampf(age / S.life, 0.0, 1.0); var gone := L * smoothstep(0.12, 1.0, f); var left := L - gone
		var m := b.mat
		m.set_shader_parameter("open", Vector4(gone, L, minf(left * 0.62, 3.2), minf(left * (0.36 + 0.2 * minf(1.0, age / 0.1)), 2.2)))
		m.set_shader_parameter("width", S.w * minf(1.0, left / 2.4)); m.set_shader_parameter("power", S.power * (1.0 - 0.45 * f))
		m.set_shader_parameter("peel", S.peel * (0.7 + 0.9 * f) * smoothstep(1.6, 4.5, left))   # (no hairs on a short line: it looked like a feather)
		m.set_shader_parameter("lead", clampf(1.0 - age / 0.12, 0.0, 1.0))
