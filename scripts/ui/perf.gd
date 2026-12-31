extends Node
## Autoload `Perf` (V6.2's Perf + HORDE governor, section 30): auto quality. Five tiers (data/perf_tiers.json,
## data/quality.json = V6.2's R.QUALITY), picked from the GPU class at start, then governed by measured frame times:
## a lag that lasts drops one tier (a hitch never does), 6 s of steady headroom probes one tier up again (one that lags is left
## alone for a while, unless the horde that made it lag is gone). "Home", the best tier this GPU has held, is remembered in
## Save.settings.perfAuto. Settings: quality, perfMode, favor, lean, sound.
## While he plays a change is never a jump: `glide` moves `look` (3D resolution, grass, far woods, ink, wear, how far full models reach)
## there over a second or two, and the few parts that can only switch (shadow size, who casts one, MSAA) go one at a time.
## Other systems read the tier's knobs: Perf.q("flora"), q("casters"), q("lights"), q("fx"), q("lodD"), sim_hz(speed),
## horde_lod(), lean_k(), aud. Bus "perfTier"(tier) fires on every change, "perfLook"(look) on every
## frame of a glide; "hordeLevel"(hl) when the horde governor moves.
## Not ported: Pace (Godot's vsync does the pacing), V6.2's audio-clock watchdog.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var TIERS: Array = KsData.table("perf_tiers")
var QUALITY: Dictionary = KsData.table("quality")
var HORDE: Dictionary = KsData.table("horde_load")
var AUD: Dictionary = KsData.table("aud")
const PERF_AUD := ["lite", "lean", "full"]
const LEAN_K := 0.5

var tier := "high"
var home := "high"
var dev_tier := "high"
var dev_aud := "full"
var aud := "full"
var aud_auto: Variant = null
var lean_auto := false
var gpu := ""
var cls := 3
var cores := 8
var dyn_scale := 1.0
var cpu_ms := 4.0               # the main thread's own work a frame. Never Performance.TIME_PROCESS: that is the second's worst frame and
                                # counts the wait for the screen, so it always read ~16 ms at 60 Hz and nothing ever climbed back
var rend_ms := 0.0              # the render thread's work on the 3D view
var gpu_ms: Variant = null      # the card's (a card that idles clocks down and reads high: a "no" from it is only a "maybe")
var gauge := Gauge.new()
var load_now := 0.0             # horde_load(), every 0.4 s
var _gpu_n := 0
var period := 16.7
var hl := 0
var _hl_t := 0.0
var buckets: Array = []
var _bk := {}
var _valid_from := 0.0
var _now := 0.0
var probe: Variant = null
var block := {}
var fails := {}
var lag_run := 0
var ok_since := 0.0
var bottom := false
var slow_run := 0
var _dirty := false
var _save_t := 0.0
var perf_log: Array = []
var avg := 0.0
var lag := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bk = _fresh_bk(0)
	detect()
	var L: Variant = Save.settings().get("perfAuto")
	if L is Dictionary and L.get("gpu") == gpu and TIERS.has(L.get("tier")):
		tier = L.tier
		aud_auto = L.get("aud") if PERF_AUD.has(L.get("aud")) else null
		lean_auto = bool(L.get("lean")) and cls <= 2 and idx(L.tier) <= 1
	else:
		tier = dev_tier
	home = tier
	aud = want_aud()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var end := WorkEnd.new(); end.g = gauge; add_child(end)
	get_tree().physics_frame.connect(gauge.begin); get_tree().process_frame.connect(gauge.begin)
	apply_settings()
	grace(3000)
	get_viewport().size_changed.connect(func(): grace(1500); apply_res())

## what a frame costs: the main thread from its first physics step to its last _process, the render thread and the card as last measured
class Gauge extends RefCounted:
	var t0 := 0
	var work := 4.0
	var rend := 0.0
	var card := 0.0
	func begin() -> void: if t0 == 0: t0 = Time.get_ticks_usec()
	func end() -> void:
		if t0 > 0: work = (Time.get_ticks_usec() - t0) / 1000.0
		t0 = 0
	func read(vp: RID) -> void:   # on the render thread: asking from the main one would make the two wait for each other
		card = RenderingServer.viewport_get_measured_render_time_gpu(vp); rend = RenderingServer.viewport_get_measured_render_time_cpu(vp)

class WorkEnd extends Node:
	var g: Gauge
	func _init() -> void: process_priority = 1 << 30; process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_dt: float) -> void: g.end()

## a first guess from the GPU name, cores and memory (the governor corrects it within seconds)
func detect() -> void:
	gpu = (RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_vendor()).substr(0, 120)
	var g := gpu.to_lower()
	cores = OS.get_processor_count()
	var mem := float(OS.get_memory_info().get("physical", 8e9)) / 1e9
	var re := RegEx.new()
	var m := func(p: String) -> bool:
		re.compile(p)
		return re.search(g) != null
	if m.call("swiftshader|llvmpipe|softpipe|software|basic render") or DisplayServer.get_name() == "headless":
		cls = 0
	elif m.call("nvidia|geforce|quadro|rtx|radeon rx|radeon pro|rx \\d{3,4}|arc\\(tm\\) a|arc a\\d|apple m\\d (pro|max|ultra)"):
		cls = 2 if m.call("mx\\s?\\d{3}|gt \\d{3}\\b|gtx (6|7|9)\\d\\d|quadro (k|p\\d{3})") else 3
	elif m.call("iris\\(r\\) xe|iris xe|iris plus|iris\\(tm\\) plus|radeon\\(tm\\) graphics|radeon graphics|radeon vega|vega \\d|apple m\\d|apple gpu|adreno.*(6[5-9]\\d|7\\d\\d)|mali-g(7[1-9]|[89]\\d)"):
		cls = 2
	else:
		cls = 1
	if cores <= 2 or mem <= 2.5:
		cls = mini(cls, 1)
	dev_tier = "lite" if cls == 0 else ("low" if cores >= 8 and mem >= 7.5 else "lite") if cls == 1 else "low" if cls == 2 else "high"
	dev_aud = "lite" if cls == 0 or cores <= 3 else "lean" if cls == 1 or cores <= 5 else "full"

func idx(t: String) -> int: return TIERS.find(t)
func tier_name(t: String = "") -> String:
	t = t if t != "" else tier
	return t.capitalize()
func aud_name(a: String = "") -> String:
	a = a if a != "" else aud
	return "Full" if a == "full" else "Balanced" if a == "lean" else "Light"
func want_quality() -> String:
	var S := Save.settings()
	return "lite" if S.get("perfMode") else str(S.get("quality", "auto"))
func is_auto() -> bool: return want_quality() == "auto"
## the tier in use: the governed one on Auto, else the one picked
func key() -> String: return tier if is_auto() else want_quality()
func q(k: String) -> Variant: return QUALITY.get(key(), QUALITY.high).get(k)
func label() -> String: return ("Auto · " if is_auto() else "") + tier_name(key()) + (" · %d%%" % roundi(res_scale() * 100) if res_scale() < 0.999 else "")

## Settings changed (graphics, Performance mode, sound detail)
func apply_settings() -> void:
	var qk := want_quality()
	if qk != "auto" and idx(qk) >= 2 and lean_auto:
		lean_auto = false; learn()
	if qk == "auto":
		fails = {}; block = {}
	dyn_scale = clampf(dyn_scale, q("dyn")[0], q("dyn")[1])
	apply_tier()
	set_aud(want_aud())
	grace(1500)

func msaa_of(k: String) -> Viewport.MSAA:
	var s := int(QUALITY.get(k, QUALITY.high).samples)
	return Viewport.MSAA_DISABLED if s == 0 else Viewport.MSAA_2X if s <= 2 else Viewport.MSAA_4X

## the MSAA settings Auto may switch to on this GPU: each needs its own compiled shaders (KsWarm draws a frame with each)
func msaa_reach() -> Array:
	var out := [msaa_of(key())]
	if not is_auto(): return out
	for t: String in TIERS:
		if cls < 1 and idx(t) > maxi(idx("medium"), idx(tier)): continue   # a class 0 GPU is not expected to hold High
		if not out.has(msaa_of(t)): out.append(msaa_of(t))
	return out

## the tier's renderer side in Godot: MSAA, shadow atlas, 3D resolution scale; the rest is read by each system via q(). At once: for
## settings and behind a battle's load
func apply_tier() -> void:
	_glide_t = -1.0; _cuts.clear()
	look = look_of()
	_cut_msaa(); _cut_shadow()
	_put_res(look.res)
	apply_world()
	_put_look()
	_cut_tier()

func _cut_msaa() -> void: get_viewport().msaa_3d = msaa_of(key())
func _cut_shadow() -> void: RenderingServer.directional_shadow_atlas_set_size(int(q("shadow")), true)
func _cut_tier() -> void: Bus.emit("perfTier", key(), QUALITY.get(key(), QUALITY.high))

# ---------- the glide ----------
var look := {}                  # what is on screen now, as numbers that can move bit by bit
var _look0 := {}; var _look1 := {}
var _glide_t := -1.0; var _glide_len := 0.0; var _res_n := 1
var _cuts: Array = []           # [seconds into the glide, Callable]
const RES_STEP := 0.045         # each new resolution makes the 3D buffers anew: few steps, each too small to see

## the tier in use as those numbers
func look_of() -> Dictionary:
	var i := idx(key()); var d := float(q("detail"))
	return {"res": res_scale(), "flora": float(q("flora")), "far": float(q("far")), "meadow": float(MEADOW_N.get(key(), 0)), "fine": 1.0 if i >= 2 else 0.0,
		"ink": 1.0 if q("ink") else 0.0, "wear": minf(1.0, d), "castle": d, "lodD": minf(40.0, float(q("lodD"))), "mesh": 1.0 if i >= 3 else 2.0 if i == 2 else 4.0}

const MEADOW_N := preload("res://scripts/world/meadow.gd").N

func gliding() -> bool: return _glide_t >= 0.0

## from what is on screen to what `key()` and `dyn_scale` ask for. A climb takes its time; a drop is quick, for the frame rate's sake
func glide(secs: float, up: bool, whole := true) -> void:
	_look0 = look.duplicate(); _look1 = look_of(); _glide_t = 0.0; _glide_len = secs
	_res_n = clampi(ceili(absf(log(_look1.res / _look0.res)) / RES_STEP), 1, 8)
	if whole: _cuts = [[secs * 0.35, _cut_tier], [secs * 0.65, _cut_shadow], [secs * 0.9, _cut_msaa]] if up else [[0.0, _cut_msaa], [0.1, _cut_shadow], [0.2, _cut_tier]]

func _glide(dt: float) -> void:
	if _glide_t < 0.0: return
	_glide_t += dt
	if _cuts.size() and _glide_t >= _cuts[0][0]: _cuts.pop_front()[1].call()   # one a frame
	var x := clampf(_glide_t / _glide_len, 0.0, 1.0); var k := smoothstep(0.0, 1.0, x)
	for n: String in _look1: look[n] = lerpf(_look0[n], _look1[n], k)
	var kr := 1.0 if x >= 1.0 else floorf(x * _res_n) / _res_n
	look.res = lerpf(_look0.res, _look1.res, kr)
	if not is_equal_approx(look.res, _res_on): _put_res(look.res)
	_put_look()
	if x >= 1.0 and _cuts.is_empty(): _glide_t = -1.0

func _put_look() -> void:
	get_viewport().mesh_lod_threshold = look.mesh
	Bus.emit("perfLook", look)

func apply_res() -> void:   # (the window changed)
	look.res = res_scale(); _look0.res = look.res; _look1.res = look.res
	_put_res(look.res)

var _res_on := 1.0
func _put_res(sc: float) -> void:
	var vp := get_viewport(); _res_on = sc
	vp.scaling_3d_scale = sc
	# below full size the 3D view is upscaled with FSR 1 (sharper than bilinear); the HUD is drawn at full size either way
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if sc < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR

## V6.2 R.resize: the 3D view draws at most the tier's pixel budget (High 3.7 MP: a 4K screen draws 3D at ~67%, upscaled), then the
## dynamic scale on Auto / Lite; never under 35%
func res_scale() -> float:
	return maxf(0.35, base_scale(key()) * (dyn_scale if is_auto() or key() == "lite" else 1.0))

func base_scale(t: String) -> float:
	var ws := Vector2(get_window().size) if is_inside_tree() else Vector2(1920, 1080)
	return minf(1.0, sqrt(float(QUALITY[t].budget) / maxf(1.0, ws.x * ws.y)))

## the dynamic scale at which tier t draws the picture `sc` of the window's size: a new tier starts with the pixels of the last
func dyn_for(t: String, sc: float) -> float: return clampf(sc / base_scale(t), QUALITY[t].dyn[0], QUALITY[t].dyn[1])

## V6.2 Perf.applyWorld: the meadow's size and how much grass / far woods are drawn on this tier
func apply_world() -> void:
	var W := Nb.node("World")
	if W == null or not W.has_method("thin"): return
	W.set_tier(key())
	W.on_look(look)

func want_aud() -> String:
	var S := Save.settings()
	if S.get("perfMode"): return "lite"
	var v := str(S.get("sound", "auto"))
	if v != "auto": return v if AUD.has(v) else "full"
	var a: String = aud_auto if aud_auto != null else dev_aud
	if tier == "lite" and a == "full": a = "lean"
	return a

func set_aud(a: String) -> void:
	aud = a if AUD.has(a) else "full"
	Bus.emit("perfAud", aud, AUD[aud])

func lean_k() -> float:
	var S := Save.settings()
	var v := "on" if S.get("perfMode") else str(S.get("lean", "auto"))
	return LEAN_K if v == "on" else 1.0 if v == "off" else LEAN_K if lean_auto else 1.0

## the fixed simulation rate (60 a second, 40 on Low, 30 on Lite; never above 25 at 2x/3x), with the horde governor's floor
func sim_hz(speed: float = 1.0) -> float:
	var k := key()
	var b0 := 1.0 / 30 if k == "lite" else 1.0 / 40 if k == "low" else 1.0 / 60
	var b := maxf(b0, float(HORDE.sim[hl]))
	return 1.0 / (maxf(0.04, b) if speed > 1.5 else b)

func horde_lod() -> float: return float(HORDE.lod[hl])

# ---------- the horde governor (batch 51) ----------
func horde_load() -> float:
	if not Nb.v("Battle", "active", false): return 0.0
	var n := 0.0
	for e in Nb.v("Enemies", "list", []):
		if e.alive: n += 4.0 if (e.get("boss") or e.get("titan")) else 1.0
	return n + 0.6 * Nb.v("Units", "list", []).size()

func horde_step(dt: float) -> void:
	_hl_t -= dt
	if _hl_t > 0: return
	_hl_t = 0.4
	var L := horde_load()
	load_now = L
	var A: Array = HORDE.at
	var lv := hl
	while lv < 3 and L >= A[lv]: lv += 1
	while lv > 0 and L < A[lv - 1] * HORDE.hyst: lv -= 1
	if lv != hl:
		hl = lv
		Bus.emit("hordeLevel", hl, HORDE)

# ---------- timing ----------
func _fresh_bk(t0: float) -> Dictionary: return {"t0": t0, "n": 0, "sum": 0.0, "sp": 0, "min": 1e9}
func grace(ms: float) -> void: _valid_from = maxf(_valid_from, _now + ms)
func running() -> bool:
	var game_state: Variant = Nb.v("Game", "state", "")
	return game_state == "title" or (Nb.v("Battle", "active", false) and not get_tree().paused and Nb.v("UI", "mode", "none") == "none")

var _t_was := 0
func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless": return   # nothing is drawn: frame times say nothing (and tests run sims in one frame)
	var t := Time.get_ticks_usec(); var raw := (t - _t_was) / 1000.0   # (the real clock: Godot smooths its own delta and caps it)
	_t_was = t
	if not get_window().has_focus(): grace(1500)   # behind another window its frame times are not the game's own
	tick(raw)

func tick(raw: float, now_in: float = -1.0) -> void:
	horde_step(raw / 1000.0)
	_now = now_in if now_in >= 0 else float(Time.get_ticks_msec())
	var now := _now
	_glide(minf(raw, 100.0) / 1000.0)
	cpu_ms += (gauge.work - cpu_ms) * 0.1
	# the card's and the render thread's times, every 10th frame, read by the render thread itself
	_gpu_n += 1
	if _gpu_n >= 10:
		_gpu_n = 0
		if DisplayServer.get_name() != "headless": RenderingServer.call_on_render_thread(gauge.read.bind(get_viewport().get_viewport_rid()))
		var g := gauge.card
		if g > 0: gpu_ms = g if gpu_ms == null else gpu_ms + (g - gpu_ms) * 0.3
		rend_ms += (gauge.rend - rend_ms) * 0.3
	if _dirty and now - _save_t > 15000:
		_save_t = now; _dirty = false; Save.persist()
	slow_run = slow_run + 1 if raw > 400 else 0
	if raw > 400 and slow_run < 4:
		grace(1200); _bk = _fresh_bk(now); return   # one hitch (loading, a menu): not lag; four in a row are
	_bk.n += 1; _bk.sum += raw
	if raw > 34: _bk.sp += 1
	_bk.min = minf(_bk.min, raw)
	if now - _bk.t0 < 500: return
	buckets.append({"t0": _bk.t0, "avg": _bk.sum / _bk.n, "sp": float(_bk.sp) / _bk.n, "min": _bk.min})
	if buckets.size() > 24: buckets.pop_front()
	_bk = _fresh_bk(now)
	var mn := 1e9
	for b in buckets: mn = minf(mn, b.min)
	var hz := DisplayServer.screen_get_refresh_rate()
	period = clampf(1000.0 / hz if hz > 0 else mn, 4, 34 if bottom else 17.5)
	decide(now)

## [the frame time that counts as lag, the steady frame time that allows a climb, the work budget per frame]
func favor_ms() -> Array:
	var f := str(Save.settings().get("favor", "balanced"))
	var fast := period < 12.5
	if f == "smooth" and fast:
		var t := minf(16.7, maxf(period * 2, 11.2))
		return [t * 1.13, t * 1.02, t * 0.5]
	if f == "sharp": return [22.5, 19.5, 11.0]
	return [18.9, 17.4, 9.0]

func _win(V: Array, k: int) -> Array:
	var w := V.slice(-k)
	var a := 0.0; var s := 0.0
	for b in w: a += b.avg; s += b.sp
	return [a / w.size(), s / w.size()]

## what one frame may take on this screen
func room_ms() -> float: return maxf(period, favor_ms()[1])

## steady for the last n half seconds: every one at full speed, hardly a hitch among them
func steady(V: Array, n: int) -> bool:
	if V.size() < n: return false
	var lim := maxf(favor_ms()[1], period * 1.07); var sp := 0.0
	for b in V.slice(-n):
		if b.avg > lim: return false
		sp += b.sp
	return sp <= 0.009 * n

## would the card manage k times its work of now? 2 = yes; 1 = perhaps (it doesn't say, or it idles and reads high); 0 = the processor is full
func room_for(k: float) -> int:
	var B := room_ms()
	if maxf(cpu_ms, rend_ms) > B * 0.75: return 0
	return 2 if gpu_ms != null and gpu_ms * k <= B * 0.8 else 1

func decide(now: float) -> void:
	var auto := is_auto()
	var dyn_on := auto or key() == "lite"
	var V := buckets.filter(func(b): return b.t0 >= _valid_from)
	if V.size() < 2: return
	var FV := favor_ms()
	var lim := maxf(FV[0], period * 1.15)
	var a2: float = _win(V, 2)[0]
	var severe := a2 > lim * 1.6
	if probe != null and a2 > lim:
		end_probe(false, now); return
	if V.size() < 3 and not severe: return
	var w3 := _win(V, 3)
	avg = w3[0]
	lag = severe or avg > lim or w3[1] > 0.08
	lag_run = lag_run + 1 if lag else 0
	if lag: ok_since = now
	elif ok_since == 0: ok_since = now
	if not lag and probe == null and now - ok_since > 45000 and idx(tier) > idx(home):
		home = tier; learn()
	if not lag and probe == null and now - ok_since > 60000: fails.erase(tier)   # held for a minute: its old failures are forgiven
	if not lag and now - _res_up > 60000 and _res_up > 0: fails.erase("res"); _res_up = -1e9
	if probe != null:
		if lag: end_probe(false, now)
		elif now - probe.t > 7500: end_probe(true, now)
		return
	if lag:
		on_lag(a2 if severe else avg, now, auto, dyn_on, severe); return
	if gliding() or not running() or not steady(V, 6): return
	# resolution first, a tenth at a time
	var hi: float = q("dyn")[1]
	if dyn_on and dyn_scale < hi - 0.001:
		var d := minf(hi, dyn_scale + 0.1); var r := room_for(pow(d / dyn_scale, 2))
		if r == 0 or blocked("res", now) or not steady(V, 6 if r == 2 else 20): return
		if r < 2 and idx(tier) > idx(home): return
		dyn_scale = d; _res_up = now; bottom = false; glide(1.2, true, false); _say("res+", dyn_scale); return
	if not steady(V, 12) or room_for(1.0) == 0: return
	if lean_auto and idx(tier) >= 2 and str(Save.settings().get("lean", "auto")) == "auto" and not Save.settings().get("perfMode"):
		lean_auto = false; learn(); note("full")
	var i := idx(tier)
	if not auto or i < 0 or i >= TIERS.size() - 1: return
	var up: String = TIERS[i + 1]
	var room := room_for(1.35)
	if blocked(up, now) or not steady(V, 12 if room == 2 else 20): return
	if room < 2 and i + 1 > maxi(idx(home), idx(dev_tier)): return   # past what this card is known for only when it says it can
	probe = {"from": tier, "to": up, "t": now}; bottom = false
	set_tier(up, "probe")

var _res_up := -1e9             # when the resolution last rose
func on_lag(a: float, now: float, auto: bool, dyn_on: bool, severe: bool) -> void:
	var lo: float = q("dyn")[0] * (0.8 if bottom else 1.0)
	var B := room_ms(); var g: float = gpu_ms if gpu_ms != null else 0.0
	var cpu := maxf(cpu_ms, rend_ms) > B * 0.9 and maxf(cpu_ms, rend_ms) > g   # resolution won't help a CPU-bound frame
	if dyn_on and not cpu and not severe and dyn_scale > lo + 0.001:
		if now - _res_up < 15000: _res_up = -1e9; block_for("res", now)   # it was the last step up that did it
		_res_down(lo, clampf(sqrt(B * 0.85 / g), 0.75, 0.9) if g > B * 0.85 else 0.88); return
	var i := idx(tier)
	if lag_run < (3 if severe else 4):
		return   # a moment's hitch never costs a graphics tier
	if auto and i > 0:
		block_for(tier, now); set_tier(TIERS[i - 1], "lag"); lag_run = 0; return
	if dyn_on and dyn_scale > lo + 0.001:
		_res_down(lo, 0.88); return
	bottom_out()

func _res_down(lo: float, k: float) -> void:
	dyn_scale = maxf(lo, dyn_scale * k); glide(0.4, false, not _cuts.is_empty()); grace(500); _say("res-", dyn_scale)

## nothing left to lower in the graphics: lean hordes (a real battle with a big horde), then the sound
func bottom_out() -> void:
	grace(2500)
	var S := Save.settings()
	if not S.get("perfMode") and str(S.get("lean", "auto")) == "auto" and not lean_auto and Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false) \
			and Nb.v("Battle", "state", "") == "wave" and Nb.v("Enemies", "list", []).size() >= 40 and lag_run >= 6 and not (cls >= 3 and idx(tier) > 1):
		lean_auto = true; note("lean"); learn(); return
	if not S.get("perfMode") and str(S.get("sound", "auto")) == "auto" and aud != "lite":
		aud_auto = PERF_AUD[maxi(0, PERF_AUD.find(aud) - 1)]; set_aud(want_aud()); note("sound"); learn(); return
	bottom = true

func set_tier(t: String, why: String) -> void:
	if not QUALITY.has(t): return
	var was := tier; var up := idx(t) > idx(was)
	tier = t
	if is_auto():
		if why == "home": apply_tier()   # (behind the battle's load)
		else:
			dyn_scale = dyn_for(t, look.res * (0.94 if why == "lag" else 1.0))
			glide(2.4 if up else 0.7, up)
			if not up: grace(900)   # (a climb is watched from its first frame on: it turns back the moment it lags)
	if str(Save.settings().get("sound", "auto")) == "auto": set_aud(want_aud())
	if why == "lag" and not up: note("gfx", t)
	if why != "probe": learn()
	_say(why, was + ">" + t)

func end_probe(ok: bool, now: float) -> void:
	var P: Dictionary = probe
	probe = null
	if ok:
		if P.to == home: note("back", P.to)
		learn(); return
	block_for(P.to, now); ok_since = now
	set_tier(P.from, "revert")

## a tier ("res": a step of resolution) that lagged is not tried again for 20 s, 40 s, 80 s ... at most 5 min; holding it
## for a minute forgives that
func block_for(t: String, now: float) -> void:
	var f: int = fails.get(t, 0) + 1
	fails[t] = f
	block[t] = {"until": now + minf(300000.0, 20000.0 * pow(2, f - 1)), "at": now, "load": load_now}
	if f >= 4 and home == t: home = TIERS[maxi(0, idx(t) - 1)]

## ... unless a horde made it lag and most of that horde is gone
func blocked(t: String, now: float) -> bool:
	var b: Variant = block.get(t)
	if b == null or now >= b.until: return false
	return not (b.load >= 40.0 and load_now < b.load * 0.6 and now - b.at > 5000.0)

## what Auto remembers for this GPU is the best tier it HELD (home)
func learn() -> void:
	var t := home if idx(home) > idx(tier) else tier
	Save.settings().perfAuto = {"gpu": gpu, "tier": t, "aud": aud_auto, "lean": lean_auto}
	_dirty = true

func _say(what: String, v: Variant = "") -> void:
	perf_log.append([int(_now), what, str(v)])
	if perf_log.size() > 60: perf_log.pop_front()

var _notes_t := -1e9
func note(kind: String, t: String = "") -> void:
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false): return
	if KsNet.rival and kind in ["lean", "full"]: return   # (a match says nothing of its waves' make-up)
	if _now - _notes_t < 20000: return
	_notes_t = _now
	var txt: String = {"gfx": "Graphics eased to [b]%s[/b] to keep it smooth" % tier_name(t), "back": "Graphics back to [b]%s[/b]" % tier_name(t), "lean": "[b]Lean hordes[/b] from the next wave · fewer, tougher foes, same gold",
		"full": "[b]Full hordes[/b] again from the next wave", "sound": "Sound detail eased to [b]%s[/b] to keep it smooth" % aud_name()}.get(kind, "")
	Nb.do("Hud", "note", [txt, "#9fd8ff"])

## a new battle: fresh measurements; start where this machine runs well
func on_battle() -> void:
	buckets.clear(); _bk = _fresh_bk(_now); probe = null; bottom = false
	grace(3000)
	if lean_auto and (idx(tier) > 1 or cls >= 3 or not is_auto()):
		lean_auto = false; learn()
	lag_run = 0; ok_since = 0
	if is_auto() and idx(home) > idx(tier) and not blocked(home, _now):
		set_tier(home, "home")
	apply_tier()
