extends Node
## How fast real battles run, written down on this computer only (Noah plays, nobody opens test windows): one line of JSON a wave at user://speed_log.jsonl.
## Game adds it. A frame costs a few additions into two tables of counts; the sums are made and the line written when a wave ends.
## Times in ms. work: the main thread's own work a frame (Perf.gauge), which vsync does not hide; gap: from frame to frame, what the player sees (never below the
## screen's period with vsync); rend / card: the render thread and the graphics card, read every tenth frame (a card that idles clocks down and reads high).
## clock: [game seconds a real second over the wave, % of half seconds in which the clock ran under 0.9 of the chosen speed].
## Read it with tools/perf/speed_log.py.
const PATH := "user://speed_log.jsonl"
const MOST := 200000            # bytes: past this the older half goes
const BIN := 0.25               # ms a column
const COLS := 400               # up to 100 ms; the last column holds the rest
const GOAL := 12.5              # 80 frames a second
const BANDS := 7                # foes: 0-99, 100-199 ... 600 and more
const LEAST := 120              # frames: a shorter stretch says nothing

var path := PATH
var line := {}                  # the last line written

var _work := PackedInt32Array(); var _gap := PackedInt32Array()
var _bn := PackedInt32Array(); var _bs := PackedFloat64Array(); var _bo := PackedInt32Array()   # by foes: frames, work in all, frames over GOAL
var _n := 0; var _ws := 0.0; var _gs := 0.0; var _wm := 0.0; var _gm := 0.0
var _rs := 0.0; var _cs := 0.0; var _cm := 0.0; var _any := 0; var _foes := 0; var _foe_m := 0
var _ck := 0.0; var _ckh := 0.0; var _hg := 0.0; var _hk := 0; var _slow := 0; var _sim := 0.0   # game seconds (wave, half second), real ms of the half second, half seconds, slow ones
var _was := 0                   # when the last recorded frame ended (0: the one before was not recorded)
var _wave := 0; var _speed := 1; var _level := ""; var _map := 0; var _net := false   # what the stretch is about, from its first frame: by the time it is written, another battle may be on
var _hn := 0; var _hs := 0.0; var _ht := 0                    # the half second being counted
var _worst := {}; var _worst_ms := 0.0
# the single long frames of a wave, the worst few (one a second at most), each with what had just happened: events of the last half second, models read in mid-battle, shader pipelines made
const JOLT := 30.0              # ms of work; or half as much again between two frames
const JOLTS := 6
const JOLT_GAP := 1.0          # seconds: long frames closer than this are one jolt, its worst frame
const TELL := ["towerBuilt", "towerUpgraded", "towerUpgrade", "enhance", "star", "godForm", "castleUp", "castleShop", "relicEnshrined", "relicDrop", "gearFound", "gearUpgrade", "armsFound", "armsEvolve",
	"captainLevel", "captainPromoted", "captainDown", "captainUp", "possessEnter", "possessExit", "overdrive", "squadCommand", "swarm", "hunters", "titanIncoming", "giantIncoming", "warlordSpawn", "bossSpawn",
	"bossDown", "heartSpawn", "wallBreach", "towerBroken", "perfTier", "waveStart", "treasure", "foeIntro"]
var jolts: Array = []
var _told: Array = []           # [usec, event], the newest last
var _pipes := 0; var _since := 0
var _focus := true

func _init() -> void:
	process_priority = (1 << 30) + 1   # (after Perf.WorkEnd: this frame's work is known)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_work.resize(COLS); _gap.resize(COLS)
	_bn.resize(BANDS); _bs.resize(BANDS); _bo.resize(BANDS)

func _ready() -> void:
	set_process(DisplayServer.get_name() != "headless")
	for ev: String in TELL: Bus.on(ev, func(_a = null, _b = null, _c = null): _tell(ev))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _focus = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: _focus = true
	elif what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE: close()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if not Battle.active or Battle.attract:
		_was = 0
		if _n > 0: close()
		return
	var foes := Enemies.list.size()
	if foes == 0 or not _focus or get_tree().paused or UI.mode != "none": _was = 0; return
	var sim: float = Game.sim_t
	if _was == 0: _was = now; _sim = sim; return   # (the first frame after a menu: its gap is the menu's)
	var gap := (now - _was) / 1000.0
	_was = now
	add(Perf.gauge.work, gap, foes, now, sim - _sim)
	_sim = sim

func _tell(ev: String) -> void:
	if _told.size() and _told[-1][1] == ev: _told.pop_back()
	_told.append([Time.get_ticks_usec(), ev])
	if _told.size() > 12: _told.pop_front()

func _made() -> int:
	var n := 0
	for i in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW]:
		n += RenderingServer.get_rendering_info(i)
	return n

func _jolt(work: float, gap: float, foes: int, now: int) -> void:
	var p := _made(); var real := Time.get_ticks_usec(); var at := (now - _since) / 1e6; var size := maxf(work, gap / 1.5)
	var drop := -1; var least := INF   # the one it replaces: a lesser one of the same second, else the least of all
	for i in jolts.size():
		var s := maxf(jolts[i].work, jolts[i].gap / 1.5)
		if at - jolts[i].at < JOLT_GAP: drop = i; least = s; break
		if jolts.size() >= JOLTS and s < least: drop = i; least = s
	var made := p - _pipes; var read: Array = KsData.late.slice(-6)
	_pipes = p; KsData.late.clear()   # (made and read since the last long frame, kept or not)
	if drop >= 0:
		if size <= least:
			if at - jolts[drop].at < JOLT_GAP: jolts[drop].read.append_array(read); jolts[drop].pipes += made
			return
		if at - jolts[drop].at < JOLT_GAP: read = jolts[drop].read + read; made += jolts[drop].pipes
		jolts.remove_at(drop)
	jolts.append({"at": snappedf(at, 0.1), "gap": snappedf(gap, 0.1), "work": snappedf(work, 0.1), "foes": foes, "shots": Combat.projs.size(), "steps": Game.frame_steps, "pipes": made,
		"after": _told.filter(func(q): return real - q[0] < 500000 + int(gap * 1000.0)).map(func(q): return q[1]), "read": read})

func add(work: float, gap: float, foes: int, now: int, game := 0.0) -> void:
	if Battle.wave != _wave or Game.speed != _speed or Perf.key() != _level or Battle.map_idx != _map or KsNet.shared() != _net:
		if _n > 0: close()
		_wave = Battle.wave; _speed = Game.speed; _level = Perf.key(); _map = Battle.map_idx; _net = KsNet.shared(); _ht = now
	if _n == 0: _since = now; _pipes = _made(); KsData.late.clear()
	_ck += game; _ckh += game; _hg += gap
	_n += 1; _ws += work; _gs += gap; _foes += foes
	_work[mini(int(work / BIN), COLS - 1)] += 1; _gap[mini(int(gap / BIN), COLS - 1)] += 1
	if work > _wm: _wm = work
	if gap > _gm: _gm = gap
	if foes > _foe_m: _foe_m = foes
	if work > JOLT or gap > JOLT * 1.5: _jolt(work, gap, foes, now)
	var g: Perf.Gauge = Perf.gauge
	_rs += g.rend; _cs += g.card
	if g.card > _cm: _cm = g.card
	if work > GOAL or g.rend > GOAL or g.card > GOAL: _any += 1
	var b := mini(foes / 100, BANDS - 1)
	_bn[b] += 1; _bs[b] += work
	if work > GOAL: _bo[b] += 1
	_hn += 1; _hs += work
	if now - _ht < 500000: return
	_hk += 1
	if _ckh < 0.9 * _speed * _hg / 1000.0: _slow += 1
	_ckh = 0.0; _hg = 0.0
	if _hs / _hn > _worst_ms:   # the slowest half second so far: what stood and flew then
		_worst_ms = _hs / _hn
		_worst = {"work": snappedf(_worst_ms, 0.1), "foes": foes, "shots": Combat.projs.size(), "towers": _towers()}
	_hn = 0; _hs = 0.0; _ht = now

func _towers() -> Dictionary:
	var out := {}
	for t in Towers.list:
		var k := str(t.vow) if t.vow else str(t.form)   # (a vow's name says its form too)
		if k != "": out[k] = int(out.get(k, 0)) + 1
	return out

## the time below which this share of the frames fell
static func at(cols: PackedInt32Array, n: int, share: float) -> float:
	var left := ceili(n * share)
	for i in COLS:
		left -= cols[i]
		if left <= 0: return (i + 1) * BIN
	return COLS * BIN

static func over(cols: PackedInt32Array, ms: float) -> int:
	var s := 0
	for i in range(int(ms / BIN), COLS): s += cols[i]
	return s

func close() -> void:
	if _n >= LEAST:
		var pc := func(k: int) -> float: return snappedf(100.0 * k / _n, 0.1)
		var by := {}
		for i in BANDS: if _bn[i] >= 30: by[str(i * 100)] = [_bn[i], snappedf(_bs[i] / _bn[i], 0.1), snappedf(100.0 * _bo[i] / _bn[i], 0.1)]
		var hz := DisplayServer.screen_get_refresh_rate()   # (0: unknown)
		var w := get_window() if is_inside_tree() else null
		line = {"t": Time.get_datetime_string_from_system(), "map": _map, "wave": _wave, "speed": _speed, "net": _net, "frames": _n, "clock": [snappedf(_ck * 1000.0 / maxf(1.0, _gs), 0.01), roundi(100.0 * _slow / maxi(1, _hk))],
			"foes": [roundi(float(_foes) / _n), _foe_m],
			"work": {"avg": snappedf(_ws / _n, 0.1), "mid": at(_work, _n, 0.5), "p95": at(_work, _n, 0.95), "max": snappedf(_wm, 0.1), "over12": pc.call(over(_work, GOAL))},
			"gap": {"avg": snappedf(_gs / _n, 0.1), "mid": at(_gap, _n, 0.5), "p95": at(_gap, _n, 0.95), "max": snappedf(_gm, 0.1), "over17": pc.call(over(_gap, 17.5))},
			"rend": snappedf(_rs / _n, 0.1), "card": [snappedf(_cs / _n, 0.1), snappedf(_cm, 0.1)], "any_over12": pc.call(_any),
			"by_foes": by, "worst": _worst, "jolts": jolts,
			"gfx": _level, "auto": Perf.is_auto(), "scale": snappedf(Perf.res_scale(), 0.01), "window": [w.size.x, w.size.y] if w else [],
			"hz": roundi(maxf(0.0, hz)) if is_finite(hz) else 0, "vsync": int(DisplayServer.window_get_vsync_mode()), "gpu": Perf.gpu, "driver": RenderingServer.get_current_rendering_driver_name()}
		_write(JSON.stringify(line))
	_n = 0; _ws = 0.0; _gs = 0.0; _wm = 0.0; _gm = 0.0; _rs = 0.0; _cs = 0.0; _cm = 0.0; _any = 0; _foes = 0; _foe_m = 0
	_work.fill(0); _gap.fill(0); _bn.fill(0); _bs.fill(0.0); _bo.fill(0)
	_ck = 0.0; _ckh = 0.0; _hg = 0.0; _hk = 0; _slow = 0
	_hn = 0; _hs = 0.0; _worst = {}; _worst_ms = 0.0; jolts = []

func _write(s: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null: return   # (a full or locked disk: no log, no trouble)
	if f.get_length() > MOST:
		f.seek(f.get_length() / 2); f.get_line()   # (to the start of a whole line)
		var keep := f.get_buffer(f.get_length() - f.get_position())
		f.close(); f = FileAccess.open(path, FileAccess.WRITE)
		if f == null: return
		f.store_buffer(keep)
	else: f.seek_end()
	f.store_line(s)
