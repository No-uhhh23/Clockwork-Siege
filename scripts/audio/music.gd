extends Node
## Autoload `Music`: V6.2's adaptive score (section 03, batch 22/23/29: Score + Music + RealmMusic), ported 1:1.
## Every note is a recorded track: Noah's "Gears of the Shogun" (title + the record battle setting) or a realm score
## (assets/music/<realm>_O/_H.ogg, rendered by V6.2's own engine). O = the full mix, H = the same with the drums lifted
## out, played sample-locked in one AudioStreamSynchronized:  out = (1 - d) H + d O.
##   d = 0 strings/koto/bass (calm)   d = 1 the record as mastered   d > 1 drums pushed (bosses; approximated as O x d)
## HORIZONTAL: the director picks a cue (A theme, B full cry, C dark middle, D climax) from the battle's pace; the
## scheduler jumps between cues only on the track's own phrase lines, crossfaded across the bar line.
## STINGERS are slices of the playing track (baked per track to assets/music/stings), landed on the music's beat.
## Everything runs on the real-time audio clock (KsAu.now), so game speed, pause and frame drops never touch it.
## Public API (V6.2 names): title(), battle(), victory(), defeat(), want(map_index), boss(id), set_possess(on),
## set_overdrive(on), surge(), fire(src), sting(name) -> bool, next_beat(t_min, bar, frac), key_note(deg).

const SCORE_KEY := {"root": 41, "scale": [0, 3, 5, 7, 10]}
const SG1 := {"t0": 0.048, "beat": 60.0 / 104.0}
const SG2 := {"t0": 122.345, "beat": 60.0 / 105.0}
const SCORE_AHEAD := 2.6
const SCORE_HOLD := 12.0
const SCORE_SEMI := 1.0594630943592953
const MUS_W := {"XS": 0.2, "S": 0.3, "M": 0.6, "L": 1.2, "XL": 2.0, "XXL": 3.0, "BOSS": 6.0}
const RMS_REF := {"A": -14.4, "B": -12.6, "C": -17.5, "D": -13.2}

## Settings (Save/UI write these; V6.2 SAVE.settings names). battle_music: "realm" or "record".
var settings := {"master": 0.85, "music": 0.55, "battleMusic": "realm"}
## What the director hears from the battle. The Battle/Enemies ports keep it current (see HANDOFF "Audio"):
##   active, attract, state ("prep"|"wave"|"between"|"victory"|"defeat"), kills, threat (sum of MUS_W of foes inside the
##   banner line), wall (foes at the wall), warlord (bool), castle_hit (bool), gate_low (bool), between_t (s to next wave),
##   next_big (next wave has a boss/warlord), sword_start, pause_open, boss_frac (null or 0..1 of the boss's health left)
var feed := {"active": false, "attract": false, "state": "", "kills": 0, "threat": 0.0, "wall": 0, "warlord": false,
	"castle_hit": false, "gate_low": false, "between_t": 0.0, "next_big": false, "sword_start": false, "pause_open": false, "boss_frac": null}

var mode := ""            # "", title, battle, victory, defeat, off
var style: Dictionary = SCORE_KEY
var intensity := 0.2
var possess := false
var over := false
var boss_on := false
var boss_phase := 0
var cue := "A"
var cue_t := -99.0
var d_hold_t := 0.0
var surge_t := 0.0
var kill_ema := 0.0
var last_kills := 0
var shot_ema := 0.0
var shot_n := 0
var n_firing := 0
var firing := {}

# ---- the Score (V6.2 Score) ----
var REC: Dictionary = {}
var T: Dictionary = {}                 # the track the director wants
var tracks := {}                       # realm id -> track (loaded)
var wanted_id := ""
var loading := {}                      # res path -> true while a threaded load runs
var voices: Array = []
var cur = null                         # the voice the scheduler follows
var jump_at := 0.0
var want := "A"
var want_rate := 1.0
var cursor := {}
var urgent_t := 0
var restart_at := 0.0
var frame_dt := 0.016
var d := 1.0
var lvl := 0.6
var lp := 22000.0
var _mix := {"d": 1.0, "lvl": 0.6, "lp": 22000.0, "tc": 0.6}
var _lp_ramp = null
var _duck := {"depth": 1.0, "end": 0.0, "cur": 1.0}
var _last_sting := {}
var _pending: Array = []               # stinger / koto starts booked on the audio clock
var _st_pool: Array = []
var _stings := {}
var _koto := {}
var _title_t := 0.0

class Voice:
	var p: AudioStreamPlayer
	var sync: AudioStreamSynchronized
	var T: Dictionary
	var off0 := 0.0
	var t0 := 0.0
	var rate := 1.0
	var in_a := 0.0
	var in_b := 0.0
	var out_a := INF
	var out_b := INF
	var start_at := 0.0
	var started := false
	var dead := false
	var end_at := 0.0
	var pitch_ramp = null
	func pos(t: float) -> float:
		return off0 + (t - t0) * rate
	func time_at(off: float) -> float:
		return t0 + (off - off0) / rate
	func env(t: float) -> float:
		var a := 1.0
		if t < in_a: a = 0.0
		elif t < in_b: a = (t - in_a) / maxf(0.0001, in_b - in_a)
		if t >= out_b: return 0.0
		if t > out_a: a *= 1.0 - (t - out_a) / maxf(0.0001, out_b - out_a)
		return a

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KsAu.setup_buses()
	var lines: Array = []
	for k in range(2, 53): lines.append([_sbar(SG1, k), k % 2 == 0])
	for k in range(0, 23): lines.append([_sbar(SG2, k), k % 2 == 0])
	var o := KsAu.stream("res://assets/music/gears_of_the_shogun_O.mp3")
	var h := KsAu.stream("res://assets/music/gears_of_the_shogun_H.mp3")
	REC = {"id": "record", "O": o, "H": h, "dur": o.get_length() if o else 0.0, "cues": _table("score_cues"), "lines": lines,
		"grids": [{"from": 0.0, "t0": SG1.t0, "beat": SG1.beat}, {"from": 121.6, "t0": SG2.t0, "beat": SG2.beat}],
		"sting": _table("sting"), "key": SCORE_KEY, "victoryAt": 161.06, "lvK": {}}
	T = REC
	var f := FileAccess.get_file_as_string("res://assets/music/stings/stings.json")
	_stings = JSON.parse_string(f) if f != "" else {}
	var sf := FileAccess.get_file_as_string("res://assets/sfx/sfx.json")
	var man: Variant = JSON.parse_string(sf) if sf != "" else {}
	if man is Dictionary:
		for k in man:
			if String(k).begins_with("koto:"):
				_koto[int(String(k).substr(5))] = float(man[k].g[0])
	var bus := get_node_or_null("/root/Bus")
	if bus:   # V6.2's Game called these; the Battle port announces them on the Bus
		bus.on("battleStart", func(b = null, _x = null, _y = null):
			if b != null and "attract" in b and b.attract: return
			if b != null and "map_idx" in b: want_map(b.map_idx)
			battle())
		bus.on("victory", func(_a = null, _b = null, _c = null): victory())
		bus.on("defeat", func(_a = null, _b = null, _c = null): defeat())
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = &"Stingers"
		add_child(p)
		_st_pool.append(p)
	apply_volumes()
	var play: Variant = _table("play")
	if play is Dictionary: _edge = float(play.get("edge", 86.0))

func _table(n: String) -> Variant:
	var kd := get_node_or_null("/root/KsData")
	if kd: return kd.table(n)
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))

static func _sbar(g: Dictionary, k: int) -> float:
	return g.t0 + k * g.beat * 4.0

func apply_volumes() -> void:
	KsAu.set_bus_lin("Master", settings.master)
	KsAu.set_bus_lin("Stingers", settings.music * 1.6)

# =====================================================================================================================
# tracks
# =====================================================================================================================
func _realm_id(i: int) -> String:
	var maps: Variant = _table("maps")
	if maps is Array and i >= 0 and i < maps.size(): return String(maps[i].get("id", ""))
	return ""

## The realm score for map i is wanted (the campaign's next card, or the battle being played): load it in the background.
func want_map(i: int) -> void:
	var id := _realm_id(i)
	if id == "" or not FileAccess.file_exists("res://assets/music/%s.json" % id): return
	wanted_id = id
	if settings.battleMusic == "record" or tracks.has(id): return
	for s in ["O", "H"]:
		var path := "res://assets/music/%s_%s.ogg" % [id, s]
		if not loading.has(path) and ResourceLoader.load_threaded_request(path) == OK:
			loading[path] = id

func _poll_loads() -> void:
	for path in loading.keys():
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		var id: String = loading[path]
		loading.erase(path)
		if st != ResourceLoader.THREAD_LOAD_LOADED: continue
		var res := ResourceLoader.load_threaded_get(path)
		var t: Dictionary = tracks.get(id, {"id": id, "_part": {}})
		t._part[path.get_file().get_basename().right(1)] = res
		tracks[id] = t
		if t._part.has("O") and t._part.has("H"): _adopt(id)

func _adopt(id: String) -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/music/%s.json" % id)).meta
	var t: Dictionary = tracks[id]
	var lvk := {}
	for k in RMS_REF:
		lvk[k] = clampf(pow(10.0, 0.6 * (RMS_REF[k] - float(meta.rms.get(k, RMS_REF[k]))) / 20.0), 0.6, 1.9) if meta.has("rms") else 1.0
	t.merge({"O": t._part.O, "H": t._part.H, "dur": t._part.O.get_length(), "cues": meta.cues, "lines": meta.lines, "grids": meta.grids,
		"sting": meta.sting, "key": meta.key, "victoryAt": meta.victoryAt, "lvK": lvk}, true)
	t.erase("_part")
	# keep only the wanted track and whatever still plays
	var live := {T.get("id", ""): true}
	for v in voices: live[v.T.id] = true
	for k in tracks.keys():
		if k != wanted_id and k != id and not live.has(k) and tracks[k].has("O"): tracks.erase(k)
	_track_ready(t)

func realm_track() -> Variant:
	if settings.battleMusic == "record": return null
	var t: Variant = tracks.get(wanted_id)
	return t if t is Dictionary and t.has("O") else null

func _use_track(t: Variant) -> void:
	T = t if t is Dictionary else REC
	style = T.get("key", SCORE_KEY)

func _track_ready(t: Dictionary) -> void:
	if mode != "battle" or not feed.active or feed.attract or T == t or wanted_id != t.id or settings.battleMusic == "record": return
	_use_track(t)
	urgent_t = 1

## The Settings switch (realm scores / Gears of the Shogun) takes effect at once.
func apply_mode() -> void:
	if mode != "battle": return
	var t: Variant = realm_track()
	if T != (t if t != null else REC):
		_use_track(t)
		urgent_t = 1

# =====================================================================================================================
# voices (V6.2 Score.voice / end / pos)
# =====================================================================================================================
func _voice(off: float, when: float, fade_in: float, rate: float = 1.0, tr: Dictionary = {}) -> Voice:
	if tr.is_empty(): tr = T
	var v := Voice.new()
	v.T = tr; v.off0 = off; v.t0 = when; v.rate = rate
	v.in_a = when - fade_in
	v.in_b = when + (fade_in if fade_in > 0.02 else 0.0)
	v.start_at = when - fade_in
	v.sync = AudioStreamSynchronized.new()
	var has_h: bool = tr.get("H") != null
	v.sync.stream_count = 2 if has_h else 1
	v.sync.set_sync_stream(0, tr.O)
	if has_h: v.sync.set_sync_stream(1, tr.H)
	v.p = AudioStreamPlayer.new()
	v.p.bus = &"Score"
	v.p.stream = v.sync
	v.p.pitch_scale = rate
	v.p.volume_db = -80.0
	add_child(v.p)
	_apply_d(v)
	voices.append(v)
	_tick_voice(v, KsAu.now())
	return v

func _end(v: Voice, at: float, fade: float) -> void:
	if v == null or v.dead: return
	var t := maxf(KsAu.now(), at)
	if t < v.out_a:
		v.out_a = t
		v.out_b = t + fade
	v.end_at = t + fade + 0.1

func stop_all(fade: float = 0.4) -> void:
	var t := KsAu.now()
	for v in voices: _end(v, t, fade)
	cur = null
	jump_at = 0.0

func _apply_d(v: Voice) -> void:
	if v.sync.stream_count == 2:
		v.sync.set_sync_stream_volume(0, KsAu.db(d))
		v.sync.set_sync_stream_volume(1, KsAu.db(maxf(0.0, 1.0 - d)))
	else:
		v.sync.set_sync_stream_volume(0, 0.0)

func _tick_voice(v: Voice, now: float) -> void:
	if v.dead: return
	if v.pitch_ramp != null:
		var r: Dictionary = v.pitch_ramp
		var k := clampf((now - r.a) / (r.b - r.a), 0.0, 1.0)
		v.p.pitch_scale = maxf(0.01, r.from * pow(r.to / r.from, k))
	if not v.started:
		if now >= v.start_at - frame_dt * 0.5:
			var from := maxf(0.0, v.pos(now))
			if from >= v.T.dur - 0.05:
				v.dead = true
			else:
				v.started = true
				v.p.play(from)
	elif not v.p.playing or v.pos(now) > v.T.dur:
		v.dead = true
	v.p.volume_db = KsAu.db(v.env(now))
	if v.end_at > 0.0 and now > v.end_at:
		v.dead = true
	if v.dead and v.p.playing: v.p.stop()

# =====================================================================================================================
# quantize + scheduler (V6.2 Score.nextBeat / schedule / jump)
# =====================================================================================================================
func _grid_of(tr: Dictionary, off: float) -> Dictionary:
	var G: Array = tr.grids
	var g: Dictionary = G[0]
	for i in range(1, G.size()):
		if off >= G[i].from: g = G[i]
	return g

## The audio time of the music's next beat (bar, or fraction of a beat) after t_min.
func next_beat(t_min: float, bar: bool = false, frac: float = 1.0) -> float:
	var v: Voice = cur
	if v == null or v.dead or mode == "off": return t_min
	var off := v.pos(t_min)
	if off < 0.0: return t_min
	var g := _grid_of(v.T, off)
	var step: float = g.beat * (4.0 if bar else frac)
	var k := ceilf((off - g.t0) / step - 1e-6)
	return v.time_at(g.t0 + k * step)

func _cue_of(off: float, tr: Dictionary) -> String:
	for k in tr.cues:
		var q: Dictionary = tr.cues[k]
		if off >= q.a - 0.01 and off < q.b: return k
	return ""

func _calm_x() -> bool: return d < 0.45
func _xfade() -> float: return 0.55 if _calm_x() else 0.3

func _entry(w: String) -> float:
	var c: Dictionary = T.cues.get(w, T.cues.A)
	if w == "D": return c.a
	var cs: Dictionary = cursor.get(T.id, {})
	var at: Variant = cs.get(w)
	return at if at != null and at >= c.a and at < c.b - 0.1 else c.a

func _schedule(urgent: bool = false) -> void:
	var now := KsAu.now()
	for i in range(voices.size() - 1, -1, -1):
		var v: Voice = voices[i]
		if v.dead or (v.end_at > 0.0 and v.end_at < now):
			v.p.queue_free()
			voices.remove_at(i)
	if mode in ["off", "victory", "defeat", ""]: return
	var v: Voice = cur
	if mode == "title":   # the whole record, start to finish, then again after a breath
		if v == null or v.dead or v.pos(now) > v.T.dur - 0.02:
			if restart_at == 0.0: restart_at = now + (2.2 if v != null else 0.05)
			if now >= restart_at - 0.05:
				restart_at = 0.0
				cur = _voice(0.0, now + 0.05, 0.005, 1.0, REC)
		return
	if v == null or v.dead:
		cur = _voice(_entry(want), now + 0.06, 0.01, want_rate)
		return
	if jump_at > now - 0.02: return
	var VT: Dictionary = v.T
	var sw: bool = VT.id != T.id
	var off := v.pos(now)
	var cur_cue := _cue_of(off, VT)
	if cur_cue != "":   # the music never runs off the end of a cue (its end is booked SCORE_AHEAD early)
		var E: float = VT.cues[cur_cue].b
		var TE := v.time_at(E)
		var lead_e := TE - now
		var flows := not sw and _cue_of(E + 0.05, VT) == want and absf(_entry(want) - E) < 0.05 and v.rate == want_rate
		if not flows and lead_e < SCORE_AHEAD and lead_e >= _xfade() + 0.06:
			_jump(v, E, TE, want)
			return
	for line in VT.lines:
		var L: float = line[0]
		if L <= off + 0.02: continue
		var TT := v.time_at(L)
		var lead := TT - now
		var c: Dictionary = T.cues[want]
		var inside: bool = not sw and L >= c.a - 0.01 and L < c.b - 0.01 and v.rate == want_rate
		var need := _xfade() + 0.08
		if lead < need: continue
		if not line[1] and not urgent and not urgent_t: return
		if lead > need + 0.45 + minf(1.5, frame_dt * 1.3) and not (urgent_t and lead < 3.0): return
		if inside:
			urgent_t = 0
			return
		_jump(v, L, TT, want)
		return

func _jump(v: Voice, L: float, TT: float, w: String) -> void:
	var VT: Dictionary = v.T
	var cue_now := _cue_of(L - 0.05, VT)
	if not cursor.has(VT.id): cursor[VT.id] = {}
	var cs: Dictionary = cursor[VT.id]
	if cue_now != "" and (cue_now != w or VT.id != T.id) and L < VT.cues[cue_now].b - 0.05: cs[cue_now] = L
	if cue_now == w and VT.id == T.id and absf(L - VT.cues[w].b) < 0.02: cs[w] = VT.cues[w].a
	var entry := _entry(w)
	var nv: Voice
	if w == "D" and absf(entry - T.cues.D.a) < 0.01:
		# into the climax: its great strike lands on the bar line while the outgoing music rings on under it
		nv = _voice(entry, TT, 0.02, want_rate)
		_end(v, TT + 0.02, 0.7)
	else:
		var x := _xfade()   # a crossfade centred on the bar line: no cut, no gap
		nv = _voice(entry, TT, x, want_rate)
		_end(v, TT - x, x * 2.0)
	cur = nv
	jump_at = TT
	urgent_t = 0

func lv_k(c: String) -> float:
	return float(T.get("lvK", {}).get(c, 1.0))

func set_mix(dd: float, l: float, f: float, tc: float = 0.6) -> void:
	var has_h: bool = T.get("H") != null
	_mix = {"d": dd if has_h else 1.0, "lvl": l if has_h else l * (0.85 if dd < 1.0 else 1.0),
		"lp": f if has_h else minf(f, 2600.0 if dd < 0.5 else f), "tc": tc}

# =====================================================================================================================
# stingers (V6.2 STING_SEQ + Score.sting / arp / duck)
# =====================================================================================================================
func _st_track() -> Dictionary:
	if cur != null and not cur.dead: return cur.T
	return T if not T.is_empty() else REC

func _book(at: float, s: AudioStream, gain: float, pitch: float, bus: StringName = &"Stingers") -> void:
	if s == null: return
	_pending.append({"at": at, "s": s, "g": gain, "pitch": pitch, "bus": bus})

func _slice(track_id: String, name: String, at: float, gain: float = 1.0, rate: float = 1.0) -> bool:
	var e: Variant = _stings.get(track_id, {}).get(name)
	if e == null: return false
	_book(at, KsAu.take("res://assets/music/stings/%s_%s.ogg" % [track_id, name]), float(e.g) * gain, rate)
	return true

## A game sound that is a stinger in V6.2 (STING_SEQ): play it on the beat. False = not a stinger / no music yet.
func sting(name: String) -> bool:
	var seq: Variant = _table("sting_seq")
	var Q: Variant = seq.get(name) if seq is Dictionary else null
	if Q == null or REC.is_empty() or REC.O == null: return false
	var now := KsAu.now() + 0.01
	if now - float(_last_sting.get(name, -9.0)) < float(Q.get("gap", 0.12)): return true
	_last_sting[name] = now
	var at := now
	if Q.q in ["beat", "eighth"] and cur != null and not cur.dead and mode != "off":
		at = next_beat(at, false, 0.5 if Q.q == "eighth" else 1.0)
	var tr := _st_track()
	var rate: float = cur.rate if cur != null and not cur.dead and mode == "battle" else 1.0
	_slice(tr.id, name, at, 1.0, rate)
	for part in Q.parts:
		if part[0] == "~arp": _arp(at, float(part[1]), float(part[2]), part[3] if part.size() > 3 else {})
	if Q.has("duck"): duck(at, float(Q.duck[0]), float(Q.duck[1]))
	return true

## A note of the playing track's key (V6.2 keyNote): chimes and plucks always agree with the music.
func key_note(deg: float, oct: int = 0) -> int:
	var sc: Array = style.scale
	var n := sc.size()
	var dg := int(round(deg))
	return int(style.root) + 24 + int(floor(float(dg) / n)) * 12 + int(sc[posmod(dg, n)]) + oct * 12

## A koto note (the engine's own string) on the stinger bus at audio time `at`.
func koto(at: float, midi: int, gain: float, bus: StringName = &"Stingers") -> void:
	var m := clampi(midi, 30, 100)
	_book(at, KsAu.take("res://assets/sfx/koto/%d.ogg" % m), float(_koto.get(m, 1.0)) * gain, pow(2.0, (midi - m) / 12.0), bus)

func _arp(at: float, beats: float, gain: float, o: Dictionary) -> void:
	var v: Voice = cur if cur != null and not cur.dead else null
	var rate := v.rate if v else 1.0
	var beat: float = (_grid_of(v.T, v.pos(at)).beat if v else 60.0 / 104.0) / rate
	var st: float = float(o.get("step", 0.5)) * beat
	var semi := 1 if rate > 1.01 else 0
	var dg: Array = o.get("deg", [0, 2, 4])
	for i in dg.size():
		koto(at + beats * beat + i * st, key_note(dg[i]) + semi, gain * (1.15 if i == dg.size() - 1 else 1.0))

func duck(at: float, sec: float, depth: float) -> void:
	var t := maxf(KsAu.now(), at)
	if _duck.end > t and _duck.depth <= depth: _duck.end = maxf(_duck.end, t + sec)
	else:
		_duck.depth = depth
		_duck.end = t + sec
	_duck.at = t

# =====================================================================================================================
# the Music director (V6.2 Music)
# =====================================================================================================================
func fire(src: Variant) -> void:
	firing[src] = KsAu.now()
	shot_n += 1

func title() -> void:
	var was: bool = mode == "title" and cur != null and not cur.dead
	mode = "title"; possess = false; over = false; boss_on = false
	want_rate = 1.0
	if REC.O == null: return
	T = REC; style = SCORE_KEY
	set_mix(1.0, 0.6, 22000.0, 0.4)
	if was: return
	stop_all(1.2)
	restart_at = KsAu.now() + 1.0

func battle() -> void:
	mode = "battle"; possess = false; over = false; boss_on = false; boss_phase = 0; intensity = 0.3; cue = "A"
	want = "A"; want_rate = 1.0; cursor = {}
	if REC.O == null: return
	_use_track(realm_track())
	# the opening: the track's own swell, landing its first great strike as the fight begins
	stop_all(0.6); restart_at = 0.0
	set_mix(1.0, 0.62 * lv_k("A"), 22000.0, 0.2)
	cur = _voice(0.0, KsAu.now() + 0.08, 0.005, 1.0)

func boss(_id: Variant = null) -> void:
	boss_on = true
	urgent_t = 1

func set_possess(on: bool) -> void: possess = on
func set_overdrive(on: bool) -> void:
	over = on
	if on: urgent_t = 1
func surge() -> void:
	surge_t = KsAu.now() + 16.0
	urgent_t = 1

## VICTORY: the battle music lets go on the beat, then the track's own ending rings out; the title music follows.
func victory() -> void:
	possess = false; over = false; mode = "victory"
	if REC.O == null: return
	var at := next_beat(KsAu.now() + 0.12)
	var tr: Dictionary = T if not T.is_empty() else REC
	want_rate = 1.0
	for v in voices: _end(v, at, 0.35)
	set_mix(1.0, 0.66 * lv_k("D"), 22000.0, 0.3)
	cur = _voice(float(tr.victoryAt), at, 0.01, 1.0, tr)
	_slice(tr.id, "_victory", at)
	_after(21.0, "victory")

## DEFEAT: the clockwork runs down: the music slows and sinks, then the climax's last chord rings out low and slow.
func defeat() -> void:
	if mode == "defeat": return   # the breach cinematic winds the music down first, then Bus defeat follows
	possess = false; over = false; mode = "defeat"
	if REC.O == null: return
	var t := KsAu.now() + 0.02
	for v in voices:
		v.pitch_ramp = {"from": v.p.pitch_scale, "to": 0.16, "a": t, "b": t + 3.4}
		_end(v, t + 1.6, 2.0)
	_lp_ramp = {"from": minf(lp, 22000.0), "to": 240.0, "a": t, "b": t + 3.2}
	lp = 240.0
	_slice(_st_track().id, "_defeat", t)
	_after(10.0, "defeat")

func _after(sec: float, m: String) -> void:
	_title_t = KsAu.now() + sec
	set_meta("title_from", m)

func _heat(dt: float) -> void:
	var w := 0.2
	var now := KsAu.now()
	if feed.active and not feed.attract:
		var k: int = feed.kills
		var dk := maxi(0, k - last_kills)
		last_kills = k
		kill_ema = kill_ema * exp(-dt / 3.0) + dk
		var nf := 0
		for src in firing.keys():
			if now - firing[src] > 1.2 or (src is Object and not is_instance_valid(src)): firing.erase(src)
			else: nf += 1
		n_firing = nf
		shot_ema = shot_ema * exp(-dt / 1.5) + shot_n
		shot_n = 0
		if feed.state == "wave":
			w = 0.14 + minf(0.22, feed.threat / 30.0) + minf(0.3, feed.wall * 0.07) + minf(0.34, nf * 0.045) + minf(0.1, shot_ema * 0.0025) \
				+ (0.1 if feed.castle_hit else 0.0) + minf(0.12, kill_ema * 0.01) + (0.15 if feed.gate_low else 0.0)
			if feed.warlord: w = maxf(w, 0.66)
		else:
			w = 0.05
		w = clampf(w, 0.0, 1.0)
	if possess: w = maxf(w, 0.62)
	if surge_t > now: w = maxf(w, 0.9)
	if boss_on: w = maxf(w, 0.86 + 0.07 * boss_phase)
	if over: w = 1.0
	var lam := 1.1 if w > intensity else 0.32   # V6.2 damp(a, b, lambda, dt)
	intensity = lerpf(intensity, w, 1.0 - exp(-lam * dt))

func _direct() -> void:
	var I := intensity
	var st: String = feed.state
	var c := cue
	var dd := 1.0
	var l := 0.6
	var f := 22000.0
	var rate := 1.0
	var now := KsAu.now()
	var calm: bool = st == "between" or (st == "prep" and not feed.sword_start)
	if calm:
		c = "C"
		var left: float = feed.between_t
		dd = 0.3 if feed.next_big else 0.0
		if left < 12.0: dd = maxf(dd, 0.95 * (1.0 - left / 12.0))   # the war drums come back as the next wave nears
		l = 0.62 + 0.08 * dd
		f = 2600.0 + 19000.0 * dd * dd
	elif st == "victory" or st == "defeat":
		return
	else:
		var siege: bool = boss_on or over or surge_t > now
		if siege or I >= 0.84:
			c = "D"; d_hold_t = now + 14.0
		elif c == "D" and (I > 0.6 or d_hold_t > now): c = "D"
		elif I >= 0.5 or (c == "B" and I > 0.36) or (c == "D" and I > 0.36): c = "B"
		else: c = "A"
		if st == "prep": c = "A"
		dd = clampf(0.6 + I * 1.1, 0.6, 1.0) if c == "A" and st != "prep" else 1.0
		l = 0.6 if c == "A" else 0.62 if c == "B" else 0.66
		if boss_on:
			dd = 1.12 + 0.12 * boss_phase; l = 0.68 + 0.02 * boss_phase
			if boss_phase >= 2: rate = SCORE_SEMI
		elif over: dd = 1.15
		if possess: l += 0.02
	l *= lv_k(c)
	if get_tree().paused:   # menus over a battle: pause muffles the music, picture cards soften it
		if feed.pause_open: f = minf(f, 800.0); l *= 0.6
		else: f = minf(f, 3600.0); l *= 0.85
	if c != cue:   # a fight cue holds SCORE_HOLD seconds before the score moves on (sieges, bosses, calm move at once)
		var forced: bool = calm or cue == "C" or (c == "D" and (boss_on or over or surge_t > now))
		if not forced and now - cue_t < SCORE_HOLD: c = cue
		else:
			cue = c; cue_t = now
	want = c; want_rate = rate
	set_mix(dd, l, f, 1.2 if calm else 0.5)

## While the Battle / Enemies ports run, read the director's inputs straight from them (V6.2 Music.heat's sources).
## Set feed_auto = false to drive `feed` by hand (tests, cinematics).
var feed_auto := true
var _edge := 86.0
var _feed_n := -1

func _auto_feed() -> void:
	var B := get_node_or_null("/root/Battle")
	if not feed_auto or B == null or not ("state" in B): return
	feed.active = B.active
	feed.attract = B.attract
	feed.state = B.state
	feed.kills = int(B.stats.get("kills", 0)) if B.stats is Dictionary else 0
	feed.gate_low = B.gate < B.gate_max * 0.35
	feed.between_t = B.between_t / maxf(0.05, Engine.time_scale)
	var nw: Dictionary = B.next_wave if B.next_wave is Dictionary else {}
	feed.next_big = nw.get("boss") != null or nw.get("warlord") != null
	feed.sword_start = B.sword_start
	feed.prep_started = B.prep_started
	_feed_n = (_feed_n + 1) % 3
	if _feed_n != 0 and B.active: return   # the horde's weight moves slowly (heat eases over seconds): every third frame is plenty
	var E := get_node_or_null("/root/Enemies")
	if E == null or not ("list" in E): return
	var threat := 0.0
	var wall := 0
	var warlord := false
	var bf: Variant = null
	var e2 := _edge * _edge
	for e in E.list:
		if not e.alive: continue
		if e.at_wall: wall += 1
		if e.warlord: warlord = true
		if e.x * e.x + e.z * e.z < e2: threat += float(MUS_W.get(e.size, 0.5))
		if e.boss and bf == null: bf = (e.hp + e.plates) / maxf(1.0, e.max_hp + e.plate_max)
	feed.threat = threat
	feed.wall = wall
	feed.warlord = warlord
	feed.boss_frac = bf

func _process(_delta: float) -> void:
	var now := KsAu.now()
	_auto_feed()
	var dt := clampf(now - get_meta("last_t", now - 0.016), 0.001, 0.25)
	set_meta("last_t", now)
	frame_dt = dt
	_poll_loads()
	if mode == "battle":
		_heat(dt)
		var bf: Variant = feed.boss_frac
		var was := boss_on
		var ph0 := boss_phase
		boss_on = bf != null
		boss_phase = (2 if bf < 0.25 else 1 if bf < 0.5 else 0) if bf != null else 0
		if boss_on and (not was or boss_phase != ph0): urgent_t = 1
		_direct()
	elif mode == "title":
		var p := get_tree().paused and bool(feed.pause_open)
		set_mix(1.0, 0.4 if p else 0.6, 900.0 if p else 22000.0, 0.5)
	if _title_t > 0.0 and now >= _title_t:
		_title_t = 0.0
		if mode == get_meta("title_from", ""): title()
	_schedule()
	_mix_step(now, dt)
	for v in voices: _tick_voice(v, now)
	_run_pending(now)

func _mix_step(now: float, dt: float) -> void:
	var tc: float = _mix.tc
	var nd := KsAu.approach(d, _mix.d, tc, dt)
	if absf(nd - d) > 0.0005:
		d = nd
		for v in voices: _apply_d(v)
	lvl = KsAu.approach(lvl, _mix.lvl, tc, dt)
	if _lp_ramp != null:
		var r: Dictionary = _lp_ramp
		var k := clampf((now - r.a) / (r.b - r.a), 0.0, 1.0)
		lp = r.from * pow(r.to / r.from, k)
		if k >= 1.0 and mode != "defeat": _lp_ramp = null
	else:
		lp = KsAu.approach(lp, minf(_mix.lp, 20500.0), tc * 0.6, dt)
	var bi := AudioServer.get_bus_index("Score")
	if bi >= 0:
		(AudioServer.get_bus_effect(bi, 0) as AudioEffectLowPassFilter).cutoff_hz = clampf(lp, 20.0, 20500.0)
		var want_d: float = _duck.depth if now >= float(_duck.get("at", 0.0)) and now < _duck.end else 1.0
		_duck.cur = KsAu.approach(_duck.cur, want_d, 0.05 if want_d < _duck.cur else 0.5, dt)
		var sfx := get_node_or_null("/root/Sfx")
		var sd: float = sfx.duck_cur if sfx else 1.0
		AudioServer.set_bus_volume_db(bi, KsAu.db(lvl * _duck.cur * sd * settings.music * 1.6))

func _run_pending(now: float) -> void:
	var i := 0
	while i < _pending.size():
		var e: Dictionary = _pending[i]
		if now < e.at - frame_dt * 0.5:
			i += 1
			continue
		_pending.remove_at(i)
		var late: float = maxf(0.0, now - e.at) * e.pitch
		if late >= e.s.get_length(): continue
		var p: AudioStreamPlayer = null
		for q in _st_pool:
			if not q.playing: p = q; break
		if p == null: p = _st_pool[0]
		p.stream = e.s
		p.bus = e.bus
		p.pitch_scale = e.pitch
		p.volume_db = KsAu.db(e.g)
		p.play(late)

## Debug / tests: what is playing.
func state() -> Dictionary:
	var v: Voice = cur
	return {"mode": mode, "track": T.get("id", ""), "want": want, "cue": cue, "playing": _cue_of(v.pos(KsAu.now()), v.T) if v and not v.dead else "",
		"voices": voices.size(), "d": d, "lvl": lvl, "lp": lp, "intensity": intensity}
