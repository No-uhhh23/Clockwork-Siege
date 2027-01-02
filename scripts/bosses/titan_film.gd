extends Node
## A TITAN'S ENTRANCE (Noah, Dec 31, 2026: each titan boss roars in its own way, then climbs up over a hill; cinematic and horrifying).
## FoeIntro plays it in place of the plain close-up when a real boss takes the field; the fight holds still meanwhile, a click skips it.
##   THE HILL     an empty ridge, the light goes, something behind it roars and the ground jumps
##   THE CLIMB    it comes up over the ridge in its own way (RISE: what shows first, in how many heaves, how it is tilted)
##   THE ROAR     a cut to its face from below: its own blow as a gesture, its own fire, its name
## Nothing of the battle moves: only this picture of it does (Bosses.render asks place() and blow() while `boss` is set). Afterwards it stands on
## its road by the ridge where it was seen (never further back than it was).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
const DREAD := preload("res://shaders/fx/titan_dread.gdshader")

## top = the height of the model (m at scale 1), wide = its half width; face = [height, forward] of what it looks with; glow = the light behind it (linear);
## steps = heaves up the far side (when 0..1, how far 0..1); tilt = how it leans back while it climbs; back = how far behind the ridge it starts (x top);
## blow = the gesture of the last roar (its own attack, Bosses.g_pose); fx = what it breathes out; side, low = where the eye stands in the close-up (x its distance), cry = s from the start of its roar to its full force, rear = how far it goes up on its hind feet before the roar, near = how close, lamp = the light on it there (dark iron much, pale bone little)
const T := {
	"kagebo": {"cry": 0.40, "lamp": 15.0, "top": 27.4, "wide": 4.5, "face": [22.4, 2.6], "glow": [0.75, 0.10, 0.05], "steps": [[0.0, 0.34, 0.30], [0.42, 0.62, 0.58], [0.74, 1.0, 1.0]], "tilt": 0.0, "blow": {"side": "AB", "wind": 0.9, "slam": 0.22}, "fx": "ash"},
	"gasha": {"cry": 1.05, "lamp": 4.0, "top": 19.7, "wide": 9.0, "face": [16.4, 8.6], "glow": [0.05, 0.62, 0.42], "steps": [[0.0, 0.3, 0.22], [0.4, 0.66, 0.6], [0.76, 1.0, 1.0]], "tilt": -0.5, "blow": {"style": "scream", "wind": 0.7}, "fx": "souls"},
	"daidara": {"cry": 1.35, "lamp": 18.0, "top": 24.2, "wide": 9.0, "face": [18.6, 9.5], "glow": [0.85, 0.42, 0.08], "steps": [[0.0, 0.42, 0.42], [0.62, 1.0, 1.0]], "tilt": 0.0, "blow": {"style": "neck", "wind": 0.8}, "fx": "ember"},
	"kikkosha": {"rear": 0.30, "cry": 0.95, "lamp": 26.0, "top": 12.0, "wide": 7.0, "face": [3.6, 7.6], "glow": [0.9, 0.34, 0.07], "steps": [[0.0, 0.2, 0.38], [0.28, 0.46, 0.68], [0.56, 0.78, 1.25], [0.82, 0.92, 1.0]], "tilt": -0.45, "blow": {"style": "buck", "wind": 0.6}, "fx": "steam"},
	"nio": {"cry": 1.20, "lamp": 6.0, "top": 27.8, "wide": 9.0, "face": [24.0, 4.0], "glow": [0.08, 0.75, 0.8], "steps": [[0.0, 0.5, 0.4], [0.58, 0.76, 0.7], [0.82, 1.0, 1.0]], "tilt": -0.12, "blow": {"style": "stamp", "wind": 0.8}, "fx": "venom"},
	"raijin": {"cry": 1.50, "lamp": 8.0, "top": 24.0, "wide": 8.5, "face": [18.6, 3.0], "glow": [0.25, 0.42, 1.0], "steps": [[0.0, 0.3, 0.3], [0.4, 0.62, 0.62], [0.72, 1.0, 1.0]], "tilt": 0.0, "blow": {"style": "bolt", "wind": 0.9}, "fx": "storm"},
	"kagutsu": {"cry": 0.90, "lamp": 12.0, "top": 24.3, "wide": 8.0, "face": [19.0, 4.4], "glow": [1.0, 0.36, 0.04], "steps": [[0.0, 0.24, 0.22], [0.34, 0.56, 0.5], [0.66, 0.84, 0.78], [0.9, 1.0, 1.0]], "tilt": -0.06, "blow": {"style": "pour", "wind": 0.8}, "fx": "fire"},
	"mannendokei": {"rear": 0.14, "cry": 0.20, "lamp": 7.0, "side": 0.14, "low": -0.1, "near": 0.78, "top": 13.6, "wide": 5.0, "face": [5.8, 4.4], "glow": [0.8, 0.5, 0.1], "steps": [[0.0, 0.18, 0.25], [0.28, 0.44, 0.5], [0.54, 0.7, 0.76], [0.8, 0.96, 1.0]], "tilt": -0.1, "blow": {"style": "toll", "wind": 0.7}, "fx": "toll"},
	"karasu": {"cry": 1.35, "lamp": 22.0, "side": -0.42, "top": 25.5, "wide": 15.0, "face": [20.0, 3.4], "glow": [0.85, 0.07, 0.2], "steps": [[0.0, 0.3, 0.45], [0.36, 0.6, 0.85], [0.66, 0.82, 1.35], [0.84, 1.0, 1.0]], "tilt": -0.1, "blow": {"style": "feathers", "wind": 0.7}, "fx": "feathers"},
	"ushioni": {"cry": 0.45, "lamp": 6.0, "top": 18.6, "wide": 13.0, "face": [11.0, 11.5], "glow": [0.55, 0.8, 0.07], "steps": [[0.0, 0.16, 0.3], [0.4, 0.52, 0.55], [0.66, 0.9, 1.0]], "tilt": -0.5, "blow": {"style": "venom", "wind": 0.7}, "fx": "venom"},
	"mukuro": {"cry": 0.85, "lamp": 11.0, "top": 26.3, "wide": 7.0, "face": [20.0, 2.6], "glow": [0.08, 0.3, 0.95], "steps": [[0.0, 0.3, 0.33], [0.36, 0.64, 0.66], [0.7, 1.0, 1.0]], "tilt": 0.0, "blow": {"style": "cleave", "wind": 1.0}, "fx": "ghost"},
	"kunikuzushi": {"rear": 0.26, "cry": 0.80, "lamp": 16.0, "top": 11.7, "wide": 6.5, "face": [5.4, 7.0], "glow": [1.0, 0.4, 0.06], "steps": [[0.0, 0.66, 1.1], [0.72, 0.84, 1.0]], "tilt": -0.55, "blow": {"style": "rev", "wind": 0.6}, "fx": "fire"},
	"ozaru": {"cry": 1.05, "lamp": 13.0, "top": 23.7, "wide": 9.0, "face": [6.4, 8.4], "glow": [0.85, 0.28, 0.08], "steps": [[0.0, 0.34, 0.42], [0.56, 0.68, 0.74], [0.76, 0.92, 1.0]], "tilt": -0.35, "blow": {"style": "throw", "wind": 0.9}, "fx": "ember"},
	"wanyudo": {"cry": 0.30, "lamp": 14.0, "top": 22.1, "wide": 5.0, "face": [8.6, 3.4], "glow": [1.0, 0.34, 0.03], "steps": [[0.0, 0.5, 0.42], [0.56, 0.78, 1.45], [0.78, 0.9, 1.0]], "tilt": 0.0, "blow": {"style": "burst", "wind": 0.8}, "fx": "fire", "turn": -1.25},
	"tekkosen": {"rear": 0.10, "cry": 0.80, "lamp": 22.0, "top": 22.7, "wide": 8.0, "face": [13.0, 6.5], "glow": [0.95, 0.32, 0.05], "steps": [[0.0, 0.2, 0.25], [0.28, 0.46, 0.5], [0.54, 0.72, 0.75], [0.8, 0.98, 1.0]], "tilt": -0.05, "blow": {"style": "gun", "wind": 0.9}, "fx": "fire"},
}
const HILL := 2.5       # s of empty ridge
const CLIMB := 3.6      # s of climbing
const ROAR := 3.5       # s with its face
const HIT := 1.15      # s into that, its roar at full force
const DUR := HILL + CLIMB + ROAR

var boss: Variant = null     # the foe filmed now
var t := 0.0
var W: Variant = null        # the gesture it makes (Bosses.g_render plays it as a blow)
var spot := {}               # the ridge: top, dir (from the hill to the eye), eye, drop
var d := {}
var _quad: MeshInstance3D
var _lamp: OmniLight3D     # the close-up: a light low beside the eye, so that the iron shows its shape
var _mat: ShaderMaterial
var _done := {}
var _fx_t := 0.0
var _hid: Array = []
var _up := 0.0; var _last_up := 0.0
var _roll := 0.0
var _flash := 0.0
var _fade: ColorRect
var _walk0 := 0.0
var _hot_r := 9.0      # how wide it stands on the screen (screen heights): only what burns in there keeps its light

## the ridge is looked for a little each frame before its entrance (all at once it was a 34 ms frame); true once it is found
var _spots := {}; var _job := 0
func scouted(e: Foe) -> bool:
	if _spots.has(e.uid): return _spots[e.uid] is Dictionary
	_spots[e.uid] = true; _scout(e, _job)
	return _spots[e.uid] is Dictionary
func forget() -> void: _spots = {}; _job += 1   # a new battle
func _scout(e: Foe, job: int) -> void:
	var r: Dictionary = await find_ridge(e, T[e.id].top * e.scale, T[e.id].wide * e.scale)
	if job != _job: return
	if r.is_empty(): _spots.erase(e.uid)
	else: _spots[e.uid] = r

var _slice := 0
func _full() -> bool: return Time.get_ticks_usec() - _slice > 1500
func _next() -> bool:   # false: the battle is gone
	var job := _job
	await get_tree().process_frame
	_slice = Time.get_ticks_usec()
	return job == _job and Battle.active

static func can(e) -> bool: return e is Foe and e.boss and T.has(e.id) and e.boss_state is Dictionary

# ------------------------------------------------------------------------------------------------------------------ the hill
## the best ridge near its road: an eye on the field's side low enough that the land hides the titan behind it, open sky behind, nothing in front
func find_ridge(e: Foe, H: float, wide: float) -> Dictionary:
	var P: Object = e.path; var all: Array = []; var s0: float = e.s
	_slice = Time.get_ticks_usec()
	var D := clampf(H * 0.72 + wide * 0.6, 13.0, 36.0); var B := maxf(H * 0.32, wide * 0.9) + 2.0
	var s := maxf(18.0, s0 - 34.0)
	while s <= float(P.ext_s) + 2.0:
		var i := clampi(int(s / 0.25), 1, P.n - 2); var j := clampi(i + 24, 1, P.n - 1)
		var dir := Vector2(P.x[j] - P.x[i - 1], P.z[j] - P.z[i - 1]).normalized()
		for lat: float in [0.0, 18.0, -18.0, 38.0, -38.0, 60.0, -60.0]:
			for turn: float in [0.0, 0.45, -0.45]:
				var c := Vector2(P.x[i], P.z[i]) + Vector2(-dir.y, dir.x) * lat
				var r := _rate(c, dir.rotated(turn), D, B, H)
				r.score -= absf(lat) * 0.025 + absf(turn) * 1.0 + absf(s - s0) * 0.02
				r.s = s; all.append(r)
			if _full() and not await _next(): return {}
		s += 6.0
	all.sort_custom(func(a, b): return a.score > b.score)
	# of the best ones, the first with no tree, house or boulder between the eye and the ridge
	var tall := []; var mid := Vector2(e.path.x[0], e.path.z[0]).lerp(Vector2(all[0].c), 0.5)
	for q in World.map.props + World.country:
		if q.kind in ["grass", "fern"]: continue
		if _full() and not await _next(): return {}
		for t in q.pts: if Vector2(t[0], t[2]).distance_to(mid) < 130.0: tall.append(Vector2(t[0], t[2]))
	for v in 2:   # (and the clans' banners round the field)
		var mi: Node = World.root.find_child("banners_%d" % v, true, false)
		if mi: for i in mi.multimesh.instance_count: var o: Vector3 = mi.multimesh.get_instance_transform(i).origin; tall.append(Vector2(o.x, o.z))
	var best: Dictionary = all[0]; var top := -INF
	for r: Dictionary in all.slice(0, 70):
		if r.score <= top: break
		if _full() and not await _next(): return {}
		var n := 0.0
		for q: Vector2 in tall:
			var v: Vector2 = q - r.eye; var u: float = -v.dot(r.dir); var w := absf(v.cross(r.dir))
			if u > -4.0 and u < r.D + r.B + 2.0 and w < 4.0 + maxf(0.0, u) * 0.42: n += 1.0 if u < r.D else 0.3
		if r.score - n * 4.0 > top: top = r.score - n * 4.0; best = r
	return best

static func _rate(c: Vector2, dir: Vector2, D: float, B: float, H: float) -> Dictionary:
	var gy := func(p: Vector2) -> float: return KsU.ground_y(p.x, p.y)
	var eye := c + dir * D; var ey: float = gy.call(eye) + 1.3
	var k := -INF   # the steepest line of sight that still touches land on the way to it
	var clear := 0.0
	for q in 12:
		var u := (q + 1.0) / 12.0; var g: float = gy.call(eye.lerp(c, u)); k = maxf(k, (g - ey) / (D * u))
		if u < 0.6: clear = maxf(clear, (g - ey) / (D * u) )
	var behind := c - dir * B
	var hide: float = ey + k * (D + B) - float(gy.call(behind))   # how much of it the land hides there
	var ridge: float = gy.call(c)
	var far := -INF
	for q: float in [50.0, 90.0, 140.0, 200.0]: far = maxf(far, (float(gy.call(c - dir * q)) - ey) / (D + q))
	var sc := minf(hide, H * 0.9) * 1.0 + clampf(ridge - ey, -4.0, 9.0) * 1.3 - maxf(0.0, far - k) * 60.0 - maxf(0.0, clear - 0.12) * 30.0
	var sol: Object = World.solids if World.built_ok and World.get("solids") != null else null
	if sol and sol.cam_back(c.x, ridge + H * 0.3, c.y, dir.x, dir.y, D, (ey - ridge - H * 0.3) / D) < D: sc -= 5.0
	if World.water_y > -50.0 and World.height(eye.x, eye.y) < World.water_y + 0.3: sc -= 6.0
	return {"score": sc, "c": c, "dir": dir, "eye": eye, "ey": ey, "ridge": ridge, "hide": hide, "B": B, "D": D, "k": k}

# --------------------------------------------------------------------------------------------------------------------- run
func start(e: Foe) -> void:
	boss = e; d = T[e.id]; t = 0.0; W = null; _done = {}; _up = 0.0; _last_up = 0.0; _roll = 0.0; _flash = 0.0
	var H: float = d.top * e.scale
	spot = _spots[e.uid]; _spots.erase(e.uid)
	_walk0 = e.dist
	# the crowd stands still while the fight holds: it is not in this picture
	var root_f: Variant = Enemies.get("root3d")
	_hid = []
	if root_f is Node3D and root_f.visible: root_f.visible = false; _hid.append(root_f)
	for b in Bosses.inst.values():
		if b.e != e and b.root.visible: b.root.visible = false; _hid.append(b.root)
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	_mat = ShaderMaterial.new(); _mat.shader = DREAD; _mat.render_priority = -99   # (after the ink lines, before the effects)
	_mat.set_shader_parameter("cloud_deck", load("res://assets/world/flora/cloud_deck.png")); _mat.set_shader_parameter("glow", Vector3(d.glow[0], d.glow[1], d.glow[2]))
	_quad = MeshInstance3D.new(); _quad.mesh = q; _quad.material_override = _mat; _quad.extra_cull_margin = 16384.0
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	World.root.add_child(_quad)
	_on_lamp(true)
	_lamp = OmniLight3D.new(); _lamp.light_cull_mask = LAMP_LAYER; _lamp.shadow_enabled = false; _lamp.omni_attenuation = 0.6; _lamp.light_energy = 0.0; _lamp.light_specular = 0.6
	_lamp.light_color = Color(d.glow[0], d.glow[1], d.glow[2]).lerp(Color(1.0, 0.95, 0.88), 0.7); World.root.add_child(_lamp)
	_fade = ColorRect.new(); _fade.color = Color(0, 0, 0, 0); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; _fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	Hud.intro.add_child(_fade); Hud.intro.move_child(_fade, 0)
	Cam.film = view
	Bosses.film = self
	KsU.sfx("titanDread", {"possessed": true})
	Music.duck(0.0, DUR - 0.6, 0.14)   # the music holds its breath

## the lamp shines on the titan alone, not on the grass behind it
const LAMP_LAYER := 1 << 17
func _on_lamp(on: bool) -> void:
	for b in Bosses.inst.values():
		if b.e != boss or not is_instance_valid(b.root): continue
		for v: VisualInstance3D in b.root.find_children("*", "VisualInstance3D", true, false): v.layers = v.layers | LAMP_LAYER if on else v.layers & ~LAMP_LAYER

func finish() -> void:
	if boss == null: return
	var e: Foe = boss
	for n in _hid: if is_instance_valid(n): n.visible = true
	_hid = []
	for b in Bosses.inst.values(): if b.e == e and is_instance_valid(b.root): b.root.visible = true   # (broken off while it was still behind the hill)
	if is_instance_valid(_quad): _quad.queue_free()
	if is_instance_valid(_lamp): _lamp.queue_free()
	_on_lamp(false)
	if is_instance_valid(_fade):
		var f := _fade; f.color.a = 1.0
		var tw := f.create_tween(); tw.tween_property(f, "color:a", 0.0, 0.45); tw.tween_callback(f.queue_free)
	Music.unduck(); Cam.film = Callable(); Bosses.film = null; boss = null; W = null
	if e.alive:
		e.dist = _walk0
		if spot.has("s"): e.s = maxf(e.s, minf(spot.s, float(e.path.ext_s) - 4.0))   # where he was seen to come over

func step(dt: float) -> void:
	if boss == null: return
	t += dt
	Bosses.idle_t += dt
	_flash = maxf(0.0, _flash - dt * 2.4)
	var e: Foe = boss; var H: float = d.top * e.scale
	var tr := HILL + CLIMB   # the cut to its face
	_fade.color.a = clampf(maxf(1.0 - t / 0.35, 1.0 - absf(t - tr) / 0.07), 0.0, 1.0)
	if t > DUR - 0.3: _fade.color.a = maxf(_fade.color.a, 1.0 - (DUR - t) / 0.3)
	_mat.set_shader_parameter("k", clampf(t / 0.35, 0.0, 1.0))
	# 1. it is heard before it is seen
	if _once("call", 0.55):
		_voice(0.55); Cam.shake(0.35)
	if t > 0.6 and t < HILL: _rumble(dt, 0.5 + 0.5 * sin(t * 5.0))
	# 2. up the far side
	var c := clampf((t - HILL) / CLIMB, 0.0, 1.0)
	_last_up = _up; _up = 0.0
	var k0 := 0.0
	var i := 0
	for st in d.steps:
		if c >= st[0]: _up = lerpf(k0, st[2], _heave(clampf((c - st[0]) / (st[1] - st[0]), 0.0, 1.0)))
		if c >= st[1] and _once("s%d" % i, 0.0): _tread(float(i + 1) / d.steps.size(), H)
		k0 = st[2]; i += 1
	e.dist += maxf(0.0, _up - _last_up) * H * 0.9
	if e.id == "wanyudo": _roll += dt * (3.0 if t < HILL + CLIMB * 0.9 else 1.2)
	# 3. face to face
	var bl: Dictionary = d.blow; var t_hit: float = tr + HIT
	if t >= t_hit - bl.wind:
		if W == null:
			W = {"t": 0.0, "wind": bl.wind, "strike": 1.5 if bl.get("style", "") in ["scream", "pour", "feathers", "stamp"] else 0.5, "rec": 0.9, "style": bl.get("style", ""), "yaw": e.yaw,
				"side": bl.get("side", "A"), "slam": bl.get("slam", 0.3), "kind": "x"}
		W.t += dt
	if _once("cry", t_hit - float(d.cry)): _voice(1.9)   # (what leads up to it, a rattle or a breath, is heard before the cut)
	if _once("roar", t_hit - 0.1):
		Cam.shake(1.1); _flash = 1.0
		if d.has("rear"): _tread(1.0, H)
	if t > t_hit - 0.1 and t < t_hit + 1.5: Cam.shake(0.22)
	_breathe(dt, t > t_hit - 0.1 and t < t_hit + 1.5)
	_mat.set_shader_parameter("hot_from", float(spot.D) * 0.6 if t < tr else 0.0)
	_mat.set_shader_parameter("hot_r", _hot_r if t < tr else 9.0)
	_mat.set_shader_parameter("lit", (minf(_flash, 0.25) if Save.settings().get("reduceFlash", false) else _flash) * 0.55 + (0.2 if t > tr else 0.0))
	_mat.set_shader_parameter("edge", 0.35 if t > tr and not Perf.key() in ["lite", "low"] else 0.0)   # (15 depth reads a pixel: not on the lowest graphics)

func _once(k: String, at: float) -> bool:
	if _done.has(k) or t < at: return false
	_done[k] = true; return true

static func _heave(p: float) -> float: return p * p * (3.0 - 2.0 * p)

func _voice(g: float) -> void: KsU.sfx("roar_" + str(boss.id), {"possessed": true, "gainK": g})

func _at(back: float, side := 0.0) -> Vector3:
	var p: Vector2 = spot.c - spot.dir * back + Vector2(-spot.dir.y, spot.dir.x) * side
	return Vector3(p.x, KsU.ground_y(p.x, p.y), p.y)

func _rumble(dt: float, k: float) -> void:
	_fx_t -= dt
	if _fx_t > 0.0: return
	_fx_t = 0.07; var w: float = d.wide * boss.scale * 1.6
	var p := _at(1.0, randf_range(-w, w))
	KsU.fx(&"smoke", [p.x, p.y + 0.3, p.z, 1, 1.6, [0.1, 0.09, 0.085], 0.4 * k, 1.6, 1.0]); KsU.fx(&"sparks", [p.x, p.y + 0.3, p.z, 2, 3.5, [0.25, 0.2, 0.15], 0.8, 0.16, 1.2])
	Cam.shake(0.05)

func _tread(k: float, H: float) -> void:
	Cam.shake(0.45 + 0.4 * k)
	KsU.sfx("titanStep", {"possessed": true, "gainK": 0.45 + 0.35 * k})
	var w: float = d.wide * boss.scale
	KsU.fx(&"with_pri", [func():
		for i in 7:
			var p := _at(1.5, randf_range(-w, w)); KsU.fx(&"smoke", [p.x, p.y + 0.6, p.z, 2, 2.6, [0.1, 0.09, 0.085], 0.45, 1.7, 1.6])
		var q := _at(0.0); KsU.fx(&"sparks", [q.x, q.y + 0.6, q.z, 26, 9.0, [0.3, 0.24, 0.18], 1.0, 0.24, 1.6])])
	if H > 0.0 and k >= 1.0: KsU.fx(&"ring", [_at(0.0).x, _at(0.0).y + 0.3, _at(0.0).z, w * 1.8, [0.5, 0.42, 0.36], 0.7])

## what comes off it: a little all the time, a storm of it when it roars
func _breathe(dt: float, loud: bool) -> void:
	if t < HILL * 0.5: return
	_fx_t -= dt
	if t < HILL or _fx_t > 0.0: return
	_fx_t = 0.03 if loud else 0.09
	var e: Foe = boss; var m := face(); var f := Vector3(spot.dir.x, 0, spot.dir.y); var g: Array = d.glow
	var r: float = d.wide * e.scale
	var any := m + Vector3(randf_range(-r, r), randf_range(-0.5, 0.2) * d.top * e.scale, randf_range(-r, r))
	var hot := [g[0] * 5.0, g[1] * 5.0, g[2] * 5.0]
	match str(d.fx):
		"fire", "ember":
			KsU.fx(&"sparks", [any.x, any.y, any.z, 4 if loud else 2, 5.0, [5.0, 2.0, 0.5], 1.4, 0.13, 1.4])
			if loud and d.fx == "fire" and not d.has("rear"): KsU.fx(&"fire", [m.x - f.x * 2.5 * e.scale, m.y + clampf(float(d.top) - float(d.face[0]), 2.2, 4.0) * e.scale, m.z - f.z * 2.5 * e.scale, 2, 2.0 * e.scale + 0.6, 0.7])   # behind the crown, never across the eyes
		"storm":
			if randf() < (0.35 if loud else 0.05):
				var a := m + Vector3(randf_range(-r, r) * 2.0, 16, randf_range(-r, r) * 2.0); KsU.fx(&"bolt", [a.x, a.y, a.z, any.x, any.y, any.z, [1.6, 2.4, 5.0], 0.13, 0.2]); _flash = maxf(_flash, 0.7)
		"feathers", "ash": KsU.fx(&"sparks", [any.x, any.y + 3.0, any.z, 3, 4.0, [0.02, 0.018, 0.02], 1.8, 0.34, 0.3])
		_: KsU.fx(&"sparks", [any.x, any.y, any.z, 2, 2.6, hot, 1.5, 0.15, 0.8])
	if loud and t < HILL + CLIMB + HIT + 1.1:   # its breath: out of both corners of the mouth and down, never across the eyes
		var sd := (1.0 if randf() < 0.5 else -1.0) * float(d.wide) * e.scale * 0.15
		KsU.fx(&"smoke", [m.x + f.x * 1.5 - f.z * sd, m.y - 1.0, m.z + f.z * 1.5 + f.x * sd, 1, 0.8, [0.16 + g[0] * 0.2, 0.15 + g[1] * 0.2, 0.15 + g[2] * 0.2], 0.22, 0.55, -2.5])

# ---------------------------------------------------------------------------------------------------------- where it stands
## Bosses.render: the filmed titan's root, in place of its place on the road
func place(root: Node3D) -> void:
	var e: Foe = boss; var H: float = d.top * e.scale
	var b: float = lerpf(spot.B, -1.0, clampf(_up, 0.0, 1.0))
	var g := _at(b); var g0 := _at(spot.B)
	var hide: float = maxf(0.0, H + 1.5 - float(spot.hide))   # what the ridge can't hide stands in the earth behind it
	var air := maxf(0.0, _up - 1.0) * H * 0.4
	var y := lerpf(g0.y - hide, g.y, smoothstep(0.0, 1.0, clampf(_up, 0.0, 1.0))) + air
	root.position = Vector3(g.x, y, g.z)
	var c := clampf(_up, 0.0, 1.0)
	root.rotation = Vector3(float(d.tilt) * sin(PI * minf(1.0, c * 1.15)) * (1.0 if c < 0.87 else 1.0 - (c - 0.87) / 0.13), atan2(spot.dir.x, spot.dir.y) + float(d.get("turn", 0.0)) * (1.0 if t > HILL + CLIMB else 0.35), 0.0)
	var v := t - (HILL + CLIMB + HIT)   # the engines, which have no neck to throw back: up on their hind feet, down with the roar, and shaking with it
	if d.has("rear") and v > -0.85:
		var up := smoothstep(-0.85, -0.2, v) * (1.0 - smoothstep(-0.12, 0.06, v))
		root.rotation.x -= d.rear * up; root.position.y += d.rear * up * d.wide * e.scale * 0.45
		if v > 0.06 and v < 1.6: root.rotation.x += sin(t * 46.0) * 0.011 * (1.6 - v); root.rotation.z += sin(t * 39.0) * 0.008 * (1.6 - v)
	root.visible = t >= HILL

func face() -> Vector3:
	var e: Foe = boss; var f := Vector3(spot.dir.x, 0, spot.dir.y)
	var inst: Variant = Bosses.inst.get(e.uid)
	var p: Vector3 = inst.root.position if inst else _at(0.0)
	return p + Vector3(0, d.face[0] * e.scale, 0) + f * float(d.face[1]) * e.scale

# ------------------------------------------------------------------------------------------------------------------ the eye
func view(cam: Camera3D) -> void:
	if boss == null: return
	var e: Foe = boss; var H: float = d.top * e.scale
	var f := Vector3(spot.dir.x, 0, spot.dir.y); var side := Vector3(-f.z, 0, f.x)
	var crest := _at(0.0); var tr := HILL + CLIMB
	var eye: Vector3; var look: Vector3; var fov: float
	if t < tr:
		var u := t / tr
		eye = Vector3(spot.eye.x, spot.ey, spot.eye.y) - f * (2.0 * u) + side * lerpf(-2.5, 1.5, u)
		eye.y = maxf(eye.y, KsU.ground_y(eye.x, eye.z) + 1.0)
		var c := clampf((t - HILL) / CLIMB, 0.0, 1.0)
		eye += f * (H * 0.16 + d.wide * e.scale * 0.3) * smoothstep(0.1, 1.0, c)   # (the eye gives way before it)
		eye.y = maxf(eye.y, KsU.ground_y(eye.x, eye.z) + 1.0)
		look = crest + Vector3(0, lerpf(H * 0.14, H * 0.53, smoothstep(0.15, 1.0, c)), 0)
		fov = lerpf(42.0, 60.0, smoothstep(0.1, 1.0, c))
	else:
		var u := (t - tr) / ROAR; var m := face()
		var off := maxf(H * 0.62, d.wide * e.scale * 1.1)
		var x := m + f * lerpf(off * 1.12, off * 0.9, 1.0 - pow(1.0 - u, 3.0)) * float(d.get("near", 1.0)) + side * off * float(d.get("side", 0.42))
		eye = Vector3(x.x, maxf(KsU.ground_y(x.x, x.z) + 1.5, m.y - off * float(d.get("low", 0.62))), x.z)
		look = m - Vector3(0, H * 0.085, 0); fov = 46.0
		if is_instance_valid(_lamp): _lamp.light_energy = float(d.lamp) * (1.0 - 0.75 * minf(1.0, _flash)); _lamp.omni_range = off * 3.0; _lamp.global_position = eye - side * off * 0.9 * signf(float(d.get("side", 0.42))) + Vector3(0, off * 0.35, 0)
		if _mat: _mat.set_shader_parameter("reach", eye.distance_to(m) + d.wide * e.scale * 1.6)
	if Captain.gunfx and Captain.gunfx.scope_layer: Captain.gunfx.scope_layer.visible = false
	cam.global_position = eye
	cam.look_at(look, Vector3.UP)
	cam.rotate_object_local(Vector3.FORWARD, sin(t * 0.7) * 0.012)
	cam.fov = fov
	if _mat:
		var q := crest + Vector3(0, H * 0.35, 0) if t < tr else face()
		if not cam.is_position_behind(q):
			_hot_r = (maxf(d.wide * e.scale, H * 0.5) * 1.25) / (eye.distance_to(q) * 2.0 * tan(deg_to_rad(fov) * 0.5))
			var v := cam.get_viewport().get_visible_rect().size; var s := cam.unproject_position(q); _mat.set_shader_parameter("from", s / v)
	World.view_moved()
