class_name KsAu
## The audio graph of V6.2 (auGraph), as Godot buses, plus the small helpers Music and Sfx share.
##   Score  (music voices; low-pass, level x score duck x SFX duck) --+
##   Stingers (slices of the playing track, koto figures) ------------+--> MusicMix (its own limiter) --> Master
##   Sfx_p<pan>_a<air>  (one per pan step x distance low-pass) --> Sfx --+
##   Far_p<pan>_a<air> (the battle from afar: KsField) --> Far --> FarMix (its own compressor) --> Master
##   Amb (region life) ---------------------------------------------------+--> SfxMix (bus compressor + limiter) --> Master
## Master carries the master volume and V6.2's final soft clip (a hard limiter here). The music never shares a compressor
## with the SFX (batch 23: "THE MUSIC NEVER CUTS OUT"), so a wall of explosions can't squash it.
## The hall reverb is baked into every sound file (tools/extract/bake_audio.js), so there is no reverb bus to choke.

const PANS := [-0.85, -0.55, -0.25, 0.0, 0.25, 0.55, 0.85]
const AIR := [20500.0, 5200.0, 2200.0, 950.0]   # V6.2's air: 14000 * (AUD_AIR / d)^1.7 Hz, clamped 650..14000, in four steps

const FAR_PANS := [-0.75, -0.4, 0.0, 0.4, 0.75]   # the Far buses: fewer steps, and the highs go more slowly than V6.2's (a TV plays little under 200 Hz)
const FAR_AIR := [20500.0, 4200.0, 2200.0]
const FAR_AIR_AT := [28.0, 85.0]

## V6.2's audio clock: real seconds, untouched by game speed, pause or frame drops.
## Under Movie Maker (--write-movie) the audio is mixed frame by frame, so the clock follows the frames instead.
## Sims that run faster than life (tests/music_heat.gd) set `sim_now` and drive it themselves.
static var sim_now := -1.0
static var _movie_dt := 0.0
static func now() -> float:
	if sim_now >= 0.0: return sim_now
	if Engine.get_write_movie_path() != "":
		if _movie_dt <= 0.0 and Engine.get_process_frames() > 1:   # --fixed-fps wins over the project setting: ask a real frame
			_movie_dt = (Engine.get_main_loop() as SceneTree).root.get_process_delta_time() / maxf(0.01, Engine.time_scale)
		return Engine.get_process_frames() * (_movie_dt if _movie_dt > 0.0 else 1.0 / float(ProjectSettings.get_setting("editor/movie_writer/fps", 60)))
	return Time.get_ticks_usec() / 1000000.0

## Web Audio's setTargetAtTime as a per-frame step: move v toward target with time constant tc.
static func approach(v: float, target: float, tc: float, dt: float) -> float:
	if tc <= 0.0:
		return target
	return target + (v - target) * exp(-dt / tc)

static func db(lin: float) -> float:
	return -80.0 if lin <= 0.0001 else linear_to_db(lin)

static func bus_name(pan_i: int, air_i: int) -> String:
	return "Sfx_p%d_a%d" % [pan_i, air_i]

## Make the buses once (idempotent). Called by whichever audio autoload starts first.
static func setup_buses() -> void:
	if AudioServer.get_bus_index("SfxMix") >= 0:
		return
	var master := 0
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.3
	AudioServer.add_bus_effect(master, lim)
	# the music's own path (G.mlim: threshold -3.5 dB, ratio 12, attack 3 ms, release 250 ms)
	_add("MusicMix", "Master", [_comp(-3.5, 12.0, 3.0, 250.0)])
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20500.0
	lp.resonance = 0.6
	_add("Score", "MusicMix", [lp])
	_add("Stingers", "MusicMix", [])
	# the SFX path: bus compressor (-16 dB, 3.5:1, 5/220 ms) -> limiter (-5 dB, 20:1, 1/120 ms) -> trim 1.15
	var trim := AudioEffectAmplify.new()
	trim.volume_db = linear_to_db(1.15)
	_add("SfxMix", "Master", [_comp(-16.0, 3.5, 5.0, 220.0), _comp(-5.0, 20.0, 1.0, 120.0), trim])
	# the captain's own weapons: past the battle's compressor, which flattened a musket to the level of a knife. A slower, higher
	# one lets each blow's first 10 ms through whole
	_add("SfxOwn", "Master", [_comp(-9.0, 3.0, 12.0, 160.0)])
	# the horns, the great roars, a tower or a gate falling: past it too, so a surge can't bury a warning (Sfx.CALLS)
	_add("SfxCall", "Master", [_comp(-12.0, 3.0, 10.0, 200.0)])
	_add("Sfx", "SfxMix", [])
	_add("Amb", "SfxMix", [])
	for side in [["Amb_l", -0.6], ["Amb_r", 0.6]]:
		var ap := AudioEffectPanner.new()
		ap.pan = side[1]
		_add(side[0], "Amb", [ap])
	# the battle from afar (KsField): past the battle's compressor, which would push it under whatever is near; a gentle one of its own
	var far_trim := AudioEffectAmplify.new()
	far_trim.volume_db = 2.5
	_add("FarMix", "Master", [_comp(-20.0, 2.5, 20.0, 300.0), far_trim])
	_add("Far", "FarMix", [])
	for pi in FAR_PANS.size():
		for ai in FAR_AIR.size():
			var fx: Array = []
			if absf(FAR_PANS[pi]) > 0.01:
				var p := AudioEffectPanner.new()
				p.pan = FAR_PANS[pi]
				fx.append(p)
			if ai > 0:
				var f := AudioEffectLowPassFilter.new()
				f.cutoff_hz = FAR_AIR[ai]
				f.resonance = 0.5
				fx.append(f)
			_add("Far_p%d_a%d" % [pi, ai], "Far", fx)
	for pi in PANS.size():
		for ai in AIR.size():
			var fx: Array = []
			if absf(PANS[pi]) > 0.01:
				var p := AudioEffectPanner.new()
				p.pan = PANS[pi]
				fx.append(p)
			if ai > 0:
				var f := AudioEffectLowPassFilter.new()
				f.cutoff_hz = AIR[ai]
				f.resonance = 0.5
				fx.append(f)
			_add(bus_name(pi, ai), "Sfx", fx)

static func _comp(th: float, ratio: float, att_ms: float, rel_ms: float) -> AudioEffectCompressor:
	var c := AudioEffectCompressor.new()
	c.threshold = th
	c.ratio = ratio
	c.attack_us = att_ms * 1000.0
	c.release_ms = rel_ms
	return c

static func _add(name: String, send: String, fx: Array) -> void:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, send)
	for e in fx:
		AudioServer.add_bus_effect(i, e)

## Volume and bus of a player that may be sounding: ALWAYS through these two (and fading() for a tween), never p.volume_db = / p.bus =.
## Godot 4.8 crashes otherwise, rarely (its issue 124217): each change frees the playing sound's old volumes about a frame later without asking
## whether the sound thread is still copying them. When that thread was held up just there, the heap was corrupted. So after a change the
## sound thread's lock is taken once: whatever it was copying is finished before Godot frees it (at the end of the next frame).
## A small thread does the taking: with sixty sounds playing a mix holds the lock for milliseconds, and a frame that asked for it itself
## stood still that long (10-20 ms in the cloud, in every big fight). settle_ask() = first and last thing in a frame (Sfx): asks if anything
## changed; settle_wait() = the last thing in the next frame: by then it is nearly always long done.
## Setting them before play(), on a player that is not sounding, is safe as it is.
static var _touched := false
static var small_now := true     # this frame lets the small steps through (settle_wait sets it, by the clock: a slow machine has few frames)
static var _small_t := 0
static var _fades: Array[Tween] = []

static func set_vol(p: AudioStreamPlayer, v: float) -> void:
	# Each frame that changes a volume may stand still for one mix (settle_wait, 9-20 ms at worst in the cloud), so the small steps of all voices
	# go together, in one frame every 50 ms (the mixer glides from the old volume to the new one). A real jump (6 dB) goes at once.
	var d := absf(p.volume_db - v)
	if d < 0.25 or (d < 6.0 and not small_now and p.playing): return
	p.volume_db = v
	_touched = true

static func set_bus(p: AudioStreamPlayer, b: StringName) -> void:
	if p.bus == b or (not small_now and p.playing): return
	p.bus = b
	_touched = true

## a tween that moves a volume_db: the same care while it runs
static func fading(tw: Tween) -> Tween:
	_fades.append(tw)
	return tw

static var _asker: Thread
static var _ask := Semaphore.new()
static var _got := Semaphore.new()
static var _owed := 0
static var _ask_end := false

static func settle_start() -> void:
	if _asker: return
	_ask_end = false; _owed = 0
	_asker = Thread.new()
	_asker.start(func() -> void:
		while true:
			_ask.wait()
			if _ask_end: return
			AudioServer.lock(); AudioServer.unlock()
			_got.post())

static func settle_stop() -> void:
	if _asker == null: return
	_ask_end = true; _ask.post()
	_asker.wait_to_finish(); _asker = null

static func settle_ask() -> void:
	if not _fades.is_empty():
		_touched = true
		_fades = _fades.filter(func(t: Tween) -> bool: return t.is_valid())
	if not _touched or _asker == null: return
	_touched = false
	_owed += 1; _ask.post()

static func settle_wait() -> void:
	while _owed > 0: _got.wait(); _owed -= 1
	var now := Time.get_ticks_msec(); small_now = now - _small_t >= 45   # (three frames at 60, two at 30)
	if small_now: _small_t = now

static func set_bus_lin(name: String, lin: float) -> void:
	var i := AudioServer.get_bus_index(name)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, db(lin))

## The pan / air bus for a sound at pan p (-1..1) and distance d.
static func sfx_bus(pan: float, d: float) -> StringName:
	var pi := 0
	var best := 9.0
	for i in PANS.size():
		var e := absf(PANS[i] - pan)
		if e < best:
			best = e
			pi = i
	var ai := 0
	if d > 20.0:
		var f := clampf(14000.0 * pow(20.0 / d, 1.7), 650.0, 14000.0)
		ai = 1 if f > 3600.0 else 2 if f > 1400.0 else 3
	return StringName(bus_name(pi, ai))

static func far_bus(pan: float, d: float) -> StringName:
	var pi := 0
	for i in FAR_PANS.size():
		if absf(FAR_PANS[i] - pan) < absf(FAR_PANS[pi] - pan): pi = i
	return StringName("Far_p%d_a%d" % [pi, 0 if d < FAR_AIR_AT[0] else 1 if d < FAR_AIR_AT[1] else 2])

## The nature bus for a call at pan p: left, middle or right (no low-pass, the takes are recorded far off).
static func amb_bus(p: float) -> StringName:
	return &"Amb_l" if p < -0.33 else &"Amb_r" if p > 0.33 else &"Amb"

## Load an audio file by res path (imported resource), or null.
## Kept once loaded (~32 MB in all): a freed take is read from disk again, on the main thread, the next time it plays.
static var _streams := {}
static func stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _streams[path]

static func put_stream(path: String, s: AudioStream) -> void:
	if s and not _streams.has(path): _streams[path] = s
	if _warm_set.has(path): _warm_todo.append(path)

## A sound take (Ogg) whose decoders are reused, or null (see KsTake). Kept once loaded.
static var _takes := {}
static func take(path: String) -> AudioStream:
	var t: Variant = _takes.get(path)
	if t == null and not _takes.has(path):
		var s := stream(path)
		t = KsTake.new(s) if s is AudioStreamOggVorbis else s
		_takes[path] = t
	return t

## The takes a battle uses most (Sfx.WARM): once KsWarm has read one from disk, warm_step() (Sfx, each frame) gives it a
## decoder ahead of its first play, one take a frame. On the main thread on purpose: a GDScript worker doing this crashed.
static var _warm_set := {}
static var _warm_todo: Array[String] = []
static func warm_takes(paths: Array) -> void:
	for p in paths: _warm_set[p] = true

## one more take wanted later on (the captain's new weapon): now if it is already read from disk, else as soon as it is
static func warm_more(p: String) -> void:
	if _warm_set.has(p): return
	_warm_set[p] = true
	if _streams.has(p): _warm_todo.append(p)

static func warm_step() -> void:
	if _warm_todo.is_empty(): return
	var t := take(_warm_todo.pop_back()) as KsTake
	if t: t.warm(1)

## A take that had to make a decoder in the middle of a play() gets one more ahead of the next time, in a frame that starts
## no sound (Sfx._run_go): ~0.14 MB each, only for the sounds this battle really piles up.
const SPARES := 6                    # decoders a take may hold before it stops asking
static var _spare: Array[KsTake] = []
static func want_spare(t: KsTake) -> void:
	if t.decoders() < SPARES and not _spare.has(t): _spare.append(t)

static func spare_step() -> void:
	if _spare.is_empty(): return
	var t: KsTake = _spare.pop_front()
	t.warm(t.decoders() + 1)
