class_name KsThreat
extends CanvasLayer
## V6.2 THREAT (game.js Threat, batches 12/15/33/36/37/39): where the danger is when you can't see it.
## - Foes off screen add weight to one of THREAT_N sectors round the screen's edge; each sector breathes a soft red glow (with
##   embers drifting in), stronger the bigger and nearer the horde, pulsing fast when they are battering the wall.
## - Bosses / warlords / brutes off screen glow gold at their edge; on screen (beyond 14 m) a small gold pip sits over their head.
## - The last HUNT_AT foes of a wave go into `hunt` (V6.2: the minimap rings them; batch 36/37/39 removed boxes, arrows and
##   distance meters, so nothing is drawn for them here).
## Settings "threat" = false turns it off. Redrawn at ~30 Hz, not every frame (V6.2 batch 33 Perf.ovHz).

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const THREAT_N := 28
const HUNT_AT := 5
const THREAT_SZ := {"XS": 7, "S": 8, "M": 9, "L": 11, "XL": 13, "XXL": 15}
const HZ := 30.0

var sec: Array = []        # {w, g, boss, gb, wall, a}
var hunt: Array = []       # {e, d, big} the last foes of a wave (for the minimap)
var hunting := false
var acc := 0.0
var t := 0.0
var cv: Control
var glow: Texture2D
var pips: Array = []       # on-screen boss pips [Vector2]

func _ready() -> void:
	layer = 4   # under the HUD (Hud is higher), over the 3D view
	for i in THREAT_N: sec.append({"w": 0.0, "g": 0.0, "boss": 0, "gb": 0.0, "wall": 0, "a": float(i) / THREAT_N * TAU})
	var gr := Gradient.new()
	gr.set_offset(0, 0.0); gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_offset(1, 1.0); gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.45, Color(0.78, 0.4, 0.4, 0.5))
	var tx := GradientTexture2D.new()
	tx.gradient = gr; tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	tx.width = 128; tx.height = 128
	glow = tx
	cv = Control.new()
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cv.material = mat
	cv.draw.connect(_draw_cv)
	add_child(cv)

## rams still to break this wave (alive + not yet spawned)
func left() -> int:
	var n := 0
	for s in Nb.v("Battle", "spawners", []): n += int(s.left) if s is Object or s is Dictionary else 0
	for e in Nb.v("Enemies", "list", []): if e.alive: n += 1
	return n

## left() <= HUNT_AT, without counting a whole horde
func _last_few() -> bool:
	var n := 0
	for s in Nb.v("Battle", "spawners", []): n += int(s.left) if s is Object or s is Dictionary else 0
	if n > HUNT_AT: return false
	for e in Nb.v("Enemies", "list", []):
		if e.alive:
			n += 1
			if n > HUNT_AT: return false
	return true

func _on() -> bool:
	var G := get_parent()
	var B := Nb.node("Battle")
	if B == null or G == null or not B.active or B.attract: return false
	if G.get("camera") == null or (G.cine and G.cine.on) or (G.story and G.story.on): return false
	if Hud.intro and Hud.intro.cur != null: return false   # (a close-up or a titan's entrance is on the screen)
	if str(Nb.v("UI", "mode", "none")) != "none" or Nb.v("UI", "choice_open", false): return false
	if str(Nb.v("Cam", "mode", "")) == "fly": return false
	return Save.settings().get("threat", true) != false

func _process(real_dt: float) -> void:
	t += real_dt
	acc += real_dt
	if acc < 1.0 / HZ: return
	var step := acc
	acc = 0.0
	if not _on():
		for S in sec: S.g = 0.0; S.gb = 0.0
		hunt.clear(); hunting = false
		if not pips.is_empty() or cv.visible: pips.clear(); cv.visible = false
		return
	cv.visible = true
	_scan(step)
	cv.queue_redraw()

func _scan(step: float) -> void:
	var cam: Camera3D = get_parent().camera
	var vs := cv.get_viewport_rect().size
	var W := vs.x
	var H := vs.y
	var ctr := vs * 0.5
	var cp := cam.global_position
	var C := Nb.node("Captain")
	var mine: bool = C != null and (C.get("ctl") or C.get("pilot"))
	var px: float = C.x if mine else cp.x
	var pz: float = C.z if mine else cp.z
	hunting = str(Nb.v("Battle", "state", "")) == "wave" and _last_few()
	hunt.clear(); pips.clear()
	for S in sec: S.w = 0.0; S.boss = 0; S.wall = 0
	var fwd := -cam.get_camera_transform().basis.z.normalized()
	for e: Foe in Nb.v("Enemies", "list", []):
		if not e.alive or (e.smoke and e.reveal_t <= 0.0 and not hunting): continue
		var big: bool = e.boss or e.warlord or e.brute
		if hunting:
			hunt.append({"e": e, "d": Vector2(e.x - px, e.z - pz).length(), "big": big}); continue
		var p := Vector3(e.x, e.y + float(e.def.get("center", 1.0)) * 2.0 * e.scale + 0.8, e.z)
		var behind := fwd.dot(p - cp) < cam.near
		var s := cam.unproject_position(p)
		var on_scr := not behind and s.x > 14 and s.x < W - 14 and s.y > 40 and s.y < H - 14
		if on_scr:
			if big and p.distance_to(cp) >= 14.0: pips.append(s)   # batch 12: on screen only bosses and warlords keep a marker
			continue
		var d := s - ctr
		if behind:
			d = -d
			if absf(d.x) + absf(d.y) < 1.0: d.y = 1.0
		var i := posmod(roundi(atan2(d.y, d.x) / TAU * THREAT_N), THREAT_N)
		var S: Dictionary = sec[i]
		if big: S.boss = 1
		else:
			var dist := p.distance_to(cp)
			S.w += pow(float(THREAT_SZ.get(e.def.get("size", "M"), 7)) / 7.0, 2) * (1.3 if dist < 60 else 0.6 if dist > 140 else 1.0)
		if e.at_wall: S.wall = 1
	# the edge glow, smoothed so it breathes instead of flickering
	var k_up := 1.0 - exp(-step * 4.0)
	var k_dn := 1.0 - exp(-step * 1.6)
	for S in sec:
		var tgt := clampf(sqrt(S.w) / 5.5, 0.12, 1.0) if S.w > 0 else 0.0
		S.g += (tgt - S.g) * (k_up if tgt > S.g else k_dn)
		S.gb += (float(S.boss) - S.gb) * (k_up if S.boss > S.gb else k_dn)

## the point where a ray from the screen's centre at angle a leaves the screen (inset m)
static func edge(a: float, W: float, H: float, m: float) -> Vector2:
	var ca := cos(a)
	var sa := sin(a)
	var r := minf((W / 2 - m) / maxf(1e-4, absf(ca)), (H / 2 - m) / maxf(1e-4, absf(sa)))
	return Vector2(W / 2 + ca * r, H / 2 + sa * r)

func _draw_cv() -> void:
	var vs := cv.get_viewport_rect().size
	var base := minf(vs.x, vs.y)
	for i in THREAT_N:
		var S: Dictionary = sec[i]
		if S.g < 0.02 and S.gb < 0.02: continue
		var ep := edge(S.a, vs.x, vs.y, 0.0)
		if S.g >= 0.02:
			var br := 0.8 + 0.2 * sin(t * (7.0 if S.wall else 2.2) + i * 1.7)
			var r0: float = base * (0.1 + 0.2 * S.g)
			var al: float = 0.5 * S.g * br
			cv.draw_texture_rect(glow, Rect2(ep - Vector2(r0, r0), Vector2(r0, r0) * 2.0), false, Color(1.0, 0.24, 0.12, al))
			# embers drifting in from the edge
			var ne := roundi(1 + S.g * 5)
			for j in ne:
				var ph := fmod(t * (0.25 + j * 0.07) + j * 0.37 + i * 0.13, 1.0)
				var off := sin(j * 12.9 + i * 3.1) * r0 * 0.8
				var ip := ep - Vector2(cos(S.a), sin(S.a)) * ph * r0 * 0.9 + Vector2(-sin(S.a), cos(S.a)) * off
				cv.draw_circle(ip, 1.2 + 1.6 * (1 - ph), Color(1.0, (140 + 60 * (1 - ph)) / 255.0, 0.235, 0.75 * (1 - ph) * S.g))
		if S.gb >= 0.02:
			var pu := 0.55 + 0.45 * sin(t * 4.2)
			var r1 := base * (0.16 + 0.05 * pu)
			cv.draw_texture_rect(glow, Rect2(ep - Vector2(r1, r1), Vector2(r1, r1) * 2.0), false, Color(1.0, 0.8, 0.31, 0.6 * S.gb * pu))
	# on-screen boss pips: a small gold down-pointing triangle over the head (drawn normally, not added)
	for s in pips:
		var k := 11.0
		var tri := PackedVector2Array([s + Vector2(-k, -k * 1.25), s + Vector2(k, -k * 1.25), s])
		cv.draw_colored_polygon(tri, Color(1.0, 0.76, 0.23, 0.9))
		cv.draw_polyline(tri + PackedVector2Array([tri[0]]), Color(0.08, 0.02, 0.015, 0.85), 1.5)
