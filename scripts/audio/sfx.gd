extends Node
## Autoload `Sfx`: V6.2's sound effects (section 03: Sfx dispatcher, Foley, Bake, Storm, WaveClock, Ambience, Rip, MiniRoar).
## Every sound V6.2 synthesized is baked to files by tools/extract/bake_audio.js (its own synths, its KSFoley engine and its
## hall reverb, rendered offline in the original page), listed in assets/sfx/sfx.json. This node only plays them, the way
## V6.2's dispatcher did:
##   play(name, o) only QUEUES. Once a frame, flush() merges exact duplicates, places each sound round the listener
##   (falloff (ref/d)^1.55 to silence at 125 m, pan, far sounds lose their highs), plays by priority (story/UI, the body you
##   control, big blasts, weapons, kills, voices, steps) under smooth per-class rates in REAL time, evens the level when
##   the field is dense, and plays each from a pool of players. 2x/3x game speed can never choke it.
## Callers use V6.2's names and options:  Sfx.play("cannon", {"x": t.x, "z": t.z, "possessed": t.possessed})
##   Sfx.kill(x, z, size, boss)   Sfx.duck(sec, depth)   Sfx.set_listener(pos, right, ref)   Sfx.ambience(kind)
##   Sfx.rip_feed(src, name, o) -> bool (true: the rapid-fire roar covers this shot)   Sfx.mini_drive(key, spin, firing, dt, heavy)
## Bus events with a sound in V6.2 (BUS_SOUNDS below) are wired here, so ports that emit them get their sound for free.

@warning_ignore("shadowed_global_identifier") const KsAu := preload("res://scripts/audio/au.gd")

const AUD_REF := 9.0
const AUD_REF_MAP := 26.0
const AUD_FALL := 1.55
const AUD_FAR := 125.0
const AUD_AIR := 20.0
const AUD_KEEP_MIN := 0.3
const POOL := 64
## The sound lists: V6.2's bake, then the redesigned sounds (tools/sfx/, world = towers, foes, castle, menus...; weapons = the
## captain's arms). Their entries may add: dir = subfolder of assets/sfx holding the takes; lv = [_, _, most voices, window s, pitch
## spread] for a foley key (overrides data/foley_lv.json).
const MANIFESTS := ["sfx.json", "sfx_world.json", "sfx_weapons.json"]
const SFX_UI := ["ui", "deny", "select", "confirm"]
const SFX_BIG := ["boomBig", "cannonBig", "thunder", "towerBreak", "gateHit", "siegeHit", "towerHurt", "rocketLaunch", "plateBreak", "collapse", "godA", "godB", "godC"]
const SFX_KEEP := ["titanDread", "titanStep", "waveCall", "chargeCall", "giantCall", "warlordCall", "standCall", "heartCall", "dreadCall", "siege50", "defeatSting", "heartSting",
	"storyToll", "storySlam", "storyBlade", "bossRoar", "bossDie", "horn", "upgrade", "godMode", "ascend", "victory", "defeat", "unlock", "warCall",
	"quake", "deny", "ui", "enhance", "rocketBoom", "slashBig", "seal", "sealBreak",
	"levelUp", "castleUp", "enshrine", "relicPick", "gearGet", "waveStart", "waveClear", "vowOpen", "vow", "timeStop", "overdrive", "possessIn",
	"kageWind", "kageSlam", "clockTick", "waveGo"]
const SFX_SZW := {"XS": 0.8, "S": 0.9, "M": 1.0, "L": 1.3, "XL": 1.6, "XXL": 2.0, "BOSS": 2.5}
const VOICE_FAM := {"hitsuji": "ram", "ushi": "ram", "inoshishi": "ram", "inu": "hound", "komainu": "hound", "uma": "horse", "kirin": "horse",
	"tora": "roar", "tatsu": "roar", "tori": "caw", "hebi": "hiss", "saru": "chatter", "ne": "squeak", "kame": "grunt", "gyuki": "bellow",
	"lantern": "moan", "usagi": "creak"}
const WAVE_CALLS := ["hornWave", "hornConch", "hornWave2", "hornGreat"]
const FOLEY_DUCK := {"cannonBig": [0.4, 0.7], "boomBig": [0.35, 0.7], "killX": [0.5, 0.65]}
const WARM := ["shot", "sniper", "musket", "rifle", "scatter", "cannon", "mortar", "salvo", "trebLaunch", "boom", "bow", "ballista", "stab", "slash",
	"bite", "zap", "skyCall", "wispGo", "capStar", "railShot", "volley", "whoosh", "whooshH", "skitter", "bloom", "spellSpirit", "spellFire", "spellStorm", "spellVoid", "shellClank", "gemPick", "coin", "kcTaiko"]
const WARM_PRE := ["kill", "step", "hit", "cut", "v_"]
## warnings and calls that must be heard over any surge: on their own bus (SfxCall), past the battle's compressor, while the battle steps back
const CALLS := ["hornWave", "hornConch", "hornWave2", "hornGreat", "hornHorde", "hornBoss", "hornWar", "dreadCall", "heartCall", "standCall", "bossRoar",
	"towerBreak", "gateBreak"]
## the battle from afar (KsField): shots a second and burst, on their own allowance; the foes' calls (V6.2: 3.5 a second, 2 at once)
const FAR_RATE := [11.0, 4.0]
const VOICE_RATE := [8.0, 3.0]
const FAR_TOO := ["boom", "boomBig", "thunder"]   # what lands far off is heard as far as the shot
const CALL_BED := 0.6                # the battle's level under a call
const CALL_SEC := 1.4
const STORM := {"tau": 1.5, "start": 4.0, "dim": 10.0}
const WAVE_CLOCK_LEAD := 3.2
## Bus event -> the sound V6.2 played for it (its Hud/Battle listeners). waveStart also plays the wave call (see _on_wave_start).
const BUS_SOUNDS := {"waveClear": "waveClear", "prep": "prep", "plotOpen": "unlock", "bossIncoming": "giantCall", "dreadIncoming": "dreadCall",
	"warlordIncoming": "warlordCall", "giantIncoming": "giantCall"}

var settings := {"sfx": 0.9, "ambience": 0.6, "aud": "full"}   # V6.2 SAVE.settings + Perf.aud (sound tier)
var n_played := 0                   # every play() call so far (Kit.btn reads it)
var quiet := false                  # set while many towers reinforce at once (one sound for them all)
var duck_cur := 1.0                 # the music's SFX duck (Music reads it)
var streak := 0
var field := KsField.new(self)      # the foes' packs and tread, and how far-off things are heard
var stats := {"played": 0, "skipped": 0, "merged": 0}
var last_played := ""

var _man := {}
var _foley_lv := {}
var _rate := {}
var _cls := {}
var _aud := {}
var _sting_seq := {}
var _q: Array = []
var _tok := {}
var _dens := 0.0
var _recent := {}
var _pool: Array = []
var _duck_t := 0.0
var _duck_depth := 1.0
var _last_duck := -9.0
var _storm := 0.0
var _streak_t := -9.0
var _ear := {}                      # the ears while a batch is flushed
var _listener = null                # {pos: Vector3, right: Vector3, ref: float}, set each frame by the camera / captain
var _amb := {"cur": "", "timer": 1.0, "rare": 12.0}
var _clock := {"on": false, "next": 0.0, "n": 0, "wind_at": -99.0}
var _rip: Array = []
var _rip_rates: Array = []
var _rip_src := {}
var _mini = null
var _now := 0.0
var _t_last := 0.0

## the very end of a frame (KsAu.settle_ask)
class _FrameEnd extends Node:
	func _init() -> void:
		name = "SoundEnd"; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = (1 << 29) - 1
	func _process(_dt: float) -> void:
		KsAu.settle_wait(); KsAu.settle_ask()

func _exit_tree() -> void: KsAu.settle_stop()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KsAu.settle_start(); add_child(_FrameEnd.new())
	KsAu.setup_buses()
	_foley_lv = _table("foley_lv").duplicate()
	for file: String in MANIFESTS:   # a later manifest replaces the same key of an earlier one
		if not FileAccess.file_exists("res://assets/sfx/" + file): continue
		var m: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sfx/" + file))
		if not m is Dictionary: continue
		_man.merge(m, true)
		for k: String in m:
			if m[k] is Dictionary and m[k].has("lv"): _foley_lv[k] = m[k].lv
	_rate = _table("sfx_rate")
	_cls = _table("sfx_cls")
	_rate = _rate.merged({"far": FAR_RATE, "voice": VOICE_RATE}, true)
	_cls = _cls.merged({"far": 4.5})   # after the near fight and the kills, before voices and steps
	_aud = _table("aud")
	_sting_seq = _table("sting_seq")
	_rip_rates = _man.get("rip:rates", {}).get("rates", [])
	_ends.resize(POOL)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_t_last = KsAu.now()
	apply_volumes()
	_warm()
	var bus := get_node_or_null("/root/Bus")
	if bus:
		for ev in BUS_SOUNDS:
			var nm: String = BUS_SOUNDS[ev]
			bus.on(ev, func(_a = null, _b = null, _c = null): play(nm))
		bus.on("waveStart", _on_wave_start)
		bus.on("scout", func(t = null, _e = null, _c = null): play("scout", _xz(t)))

func _table(n: String) -> Variant:
	var kd := get_node_or_null("/root/KsData")
	var t: Variant = kd.table(n) if kd else JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))
	return t if t != null else {}

static func _xz(t: Variant) -> Dictionary:
	if t is Object and "x" in t and "z" in t: return {"x": t.x, "z": t.z}
	if t is Dictionary and t.has("x"): return {"x": t.x, "z": t.get("z", 0.0)}
	return {}

## V6.2 Battle's waveStart listener: the clock's spring lets go, the record's strike lands on the grid, and an ordinary wave
## calls from the field (every tenth the great host of horns, every fifth two calls, else the great horn or the conch).
## a = wave number, b = {surge, warlord, boss, dread, big} (the wave's data, optional).
func _on_wave_start(w = 0, wd = null, _c = null) -> void:
	var bt := get_node_or_null("/root/Battle")
	if bt and bt.get("attract"): return   # the battle behind the title: no horns over its music
	var W: Dictionary = wd if wd is Dictionary else {}
	if W.get("surge", false):
		play("chargeCall")
		var mu := get_node_or_null("/root/Music")
		if mu: mu.surge()
	play("waveGo", {"w": w})
	play("waveStart", {"w": w})
	if not W.get("surge", false) and not W.get("warlord", false) and not W.get("boss", false) and not W.get("dread", false):
		var n := int(w)
		var last: int = get_meta("wave_call_v", -1)
		var v := 3 if n % 10 == 0 else 2 if (n % 5 == 0 or W.get("big", false)) else (1 if last == 0 else 0 if last == 1 else (0 if randf() < 0.6 else 1))
		set_meta("wave_call_v", v)
		play("waveCall", {"v": v})

func apply_volumes() -> void:
	KsAu.set_bus_lin("Sfx", settings.sfx)
	KsAu.set_bus_lin("SfxOwn", settings.sfx)
	KsAu.set_bus_lin("SfxCall", settings.sfx)
	KsAu.set_bus_lin("Far", settings.sfx)
	KsAu.set_bus_lin("Amb", settings.ambience * 0.6)

## Where the ears are: the captain on foot, the tower you are in, the middle of the map view (V6.2 Sfx.listener).
## right = the camera's right vector (for panning); ref = full-volume radius (9 m on foot / in a tower, 26 m on the map).
func set_listener(pos: Vector3, right: Vector3, ref: float = AUD_REF) -> void:
	_listener = {"pos": pos, "right": right, "ref": ref, "t": KsAu.now()}

func _ears() -> Dictionary:
	if _listener != null and KsAu.now() - _listener.t < 0.5: return _listener
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	var right := cam.global_basis.x if cam else Vector3.RIGHT
	var ps := get_node_or_null("/root/Possess")
	if ps and ps.active != null: return {"pos": Vector3(ps.active.x, 0, ps.active.z), "right": right, "ref": AUD_REF}
	var kp := get_node_or_null("/root/Keep")
	if kp and kp.active: return {"pos": Vector3.ZERO, "right": right, "ref": AUD_REF * 1.5}
	var cm := get_node_or_null("/root/Cam")
	if cm and cm.mode in ["strategic", "castle"]: return {"pos": Vector3(cm.tx, 0, cm.tz), "right": right, "ref": AUD_REF_MAP}
	if cam: return {"pos": cam.global_position, "right": right, "ref": AUD_REF}
	return {"pos": Vector3.ZERO, "right": right, "ref": AUD_REF}

## where the ears are, for whoever picks what is heard (Towers.hears: the few towers nearest them)
func listener() -> Dictionary:
	var e := _ears()
	return {"x": e.pos.x, "z": e.pos.z, "ref": e.ref}

func _keep(name: String) -> bool:
	return name in SFX_KEEP or name.begins_with("roar_") or name in SFX_UI

## V6.2 Sfx.space: level and pan of a sound at o.x / o.z round the listener ({pan 0, g 1, d 0} when it has no place).
func space(o: Dictionary, name: String = "") -> Dictionary:
	if not o.has("x") or not o.has("z"): return {"pan": 0.0, "g": 1.0, "d": 0.0}
	var L: Dictionary = _ear if not _ear.is_empty() else _ears()
	var dx: float = o.x - L.pos.x
	var dz: float = o.z - L.pos.z
	var dd := sqrt(dx * dx + dz * dz)
	var keep := _keep(name)
	var ref: float = L.ref * (1.35 if float(o.get("size", 0)) > 4.0 else 1.0) if o.get("size") is float or o.get("size") is int else L.ref
	var g := 1.0
	if dd > ref:
		g = maxf(AUD_KEEP_MIN, ref / dd) if keep else pow(ref / dd, AUD_FALL) * (1.0 - smoothstep(AUD_FAR * 0.55, AUD_FAR, dd))
	var r: Vector3 = L.right
	var rl := Vector2(r.x, r.z).length()
	var pan := 0.0
	if dd > 0.5 and rl > 0.0: pan = clampf((dx * r.x / rl + dz * r.z / rl) / dd * 0.85, -0.85, 0.85)
	return {"pan": pan, "g": g, "d": dd}

## the same by the gentler law for what is meant to be heard from afar (never softer than by the other); far: through the Far buses
func _space_far(sp: Dictionary, k: float, far: bool) -> Dictionary:
	return {"pan": sp.pan, "g": maxf(sp.g, minf(1.0, KsField.gain(sp.d, _ref()) * k)), "d": sp.d, "far": far}

func _ref() -> float: return (_ear if not _ear.is_empty() else _ears()).ref

## a tower's shot (o.tower), a blast or a foe's call carries across the field; too far off for the full sound it is a "far" one, and so is
## the shot of a tower that is not among the few heard in full (o.far, Towers.hears)
func _carry(it: Dictionary) -> void:
	var o: Dictionary = it.o
	var tw: bool = o.has("tower")
	if o.get("possessed", false) or not (tw or it.cls == "voice" or it.name in FAR_TOO): return
	var far: bool = o.get("far", false) or it.sp.d > _ref() * KsField.FAR_AT
	it.sp = _space_far(it.sp, KsField.TOWER_G if tw else 1.0 if it.cls == "voice" else KsField.BLAST_G, far)
	if far and it.cls != "voice": it.cls = "far"

## Big moments push the music down for a beat so they land (never deeper than 0.75, at most one duck every 3 s).
func duck(sec: float, depth: float = 0.55) -> void:
	var t := KsAu.now()
	if t - _last_duck < 3.0 and _duck_t < t: return
	_last_duck = t
	depth = maxf(depth, 0.75)
	sec = minf(sec, 0.8)
	if _duck_t < t: _duck_depth = 1.0
	_duck_t = maxf(_duck_t, t + sec)
	_duck_depth = minf(_duck_depth, depth)

## voice limiting: at most `mx` of `key` inside a sliding window of `win` real seconds
func _allow(key: String, mx: int, win: float) -> bool:
	var a: Array = _recent.get(key, [])
	while a.size() and _now - a[0] > win: a.pop_front()
	if a.size() >= mx:
		_recent[key] = a
		return false
	a.append(_now)
	_recent[key] = a
	return true

# =====================================================================================================================
# the dispatcher
# =====================================================================================================================
func play(name: String, o: Dictionary = {}) -> void:
	n_played += 1   # counted even while quiet: a UI button that already made (or hushed) its own sound adds no click (Kit.btn)
	if quiet: return
	if _q.size() >= 600:
		stats.skipped += 1
		return
	_q.append({"name": name, "o": o})
	if o.get("far", false): _far_n += 1
	if name == "zap" or name == "spellStorm": _storm += 1.0

## is there room for one more far shot? With forty towers most have none: asked before the shot is even queued (Tower._sfx)
func far_room() -> bool: return float(_tok.get("far", 1.0)) - _far_n >= 1.0
var _far_n := 0

## A foe dies (V6.2 Sfx.kill: kills queue like every other sound, class 'kill').
func kill(x: float, z: float, size: String, boss: bool = false) -> void:
	play("__kill", {"x": x, "z": z, "size": "BOSS" if boss else size})

func _cls_of(name: String, o: Dictionary) -> String:
	if _keep(name): return "keep"
	if o.get("possessed", false) or name == "capHurt": return "own"
	if name == "__kill": return "kill"
	if name == "ramVoice": return "voice"
	if name == "ramStep" or name == "spiderStep": return "step"
	return "big" if name in SFX_BIG else "fight"

func _flush(dt: float) -> void:
	_far_n = 0
	var kA: float = _aud.get(settings.aud, _aud.get("full", {})).get("rateK", 1.0)
	for k in _rate:
		var r: Array = _rate[k]
		_tok[k] = minf(r[1] * kA, float(_tok.get(k, r[1])) + r[0] * kA * dt)
	if _q.is_empty():
		_dens *= maxf(0.0, 1.0 - dt * 2.0)
		_run_go()
		return
	var q := _q
	_q = []
	var seen := {}
	var items: Array = []
	_ear = _ears()   # one look for the whole batch
	for it in q:
		var o: Dictionary = it.o
		# (one number instead of a line of text: a surge asks for a hundred sounds a frame)
		var k := Vector4i(hash(it.name), hash(o.get("k", "")) * 31 + hash(o.get("size", "")) * 17 + hash(o.get("fam", "")) + (1 if o.get("possessed", false) else 0),
			roundi(float(o.get("x", 0)) / 25.0), roundi(float(o.get("z", 0)) / 25.0))
		if seen.has(k):
			seen[k].n += 1
			stats.merged += 1
			continue
		it.n = 1
		it.cls = _cls_of(it.name, o)
		it.sp = space(o, it.name)
		_carry(it)
		if it.sp.g <= 0.03: continue
		it.w = it.sp.g * float(SFX_SZW.get(o.get("size"), 1.0)) * (2.0 if it.name in SFX_BIG else 1.0)
		seen[k] = it
		items.append(it)
	_ear = {}
	items.sort_custom(func(a, b): return _cls[a.cls] < _cls[b.cls] if _cls[a.cls] != _cls[b.cls] else a.w > b.w)
	var go: Array = []
	for it in items:
		if it.cls == "keep":
			go.append(it)
		elif _tok[it.cls] >= 1.0 and _tok.all >= 1.0:
			_tok[it.cls] -= 1.0
			_tok.all -= 1.0
			go.append(it)
		else:
			stats.skipped += 1
	_dens += (go.size() / maxf(0.008, dt) - _dens) * minf(1.0, dt * 3.0)
	var dk := 1.0 / sqrt(1.0 + maxf(0.0, _dens - 8.0) / 10.0)   # (V6.2: from 20 a second on; a surge ran the bus compressor 15 dB deep)
	for it in go:
		it.dk = dk if it.cls in ["fight", "kill", "step"] else 1.0
		_go.append(it)
	_run_go()

## Start what the flush let through: at most STARTS a frame. In a surge one frame can let ten sounds through (each start is
## 0.1-0.5 ms); the rest start over the next two frames, in order. What you do yourself, calls and stings never wait.
const STARTS := 3
var _go: Array = []
func _run_go() -> void:
	if _go.is_empty():
		KsAu.spare_step()
		return
	var n := maxi(STARTS, ceili(_go.size() / 3.0))
	var q := _go
	_go = []
	for it in q:
		if n > 0 or it.cls == "keep" or it.cls == "own":
			n -= 1
			_fire(it, it.dk)
		else: _go.append(it)

func _storm_k() -> float:
	return 1.0 / sqrt(1.0 + maxf(0.0, _storm - STORM.start) / STORM.dim)

func _fire(it: Dictionary, dk: float) -> void:
	var name: String = it.name
	var o: Dictionary = it.o
	var mul := minf(1.8, sqrt(it.n)) * dk * (_storm_k() if name == "zap" or name == "spellStorm" else 1.0)
	# a stinger cut from the playing track (V6.2 STING_SEQ): the old synth only where it is kept on top
	if _sting_seq.has(name):
		var mu := get_node_or_null("/root/Music")
		if mu and mu.sting(name):
			stats.played += 1
			last_played = "sting:" + name
			if _man.has(name + "+"): _under_sting(name + "+", o, it.sp)
			var keep: Variant = _sting_seq[name].get("keep")
			if keep is String:
				_fire({"name": keep, "o": o, "sp": it.sp, "n": it.n}, dk)
				return
			if keep != true: return
	if name == "killConfirm":
		_kill_ladder(o)
		return
	var fk := foley_key(name, o)
	if fk != "" and _man.has(fk):
		var L: Array = _foley_lv.get(fk, _foley_lv.get("_", [0.2, 0.06, 6, 0.1, 0.04]))
		var far: bool = it.sp.get("far", false)   # (far shots have their own count, so they never cost a near one its place)
		if not _allow(("fa:" if far else "fo:") + fk, (2 if o.get("possessed", false) else 1) * (int(L[2]) + (1 if name == "ramVoice" else 0)), float(L[3])): return
		var pitch := (1.0 + randf_range(-1, 1) * float(L[4])) * (0.9 if o.get("big", false) else 1.0)
		var g := float(it.sp.g) * (1.15 if o.get("possessed", false) else 1.0) * float(o.get("gainK", 1.0)) * mul
		var own: bool = o.get("possessed", false) and _man[fk].get("dir", "") == "weapons" and it.sp.d < 20.0
		if _start(fk, g, pitch, it.sp, &"SfxOwn" if own else &"") and it.sp.g > 0.45 and not far:
			var dkf: Variant = FOLEY_DUCK.get(fk, _man[fk].get("duck"))
			if dkf != null: duck(dkf[0], dkf[1])
		return
	var key := synth_key(name, o)
	var e: Variant = _man.get(key)
	if e == null:
		return
	var lim: Variant = e.get("lim")
	if lim != null and not _allow(("fa:" if it.sp.get("far", false) else "") + String(lim[0]), int(lim[2] if o.get("possessed", false) and lim[2] != null else lim[1]), float(lim[3])):
		return
	var sp: Dictionary = it.sp
	if e.get("center", false): sp = {"pan": 0.0, "g": 1.0, "d": 0.0}
	elif e.get("nofall", false): sp = {"pan": sp.pan, "g": maxf(sp.g, 0.5) if name.begins_with("kage") else 1.0, "d": 0.0}
	var g2 := float(sp.g) * (float(e.get("pk", 1.2)) if o.get("possessed", false) else 1.0) * float(o.get("gainK", 1.0)) * mul
	if _start(key, g2, 1.0 + randf_range(-1, 1) * 0.035 * (0.75 if o.get("heavy", false) and name == "pwLayer" else 1.0), sp):
		var dkk: Variant = e.get("duck")
		if dkk != null and (e.get("center", false) or e.get("nofall", false) or sp.g > 0.45) and not sp.get("far", false): duck(dkk[0], dkk[1])

## The work itself under a music sting: "<name>+" is the hammer, the pawl or the stone you hear with an upgrade, a vow, a new wall.
func _under_sting(key: String, o: Dictionary, sp: Dictionary) -> void:
	if not _allow(key, 2, 0.15): return
	_start(key, maxf(0.45, sp.g) * float(o.get("gainK", 1.0)), 1.0 + randf_range(-0.04, 0.04), sp)

## The kill ladder: a koto note climbing the playing track's scale while the kills keep coming (V6.2 killConfirm).
func _kill_ladder(o: Dictionary) -> void:
	if not _allow("kc", 2, 0.07): return
	if _now - _streak_t > 1.8: streak = 0
	_streak_t = _now
	var k := mini(streak, 12)
	streak += 1
	var big: bool = not (o.get("size") in ["XS", "S"])
	var mu := get_node_or_null("/root/Music")
	if mu: mu.koto(KsAu.now(), mu.key_note(k), (0.03 if big else 0.022) * 0.8, &"Sfx")
	if big: _start("kcTaiko", 1.0, 1.0, {"pan": 0.0, "g": 1.0, "d": 0.0})

## V6.2 FOLEY_OF: the game's sound name -> the foley engine's key ("" = a synth sound).
func foley_key(name: String, o: Dictionary) -> String:
	var sz := _szk(o.get("size"))
	match name:
		"shot", "sniper", "musket", "rifle", "scatter", "cannon", "cannonBig", "mortar", "salvo", "rocketLaunch", "trebLaunch", "boom", "boomBig", \
		"bow", "ballista", "stab", "slash", "bite", "plateBreak", "capBeat", "siegeShot", "siegeHit", "zap", "thunder", "railShot", "siege50", \
		"spellSpirit", "spellFire", "spellStorm", "spellVoid", "standCall", "heartCall", "dreadCall", "volley", \
		"slingRel", "slingshotRel", "chisteraRel", "spearThrow", "rlQuiver", "rlNock", "rlDraw", "rlRam", "rlPowder", "rlCock", "rlTurn", "rlPouch", \
		"rlBand", "rlBall", "rlPot", "rlRocket", "rlBolt", "rlBoltIn", "rlSpear":
			return name
		"sniperRifle": return "sniperCap"
		"volleyGun": return "volley"
		"whoosh": return "whooshH" if o.get("heavy", false) else "whoosh"
		"cutHit": return "cut" + ("W" if o.get("wood", false) else "P" if o.get("plate", false) else "") + sz
		"cutKill", "__kill": return "kill" + sz
		"projHit": return {"arrow": "hitArrow", "yari": "hitArrow", "stone": "hitStone", "pelota": "hitPelota", "knife": "hitKnife", "shuriken": "hitKnife", "bullet": "hitBullet"}.get(o.get("k"), "hitSlash")
		"ramStep": return "step" + sz
		"spiderStep": return "skitter"
		"ramVoice":
			var s = o.get("size")
			return "v_" + VOICE_FAM.get(o.get("fam"), "deep" if s in ["XL", "XXL"] else "roar" if s == "L" else "ram")
		"capHurt": return "capHurtH" if int(o.get("sev", 0)) >= 2 else "capHurtM" if int(o.get("sev", 0)) >= 1 else "capHurt"
		"waveCall": return WAVE_CALLS[int(o.get("v", 0)) % WAVE_CALLS.size()]
		"chargeCall": return "hornHorde"
		"giantCall": return "hornBoss"
		"warlordCall": return "hornWar"
	return name if _man.get(name, {}).has("lv") else ""   # the redesigned sounds (sfx_weapons, sfx_world) under their own names

static func _szk(s: Variant) -> String:
	if s is float or s is int: return "X"   # a number (V6.2 passed a giant's scale) can't be compared with a String
	if s == "XS" or s == "S": return "S"
	if s == "M": return "M"
	if s == "L": return "L"
	return "X" if s != null and s != "" else "M"

## The baked synth take for a sound whose options change the sound itself (the variants bake_audio.js rendered).
func synth_key(name: String, o: Dictionary) -> String:
	match name:
		"splash":
			var k := float(o.get("k", 1.0))
			return "splash|" + ("k05" if k < 0.75 else "k1" if k < 1.5 else "k2")
		"gemPick": return "gemPick|" + (o.gem if o.get("gem") in ["diamond", "emerald", "sapphire"] else "other")
		"pwLayer":
			var a: String = String(o.get("aura", ""))
			var grp := {"embers": "embers", "ash": "embers", "lightning": "lightning", "wind": "wind", "water": "wind", "frost": "wind",
				"ghost": "ghost", "paper": "ghost", "ink": "ghost", "lanterns": "ghost", "petals": "ghost", "void": "ghost", "blood": "blood", "poison": "blood",
				"gold": "gold", "shards": "gold", "sparks": "gold", "smoke": "smoke", "dust": "smoke", "steam": "smoke"}
			return "pwLayer|" + grp.get(a, "plain")
		"storyToll": return "storyToll|" + ("bend" if o.get("bend", false) else "plain")
		"clockTick": return "clockTick|k%d%s" % [clampi(roundi(float(o.get("k", 0)) * 4.0), 0, 4), "t" if o.get("tock", 0) else ""]
		"clockWind": return "clockWind|plain"
		"kageWind", "kageSlam": return "%s|s%d" % [name, clampi(roundi(float(o.get("size", 1))), 1, 3)]
		"thunder": return "thunder|" + ("big" if float(o.get("size", 1)) > 1.0 else "plain")
		"collapse": return "collapse|" + ("big" if o.get("big", false) else "plain")
		"leap": return "leap|" + ("soft" if o.get("soft", false) else "plain")
		"lock": return "lock|n%d" % clampi(int(o.get("n", 0)), 0, 6)
		"upgrade": return "upgrade|l%d" % clampi(int(o.get("level", 2)), 2, 4)
		"gearDrop": return "gearDrop|" + (o.rarity if o.get("rarity") in ["epic", "legend"] else "plain")
		"gearGet": return "gearGet|" + ("legend" if o.get("rarity") == "legend" else "plain")
	return name

## Play one take of a baked key on the bus for its place. False = no such key.
func _start(key: String, g: float, pitch: float, sp: Dictionary, bus: StringName = &"") -> bool:
	var e: Variant = _man.get(key)
	if e == null or int(e.get("n", 0)) == 0: return false
	var i := randi() % int(e.n)
	var s := KsAu.take(_take_path(key, i))
	if s == null: return false
	if s is KsTake and not s.rested():   # another take of this sound whose decoder is free, rather than a new decoder (~0.5 ms)
		for k in range(1, int(e.n)):
			var j := (i + k) % int(e.n)
			var s2 := KsAu.take(_take_path(key, j)) as KsTake
			if s2 and s2.rested(): s = s2; i = j; break
	var slot := _slot()
	var p: AudioStreamPlayer = _pool[slot]
	_ends[slot] = _now + (s.length if s is KsTake else s.get_length()) / maxf(0.01, pitch)
	p.stream = s
	var call: bool = (key in CALLS or key.begins_with("roar_")) and sp.g >= 0.3
	if call: _bed_t = _now + CALL_SEC
	p.bus = &"SfxCall" if call else bus if bus != &"" else KsAu.far_bus(sp.pan, sp.d) if sp.get("far", false) else KsAu.sfx_bus(sp.pan, sp.d)
	p.volume_db = KsAu.db(float(e.g[i]) * g)
	p.pitch_scale = pitch
	p.play()
	stats.played += 1
	last_played = key
	return true

var _bed := 1.0
var _bed_t := -9.0
func _bed_step(dt: float) -> void:
	var want := CALL_BED if _bed_t > _now else 1.0
	if absf(_bed - want) < 0.002: return
	_bed = KsAu.approach(_bed, want, 0.05 if want < _bed else 0.5, dt)
	KsAu.set_bus_lin("SfxMix", _bed); KsAu.set_bus_lin("FarMix", _bed)

func _take_path(key: String, i: int) -> String:
	var d: String = _man[key].get("dir", "")
	return "res://assets/sfx/%s%s.%d.ogg" % [d + "/" if d != "" else "", key.replace("|", "__"), i]

## the sounds a battle keeps firing: loaded on a worker thread at start, a decoder ready in each
func _warm() -> void:
	var L: Array = []
	for key: String in _man:
		if not (key in SFX_BIG or key.get_slice("|", 0) in WARM or WARM_PRE.any(func(p): return key.begins_with(p))): continue
		for i in int(_man[key].get("n", 0)): L.append(_take_path(key, i))
	KsAu.warm_takes(L)

## the weapon in the captain's hand changed (CapSnd.watch): a decoder ready in each of its sounds, one a frame. The other weapons'
## ~250 takes stay without one (0.14 MB each)
func warm_keys(keys: Array) -> void:
	for key: String in keys:
		if _man.has(key):
			for i in int(_man[key].get("n", 0)): KsAu.warm_more(_take_path(key, i))

## a free player, or when all are busy the one nearest its end gives way. When each ends is kept in _ends: asking 64 players
## and their streams every time cost more than the sound itself.
var _ends := PackedFloat64Array()
func _slot() -> int:
	var best := 0
	var best_end := INF
	for i in POOL:
		var e := _ends[i]
		if e <= _now: return i
		if e < best_end:
			best_end = e
			best = i
	return best

# =====================================================================================================================
# the wave clock (V6.2 WaveClock): ticks on the music's grid in the last 3.2 s of a break, a mainspring winds underneath
# =====================================================================================================================
func _wave_clock() -> void:
	var mu := get_node_or_null("/root/Music")
	var F: Dictionary = mu.feed if mu else {}
	var live: bool = F.get("active", false) and not F.get("attract", false) and not get_tree().paused and \
		(F.get("state") == "between" or (F.get("state") == "prep" and F.get("prep_started", false))) and float(F.get("between_t", 0)) > 0.0
	var left: float = float(F.get("between_t", 99.0)) if live else 99.0   # real seconds to the next wave
	if not live or left > WAVE_CLOCK_LEAD:
		_clock.on = false
		return
	var now := KsAu.now()
	if not _clock.on:
		_clock.on = true; _clock.n = 0; _clock.next = now + 0.02
		if now - _clock.wind_at > WAVE_CLOCK_LEAD + 1.0:
			_clock.wind_at = now
			_start("clockWind|plain", 1.0, 1.0, {"pan": 0.0, "g": 1.0, "d": 0.0})
	if _clock.next < now - 0.03: _clock.next = now + 0.01
	if _clock.next > now + 0.02: return
	var tl: float = left - (_clock.next - now)
	if tl < 0.06:
		_clock.next = now + 1.0
		return
	var k := clampf(1.0 - tl / WAVE_CLOCK_LEAD, 0.0, 1.0)
	var at: float = _clock.next
	_start(synth_key("clockTick", {"k": k, "tock": _clock.n % 2}), 1.0, 1.0, {"pan": 0.0, "g": 1.0, "d": 0.0})
	_clock.n += 1
	var frac := 1.0 if k < 0.4 else 0.5 if k < 0.75 else 0.25
	var music: bool = mu != null and mu.cur != null and not mu.cur.dead and mu.mode != "off"
	_clock.next = mu.next_beat(at + 0.03, false, frac) if music else at + 0.58 * frac
	if _clock.next - at < 0.06 or _clock.next - at > 1.2: _clock.next = at + 0.58 * frac

# =====================================================================================================================
# ambience (V6.2 Ambience): the wind bed is silent since batch 46; the birds, crickets, bells and embers stay
# =====================================================================================================================
## kind = the realm (spring, autumn, winter, ash, jungle, ruins; volcano sounds like ash)
func ambience(kind: String) -> void:
	_amb.cur = kind if _man.has("amb_%s_ev" % kind) else "ash" if kind == "volcano" else ""

## one call from somewhere round you, near or far
func _nature(key: String) -> void:
	var a := randf_range(-1.0, 1.0)
	_start(key, randf_range(0.45, 1.0), randf_range(0.94, 1.06), {"pan": 0.0, "d": 0.0}, KsAu.amb_bus(a))

func _ambience(dt: float) -> void:
	if _amb.cur == "": return
	_amb.timer -= dt
	if _amb.timer <= 0.0:
		_amb.timer = 1.2 + randf() * 3.5
		_nature("amb_%s_ev" % _amb.cur)
	_amb.rare -= dt
	if _amb.rare <= 0.0:
		_amb.rare = 22.0 + randf() * 30.0
		_nature("amb_%s_rare" % _amb.cur)

# =====================================================================================================================
# Rip: the rapid-fire roar. When a tower fires faster than single shots can be told apart, the shots melt into one
# continuous roar that follows the real fire rate (V6.2 batch 8/10/36). Baked as 1 s loops per kind on a ladder of rates.
# =====================================================================================================================
const RIP_KIND := {"shot": ["gun", 7.0], "scatter": ["gun", 5.0], "bow": ["bow", 6.0], "ballista": ["bow", 4.5], "cast": ["arcane", 6.0],
	"fireball": ["fire", 5.0], "cannon": ["drum", 3.2], "cannonBig": ["drum", 2.4], "mortar": ["drum", 3.0], "sniper": ["drum", 3.0],
	"salvo": ["drum", 2.4], "zap": ["arc", 4.5], "shard": ["bow", 4.5], "voidcast": ["arcane", 5.0], "bloodcast": ["fire", 5.0]}
const RIP_G := {"gun": 0.24, "bow": 0.17, "drum": 0.26, "arc": 0.20, "fire": 0.26, "arcane": 0.15}

## Called for every shot sound of a tower (src); true = the roar covers this shot, so skip the single sound.
func rip_feed(src: Variant, name: String, o: Dictionary) -> bool:
	if not RIP_KIND.has(name) or _rip_rates.is_empty(): return false
	var K: Array = RIP_KIND[name]
	var s: Dictionary = _rip_src.get(src, {"iv": 1.0, "last": _now - 1.0, "n": 0, "on": false})
	_rip_src[src] = s
	var dt := clampf(_now - s.last, 0.004, 2.0)
	s.last = _now
	s.iv = s.iv * 0.72 + dt * 0.28
	var rate: float = 1.0 / s.iv
	var at: float = K[1] * (0.85 if o.get("possessed", false) else 1.0)
	if rate < (at * 0.7 if s.on else at):
		s.on = false; s.n = 0
		return false
	s.on = true
	# always a String: GDScript stops with an error on String == Object, and under the editor's debugger that freezes the whole game
	var key: String = "t:%d" % (src as Object).get_instance_id() if o.get("possessed", false) else "k:" + K[0]
	var v = null
	for x in _rip:
		if typeof(x.key) == typeof(key) and x.key == key: v = x   # (a tower or "k:gun": comparing the two kinds is an error)
	if v == null: v = _rip_open(key, K[0], o)
	if v == null:
		s.n += 1
		return s.n % 3 != 0
	v.members[src] = {"rate": rate, "last": _now, "x": o.get("x"), "z": o.get("z")}
	if o.get("possessed", false): v.possessed = true
	s.n += 1
	return s.n % maxi(2, roundi(rate / 3.5)) != 1

func _rip_open(key: String, kind: String, o: Dictionary):
	if _rip.size() >= 9:
		var steal = null
		for x in _rip:
			if not x.possessed and (steal == null or x.vol < steal.vol): steal = x
		if steal == null: return null
		_rip_close(steal, 0.08)
	var v := {"key": key, "kind": kind, "possessed": o.get("possessed", false), "vol": 0.0, "born": _now, "members": {}, "p": [], "rate": 8.0, "fade": -1.0}
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		v.p.append(p)
	_rip.append(v)
	var sp := space(o)
	_start("ripIn", (1.0 if o.get("possessed", false) else 0.5) * sp.g, 1.0, sp)
	return v

func _rip_close(v: Dictionary, fade: float = 0.35) -> void:
	v.fade = fade
	v.fade_t = _now
	if fade > 0.2 and v.kind == "gun" and _now - v.born > 1.0:
		_start("casings", 0.9 if v.possessed else 0.4, 1.0, {"pan": 0.0, "g": 1.0, "d": 0.0})

func _rip_loop(kind: String, rate: int) -> AudioStream:
	return _loop("rip_%s_%d" % [kind, rate])

## A seamless loop of assets/sfx/loops. Its end comes from its length: the import packs the samples (QOA), so counting bytes
## looped only the first 0.2 s of every roar.
func _loop(file: String) -> AudioStreamWAV:
	var s := KsAu.stream("res://assets/sfx/loops/%s.wav" % file) as AudioStreamWAV
	if s and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = roundi(s.get_length() * s.mix_rate)
	return s

func _rip_update() -> void:
	for v in _rip.duplicate():
		if not KsAu.small_now and v.p[0].playing: continue   # (one that sounds: every 50 ms, with KsAu.set_vol's small steps)
		if v.fade >= 0.0:   # closing: fade out, then free
			var k: float = clampf(1.0 - (_now - v.fade_t) / maxf(0.01, v.fade), 0.0, 1.0)
			for p in v.p: KsAu.set_vol(p, KsAu.db(v.vol * k * float(p.get_meta("w", 0.0))))
			if k <= 0.0:
				for p in v.p: p.queue_free()
				_rip.erase(v)
			continue
		var sum := 0.0
		var best = null
		for src in v.members.keys():
			var m: Dictionary = v.members[src]
			if _now - m.last > 0.3 or (src is Object and not is_instance_valid(src)):
				v.members.erase(src)
				continue
			sum += m.rate
			var o := {} if m.x == null else {"x": m.x, "z": m.z}
			var sp := space(o)
			if not v.possessed: sp = _space_far(sp, KsField.TOWER_G, sp.d > _ref() * KsField.FAR_AT)
			if best == null or sp.g > best.g: best = sp
		if v.members.is_empty():
			_rip_close(v)
			continue
		v.rate = minf(60.0, sum)
		var sp: Dictionary = best if best != null else {"pan": 0.0, "g": 1.0, "d": 0.0}
		var heat := clampf(v.rate / 18.0, 0.45, 1.0)
		var crowd := 1.0 + 0.12 * mini(4, v.members.size() - 1)
		v.vol = RIP_G[v.kind] * sp.g * (1.25 if v.possessed else 0.55 * crowd) * (0.6 + 0.4 * heat) * minf(1.0, (_now - v.born) / 0.12 + 0.3)
		# the two rungs of the rate ladder round the fire rate, crossfaded on a log scale
		var r := clampf(v.rate, 3.0, 60.0)
		var lo := 0
		for i in _rip_rates.size():
			if _rip_rates[i] <= r: lo = i
		var hi := mini(lo + 1, _rip_rates.size() - 1)
		var w := 0.0 if hi == lo else clampf(log(r / _rip_rates[lo]) / log(float(_rip_rates[hi]) / _rip_rates[lo]), 0.0, 1.0)
		var bus := KsAu.far_bus(sp.pan, sp.d) if sp.get("far", false) else KsAu.sfx_bus(sp.pan, sp.d)
		for j in 2:
			var p: AudioStreamPlayer = v.p[j]
			var rung: int = _rip_rates[lo if j == 0 else hi]
			var key := "rip:%s:%d" % [v.kind, rung]
			if p.get_meta("rung", -1) != rung:
				p.stream = _rip_loop(v.kind, rung)
				p.set_meta("rung", rung)
				p.play(randf() * 0.9)
			var ww := (1.0 - w) if j == 0 else w
			p.set_meta("w", ww * float(_man.get(key, {"g": [1.0]}).g[0]))
			KsAu.set_bus(p, bus)
			KsAu.set_vol(p, KsAu.db(v.vol * float(p.get_meta("w"))))

# =====================================================================================================================
# MiniRoar: the captain's minigun (batch 35). One continuous voice of two seamless loops: the gunfire (50 rounds a second)
# and the motor + barrels; it spins up and winds down, brass casings tinkle when you let go. No budget can drop it.
# =====================================================================================================================
## Every frame while a rotary gun is in hand: spin 0..1, firing true/false.
## four: the four miniguns, a second pair of barrels a fourth lower under the first
func mini_drive(key: String, spin: float, firing: bool, dt: float, heavy: bool = false, four: bool = false) -> void:
	if spin < 0.015 and not firing:
		_mini_close(0.2)
		return
	if _mini == null or _mini.key != key or _mini.two != four:
		_mini_close(0.05)
		_mini = {"key": key, "heavy": heavy, "fireT": 0.0, "last": _now, "f": null, "m": null, "fg": 0.0, "mg": 0.0, "fr": 0.8, "mr": 0.3, "out": 0.0, "two": four}
		for nm in ["f", "m", "f2"] if four else ["f", "m"]:
			var p := AudioStreamPlayer.new()
			p.stream = _loop("mini_mot" if nm == "m" else "mini_fire")
			p.bus = &"Sfx"
			p.volume_db = -80.0
			add_child(p)
			p.play(randf() * 0.9)
			_mini[nm] = p
	var v: Dictionary = _mini
	v.last = _now
	var hv := 0.82 if v.heavy else 1.0
	v.mr = KsAu.approach(v.mr, (0.28 + 0.72 * spin) * hv, 0.05, dt)
	v.mg = KsAu.approach(v.mg, (0.16 + 0.22 * spin) if spin > 0.015 else 0.0, 0.06, dt)
	v.fr = KsAu.approach(v.fr, (0.78 + 0.22 * spin) * hv, 0.04, dt)
	v.fg = KsAu.approach(v.fg, 0.95 if firing else 0.0, 0.012 if firing else 0.03, dt)
	v.out = KsAu.approach(v.out, 1.0, 0.02, dt)
	v.f.pitch_scale = maxf(0.05, v.fr); v.m.pitch_scale = maxf(0.05, v.mr)
	KsAu.set_vol(v.f, KsAu.db(v.fg * v.out)); KsAu.set_vol(v.m, KsAu.db(v.mg * v.out))
	if four:   # (the first a little lower too: together as loud as the pair and a half)
		v.f.pitch_scale = maxf(0.05, v.fr * 0.96); v.f2.pitch_scale = maxf(0.05, v.fr * 0.72)
		KsAu.set_vol(v.f2, KsAu.db(v.fg * v.out * 0.8))
	if firing: v.fireT += dt
	elif v.fireT > 0.0:
		if v.fireT > 0.4: _start("miniCasings", 1.0, 1.0, {"pan": 0.15, "g": 1.0, "d": 0.0})
		v.fireT = 0.0

func _mini_close(_fade: float) -> void:
	if _mini == null: return
	if _mini.fireT > 0.4: _start("miniCasings", 1.0, 1.0, {"pan": 0.15, "g": 1.0, "d": 0.0})
	for nm in ["f", "m", "f2"] if _mini.two else ["f", "m"]:
		var p: AudioStreamPlayer = _mini[nm]
		var tw := KsAu.fading(create_tween())
		tw.tween_property(p, "volume_db", -80.0, maxf(0.05, _fade))
		tw.tween_callback(p.queue_free)
	_mini = null

# =====================================================================================================================
func _process(_delta: float) -> void:
	KsAu.settle_ask()
	_now = KsAu.now()
	var dt := clampf(_now - _t_last, 0.001, 0.25)
	_t_last = _now
	_storm *= exp(-dt / STORM.tau)
	KsAu.warm_step()
	_flush(dt)
	var want := _duck_depth if _duck_t > _now else 1.0
	duck_cur = KsAu.approach(duck_cur, want, 0.04 if want < duck_cur else 0.6, dt)
	_bed_step(dt)
	_wave_clock()
	_ambience(dt)
	field.step(dt)
	_rip_update()
	if _mini != null and _now - _mini.last > 0.2: _mini_close(0.25)

## Is there a baked sound for this game sound name (with these options)?
func has_sound(name: String, o: Dictionary = {}) -> bool:
	if name == "killConfirm": return true
	if _sting_seq.has(name): return true
	var fk := foley_key(name, o)
	return (fk != "" and _man.has(fk)) or _man.has(synth_key(name, o))
