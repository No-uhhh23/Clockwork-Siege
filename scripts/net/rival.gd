class_name KsRival
extends Node
## Rival Castles. Two castles on the same realm, each in its own copy of the game (or the other one is the computer,
## KsRivalBot). Waves come by the clock on both sides; the purse buys tower reinforcements or a pack of foes for the rival; the first castle
## to fall loses. Only small messages cross the wire (a pack, "I have fallen", and twice a second how it stands), so the line hardly matters.
## The campaign's save is laid aside while it runs, as Developer Mode does, and put back at the end: nothing from here is ever written to it.

const R := preload("res://scripts/net/rival_rules.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

signal over(won: bool)
signal pack_sent(k: int)
signal lobby_said(text: String, bad: bool)   # before a match with a friend (KsLobby)

const PROTO := 1                 # raise it when the messages or the numbers of a match change: two different games must not meet

const RIVALS := [["Apprentice", 0.75, "Slow to reinforce towers", "#9be37a"], ["Clockmaker", 1.0, "Balances towers and packs", "#ffd27a"], ["Shogun", 1.2, "Leaves few gaps", "#ff8f7a"]]
const RULES := [["m_castle", "#9be37a", "Both castles face the same waves. The first to fall loses."],
	["c_purse", "#ffd27a", "Gold makes your towers stronger, or sends a pack of foes at your rival."],
	["m_up", "#9be37a", "Every pack you send also raises your pay for the rest of the match."]]

var where := "alone"
var link: KsNetLink = null
var bot: KsRivalBot = null       # the computer rival
var realm := 0
var n := 0                       # the wave of the match
var clock := 0.0                 # to the next one
var T := 0.0
var on := false
var purse := R.Purse.new()
var him := {"share": 1.0, "n": 0, "foes": 0, "income": 0, "sent": 0}
var coming: Array = []           # packs on their way here: {k, t, gate, from}
var won: Variant = null
var log_: Array = []             # a line a wave (balance runs)
var skill := 1.0                 # of the computer rival
var _worn := 1.0
var _skill_set := false
var gone := false                # the friend left
var leaving := false             # on the way out (Game.to_title comes here first)
var _snap: Variant = null
var _stat_t := 0.0
var _ping_t := 0.0
var _kill0 := 0
var _met := false                # a friend is there and has the same game
var _ready_me := false           # both maps must stand before the clock starts
var _ready_him := false          # (cleared where "go" is said or heard: on a bad line "go" and "ready" can come in one packet, before begin)
var _again_me := false; var _again_him := false
var _port := KsNet.PORT
var ui: KsRivalHud = null
var first := false               # his first match: a few hints on the way
var best_new := false            # this win was his quickest against this rival

func setup(w: String, a: Dictionary) -> void:
	where = w if w != "" else "alone"
	realm = clampi(int(a.get("realm", "2")) - 1, 0, 11)
	if a.has("skill"): skill = float(a.skill); _skill_set = true
	_port = int(a.get("port", str(KsNet.PORT)))
	process_mode = Node.PROCESS_MODE_PAUSABLE if where == "alone" else Node.PROCESS_MODE_ALWAYS
	process_priority = 50

func _ready() -> void:
	if where == "test": return   # (tests/rival_match.gd carries the messages itself)
	if where != "alone":
		link = KsNetLink.new(); link.name = "Link"; add_child(link)
		link.said.connect(_on_said); link.blob.connect(_on_blob)
		link.joined.connect(func(): link.say("hi", PROTO))
		link.left.connect(_gone); link.failed.connect(func(): lobby_said.emit("No answer from there. Is your friend waiting as host?", true))
		var e := link.open(where, _port)
		if e != OK: lobby_said.emit.call_deferred("The connection could not be opened (%s)." % error_string(e), true)
	else: _when_ready()

## who to face; closing the question goes back to the title
func _when_ready() -> void:
	while Game.state != "title" or Game._loading_up(): await get_tree().process_frame
	if _skill_set: begin(); return
	var cards := []
	var best: Dictionary = _record(Save.data).best
	for i in RIVALS.size():
		var c: Array = RIVALS[i]
		cards.append({"name": c[0], "desc": c[2], "col": c[3], "ico": "m_castle", "tag": "Beaten in " + Kit.fmt_time(best[str(i)]) if best.has(str(i)) else "Not beaten yet"})
	UI.choice("Rival Castles", "", cards, func(i): skill = RIVALS[i][1]; begin(),
		{"rules": RULES, "label": "Play a friend", "ico": "m_rank", "go": func(): KsLobby.open("", "rival")})
	UI.choice_back = leave

## a fresh, equal start for both: nobody brings his campaign's castle, gear or level
func begin() -> void:
	if _snap == null: _snap = Save.data
	if UI.mode == "result": UI.clear()
	UI.choice_open = false; UI.choice_back = Callable()
	first = _record(_snap).n == 0; best_new = false
	_ready_me = false; _again_me = false; _again_him = false
	Save.dev_on = true
	var S: Dictionary = Save.fresh_save()
	S.settings = (_snap.settings as Dictionary).duplicate(true)
	S.settings.intros = false; S.settings.tips = false; S.settings.autoWave = false; S.settings.hints = false
	S.story = {"intro": KsStory.VER}; S.unlocked = 12
	S.castle = Castle.expected_castle(maxi(1, realm), false)
	S.capXp = 0.0
	for l in range(1, 6): S.capXp += Captain.cap_lv_need(l)
	Save.data = S
	Bus.emit("saveSwapped")
	Castle.sim_p = null
	Armory._pw = null
	n = 0; T = 0.0; clock = R.FIRST_T; won = null; _worn = 1.0; coming.clear(); purse = R.Purse.new(); log_.clear()
	him = {"share": 1.0, "n": 0, "foes": 0, "income": roundi(R.base(1)), "sent": 0}
	Game.start_battle(realm, null)
	Loot.gold = R.PURSE0
	Battle.prep_started = true; Battle.state = "between"; Battle.unlock_idx = 1; Battle.grant_rights(3)
	if where == "alone": bot = KsRivalBot.new("mixed", randi(), skill)
	if ui: ui.queue_free()
	ui = KsRivalHud.new(); ui.setup(self); Hud.root.add_child(ui)
	ui.face_off()
	on = true

# ------------------------------------------------------------------------------------------------ hooks in Battle (see KsNet)
## Battle.update calls this first, once a step
func step(dt: float) -> void:
	if not on: return
	if link:
		if not _ready_me: _ready_me = true; link.say("ready")
		if not _ready_him: Battle.between_t = maxf(3.0, clock); return
		dt += clampf(float(him.get("T", 0.0)) - T - 0.25, 0.0, dt * 0.25)   # behind the friend's clock (a slow machine): this one hurries a little
	T += dt; clock -= dt
	Battle.between_t = maxf(3.0, clock); Battle.bonus_t = 0.0   # (the drum is the clock's)
	Battle.hearts = Battle.CAP_HEARTS
	_worn = minf(_worn + R.MEND / R.WAVE_T * dt, 1.0)   # the masons are slow here (Battle mends far more after a wave)
	if my_share() > _worn: Battle.gate = _worn * Battle.gate_max
	_worn = my_share()
	if clock <= 0.0: _next_wave()
	for i in range(coming.size() - 1, -1, -1):
		var c: Dictionary = coming[i]; c.t -= dt
		if c.t <= 0.0: coming.remove_at(i); _arrive(c)
	_ping_t -= dt
	if coming.size() and _ping_t <= 0.0:
		_ping_t = 0.7
		for c in coming: var p := Game.sector_point(c.gate); Hud.pings.append({"x": p.x, "z": p.y, "t": 0.0, "col": Color("#ff3a2a")})
	if bot:
		bot.step(dt, self)
		if bot.share <= 0.0: _end(true)

func _next_wave() -> void:
	n += 1; clock = R.WAVE_T
	if n > 1: _line()
	Loot.add_gold(purse.income(n), 0, 0, true)
	purse.wave()
	Waves.siege.P = R.swell(n)
	if Battle.state == "wave": Battle.grant_rights(1)   # the last wave still stands: the builders work all the same
	Battle.wave = R.camp_wave(n) - 1
	Battle.next_wave = {}
	Battle.start_wave()
	_fewer()
	if bot: bot.wave(n)

## the field holds 400 foes smoothly: what would come on top of that comes as fewer, tougher ones, worth the same
const FIELD := 380
func _fewer() -> void:
	var left := 0
	for s in Battle.spawners: left += int(s.left)
	var room := maxi(40, FIELD - Enemies.list.size())
	if left <= room: return
	var f := float(room) / left
	for s in Battle.spawners:
		var was := int(s.left)
		if was < 2: continue
		s.left = maxi(1, roundi(was * f)); s.hp_mul = float(s.hp_mul) * was / s.left

func hp_now() -> float: return maxf(1.0, Battle.wave_hp)
func my_share() -> float: return clampf(Battle.gate / maxf(1.0, Battle.gate_max), 0.0, 1.0)

func lost() -> void:
	if not on: return
	if link: link.say("fallen")
	_end(false)

# ------------------------------------------------------------------------------------------------ packs
func can_send(k: int) -> bool: return on and n >= 1 and Loot.gold >= purse.price(k, n)
func send(k: int) -> bool:
	if not can_send(k): return false
	Loot.gold -= purse.price(k, n)
	purse.bought(k, n)
	if bot: bot.hit(k, n)
	if link: link.say("pack", k)
	pack_sent.emit(k)
	if ui: ui.sent(k)
	return true

func receive(k: int) -> void:
	var g: Array = Waves.active_gates(realm, maxi(1, Battle.wave))
	coming.append({"k": k, "t": R.WARN, "gate": int(g[randi() % g.size()]) if g.size() else 0})
	him.sent += 1; _ping_t = 0.0
	Sfx.play("horn")
	if ui: ui.warn(k)

func _arrive(c: Dictionary) -> void:
	var gs: Array = Battle.wave_data.get("groups", [])
	if gs.is_empty(): return
	var P: Dictionary = R.PACKS[c.k]
	var by := gs.duplicate(); by = by.filter(func(g): return not bool(Enemies.traits_of(Enemies.def_of(g.id)).get("kite", false)))
	if by.is_empty(): by = gs.duplicate()
	by.sort_custom(func(a, b): return Waves.total_hp(a.id) < Waves.total_hp(b.id))
	var id: String = by[0].id if c.k == 0 else by[-1].id
	var want: float = hp_now() * P.load
	var one: float = maxf(1.0, Waves.total_hp(id) * float(Battle.wave_data.hp_mul))
	var m := 1 if c.k == 2 else clampi(roundi(want / one), 6 if c.k == 0 else 2, 36 if c.k == 0 else 10)
	Battle.spawners.append({"id": id, "left": m, "gap": 0.22 if c.k == 0 else 0.9, "t": 0.0, "gate": c.gate, "hp_mul": float(Battle.wave_data.hp_mul) * want / (one * m),
		"spd_mul": Battle.wave_data.spd_mul, "wave": Battle.wave, "warlord": c.k == 2, "lk": R.LEAN})
	_fewer()

# ------------------------------------------------------------------------------------------------ the wire
func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 1e-3)
	if link: link.tick(dt)
	if not on: return
	if bot: him.share = bot.share; him.n = n; him.foes = bot.foes(); him.income = bot.purse.income(maxi(1, n))
	if link:
		_stat_t -= dt
		if _stat_t <= 0.0:
			_stat_t = 0.5
			link.stream(0, var_to_bytes([my_share(), n, Enemies.list.size(), purse.income(maxi(1, n)), T]))
		if get_tree().paused: get_tree().paused = false   # nobody can stop the friend's time: menus stay open over a running battle
		if Game.paused: Game.paused = false
	if Game.speed != 1 and where != "alone": Game.speed = 1

func _on_blob(_k: int, b: PackedByteArray) -> void:
	var a: Variant = bytes_to_var(b)
	if not (a is Array) or a.size() != 5 or not a.all(func(v): return (v is float or v is int) and is_finite(v)): return   # (whatever comes in must not stop the game)
	him.share = clampf(a[0], 0.0, 1.0); him.n = int(a[1]); him.foes = int(a[2]); him.income = int(a[3]); him.T = float(a[4])
func _on_said(what: String, d: Variant) -> void:
	match what:
		"hi":
			if not (d is int) or d != PROTO: lobby_said.emit("Your friend has another version of the game. Both need the same one.", true); return
			_met = true
			if where == "host": _go()
		"go": if _met and where != "host" and not on and d is int: _ready_him = false; realm = clampi(d, 0, 11); begin.call_deferred()
		"ready": _ready_him = true
		"pack": if on and d is int and d >= 0 and d < 3 and coming.size() < 40: receive(d)
		"fallen": _end(true)
		"again":
			if not on and won != null: _again_him = true; _rematch()

func _go() -> void: _ready_him = false; link.say("go", realm); begin.call_deferred()

## the friend's copy is gone: a match under way is won, a rematch is off
func _gone() -> void:
	if on: gone = true; _end(true)
	elif _snap == null: lobby_said.emit("The connection was lost.", true)
	elif ui: gone = true; ui.lost_friend()

func _unhandled_key_input(ev: InputEvent) -> void:
	if not on or not ev.pressed or ev.echo or UI.mode != "none" or UI.choice_open: return
	for k in 3:
		if ev.physical_keycode == OS.find_keycode_from_string(R.PACKS[k].key):
			Sfx.play("ui" if send(k) else "deny")
			if ui: ui.pressed(k)
			get_viewport().set_input_as_handled()

# ------------------------------------------------------------------------------------------------ the end
func _line() -> void:
	log_.append({"n": n - 1, "me": snappedf(my_share(), 0.01), "him": snappedf(him.share, 0.01), "gold": int(Loot.gold), "earn": int(Battle.stats.gold), "sent": purse.sent, "extra": int(purse.extra), "foes": Enemies.list.size(),
		"kills": Battle.stats.kills - _kill0, "towers": Towers.list.size(), "enh": Towers.list.reduce(func(a, t): return a + t.enh, 0)})
	_kill0 = Battle.stats.kills

func _end(win: bool) -> void:
	if not on: return
	on = false; won = win
	if win and not gone: him.share = 0.0
	_line(); _keep(win)
	Battle.state = "victory" if win else "defeat"   # (the steps stop)
	if win: Music.victory()   # (the campaign's own fanfare; there is no sound of that name)
	else: Music.defeat()
	over.emit(win)
	if ui: ui.result(win)

## who stands on the other side, for the screen
func rival_i() -> int:
	for i in RIVALS.size(): if bot and is_equal_approx(RIVALS[i][1], skill): return i
	return -1
func rival_name() -> String: return RIVALS[rival_i()][0] if rival_i() >= 0 else "Rival"

## matches played and the quickest win against each computer rival: the one thing a match leaves in his own save
static func _record(d: Variant) -> Dictionary:
	var r: Variant = d.get("rival") if d is Dictionary else null
	var ok: bool = r is Dictionary and r.get("best") is Dictionary and (r.get("n") is float or r.get("n") is int)
	return {"n": int(r.n), "best": r.best.duplicate()} if ok else {"n": 0, "best": {}}
func _keep(win: bool) -> void:
	if not (_snap is Dictionary): return
	var r := _record(_snap); r.n += 1
	var k := str(rival_i())
	if win and k != "-1" and T < float(r.best.get(k, INF)): r.best[k] = snappedf(T, 0.1); best_new = true
	_snap.rival = r
	var d := Save.data; var was := Save.dev_on
	Save.data = _snap; Save.dev_on = Game.dev._was_dev_save(); Save.persist()
	Save.data = d; Save.dev_on = was

func again() -> void:
	if where == "alone": begin()
	elif link and link.up and not on:
		_again_me = true; link.say("again")
		if ui: ui.waiting()
		_rematch()

## the choice of rivals once more
func other() -> void:
	var G := Game
	leave(); KsNet.play_rival.call_deferred(G)

func _rematch() -> void:
	if _again_me and _again_him and where == "host": _go()

## back to the title with the campaign's own save, as it was. Only settings he changed in the pause menu come along.
const MATCH_ONLY := ["intros", "tips", "autoWave", "hints"]
func begun() -> bool: return _snap != null
func fell() -> void: pass   # his captain was struck down (KsBossRun counts it)
func title() -> String: return "Rival Castles · wave %d" % n
func leave() -> void:
	if leaving: return
	leaving = true; on = false
	var played := begun()
	if ui and is_instance_valid(ui): ui.queue_free()
	if _snap is Dictionary:
		Game.to_title()
		var st: Dictionary = (Save.data.settings as Dictionary).duplicate(true)
		for k in MATCH_ONLY:
			if _snap.settings.has(k): st[k] = _snap.settings[k]
			else: st.erase(k)
		var changed: bool = st.hash() != _snap.settings.hash()
		_snap.settings = st
		Save.data = _snap; _snap = null
		Save.dev_on = Game.dev._was_dev_save()
		Castle.sim_p = null; Armory._pw = null
		Bus.emit("saveSwapped")
		if changed: Save.persist()
	KsNet.rival = null
	if played: Game.to_title()   # the title's numbers from his own save again
	else: UI.title()
	queue_free()
