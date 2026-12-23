class_name KsCoop
extends Node
## EXPERIMENT (branch only): two captains at one castle, over the network.
## The two copies can't stay in step by sharing keys (tests/net_step_test.gd: they differ within ten seconds even on one machine), so the
## host's battle is the truth and the guest's copy is a mirror that also plays along:
##   - the guest runs the same steps on the same foes (gait, attack moves, towers firing, sparks and sounds are all made there, nothing of
##     that is sent), but no foe is born or dies there unless the host says so, and place along the path and life are pulled to the host's;
##   - FOE_HZ times a second the host sends 8 bytes a foe: number, metres along its path, place across it, life, flags;
##   - blows of the guest's captain are shown at once and sent to the host, where they count (KsMate.Src); a kill of his shows at once too,
##     and is undone if the host disagrees;
##   - each copy sends its captain's drawn pose; the foes the guest's captain holds stand still in the host's battle;
##   - building, evolving, reinforcing and the war drum on the guest's side are asked of the host. Gold, hearts and castle are shared.
## Not done: hopping into towers and the keep on the guest's side by the host's word (his tower fires for show), bosses' own moves (each copy
## rolls its own dice), pausing together, leaving and coming back, a menu to host and join.

const FOE_HZ := 15.0
const POSE_HZ := 20.0
const FOE_B := 8
const CHUNK := 140              # foes a packet: under the 1200 bytes that travel in one piece
enum { FOES, POSE, STATE }

var guest := false
var truth := false              # the guest is carrying out the host's word: spawns and kills count
var mine := false               # this copy's captain is moving right now (his shoves are sent too)
var link := KsNetLink.new()
var mate := KsMate.new()
var where := "host"
var live := false               # both are in the battle
var clock := 0.0
var by_id := {}                 # uid & 0xffff -> Foe
var net := {}                   # guest: Foe -> [s, lat, speed, when, hp share]
var stat := {"fix_s": 0.0, "fix_n": 0, "unknown": 0, "undone": 0, "early": 0, "gone": 0, "far": 0}
var _foe_t := 0.0
var _pose_t := 0.0
var _state_t := 0.0
var _rec_t := 0.0
var _recs := ""
var _said_look := ""
var _hits: Array = []
var _births: Array = []
var _deaths: Array = []
var _early := {}                # guest: uid -> when he broke it before the host said so
var _asked := {}
var _held: Array = []           # host: foes pinned by the mate
var _mctx: RefCounted
var _port := KsNet.PORT

func setup(w: String, a: Dictionary) -> void:
	where = w if w != "" else "host"
	guest = where.begins_with("join")
	link.lag = float(a.get("lag", "0")) / 1000.0; link.loss = float(a.get("loss", "0")) / 100.0
	_port = int(a.get("port", str(KsNet.PORT)))
	process_priority = 90000   # after the captain and the foes have been placed for this frame
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	link.name = "Link"; add_child(link)
	link.said.connect(_on_said); link.blob.connect(_on_blob)
	link.left.connect(_on_left)
	link.joined.connect(func(): if guest: link.say("hello"))
	if link.open(where, _port) != OK: return
	Bus.on("foeSpawn", func(e = null, _b = null, _c = null): if live and not guest: _born(e))
	Bus.on("foeDeath", func(e = null, s = null, _c = null): if not guest: _died(e, s))
	Bus.on("waveStart", func(w = null, wd = null, _c = null): if live and not guest: _flush(); link.say("wave", [w, wd]))
	Bus.on("prep", func(w = null, nw = null, _c = null): if live and not guest: _flush(); link.say("prep", [w, nw]))
	Bus.on("victory", func(i = null, _b = null, _c = null): if live and not guest: _flush(); link.say("victory", i))
	Bus.on("defeat", func(i = null, _b = null, _c = null): if live and not guest: _flush(); link.say("defeat", i))

func _battle_on() -> bool: return Game.state == "battle" and Battle.active and not Battle.attract

# ============================================================================================ hooks in the game (see KsNet)
## Enemies.damage, both sides: what this copy's captain does to a foe goes to the host
func on_damage(e: Foe, amt: float, dtype: String, src: Variant, opts: Dictionary) -> void:
	if not guest or truth or not live or not (src is CapSrc) or not e.alive: return
	var d: Variant = opts.get("dir")
	_hits.append([e.uid & 0xffff, amt, dtype, float(opts.get("crit", 0.0)), float(opts.get("shred", 0.0)), d if d is Vector3 else null, bool(opts.get("dot", false))])

## Enemies.kill in the mirror: true = not yet, the host hasn't said so. His own kills fall at once (a wrong guess comes back: _on_foes)
func hold_kill(e: Foe, src: Variant) -> bool:
	if not guest or truth: return false
	if src is CapSrc and not e.boss and not e.warlord and not e.brute and live:
		_early[e.uid & 0xffff] = clock; stat.early += 1; return false
	e.hp = maxf(e.hp, 0.01 * e.max_hp)
	return true

func on_shove(what: String, e: Variant, v: float) -> void:
	if guest and mine and live and e is Foe: link.say("shove", [what, e.uid & 0xffff, v])

## the guest asks, the host does: true = asked, don't do it here
func ask(what: String, args: Array) -> bool:
	if not guest or truth: return false
	link.say("ask", [what, args]); return true

## Battle.update in the mirror: only clocks; waves and results come from the host
func mirror_step(dt: float) -> void:
	Battle.total_time += dt; Battle.stats.time += dt
	if Battle.state == "wave": Battle.wave_time += dt
	else: Battle.between_t = maxf(0.0, Battle.between_t - dt); Battle.bonus_t = maxf(0.0, Battle.bonus_t - dt)
	Battle.leak_flash = maxf(0.0, Battle.leak_flash - dt)
	var k := 1.0 - exp(-8.0 * dt)
	for e in Enemies.list:
		var n: Variant = net.get(e)
		if n == null or not e.alive: continue
		if clock - n[3] > 1.2: _remove(e); stat.gone += 1; continue   # the host has not named it for a while: its death got lost
		var ds: float = n[0] + n[2] * minf(clock - n[3], 0.2) - e.s
		stat.fix_s += absf(ds); stat.fix_n += 1
		if absf(ds) > 5.0: e.s += ds; stat.far += 1
		else: e.s += ds * k
		var dl: float = n[1] - (e.lane + e.sep)
		e.lane0 += dl if absf(dl) > 5.0 else dl * k

## Enemies.update pass 2, host: the foes nearer to the mate hunt him, not the host's captain
func split_hunt(mv: Array[Foe], ctx: RefCounted, run: Callable) -> bool:
	if guest or not live or not mate.alive: return false
	var a: Array[Foe] = []; var b: Array[Foe] = []
	for e in mv:
		var dm := (e.x - mate.x) ** 2 + (e.z - mate.z) ** 2
		if dm < 900.0 and (not ctx.cap_on or dm < (e.x - ctx.cx) ** 2 + (e.z - ctx.cz) ** 2): b.append(e)
		else: a.append(e)
	run.call(a)
	if b.is_empty(): return true
	var s := [ctx.cap_on, ctx.cx, ctx.cz, ctx.full, ctx.block]
	ctx.cap_on = true; ctx.cx = mate.x; ctx.cz = mate.z; ctx.full = mate.full; ctx.block = mate
	run.call(b)
	ctx.cap_on = s[0]; ctx.cx = s[1]; ctx.cz = s[2]; ctx.full = s[3]; ctx.block = s[4]
	return true

# ============================================================================================ per frame
func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 1e-3)
	clock += dt
	link.tick(dt)
	if not live or not _battle_on(): return
	mate.draw(dt)
	_pose_t -= dt; _foe_t -= dt; _state_t -= dt; _rec_t -= dt
	var lk := KsMate.look_of(Captain)
	if lk != "" and lk != _said_look: _said_look = lk; link.say("look", lk)
	if _pose_t <= 0.0:
		_pose_t = maxf(0.0, _pose_t + 1.0 / POSE_HZ)
		var b := KsMate.pack(Captain)
		if b.size(): link.stream(POSE, b)
	if guest:
		if _hits.size(): link.say("hits", _hits); _hits = []
		return
	_pin()
	if _foe_t <= 0.0: _foe_t = maxf(0.0, _foe_t + 1.0 / FOE_HZ); _flush(); _send_foes()
	if _state_t <= 0.0:
		_state_t = 0.2
		var B := Battle
		link.stream(STATE, var_to_bytes([B.wave, B.state, B.gate, B.gate_max, B.between_t, B.between_max, B.bonus_t, int(Loot.gold), B.rights, B.hearts, B.stats.kills]))
	if _rec_t <= 0.0: _rec_t = 0.5; _send_towers()

func _on_left() -> void:
	if not live: return
	live = false; mate.drop()
	for e in _held: if e.blocker == mate: e.blocker = null
	_held.clear()
	Hud.toast("Your ally has left")
	if guest: Game.to_title.call_deferred()

# ============================================================================================ host: telling
func _born(e: Foe) -> void: _births.append(_card(e))
func _card(e: Foe) -> Array:
	return [e.uid & 0xffff, e.id, Battle.paths.find(e.path), snappedf(e.s, 0.01), snappedf(e.lane0, 0.01), e.hp_mul, e.spd_mul, e.scale, e.lk,
		int(e.warlord) | int(e.brute) << 1 | int(e.titan) << 2 | int(e.dread) << 3 | int(e.relic) << 4 | int(e.spawn_t > 0.0) << 5, e.heart_boss, e.wave_idx, snappedf(e.phase, 0.01)]

func _died(e: Foe, src: Variant) -> void:
	if live: _deaths.append([e.uid & 0xffff, src == mate.src, e.die_type])

## births before deaths, both before the stream that no longer names them
func _flush() -> void:
	if _births.size(): link.say("born", _births); _births = []
	if _deaths.size(): link.say("died", _deaths); _deaths = []

func _send_foes() -> void:
	var L: Array = Enemies.list
	var i := 0
	while i < L.size():
		var m := mini(CHUNK, L.size() - i)
		var b := PackedByteArray(); b.resize(m * FOE_B)
		var n := 0
		for j in range(i, i + m):
			var e: Foe = L[j]
			if not e.alive: continue
			var o := n * FOE_B; n += 1
			b.encode_u16(o, e.uid & 0xffff)
			b.encode_u16(o + 2, clampi(roundi(e.s * 100.0), 0, 65535))
			b.encode_s16(o + 4, clampi(roundi((e.lane + e.sep) * 100.0), -32767, 32767))
			b[o + 6] = clampi(ceili(255.0 * (e.hp + e.plates) / maxf(1.0, e.max_hp + e.plate_max)), 1, 255)
			b[o + 7] = int(e.blocker != null) | int(e.stun_t > 0.0 or e.stagger_t > 0.0) << 1 | int(e.at_wall) << 2
		b.resize(n * FOE_B)
		link.stream(FOES, b); i += m

func _send_towers() -> void:
	var r: Array = Towers.tower_recs().map(func(t): return {"plot": t.plot, "path": t.path, "vow": t.vow, "stars": t.stars, "enh": t.enh, "kp": float(int(t.kp / 5.0) * 5), "mode": t.mode, "modeSet": t.modeSet, "rally": t.rally, "dur": int(t.dur / 10.0) * 10, "spent": t.spent})
	var h := str(r)
	if h != _recs: _recs = h; link.say("towers", r)

## the foes his copy says he holds stand still here
func _pin() -> void:
	for i in range(_held.size() - 1, -1, -1):
		var e: Foe = _held[i]
		if not e.alive or not mate.alive or not mate.holds(e):
			if e.blocker == mate: e.blocker = null
			_held.remove_at(i)
	if not mate.alive: return
	for u in mate.held:
		var e: Variant = _foe(u)
		if e != null and e.blocker == null and not e.boss: e.blocker = mate; e.block_t = 0.0; _held.append(e)

func _foe(u: int) -> Variant:
	var e: Variant = by_id.get(u)
	if e != null and e.alive: return e
	if guest: return null
	by_id.clear()
	for f in Enemies.list: if f.alive: by_id[f.uid & 0xffff] = f
	return by_id.get(u)

# ============================================================================================ small messages
func _on_said(what: String, d: Variant) -> void:
	match what:
		"hello":   # host: a second captain knocks
			if not _battle_on(): link.say("wait"); return
			Battle.snapshot()
			link.say("welcome", {"realm": Battle.map_idx, "run": Save.data.run, "castle": Castle.P})
		"wait": get_tree().create_timer(1.0).timeout.connect(func(): link.say("hello"))
		"welcome": _enter(d)
		"ready":   # host: he stands on the field
			live = true; _said_look = ""; _recs = ""
			_births = []; _deaths = []
			for e in Enemies.list: if e.alive: _births.append(_card(e))
			if Battle.state == "wave": link.say("wave", [Battle.wave, Battle.wave_data])
			else: link.say("prep", [Battle.wave + 1, Battle.next_wave])
			_flush()
			Hud.toast("An ally stands beside you")
		"look": mate.set_look(str(d), Game.scene)
		"hits":
			for h in d:
				var e: Variant = _foe(h[0])
				if e == null: continue
				var o := {}
				if h[3] > 0.0: o.crit = h[3]
				if h[4] > 0.0: o.shred = h[4]
				if h[5] != null: o.dir = h[5]
				if h[6]: o.dot = true
				if e.boss: Bosses.cap_dmg(e, h[1], h[2], mate.src, o)
				else: Enemies.damage(e, h[1], h[2], mate.src, o)
		"shove":
			var e: Variant = _foe(d[1])
			if e != null:
				if d[0] == "knock": Combat.knock(e, d[2])
				else: Combat.stun(e, d[2])
		"ask": _do(d[0], d[1])
		"fell": Battle.lose_heart()
		"who": for u in d:
			var e: Variant = _foe(u)
			if e != null: _born(e)
		_: if guest and live: _tell(what, d)

## host: what the guest asked for
func _do(what: String, a: Array) -> void:
	var t: Variant = null
	if a.size() and a[0] is int and a[0] < World.plots.size(): t = World.plots[a[0]].tower
	match what:
		"raise": UI.tw.raise_tower(World.plots[a[0]], a[1])
		"upgrade": if t != null: UI.tw.upgrade(t, a[1])
		"enhance": if t != null: t.enhance()
		"repair": if t != null: t.buy_repair()
		"drum": Battle.call_wave()
	_rec_t = 0.0

# ============================================================================================ guest
func _enter(d: Dictionary) -> void:
	Castle.sim_p = d.castle
	truth = true; Game.start_battle(int(d.realm), d.run); truth = false
	Enemies.clear(); net.clear(); by_id.clear()
	Captain.x += 2.5; Captain.z += 1.5
	live = true; link.say("ready")
	Hud.toast("You stand beside your ally")

func _tell(what: String, d: Variant) -> void:
	truth = true
	match what:
		"born": for c in d: _spawn(c)
		"died":
			for r in d:
				var e: Variant = by_id.get(r[0])
				_early.erase(r[0]); by_id.erase(r[0]); net.erase(e)
				if e == null or not e.alive: continue
				e.die_type = r[2]
				Enemies.kill(e, Captain.src if r[1] else null, {"no_split": true})
		"wave":
			Battle.wave = d[0]; Battle.wave_data = d[1]; Battle.next_wave = {}; Battle.state = "wave"; Battle.wave_time = 0.0
			Battle.prep_started = true; Battle.started_first = true; Battle.od_left = Battle.od_charges(d[0])
			Enemies.set_menace(Battle.map_idx, d[0]); Bus.emit("waveStart", d[0], d[1])
		"prep":
			var was: String = Battle.state
			Battle.state = "between" if d[0] > 1 else "prep"; Battle.next_wave = d[1]; Battle.prep_started = true
			if was == "wave": Bus.emit("waveClear", d[0] - 1)
			Bus.emit("prep", d[0], d[1], Battle.between_t)
		"towers": _towers(d)
		"victory": Battle.state = "victory"; Bus.emit("victory", d)
		"defeat": Battle.state = "defeat"; Captain.release_control(false); Bus.emit("defeat", d)
	truth = false

func _spawn(c: Array) -> void:
	if by_id.has(c[0]) and by_id[c[0]].alive: return
	if c[2] < 0: return
	var f: int = c[9]
	var e: Foe = Enemies.spawn(c[1], Battle.paths[c[2]], c[3], c[4], {"hp_mul": c[5], "spd_mul": c[6], "scale": c[7], "lk": c[8], "warlord": bool(f & 1), "brute": bool(f & 2), "titan": bool(f & 4),
		"dread": bool(f & 8), "relic": bool(f & 16), "grown": bool(f & 32), "heart": c[10]})
	if e == null: return
	e.wave_idx = c[11]; e.phase = c[12]
	if c[10]: HeartBoss.init(e, c[10])
	e.uid = c[0]; by_id[c[0]] = e; net[e] = [e.s, e.lane0, 0.0, clock, 1.0]; _asked.erase(c[0])
	if _early.has(c[0]): _early.erase(c[0]); stat.undone += 1

func _remove(e: Foe) -> void:
	e.alive = false; net.erase(e); by_id.erase(e.uid)

func _on_blob(kind: int, b: PackedByteArray) -> void:
	match kind:
		POSE: mate.take(b)
		STATE: if guest and live: _state(bytes_to_var(b))
		FOES: if guest and live: _on_foes(b)

func _state(s: Array) -> void:
	var B := Battle
	if B.state == "wave" and s[1] == "wave" or B.state == s[1]: B.between_t = s[4]; B.between_max = s[5]; B.bonus_t = s[6]
	B.gate_max = s[3]; B.gate = s[2]
	Loot.gold = s[7]; B.hearts = s[9]; B.stats.kills = s[10]
	if B.rights != s[8]: B.rights = s[8]; B.sync_plots()

func _on_foes(b: PackedByteArray) -> void:
	var ask_ := []
	for i in b.size() / FOE_B:
		var o := i * FOE_B; var u := b.decode_u16(o)
		var e: Variant = by_id.get(u)
		if e == null or not e.alive:
			if _early.has(u) and clock - _early[u] < 0.6: continue   # he broke it a moment ago; the host's word is on its way
			if not _asked.has(u) or clock - _asked[u] > 0.5: _asked[u] = clock; ask_.append(u); by_id.erase(u); stat.unknown += 1
			continue
		var s := b.decode_u16(o + 2) / 100.0; var n: Array = net[e]
		var gap := maxf(0.02, clock - n[3])
		n[2] = lerpf(n[2], clampf((s - n[0]) / gap, -12.0, 12.0), 0.4); n[0] = s; n[1] = b.decode_s16(o + 4) / 100.0; n[3] = clock
		var share := b[o + 6] / 255.0; var tot: float = e.max_hp + e.plate_max; var now: float = e.hp + e.plates
		n[4] = share
		var want := share * tot
		if absf(want - now) > 0.004 * tot:   # life: down at once, up only gently (his own last blow is still on its way there)
			if want < now or want - now > 0.25 * tot: e.plates = clampf(want - e.max_hp, 0.0, e.plate_max); e.hp = maxf(0.01, want - e.plates)
			else: e.hp = minf(e.max_hp, e.hp + (want - now) * 0.15)
		if b[o + 7] & 2: e.stagger_t = maxf(e.stagger_t, 0.12)
	if ask_.size(): link.say("who", ask_)

func _towers(recs: Array) -> void:
	for r in recs:
		var t: Variant = World.plots[r.plot].tower
		if t == null: Towers.restore_recs([r]); t = World.plots[r.plot].tower; Bus.emit("towerBuilt", t); Sfx.play("build", {"x": t.x, "z": t.z}); continue
		var form: String = r.path[-1] if r.path.size() else ""
		if t.form != form or t.vow != r.vow:
			var id: String = str(r.vow) if r.vow and t.vow != r.vow and t.form == form else form
			if t.choose(id): Bus.emit("towerUpgraded", t, t.level); Sfx.play("upgrade", {"x": t.x, "z": t.z, "level": t.level})
		if t.enh != r.enh or t.stars != r.stars: t.enh = r.enh; t.stars = r.stars; t.compute_stats(); t.build_modules()
		t.kp = r.kp; t.spent = r.spent
		if t.dur_max > 0.0: t.dur = maxf(0.0, t.dur_max * r.dur / 100.0)
