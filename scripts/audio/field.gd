class_name KsField
extends RefCounted
## The battle heard from afar (Noah, Dec 30, 2026: "you should be able to hear the enemies and the towers all firing in the distance ... each mob
## should be making noise of some sort"). Sfx.field, stepped by Sfx. HANDOFF "The battle from afar".
## Foes: (1) the pack loops, one per family of beasts (assets/sfx/crowd, tools/sfx/crowd.py): the PACKS families that weigh most are heard, from where they
## are; (2) the tread (loops horde_feet, horde_iron); (3) single calls and footfalls of real foes, the near ones more often. All from one count of the
## field, LOOK seconds apart, over at most MOST foes: a horde of 400 costs what 90 do.
## Towers: a shot too far off for the full sound (Sfx._carry) is played by the gentler law below, on its own allowance ("far"), so it never takes a near sound's place.
## Everything far goes through the Far buses, past the battle's compressor, which would push it under.

const REF := 1.35          # full loudness within so many times the ears' radius (9 m on foot and in a tower: 12 m)
const FALL := 0.8          # then (r / d)^FALL: half as loud at 29 m, a quarter at 68 m, an eighth at 160 m
const OUT := [190.0, 280.0]   # and gone between these, m
const FAR_AT := 1.6        # a shot further than so many times the ears' radius is a far one
const TOWER_G := 1.4        # towers and blasts: how loud against that law
const BLAST_G := 0.6

const LOOK := 0.25
const MOST := 90
const PACKS := 4
const PACK_G := 1.0        # the packs' level (the loops are levelled to -20 LUFS) when A_FULL of presence is reached
const A_FULL := 9.0
const PACK_N := [5.0, 16.0]   # fewer foes than this are heard one by one, not as a pack
const SIZE_W := {"XS": 0.7, "S": 0.85, "M": 1.0, "L": 1.5, "XL": 2.2, "XXL": 3.0}
const FAM_G := {"hiss": 0.6}  # (breathy: Noah wants no hiss)
const TREAD_G := 0.34
const TREAD_BIG := {"L": 3.0, "XL": 6.0, "XXL": 9.0}
const CALL_K := 0.25       # single calls a second for one foe close by ...
const CALL_MAX := 5.0      # ... and at most
const STEP_R := 16.0
const STEP_K := 1.5
const STEP_MAX := 7.0

var foes_on := true        # tests: towers alone
var sfx: Node
var _t := 0.0
var _packs: Array[Dictionary] = []     # {p, fam, vol, want, pan, d}
var _tread: Array[Dictionary] = []     # feet, iron
var _near: Array = []      # what the last count saw: foes, and the running sum of their weights
var _sum := PackedFloat32Array()
var _steps: Array = []
var _call_due := 0.0
var _step_due := 0.0
var _foes: Node
var _started := false

func _init(s: Node) -> void: sfx = s

static func gain(d: float, ref: float) -> float:
	var r := ref * REF
	return 1.0 if d <= r else pow(r / d, FALL) * (1.0 - smoothstep(OUT[0], OUT[1], d))

static func fam_of(e: Foe) -> String:
	return sfx_fam(e._fam, e.size)

static func sfx_fam(fam: String, size: String) -> String:
	return Sfx.VOICE_FAM.get(fam, "bellow" if size in ["XL", "XXL"] else "roar" if size == "L" else "ram")

func step(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = LOOK
		_count()
	_started = false
	for v in _packs: _drive(v, dt, 0.5)
	for v in _tread: _drive(v, dt, 0.7)
	_singles(dt)

func _drive(v: Dictionary, dt: float, tc: float) -> void:
	v.vol = KsAu.approach(v.vol, v.want, tc, dt)
	var p: AudioStreamPlayer = v.p
	if v.vol > 0.003:
		KsAu.set_vol(p, KsAu.db(v.vol * v.g))
		if not p.playing:
			if _started: return   # one new voice a frame, from its beginning: a seek into an Ogg file costs 4 ms, a start 0.6
			_started = true
			p.bus = KsAu.far_bus(v.pan, v.d)
			p.play()
		else: KsAu.set_bus(p, KsAu.far_bus(v.pan, v.d))
	elif p.playing: p.stop()

func _voice(s: AudioStream, key: String) -> Dictionary:
	var p := AudioStreamPlayer.new()
	p.stream = s
	sfx.add_child(p)
	return {"p": p, "fam": "", "vol": 0.0, "want": 0.0, "pan": 0.0, "d": 60.0, "g": _g(key)}

func _g(key: String) -> float: return float(sfx._man.get(key, {"g": [1.0]}).g[0])

static func _pack_loop(fam: String) -> AudioStream:
	var s := KsAu.stream("res://assets/sfx/crowd/%s.ogg" % fam) as AudioStreamOggVorbis
	if s: s.loop = true
	return s

func _hush() -> void:
	for v in _packs: v.want = 0.0
	for v in _tread: v.want = 0.0
	_near.clear(); _sum.clear(); _steps.clear()

func _count() -> void:
	_hush()
	if not foes_on or sfx.quiet or sfx.get_tree().paused: return
	if _foes == null: _foes = sfx.get_node_or_null("/root/Enemies")
	if _foes == null or _foes.list.is_empty() or _foes.quiet: return
	var bt := sfx.get_node_or_null("/root/Battle")
	if bt and bt.get("attract"): return   # the battle behind the title
	var L: Array = _foes.list
	var ear: Dictionary = sfx._ears()
	var ex: float = ear.pos.x
	var ez: float = ear.pos.z
	var ref: float = ear.ref
	var r := Vector2(ear.right.x, ear.right.z).normalized()
	var stp := maxi(1, ceili(L.size() / float(MOST)))
	var F := {}   # family: [weight, sum of pans, sum of distances]
	var n := 0.0; var all := 0.0; var sum := 0.0
	var feet := 0.0; var iron := 0.0
	for i in range(randi() % stp, L.size(), stp):
		var e: Foe = L[i]
		if not e.alive or e.boss: continue
		var dx := e.x - ex
		var dz := e.z - ez
		var d := sqrt(dx * dx + dz * dz)
		var g := gain(d, ref)
		if g < 0.02: continue
		n += stp
		sum += g * g; _near.append(e); _sum.append(sum)
		var w: float = g * SIZE_W.get(e.size, 1.0)
		w *= w * stp; all += w
		var fam := fam_of(e)
		var f: Array = F.get_or_add(fam, [0.0, 0.0, 0.0])
		f[0] += w; f[1] += w * (dx * r.x + dz * r.y) / maxf(4.0, d); f[2] += w * d
		if absf(e._sp) < 0.05: continue
		var g2 := pow(g, 1.5) * stp
		feet += g2
		if TREAD_BIG.has(e.size): iron += g2 * TREAD_BIG[e.size]
		elif d < STEP_R: _steps.append(e)
	if all <= 0.0: return
	_packs_want(F, all, PACK_G * minf(1.2, pow(sqrt(all) / A_FULL, 0.85)) * smoothstep(PACK_N[0], PACK_N[1], n))
	# loudness grows with the root of the crowd: a dozen is a patter, four hundred near you is thunder in the ground
	var pan := 0.0; var far := 0.0
	for f in F.values(): pan += f[1] / all; far += f[2] / all
	if _tread.is_empty():
		for k in ["feet", "iron"]: _tread.append(_voice(sfx._loop("horde_" + k), "horde:" + k))
	var want := [TREAD_G * clampf(sqrt(feet) / 12.0 - 0.1, 0.0, 1.0), TREAD_G * clampf(sqrt(iron) / 14.0 - 0.08, 0.0, 1.0)]
	for i in 2:
		_tread[i].want = want[i]; _tread[i].pan = pan * 0.8; _tread[i].d = far

## the few families that weigh most get a voice; one keeps its voice while it stays among them, and a voice changes family only once it has faded
func _packs_want(F: Dictionary, all: float, level: float) -> void:
	if level <= 0.0: return
	var top := F.keys()
	top.sort_custom(func(a, b): return F[a][0] > F[b][0])
	top.resize(mini(PACKS, top.size()))
	if _packs.is_empty():
		for i in PACKS + 1: _packs.append(_voice(null, ""))   # (one more than sound at once: a newcomer needn't wait for a fade)
	var part := 0.0
	for fam in top: part += F[fam][0]
	for fam: String in top:
		var v := {}
		for q in _packs: if q.fam == fam: v = q; break
		if v.is_empty():
			for q in _packs:
				if q.fam in top or q.vol > 0.01: continue
				v = q; break
			if v.is_empty(): continue
			(v.p as AudioStreamPlayer).stop()
			v.p.stream = _pack_loop(fam); v.fam = fam; v.vol = 0.0; v.g = _g("crowd:" + fam) * float(FAM_G.get(fam, 1.0))
		var f: Array = F[fam]
		v.want = level * sqrt(f[0] / part); v.pan = f[1] / f[0]; v.d = f[2] / f[0]

## one foe calls, one foe's foot falls: real ones, from where they stand; the near ones oftener
func _singles(dt: float) -> void:
	if _near.is_empty() or sfx.get_tree().paused: return
	var stp := maxf(1.0, _foes.list.size() / float(MOST))
	_call_due -= dt * minf(CALL_MAX, CALL_K * _sum[_sum.size() - 1] * stp)
	if _call_due <= 0.0:
		_call_due = randf_range(0.6, 1.4)
		var e: Foe = _near[mini(_sum.bsearch(randf() * _sum[_sum.size() - 1]), _near.size() - 1)]
		if e.alive: sfx.play("ramVoice", {"x": e.x, "z": e.z, "size": e.size, "fam": e._fam})
	if _steps.is_empty(): return
	_step_due -= dt * minf(STEP_MAX, STEP_K * _steps.size() * stp)
	if _step_due <= 0.0:
		_step_due = randf_range(0.7, 1.3)
		var e: Foe = _steps.pick_random()
		if e.alive: sfx.play("spiderStep" if e._fam == "gyuki" else "ramStep", {"x": e.x, "z": e.z, "size": e.size})
