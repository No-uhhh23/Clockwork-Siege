class_name KsCoop
extends Node
## Two captains at one castle, over the network. From the title: KsLobby; in tests: `-- --coop=host`.
## The two copies can't stay in step by sharing keys (tests/net_step_test.gd: they differ within ten seconds even on one machine), so the
## host's battle is the truth and the guest's copy is a mirror that also plays along:
##   - the guest runs the same steps on the same foes (gait, attack moves, towers firing, sparks and sounds are all made there, nothing of
##     that is sent), but no foe is born or dies there unless the host says so, and place along the path and life are pulled to the host's;
##   - FOE_HZ times a second the host sends 8 bytes a foe: number, metres along its path, place across it, life, flags;
##   - blows of the guest's captain are shown at once and sent to the host, where they count (KsMate.Src); a kill of his shows at once too,
##     and is undone if the host disagrees;
##   - each copy sends its captain's drawn pose; the foes the guest's captain holds stand still in the host's battle;
##   - building, evolving, reinforcing and the war drum on the guest's side are asked of the host. Gold, hearts and castle are shared;
##   - a tower or the keep the guest is in: his copy fires it and sends what it hits; the host's one goes on firing for show (Tower.guest_in);
##   - a boss's blow begins on both sides by the host's dice (boss_move), and each copy hurts its own captain with it;
##   - a menu that stops the time stops it for both (_pause).
## The guest plays on a copy of his save: what his captain earned goes back into his own (EARNED), his campaign stays as it was. The host
## may go on to another battle or the title; the guest follows or waits. He may leave and come back at any time.

signal lobby_said(text: String, bad: bool)   # before the first battle (KsLobby)

const FOR_GUEST := ["other", "wait", "hop", "welcome"]
const PROTO := 11               # raise it when the messages or the captain's joints change: two different games must not meet
const EARNED := ["capXp", "gear", "arms", "codex", "mastery", "stats", "cxp", "rank", "relics", "settings"]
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
var menu := false               # started from the title, not by a test's arguments
var in_it := false              # the guest is in the host's battle (his own save is laid aside)
var leaving := false
var paused_him := false         # the other one has a menu up
var _said_pause := false
var _said_post := -1
var back_in := [-1, 0.0]       # guest: the plot whose tower he had restarted from inside, and until when the new one takes him back in
var _post: Variant = null       # guest: the tower or keep he is in, and until when its shots still count
var _post_t := 0.0
var _said_castle := 0
var _said_walls: Array = []
var _met := false
var _begun := false
var _snap: Variant = null
var _dev0 := false
var by_id := {}                 # uid & 0xffff -> Foe
var net := {}                   # guest: Foe -> [s, lat, speed, when, hp share]
var stat := {"fix_s": 0.0, "fix_n": 0, "unknown": 0, "undone": 0, "early": 0, "gone": 0, "far": 0, "his": 0.0}   # (his: what the friend's blows took from foes, by the host's count; on his side: what he struck with)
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
var _his_torn := {}            # host: foe -> the way, for the blows that come next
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
	link.joined.connect(func(): if guest: link.say("hello", PROTO))
	link.failed.connect(func(): lobby_said.emit("No answer from there. Is your friend waiting as host?", true))
	var err := link.open(where, _port)
	if err != OK: lobby_said.emit.call_deferred("The connection could not be opened (%s)." % error_string(err), true); return
	_offs.append(Bus.on("foeSpawn", func(e = null, _b = null, _c = null): if live and not guest: _born(e)))
	_offs.append(Bus.on("foeDeath", func(e = null, s = null, _c = null): if not guest: _died(e, s)))
	_offs.append(Bus.on("autoWrecked", func(t = null, _b = null, _c = null): if live: link.say("wreck", World.plots.find(t.plot))))
	_offs.append(Bus.on("waveStart", func(w = null, wd = null, _c = null): if live and not guest: _flush(); link.say("wave", [w, wd])))
	_offs.append(Bus.on("prep", func(w = null, nw = null, _c = null): if live and not guest: _flush(); link.say("prep", [w, nw])))
	_offs.append(Bus.on("victory", func(i = null, _b = null, _c = null): if live and not guest: _flush(); link.say("victory", Dictionary(i if i is Dictionary else {}).merged({"stand": Game.triumph.stand()}))))
	_offs.append(Bus.on("defeat", func(i = null, _b = null, _c = null): if live and not guest: _flush(); link.say("defeat", i)))
	_offs.append(Bus.on("gameState", func(w = null, _b = null, _c = null): if w == "battle" and live and not guest: _part(); link.say("hop")))   # on to another battle
var _offs: Array = []
func _exit_tree() -> void:
	for f in _offs: if f is Callable: f.call()

func begun() -> bool: return _begun
func status() -> String:
	return "Your ally is with you" if live else "Your ally is on the way" if link.up else "Waiting for a friend at " + (KsLobby.addresses()[0] if KsLobby.addresses().size() else "this computer")
func mate_on_foot() -> bool: return live and mate.alive and not guest

func _battle_on() -> bool: return Game.state == "battle" and Battle.active and not Battle.attract

# ============================================================================================ hooks in the game (see KsNet)
## Enemies.damage, both sides: what this copy's captain does to a foe goes to the host
func on_damage(e: Foe, amt: float, dtype: String, src: Variant, opts: Dictionary) -> void:
	if live and amt > 0.0:   # who is torn apart by it (the Siegebreaker): told with his death, so he bursts on both screens
		if opts.get("rip") is Vector3: _rips[e.uid & 0xffff] = opts.rip
		elif _rips.size(): _rips.erase(e.uid & 0xffff)
	if not in_it or truth or not live or not e.alive: return
	var from := -1 if src is CapSrc else -9
	if from == -9 and _post != null and clock < _post_t:
		if src == _post: from = World.plots.find(src.plot)
		elif _post == Keep and src == Keep.src: from = -2
	if from == -9: return
	var d: Variant = opts.get("dir")
	stat.his += amt
	if opts.get("rip") is Vector3: _torn.append_array([float(e.uid & 0xffff), opts.rip.x, opts.rip.z])
	_hits.append([e.uid & 0xffff, amt, dtype, float(opts.get("crit", 0.0)), float(opts.get("shred", 0.0)), d if d is Vector3 else null, bool(opts.get("dot", false)), from])

## Enemies.kill in the mirror: true = not yet, the host hasn't said so. His own kills fall at once (a wrong guess comes back: _on_foes)
func hold_kill(e: Foe, src: Variant) -> bool:
	if not in_it or truth: return false
	if (src is CapSrc or (src != null and src == _post)) and not e.boss and not e.warlord and not e.brute and e.id != Enemies.GOLD and live:
		_early[e.uid & 0xffff] = clock; stat.early += 1; return false
	e.hp = maxf(e.hp, 0.01 * e.max_hp)
	return true

func on_shove(what: String, e: Variant, v: float) -> void:
	if in_it and (mine or _post != null) and live and e is Foe: link.say("shove", [what, e.uid & 0xffff, v])

## Captain.tell: something of this copy's captain that the friend's copy draws (KsMateShow). Goes out with the pose
var _show: Array = []
var _torn := PackedFloat32Array()   # guest: foe, way x, way z of the blows that tear apart, told just before the blows themselves
var _rips := {}                     # uid -> the way of the last blow that fell on it, if that one tears apart
func show(what: int, a: Array) -> void:
	if live and _show.size() < KsShow.MOST: _show.append([what, PackedFloat32Array(a)])

## the guest asks, the host does: true = asked, don't do it here
func ask(what: String, args: Array) -> bool:
	if not in_it or truth or not live: return false
	link.say("ask", [what, args]); return true

## a tower (or Keep) the other one is in
func taken(t: Variant) -> bool: return live and t != null and mate.post == t

## a boss begins a blow. Host: tell the friend, go on. Guest: only by the host's word (true = not now)
func boss_move(e: Foe, s: Dictionary, which: String, kind: String, at: Array) -> bool:
	if in_it and not truth:
		s.atk_cd = maxf(float(s.get("atk_cd", 0.0)), 0.3); s.q_cd = maxf(float(s.get("q_cd", 0.0)), 0.3)
		return true
	if live and not guest: _flush(); link.say("blow", [e.uid & 0xffff, which, kind, at.map(func(q): return Vector2(q.x, q.z)), bool(s.get("rage", false))])
	return false

## an engine's move or a turn of a seal (Bosses._act). Host: tell the friend, go on. Guest: only by the host's word (true = not now)
func boss_act(e: Foe, what: String, at: Array, n: int) -> bool:
	if in_it and not truth: return true
	if live and not guest: _flush(); link.say("act", [e.uid & 0xffff, what, at.map(func(t): return World.plots.find(t.plot)), n])
	return false
## a boss as far as it has come, for one who joins late
const BOSS_KEYS := ["phase", "rewound", "withdraw_t", "seal_t", "seal_hits", "seal_need", "exposed_t"]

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
	_bank_tick(dt)
	if not live: return
	if not _battle_on():
		if not guest: _part(); link.say("hop")   # the host has gone to the title
		return
	if Game.speed != 1: Game.speed = 1
	_pause(); _say_post()
	mate.draw(dt)
	_pose_t -= dt; _foe_t -= dt; _state_t -= dt; _rec_t -= dt
	var lk := KsMate.look_of(Captain)
	if lk != "" and lk != _said_look: _said_look = lk; link.say("look", lk)
	if _pose_t <= 0.0:
		_pose_t = maxf(0.0, _pose_t + 1.0 / POSE_HZ)
		var b := KsMate.pack(Captain)
		if b.size(): link.stream(POSE, b)
		if _show.size(): link.say("fx", _show); _show = []
	if guest:
		if _torn.size(): link.say("rips", _torn); _torn = PackedFloat32Array()
		if _hits.size(): link.say("hits", _hits); _hits = []
		return
	_pin()
	if _foe_t <= 0.0: _foe_t = maxf(0.0, _foe_t + 1.0 / FOE_HZ); _flush(); _send_foes()
	if _state_t <= 0.0:
		_state_t = 0.2
		var B := Battle
		link.stream(STATE, var_to_bytes([B.wave, B.state, B.gate, B.gate_max, B.between_t, B.between_max, B.bonus_t, int(Loot.gold), B.rights, B.hearts, B.stats.kills]))
	if _rec_t <= 0.0:
		_rec_t = 0.5
		var h: int = Castle.P.hash()
		if h != _said_castle: _said_castle = h; link.say("castle", Castle.P)   # (before the towers: a new post may carry one)
		_send_towers()
		var w: Array = Walls.save().map(func(v): return v if v < 0 else maxf(0.1, snappedf(v, 0.1)))
		if w != _said_walls: _said_walls = w; link.say("walls", w)

## one clock for two: while either has a menu up that stops the time, it stands still on both sides
func _pause() -> void:
	var run: bool = not (Battle.state in ["victory", "defeat", "breach"])
	var own: bool = run and (UI.mode != "none" or UI.pause_open)   # (a card has a mode too; choice_open alone can be left over from the title)
	if own != _said_pause: _said_pause = own; link.say("pause", own)
	if not run: return
	if paused_him and not get_tree().paused: get_tree().paused = true; _held_up = true
	elif not paused_him and _held_up:
		_held_up = false
		if not own: get_tree().paused = false
	if _was_own and not own and not paused_him and get_tree().paused and not Game.paused: get_tree().paused = false   # (a menu that put the friend's pause back as it closed)
	_was_own = own
	if paused_him and not own:
		if _sign == null or not is_instance_valid(_sign):
			_sign = Kit.label("Your ally has a menu open", 26, Kit.GOLD2); Kit.on_world(_sign); Hud.root.add_child(_sign)
			_sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _sign.grow_horizontal = Control.GROW_DIRECTION_BOTH; _sign.offset_top = 372
	elif _sign != null and is_instance_valid(_sign): _sign.queue_free(); _sign = null
var _held_up := false
var _was_own := false
var _sign: Label = null

## which tower (or the keep) this copy's captain is in
func _say_post() -> void:
	var t: Variant = Possess.active if Possess.active != null and not Possess.remote else Keep if Keep.active else null
	if t != null: _post = t; _post_t = clock + 1.5   # (what he shot before he left still flies)
	elif clock >= _post_t: _post = null
	var n := -1 if t == null else -2 if t == Keep else World.plots.find(t.plot)
	if n != _said_post: _said_post = n; link.say("post", n)

func _his_post(n: int) -> void:
	if mate.post is Tower and is_instance_valid(mate.post): mate.post.guest_in = false
	mate.post = Keep if n == -2 else World.plots[n].tower if n >= 0 and n < World.plots.size() else null
	if mate.post is Tower and not guest: mate.post.guest_in = true
	if guest and mate.post is Tower and Possess.active == mate.post and not Possess.remote:   # both pressed E at once: the host has it
		Possess.exit("foot"); Hud.tell("Your ally is in there")
	Units.ally = mate if mate.post is Tower and mate.post.branch == "A" else null

## the two are no longer in one battle (the line may still be up)
func _part() -> void:
	live = false; _his_post(-1); mate.drop()
	for e in _held: if e.blocker == mate: e.blocker = null
	_held.clear(); by_id.clear(); _hits.clear(); _show.clear(); _torn.clear(); _rips.clear(); _his_torn.clear()
	paused_him = false; _said_pause = false; _was_own = false; _said_post = -1; _post = null
	if _held_up: _held_up = false; if UI.mode == "none" and not UI.pause_open: get_tree().paused = false
	if _sign != null and is_instance_valid(_sign): _sign.queue_free()
	_sign = null

func _on_left() -> void:
	var was := live
	_part()
	if not guest:   # he may come back: the door stays open
		if was: Hud.tell("Your ally has left. They can join again")
		return
	if leaving: return
	var told := _begun
	leave()
	if told and menu: KsLobby.open("The connection to your ally was lost.", "coop")
	elif not told: lobby_said.emit("The connection was lost.", true)

# ============================================================================================ the guest's own save
func _lay_aside() -> void:
	if _snap != null: return
	_snap = Save.data; _dev0 = Save.dev_on
	var d: Dictionary = _snap.duplicate(true); d.run = null; d.runs = {}; d.checks = {}
	d.settings.intros = false
	Save.dev_on = true; Save.data = d
	Bus.emit("saveSwapped")

## his earnings reach the disk while the battle runs, so a crash takes a few seconds with it at most: when the game would have saved
## (new gear, a new arm: Save.persist), and every BANK_T seconds for the rest
const BANK_T := 5.0
var _bank_t := BANK_T
var _bank_due := false
func bank_soon() -> void: _bank_due = in_it and not _banking
func _bank_tick(dt: float) -> void:
	if not in_it: return
	_bank_t -= dt
	if _bank_t <= 0.0 or (_bank_due and _bank_t < BANK_T - 1.0): _bank()
var _banking := false

## what his captain has earned so far goes into his own save, and onto the disk
func _bank() -> void:
	if _snap == null: return
	_bank_t = BANK_T; _bank_due = false; _banking = true
	for k in EARNED: if Save.data.has(k): _snap[k] = Save.data[k].duplicate(true) if (Save.data[k] is Dictionary or Save.data[k] is Array) else Save.data[k]
	if _intros != null: _snap.settings.intros = _intros
	var d := Save.data; var on := Save.dev_on
	Save.data = _snap; Save.dev_on = _dev0; Save.persist()
	Save.data = d; Save.dev_on = on; _banking = false
var _intros: Variant = null

## out of the host's battle, his own save back; the line stays as it is
func _rest() -> void:
	if not in_it: return
	_part()
	leaving = true; Game.to_title(); leaving = false   # (Game.to_title comes to leave() otherwise)
	_bank()
	in_it = false
	Save.data = _snap; Save.dev_on = _dev0; _snap = null
	Castle.sim_p = null; Armory._pw = null
	Bus.emit("saveSwapped")
	Enemies.clear()

## the end of it, for host and guest
func leave() -> void:
	if leaving: return
	var played := in_it
	_part(); _rest()
	leaving = true
	KsNet.co = null
	if played: Game.to_title()   # (the title's numbers from his own save)
	queue_free()

# ============================================================================================ host: telling
func _born(e: Foe) -> void: _births.append(_card(e))
func _card(e: Foe) -> Array:
	return [e.uid & 0xffff, e.id, Battle.paths.find(e.path), snappedf(e.s, 0.01), snappedf(e.lane0, 0.01), e.hp_mul, e.spd_mul, e.scale, e.lk,
		int(e.warlord) | int(e.brute) << 1 | int(e.titan) << 2 | int(e.dread) << 3 | int(e.relic) << 4 | int(e.spawn_t > 0.0) << 5, e.heart_boss, e.wave_idx, snappedf(e.phase, 0.01),
		BOSS_KEYS.map(func(k): return e.boss_state[k]) if e.boss_state is Dictionary else []]

func _died(e: Foe, src: Variant) -> void:
	if not live: return
	var d := [e.uid & 0xffff, src == mate.src, e.die_type]
	if _rips.has(d[0]): d.append(_rips[d[0]]); _rips.erase(d[0])
	_deaths.append(d)

## births before deaths, both before the stream that no longer names them
func _flush() -> void:
	if _births.size(): link.say("born", _births); _births = []
	if _deaths.size(): link.say("died", _deaths); _deaths = []

func slip(e: Foe) -> void: _flush(); link.say("slip", e.uid & 0xffff)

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
	var r: Array = Towers.tower_recs().map(func(t): return {"plot": t.plot, "path": t.path, "vow": t.vow, "stars": t.stars, "enh": t.enh, "kp": float(int(t.kp / 5.0) * 5), "kills": int(t.kills / 5) * 5, "mode": t.mode, "modeSet": t.modeSet, "rally": t.rally, "dur": int(t.dur / 10.0) * 10, "spent": t.spent, "broken": World.plots[t.plot].tower.broken, "god": t.god})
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
static func _num(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)
## whatever comes in from the friend must not stop the host's battle
func _fits(what: String, d: Variant) -> bool:
	match what:
		"hits": return d is Array and d.all(func(h): return h is Array and h.size() == 8 and h[0] is int and _num(h[1]) and h[1] >= 0.0 and h[2] is String and _num(h[3]) and _num(h[4]) and (h[5] == null or h[5] is Vector3 and h[5].is_finite()) and h[6] is bool and h[7] is int)
		"shove": return d is Array and d.size() == 3 and d[0] is String and d[1] is int and _num(d[2])
		"fx": return KsShow.fits(d)
		"rips": return d is PackedFloat32Array and d.size() % 3 == 0 and d.size() <= 1200 and Array(d).all(_num)
		"who": return d is Array and d.all(func(u): return u is int)
		"tree": return d is Array and d.size() == 5 and d.all(_num)
		"wreck": return d is int and d >= 0 and d < World.plots.size()
		"look": return d is String and d.count("|") == 1
		"ask":
			if not (d is Array and d.size() == 2 and d[0] is String and d[1] is Array): return false
			var A: Array = d[1]
			match d[0]:
				"raise", "upgrade", "reset", "mode": return A.size() == 2 and A[0] is int and A[0] >= 0 and A[0] < World.plots.size() and A[1] is String
				"enhance", "repair", "god": return A.size() == 1 and A[0] is int and A[0] >= 0 and A[0] < World.plots.size()
				"od": return A.size() == 1 and _num(A[0])
				"spend": return A.size() == 1 and _num(A[0])
				"dare": return A.size() == 3 and A[0] is String and A[1] is int and A[2] is int
			return d[0] in ["drum", "walls"]
	return true

func _on_said(what: String, d: Variant) -> void:
	if not _fits(what, d) or (not guest and not live and what in ["hits", "shove", "ask", "fell", "who", "post", "pause", "look", "wreck", "tree", "fx", "rips"]): return
	if not guest and what in FOR_GUEST: return
	match what:
		"hello":   # host: a second captain knocks
			if not (d is int) or d != PROTO: link.say("other"); return
			if live: _part()
			# (Developer's World is no place to earn things)
			if not _battle_on() or Game.dev.on or Battle.state in ["victory", "defeat", "breach"] or Game._loading_up(): link.say("wait", Game.state == "battle"); return
			_said_castle = Castle.P.hash()
			link.say("welcome", {"realm": Battle.map_idx, "run": Battle.run_now(), "castle": Castle.P})
		"other": lobby_said.emit("Your friend has another version of the game. Both need the same one.", true)
		"wait":
			_met = true
			if in_it and not d: _rest()   # (between two battles he stays where he is)
			if menu and not in_it and not _resting: _resting = true; KsLobby.waiting()
			get_tree().create_timer(1.0).timeout.connect(_knock)
		"hop": if guest: _part(); _knock()
		"welcome": _enter(d)
		"ready":   # host: he stands on the field
			live = true; _said_look = ""; _recs = ""
			_births = []; _deaths = []
			for e in Enemies.list: if e.alive: _births.append(_card(e))
			if Battle.state == "wave": link.say("wave", [Battle.wave, Battle.wave_data])
			else: link.say("prep", [Battle.wave + 1, Battle.next_wave])
			_flush(); link.say("dare", Game.dares.state())
			_said_castle = 0; _said_walls = []; _begun = true
			Hud.tell("An ally stands beside you")
		"pause": paused_him = bool(d)
		"post": if d is int: _his_post(d)
		"look": mate.set_look(str(d), Game.scene)
		"fx": if live: mate.show.take(d, mate.now())   # (a version without these lets them pass)
		"rips": for i in d.size() / 3: _his_torn[int(d[i * 3])] = Vector3(d[i * 3 + 1], 0, d[i * 3 + 2])
		"wreck":   # the automaton he drove is wrecked: here too it is out until the next wave
			var t: Variant = World.plots[d].tower
			if t != null and t.branch == "A" and Possess.active != t:
				t.auto_dead = true; t.auto_hp = null
				if t.cap_unit and not t.cap_unit.dead: t.cap_unit.die()
		"hits":
			for h in d:
				var e: Variant = _foe(h[0])
				if e == null: continue
				var o := {}
				if h[3] > 0.0: o.crit = h[3]
				if h[4] > 0.0: o.shred = h[4]
				if h[5] != null: o.dir = h[5]
				if h[6]: o.dot = true
				elif h[7] == -1 and _his_torn.has(h[0]): o.rip = _his_torn[h[0]]
				var from: Variant = mate.src if h[7] == -1 else Keep.src if h[7] == -2 else World.plots[h[7]].tower if h[7] >= 0 and h[7] < World.plots.size() else null
				if from == null: continue
				if e.boss and h[7] == -1: stat.his += Bosses.cap_dmg(e, h[1], h[2], from, o)
				else: stat.his += Enemies.damage(e, h[1], h[2], from, o)
			_his_torn.clear()
		"shove":
			var e: Variant = _foe(d[1])
			if e != null:
				if d[0] == "knock": Combat.knock(e, d[2])
				else: Combat.stun(e, d[2])
		"tree": if live and World.fell: World.fell.felled_there(Vector2(d[0], d[1]), Vector2(d[2], d[3]), d[4])   # (a version without it lets it pass)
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
		"raise": if t == null and World.plots[a[0]].open and KsData.entry("towers", a[1]) != null: UI.tw.raise_tower(World.plots[a[0]], a[1])
		"upgrade": if t != null and a[1] in t.options(): UI.tw.upgrade(t, a[1])
		"enhance": if t != null: t.enhance()
		"repair": if t != null: t.buy_repair()
		"drum": Battle.call_wave()
		"walls": Walls.rebuild_all()
		"god": if t != null: Towers.ascend_god(t)
		"reset": if t != null and not taken(t) and t != Possess.active: UI.tw.reset_tower(t, a[1])
		"mode": if t != null and a[1] in UI.tw.TARGET_MODES: t.mode = str(a[1]); t.mode_set = true; t.target = null
		"dare": Game.dares.step_of(a[0], a[1], a[2])
		"od": if Game.swarm: Game.swarm.od_friend = Battle.total_time + clampf(a[0], 0.0, 30.0)
		"spend": Loot.gold = maxf(0.0, Loot.gold - maxf(0.0, a[0]))
	_rec_t = 0.0

# ============================================================================================ guest
var _resting := false
func _knock() -> void: if link.up and not live: link.say("hello", PROTO)

func _enter(d: Dictionary) -> void:
	if not (d.get("run") is Dictionary) or not (d.get("castle") is Dictionary): return
	_met = true; _begun = true; _resting = false
	if _intros == null: _intros = Save.settings().get("intros", true)
	_lay_aside(); in_it = true
	UI.choice_open = false; UI.choice_back = Callable()
	Castle.sim_p = d.castle; Castle.recalc()
	truth = true; Game.start_battle(clampi(int(d.realm), 0, 11), d.run); truth = false
	Enemies.clear(); net.clear(); by_id.clear()
	Captain.x += 2.5; Captain.z += 1.5
	live = true; link.say("ready")
	Hud.tell("You stand beside your ally. Gold and towers belong to you both")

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
				Enemies.kill(e, Captain.src if r[1] else null, {"no_split": true} if r.size() < 4 else {"no_split": true, "rip": r[3]})
		"wave":
			Battle.wave = d[0]; Battle.wave_data = d[1]; Battle.next_wave = {}; Battle.state = "wave"; Battle.wave_time = 0.0
			Battle.prep_started = true; Battle.started_first = true; Battle.od_left = Battle.od_charges(d[0])
			Enemies.set_menace(Battle.map_idx, d[0]); Bus.emit("waveStart", d[0], d[1])
		"prep":
			var was: String = Battle.state
			Battle.state = "between" if d[0] > 1 else "prep"; Battle.next_wave = d[1]; Battle.prep_started = true
			if was == "wave":
				Bus.emit("waveClear", d[0] - 1)
				if (d[0] - 1) % 10 == 0: Loot.owe("gear")   # (what a wave held leaves on the field is for each captain: Battle.wave_cleared)
				if (d[0] - 1) % 5 == 0: Loot.owe("arms")
				Loot.lay_owed(); _bank()
			Bus.emit("prep", d[0], d[1], Battle.between_t)
		"dare": Game.dares.show(d)
		"swarm", "swarmBroken":
			if what == "swarm" and int(d[1]) == 1: Battle.od_left = maxi(Battle.od_left, 1)
			Bus.emit(what, d[0], d[1])   # Game.swarm: the guest's horn and banner
		"slip": if by_id.has(d): _remove(by_id[d])   # the golden ram got away (Game.gold_ram)
		"held": Game.feats.host_paid = int(d)
		"towers": _towers(d)
		"castle":
			Castle.sim_p = d; Castle.recalc()
			while World.plots.filter(func(p): return p.post).size() < Castle.posts_n(): if World.add_post() == null: break   # bought in mid-battle
		"walls":
			for s in Walls.segs:
				var v: float = d[s.j]
				if v < 0.0 and not s.hole: Walls.open(s)
				elif v >= 0.0 and s.hole: Walls.close(s, true)
				if v >= 0.0: s.hp = s.max * v
		"blow":
			var e: Variant = by_id.get(d[0])
			if e != null and e.alive and Bosses.has_method("begin_blow"): Bosses.begin_blow(e, d[1], d[2], d[3].map(func(q): return {"x": q.x, "z": q.y}), d[4])
		"act":
			var e: Variant = by_id.get(d[0])
			if e != null and e.alive and e.boss_state is Dictionary:
				Bosses.act(e, e.boss_state, d[1], d[2].map(func(i): return World.plots[i].tower if i >= 0 and i < World.plots.size() else null).filter(func(t): return t != null and t.form), d[3])
		"victory":
			Battle.state = "victory"
			if d is Dictionary: Meta.add_cxp(float(d.get("cxp", 0)))
			_bank(); Bus.emit("victory", d)
		"defeat": _bank(); Battle.state = "defeat"; Captain.release_control(false); Bus.emit("defeat", d)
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
	if e.boss_state is Dictionary and c[13].size() == BOSS_KEYS.size():
		e.spd_mul = c[6]   # (Bosses.on_spawn has quickened it a second time)
		for i in BOSS_KEYS.size(): e.boss_state[BOSS_KEYS[i]] = c[13][i]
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
		n[2] = lerpf(n[2], clampf((s - n[0]) / gap, -18.0, 18.0), 0.4); n[0] = s; n[1] = b.decode_s16(o + 4) / 100.0; n[3] = clock
		var share := b[o + 6] / 255.0; var tot: float = e.max_hp + e.plate_max; var now: float = e.hp + e.plates
		n[4] = share
		var want := share * tot
		if absf(want - now) > 0.004 * tot:   # life: down at once, up only gently (his own last blow is still on its way there)
			if want < now or want - now > 0.25 * tot: e.plates = clampf(want - e.max_hp, 0.0, e.plate_max); e.hp = maxf(0.01, want - e.plates)
			else: e.hp = minf(e.max_hp, e.hp + (want - now) * 0.15)
		if b[o + 7] & 2: e.stagger_t = maxf(e.stagger_t, 0.12)
	if ask_.size(): link.say("who", ask_)

func _take_back(plot: int) -> void:
	if back_in[0] != plot: return
	if clock < back_in[1] and Possess.active == null and not Keep.active: Nb.do("Captain", "requestTower", [World.plots[plot].tower, {"player": true}])
	back_in = [-1, 0.0]

func _towers(recs: Array) -> void:
	for r in recs:
		if r.plot >= World.plots.size(): continue
		var t: Variant = World.plots[r.plot].tower
		if t != null and t.form and r.path.size() and not (t.form in r.path):   # torn down and begun anew
			if Possess.active == t: Possess.exit("foot")
			t.destroy(); t.form = null; Towers.list.erase(t); World.plots[r.plot].tower = null; t = null
		if t == null: Towers.restore_recs([r]); t = World.plots[r.plot].tower; Bus.emit("towerBuilt", t); Sfx.play("build", {"x": t.x, "z": t.z}); _take_back(r.plot); continue
		var form: String = r.path[-1] if r.path.size() else ""
		if t.form != form or t.vow != r.vow:
			var id: String = str(r.vow) if r.vow and t.vow != r.vow and t.form == form else form
			if t.choose(id): Bus.emit("towerUpgraded", t, t.level); Sfx.play("upgrade", {"x": t.x, "z": t.z, "level": t.level})
		if t.enh != r.enh or t.stars != r.stars: t.enh = r.enh; t.stars = r.stars; t.compute_stats(); t.build_modules()
		if t.god_on and not r.god: t.lose_god()
		t.kp = r.kp; t.spent = r.spent
		var more := int(r.get("kills", 0)) - int(t.kills)   # (his own count runs ahead of the host's word, never behind it)
		if more > 0: t.kills += more; t.wave_kills += more
		if not t.possessed: t.mode = r.mode; t.mode_set = r.modeSet
		if r.broken and not t.broken: t.damage_tower(1e12)
		elif t.broken and not r.broken: t.repair(1e12)
		if t.dur_max > 0.0 and not t.broken: t.dur = maxf(1.0, t.dur_max * r.dur / 100.0)
	for r in recs:   # one TITAN at a time: the old one gave it up above
		var t: Variant = World.plots[r.plot].tower if r.plot < World.plots.size() else null
		if t != null and r.god and not t.god_on: t.god_saved = true; t.check_god(true); t.god_saved = false; if t.god_on: t.god_fx()
