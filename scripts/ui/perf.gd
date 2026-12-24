extends Node
## Autoload `Perf` (V6.2's Perf + HORDE governor, section 30): auto quality. Five tiers (data/perf_tiers.json,
## data/quality.json = V6.2's R.QUALITY), picked from the GPU class at start, then governed by measured frame times:
## a lag that lasts drops one tier (a hitch never does), 6 s of steady headroom probes one tier up (back to "home", the
## best tier this GPU has held, which is remembered in Save.settings.perfAuto). Settings: quality, perfMode, favor, lean, sound.
## Other systems read the tier's knobs: Perf.q("flora"), q("casters"), q("lights"), q("fx"), q("lodD"), sim_hz(speed),
## horde_lod(), lean_k(), aud. Bus "perfTier"(tier) fires on every change; "hordeLevel"(hl) when the horde governor moves.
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
var cpu_ms := 4.0
var gpu_ms: Variant = null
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
	apply_settings()
	grace(3000)
	get_viewport().size_changed.connect(func(): grace(1500); apply_res())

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

## the tier's renderer side in Godot: MSAA, shadow atlas, 3D resolution scale; the rest is read by each system via q()
func apply_tier() -> void:
	var Q: Dictionary = QUALITY.get(key(), QUALITY.high)
	var vp := get_viewport()
	vp.msaa_3d = msaa_of(key())
	apply_res()
	RenderingServer.directional_shadow_atlas_set_size(int(Q.shadow), true)
	vp.mesh_lod_threshold = 1.0 if idx(key()) >= 3 else 2.0 if idx(key()) == 2 else 4.0
	apply_world()
	Bus.emit("perfTier", key(), Q)

func apply_res() -> void:
	var vp := get_viewport(); var sc := res_scale()
	vp.scaling_3d_scale = sc
	# below full size the 3D view is upscaled with FSR 1 (sharper than bilinear); the HUD is drawn at full size either way
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if sc < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR

## V6.2 R.resize: the 3D view draws at most the tier's pixel budget (High 3.7 MP: a 4K screen draws 3D at ~67%, upscaled), then the
## dynamic scale on Auto / Lite; never under 35%
func res_scale() -> float:
	var ws := Vector2(get_window().size) if is_inside_tree() else Vector2(1920, 1080)
	var px := maxf(1.0, ws.x * ws.y)
	var s := minf(1.0, sqrt(float(q("budget")) / px))
	if is_auto() or key() == "lite": s *= dyn_scale
	return maxf(0.35, s)

## V6.2 Perf.applyWorld: the meadow's size and how much grass / far woods are drawn on this tier
func apply_world() -> void:
	var W := Nb.node("World")
	if W == null or not W.has_method("thin"): return
	var Q: Dictionary = QUALITY.get(key(), QUALITY.high)
	W.set_tier(key())
	W.thin(float(Q.get("flora", 1.0)), float(Q.get("far", 1.0)))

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

func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless": return   # nothing is drawn: frame times say nothing (and tests run sims in one frame)
	tick(delta * 1000.0 / maxf(Engine.time_scale, 0.001))

func tick(raw: float, now_in: float = -1.0) -> void:
	horde_step(raw / 1000.0)
	_now = now_in if now_in >= 0 else float(Time.get_ticks_msec())
	var now := _now
	cpu_ms += (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 - cpu_ms) * 0.1
	# the GPU time, every 30th frame (its smoothing is set for that). With a separate render thread every such read makes the
	# renderer sync with this thread, so it is not read at all there
	_gpu_n += 1
	if _gpu_n >= 30 and RenderingServer.is_on_render_thread():
		_gpu_n = 0
		var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		if g > 0: gpu_ms = g if gpu_ms == null else gpu_ms + (g - gpu_ms) * 0.5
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
	if probe != null:
		if lag: end_probe(false, now)
		elif now - probe.t > 5000: end_probe(true, now)
		return
	if lag:
		on_lag(a2 if severe else avg, now, auto, dyn_on, severe); return
	if V.size() < 12 or not running(): return
	for b in V.slice(-12):
		if b.avg > FV[1] or b.sp > 0.02: return
	if cpu_ms > FV[2] or (gpu_ms != null and gpu_ms > FV[2]): return
	if lean_auto and idx(tier) >= 2 and str(Save.settings().get("lean", "auto")) == "auto" and not Save.settings().get("perfMode"):
		lean_auto = false; learn(); note("full")
	var hi: float = q("dyn")[1]
	if dyn_on and dyn_scale < hi - 0.001:
		dyn_scale = minf(hi, dyn_scale + 0.1); apply_tier(); grace(600); _say("res+", dyn_scale); return
	if not auto:
		grace(4000); return
	var i := idx(tier)
	if i < 0 or i >= TIERS.size() - 1:
		grace(4000); return
	var hi2 := idx(home)
	var up: String = TIERS[hi2 if hi2 > i + 1 and block.get(TIERS[hi2], 0) <= now else i + 1]
	if block.get(up, 0) > now or (up == TIERS[i + 1] and gpu_ms != null and gpu_ms * 1.9 > 15):
		grace(4000); return
	probe = {"from": tier, "to": up, "t": now}
	set_tier(up, "probe")

func on_lag(a: float, now: float, auto: bool, dyn_on: bool, severe: bool) -> void:
	var lo: float = q("dyn")[0] * (0.8 if bottom else 1.0)
	var cpu := cpu_ms > a * 0.7   # resolution won't help a CPU-bound frame
	if dyn_on and not cpu and not severe and dyn_scale > lo + 0.001:
		dyn_scale = maxf(lo, dyn_scale - 0.12); apply_tier(); grace(500); _say("res-", dyn_scale); return
	var i := idx(tier)
	if lag_run < (3 if severe else 4):
		grace(0); return   # a moment's hitch never costs a graphics tier
	if auto and i > 0:
		fail_tier(tier, now); set_tier(TIERS[i - 1], "lag"); lag_run = 0; grace(1500); return
	if dyn_on and dyn_scale > lo + 0.001:
		dyn_scale = maxf(lo, dyn_scale - 0.12); apply_tier(); grace(500); return
	bottom_out()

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
	var was := tier
	tier = t
	if is_auto(): apply_tier()
	if str(Save.settings().get("sound", "auto")) == "auto": set_aud(want_aud())
	if why == "lag" and idx(t) < idx(was): note("gfx", t)
	if why != "probe": learn()
	_say(why, was + ">" + t)
	grace(700)

func end_probe(ok: bool, now: float) -> void:
	var P: Dictionary = probe
	probe = null
	if ok:
		fails[P.to] = 0; learn(); return
	fail_tier(P.to, now)
	set_tier(P.from, "revert")

## a tier that lagged is not tried again for 20 s, 40 s, 80 s ... at most 5 min
func fail_tier(t: String, now: float) -> void:
	var f: int = fails.get(t, 0) + 1
	fails[t] = f
	block[t] = now + minf(300000.0, 20000.0 * pow(2, f - 1))
	if f >= 4 and home == t: home = TIERS[maxi(0, idx(t) - 1)]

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
	var txt: String = {"gfx": "Graphics eased to [b]%s[/b] to keep it smooth" % tier_name(t), "lean": "[b]Lean hordes[/b] from the next wave · fewer, tougher foes, same gold",
		"full": "[b]Full hordes[/b] again from the next wave", "sound": "Sound detail eased to [b]%s[/b] to keep it smooth" % aud_name()}.get(kind, "")
	Nb.do("Hud", "note", [txt, "#9fd8ff"])

## a new battle: fresh measurements; start where this machine runs well
func on_battle() -> void:
	buckets.clear(); _bk = _fresh_bk(_now); probe = null; bottom = false
	grace(3000)
	if lean_auto and (idx(tier) > 1 or cls >= 3 or not is_auto()):
		lean_auto = false; learn()
	lag_run = 0; ok_since = 0
	if is_auto() and idx(home) > idx(tier) and not (block.get(home, 0) > _now):
		set_tier(home, "home")
	apply_tier()
