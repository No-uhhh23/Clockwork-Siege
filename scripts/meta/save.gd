extends Node
## Autoload `Save`: V6.2's SAVE (section 01 CORE "save data"), same shape and same rules, so a save code exported from the
## browser game ("KRKR1:...") imports here unchanged and the other way round.
##   Save.data            the SAVE object (Dictionary). Save.settings() is Save.data.settings.
##   Save.persist()       write it, to the save file being played (path_of(slot)). Skipped while Save.dev_on (Developer Mode).
##   Save.slot, FILES     the save files 1..FILES: play(n), create(n), copy(n), rename(n, t), erase(n), look(n) (the screen: scripts/ui/saves.gd).
##                        File 1 is the name the game has always used. Settings are the player's, not a file's: they come along.
##   Save.export_code() / Save.import_code(s) / Save.reset() / Save.new_game_plus() / Save.ngp() / Save.codex_add(kind, id)
## Emits Bus "saveSwapped" after a reset / import / New Game+ (V6.2's saveSwapped(): systems that cache powers forget them).

const SAVE_PATH := "user://karakuri.save.v1.json"
const SLOT_PATH := "user://karakuri.slot.json"   # which file was played last
const FILES := 6
const LABEL_MAX := 24
const SETTINGS_REV := 2
const SLOTS := ["weapon", "armor", "helmet", "banner", "boots"]

var data: Dictionary = {}
var slot := 1
var dev_on := false
var default_settings: Dictionary = {}
var _ngp_k: Dictionary = {}

func _init() -> void:
	default_settings = _json("res://data/default_settings.json", {})
	_ngp_k = _json("res://data/ngp.json", {"hp": 0.35, "budget": 0.25, "batter": 0.3, "gold": 2})
	# headless test scripts (--script) play on a fresh, memory-only save, so one test's rank-ups and charms never leak into
	# the next (pass --real-save to a script to use the real one)
	var args := OS.get_cmdline_args()
	if args.has("--script") and not OS.get_cmdline_user_args().has("--real-save"):
		dev_on = true
		data = fresh_save()
	else:
		slot = _last_slot()
		data = load_save()

static func _json(p: String, fb: Variant) -> Variant:
	if not FileAccess.file_exists(p):
		return fb
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return v if v != null else fb

func settings() -> Dictionary:
	return data.settings

func now_ms() -> float:
	return floor(Time.get_unix_time_from_system() * 1000.0)

static func fresh_gear() -> Dictionary:
	var sl := {}
	for s in SLOTS:
		sl[s] = {"r": -1, "u": 0, "tok": 0}
	return {"v": 2, "slots": sl, "found": {}}

func fresh_castle() -> Dictionary:
	return {"v": 1, "gv": 2, "relics": [], "buffs": {}, "works": {}, "asc": {}, "shop": {}, "seen": {}, "boon": {}, "luck": {}, "rlv": 0, "keep": {"tree": null, "picks": {}}}

func fresh_save() -> Dictionary:
	var st: Dictionary = default_settings.duplicate(true)
	st.rev = SETTINGS_REV
	return {
		"v": 1, "rank": 1, "cxp": 0, "unlocked": 1,
		"maps": {}, "relics": {"owned": [], "equipped": []}, "mastery": {},
		"gear": fresh_gear(), "seen": {},
		"codex": {"enemies": [], "forms": [], "vows": [], "intro": []},
		"stats": {"kills": 0, "playTime": 0, "battles": 0, "wins": 0, "bossKills": 0, "possessTime": 0, "overdrives": 0, "bestFree": 0},
		"tutorial": {}, "guide": {"done": {}}, "run": null, "runs": {}, "checks": {}, "capXp": 0, "created": now_ms(), "castle": fresh_castle(),
		"settings": st,
	}

static func _num(v: Variant, fb: float = 0.0) -> float:
	if v is int or v is float:
		return float(v) if is_finite(float(v)) else fb
	if v is bool:
		return 1.0 if v else 0.0
	if v is String and v.is_valid_float():
		return v.to_float()
	return fb

static func _arr_str(v: Variant) -> Array:
	var out := []
	if v is Array:
		for x in v:
			if x is String:
				out.append(x)
	return out

## a battle that says which realm and wave it is in (menus and the battle count with both)
static func _whole(r: Dictionary) -> bool:
	return [r.get("map"), r.get("wave")].all(func(v): return (v is int or v is float) and is_finite(float(v)) and v >= 0)

## V6.2 sanitizeSave(): fills gaps, clamps numbers, drops what can't be trusted, converts old gear.
func sanitize(d: Variant) -> Dictionary:
	var out := fresh_save()
	if not (d is Dictionary):
		return out
	for k in d:
		out[k] = d[k]
	var st: Dictionary = default_settings.duplicate(true)
	if d.get("settings") is Dictionary:
		for k in d.settings:
			st[k] = d.settings[k]
	out.settings = st
	if _num(st.get("rev"), 1) < SETTINGS_REV:
		st.autoWave = false; st.fullscreen = true; st.rev = SETTINGS_REV
	out.rank = clampi(int(floor(_num(out.rank, 1))), 1, 99) if _num(out.rank, 1) >= 1 else 1
	out.cxp = maxf(0.0, _num(out.cxp))
	out.capXp = maxf(0.0, _num(out.get("capXp")))
	out.ngp = clampi(int(floor(_num(out.get("ngp")))), 0, 99)
	out.ngReady = bool(out.get("ngReady", false))
	out.unlocked = clampi(int(floor(_num(out.unlocked, 1))), 1, 12) if _num(out.unlocked, 1) >= 1 else 1
	if not (out.maps is Dictionary): out.maps = {}
	if not (out.relics is Dictionary): out.relics = {"owned": [], "equipped": []}
	if not (out.relics.get("owned") is Array): out.relics.owned = []
	if not (out.relics.get("equipped") is Array): out.relics.equipped = []
	if not (out.mastery is Dictionary): out.mastery = {}
	out.gear = convert_gear(out.gear if out.gear is Dictionary else {})
	if not (out.seen is Dictionary): out.seen = {}
	var cx: Dictionary = out.codex if out.codex is Dictionary else {}
	out.codex = {"enemies": cx.get("enemies") if cx.get("enemies") is Array else [], "forms": cx.get("forms") if cx.get("forms") is Array else [],
		"vows": cx.get("vows") if cx.get("vows") is Array else [], "intro": _arr_str(cx.get("intro"))}
	for id in out.codex.intro:   # until Dec 24 no foe ever got its page: those he was introduced to have been met
		if not out.codex.enemies.has(id): out.codex.enemies.append(id)
	var stats: Dictionary = fresh_save().stats
	if out.stats is Dictionary:
		for k in out.stats:
			stats[k] = out.stats[k]
	for k in stats:
		stats[k] = maxf(0.0, _num(stats[k]))
	out.stats = stats
	if not (out.tutorial is Dictionary): out.tutorial = {}
	if not (out.guide is Dictionary) or not (out.guide.get("done") is Dictionary): out.guide = {"done": {}}
	if out.run != null and (not (out.run is Dictionary) or _num(out.run.get("v")) != 4 or not _whole(out.run)):
		out.run = null   # runs from before the castle carried over can't resume
	var cks: Dictionary = out.checks if out.get("checks") is Dictionary else {}   # (Battle.check_wave)
	out.checks = {}
	for k in cks:
		if cks[k] is Dictionary and _num(cks[k].get("v")) == 4 and _whole(cks[k]) and cks[k].get("stats") is Dictionary and _num(cks[k].get("wave")) > 0: out.checks[k] = cks[k]
	var rs: Dictionary = out.runs if out.get("runs") is Dictionary else {}   # (Battle.run_of: one battle a realm, laid aside)
	out.runs = {}
	for k in rs:
		if k is String and rs[k] is Dictionary and _num(rs[k].get("v")) == 4 and _whole(rs[k]) and rs[k].map < 12: out.runs[k] = rs[k]
	# batch 3: the castle grows across the whole campaign, so older campaigns start over (gear, rank and stats stay)
	var cs: Variant = d.get("castle") if d.get("castle") is Dictionary else null
	if cs == null:
		out.unlocked = 1; out.maps = {}; out.run = null; out.runs = {}; out.checks = {}
	var c := {"v": 1, "relics": _arr_str(cs.get("relics")) if cs else [], "buffs": {}, "works": {}, "asc": {}, "shop": {}, "seen": {}, "boon": {}, "luck": {},
		"rlv": maxf(0.0, _num(cs.get("rlv")) if cs else 0.0)}
	var tree: Variant = null
	var picks := {}
	if cs and cs.get("keep") is Dictionary:
		var kp: Dictionary = cs.keep
		if kp.get("tree") in ["gun", "tesla", "throne"]:
			tree = kp.tree
		if kp.get("picks") is Dictionary:
			for tr in ["gun", "tesla", "throne"]:
				if kp.picks.get(tr) is Dictionary:
					picks[tr] = {}
					for k in ["2", "3", "4", "5"]:
						if kp.picks[tr].get(k) in ["a", "b"]:
							picks[tr][k] = kp.picks[tr][k]
	c.keep = {"tree": tree, "picks": picks}
	for k in ["buffs", "works", "asc", "shop", "seen", "boon", "luck"]:
		if cs and cs.get(k) is Dictionary:
			for id in cs[k]:
				var v := int(floor(_num(cs[k][id])))
				if v > 0:
					c[k][id] = v
	# batch 35: Gap Cannons went from 4-8 guns a level to 2: an old save keeps exactly the guns it had
	if not (cs and _num(cs.get("gv")) >= 2) and c.asc.get("gun", 0) > 0:
		var L := mini(12, c.asc.gun)
		c.asc.gun = (mini(L, 4) * 4 + mini(maxi(L - 4, 0), 6) * 8 + mini(maxi(L - 10, 0), 2) * 8) / 2
	c.gv = 2
	c.posts = clampi(int(floor(_num(cs.get("posts")) if cs else 0.0)), 0, 16)
	out.castle = c
	return out

## V6.2 convertGear(): v2 gear is clamped; old named gear becomes rarity unlocks + tokens (nothing wasted).
## (V6.2 clamped u to 60 on load although GEAR_MAX is 300 since batch 37, so New Game+ levels past +60 were lost on reload; kept here up to GEAR_MAX.)
func convert_gear(gr: Dictionary) -> Dictionary:
	var out := fresh_gear()
	var gmax := int(_json("res://data/gear_max.json", 300))
	if _num(gr.get("v")) == 2 and gr.get("slots") is Dictionary:
		for s in out.slots:
			var o: Dictionary = gr.slots.get(s) if gr.slots.get(s) is Dictionary else {}
			var r := -1 if o.get("r") == null else clampi(int(_num(o.r)), -1, 4)
			out.slots[s] = {"r": r, "u": clampi(int(_num(o.get("u"))), 0, gmax), "tok": maxi(0, int(_num(o.get("tok")))), "tq": clampi(int(_num(o.get("tq"))), 0, 9999)}
		if gr.get("found") is Dictionary:
			for m in gr.found:
				var f: Variant = gr.found[m]
				if not (f is Dictionary) or not (m is String) or m.length() > 24:
					continue
				out.found[m] = {}
				for s in out.slots:
					var v := int(_num(f.get(s)))
					if v > 0:
						out.found[m][s] = clampi(v, 0, 9)
		return out
	var OLD := {"kurogane": "weapon|2", "tsukiba": "weapon|2", "reikyu": "weapon|2", "raiko": "weapon|3", "hyakushi": "weapon|3", "kagutsuchi": "weapon|4",
		"urushido": "armor|2", "kozane": "armor|2", "shinobi": "armor|2", "karakurido": "armor|3", "kamiori": "armor|3", "ryurin": "armor|4",
		"mikazuki": "helmet|2", "kuwagata": "helmet|2", "tabigasa": "helmet|2", "onimen": "helmet|3", "tengumen": "helmet|3", "kinshachi": "helmet|4",
		"senbata": "banner|2", "noren": "banner|2", "senbazuru": "banner|2", "furinkazan": "banner|3", "hachiman": "banner|3", "saigo": "banner|4"}
	for id in (gr.get("owned") if gr.get("owned") is Array else []):
		if not OLD.has(id):
			continue
		var p: PackedStringArray = OLD[id].split("|")
		var r := int(p[1])
		var S: Dictionary = out.slots[p[0]]
		S.r = maxi(S.r, r)
		S.tok += [1, 1, 2, 4, 6][r]
	return out

# ---------------- the save files ----------------
static func path_of(n: int) -> String:
	return SAVE_PATH if n == 1 else SAVE_PATH.replace(".json", ".slot%d.json" % n)

## what file n holds: a Dictionary, null when there is none, false when it is damaged, true when it can't be opened (another program holds it)
static func _read(n: int) -> Variant:
	var p := path_of(n); var main := FileAccess.file_exists(p)
	if main:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null: return true
		var d: Variant = _parse(f.get_as_text())
		if d is Dictionary: return d
	p += ".tmp"   # (cut off between writing and renaming: the whole save is in here)
	var g := FileAccess.open(p, FileAccess.READ) if FileAccess.file_exists(p) else null
	var t: Variant = _parse(g.get_as_text()) if g else null
	return t if t is Dictionary else false if main else null
static func _parse(t: String) -> Variant:   # (JSON.parse_string reports a damaged file as an engine error)
	var j := JSON.new()
	return j.data if j.parse(t) == OK else null

func used(n: int) -> bool:
	return n == slot or FileAccess.file_exists(path_of(n)) or FileAccess.file_exists(path_of(n) + ".tmp")

func _last_slot() -> int:
	var d: Variant = _json(SLOT_PATH, {})
	var n := int(_num(d.get("slot"), 1)) if d is Dictionary else 1
	if n < 1 or n > FILES or not used(n):
		n = 1
		for i in range(FILES, 0, -1): if used(i): n = i
	return n

## The file played last. One that can't be read is never written over: a new game goes into an empty place beside it, and the title says so.
var trouble := 0      # the file that could not be read at the start
var _shut := false    # nowhere to write: nothing is saved
func load_save() -> Dictionary:
	var d: Variant = _read(slot); var tries := 0
	while d is bool and d and tries < 10:   # held by a backup or a virus scanner for a moment
		OS.delay_msec(100); tries += 1; d = _read(slot)
	if d is Dictionary: return sanitize(d)
	if d == null: return fresh_save()
	trouble = slot
	push_warning("Save: can't read " + path_of(slot))
	var to := free_slot()
	if to:
		slot = to
		if not d: _put(SLOT_PATH, JSON.stringify({"slot": to}))   # (only held: the next start tries it again)
		return fresh_save()
	for i in range(1, FILES + 1):
		var o: Variant = _read(i)
		if o is Dictionary: slot = i; return sanitize(o)
	_shut = true
	return fresh_save()

## plain letters only: those are drawn ahead (KsGlyphs)
static func _letters(t: String) -> String:
	var o := ""
	for c in t: if c.unicode_at(0) >= 32 and c.unicode_at(0) < 127: o += c
	return o
func _label(t: Variant) -> String:
	return _letters(t).strip_edges().left(LABEL_MAX) if t is String else ""

## the name shown for file n
func title_of(n: int, d: Dictionary) -> String:
	var l := _label(d.get("label"))
	return l if l != "" else "Save %d" % n

## for the screen: {used, bad, data, time (unix, of the last write)}
func look(n: int) -> Dictionary:
	var d: Variant = data if n == slot else _read(n); var p := path_of(n)
	return {"used": used(n), "held": d is bool and d, "bad": used(n) and not (d is Dictionary), "data": data if n == slot else sanitize(d) if d is Dictionary else {},
		"time": FileAccess.get_modified_time(p) if FileAccess.file_exists(p) else 0}

## go on in file n. false: nothing changed
func play(n: int) -> bool:
	if dev_on or n == slot or n < 1 or n > FILES: return false
	var d: Variant = _read(n)
	return _go(n, sanitize(d)) if d is Dictionary else false

## a new game in the empty file n
func create(n: int) -> bool:
	if dev_on or n < 1 or n > FILES or used(n): return false
	return _go(n, fresh_save())

func _go(n: int, d: Dictionary) -> bool:
	persist(); flush()
	d.settings = data.settings
	if not _put(path_of(n), JSON.stringify(d)): return false
	slot = n; data = d; trouble = 0; _shut = false
	_put(SLOT_PATH, JSON.stringify({"slot": n}))
	swapped()
	return true

func free_slot() -> int:
	for i in range(1, FILES + 1): if not used(i): return i
	return 0

## file n once more, in the first empty one. Returns its number (0: no room, or not readable)
func copy(n: int) -> int:
	var to := free_slot()
	if dev_on or to == 0: return 0
	var d: Variant = data if n == slot else _read(n)
	if not (d is Dictionary): return 0
	var c: Dictionary = d.duplicate(true)
	c.label = title_of(n, d).left(LABEL_MAX - 5) + " copy"
	return to if _put(path_of(to), JSON.stringify(c)) else 0

func rename(n: int, t: String) -> bool:
	if dev_on: return false
	if n == slot:
		data.label = _label(t)
		return persist()
	var d: Variant = _read(n)
	if not (d is Dictionary): return false
	d.label = _label(t)
	return _put(path_of(n), JSON.stringify(d))

## never the one being played. The last file erased from each place stays on the disk beside it (.erased)
func erase(n: int) -> bool:
	if dev_on or n == slot or not used(n): return false
	var p := path_of(n)
	if not FileAccess.file_exists(p): return DirAccess.remove_absolute(p + ".tmp") == OK
	if FileAccess.file_exists(p + ".tmp"): DirAccess.remove_absolute(p + ".tmp")
	return DirAccess.rename_absolute(p, p + ".erased") == OK

## never a half-written file
static func _put(p: String, s: String) -> bool:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: push_warning("Save: can't write " + p); return false
	f.store_string(s)
	var ok := f.get_error() == OK
	f.close()
	if not ok or DirAccess.rename_absolute(p + ".tmp", p) != OK: push_warning("Save: write failed"); return false
	return true

func persist() -> bool:
	if dev_on:
		if KsNet.co: KsNet.co.bank_soon()   # (a co-op guest plays on a copy: his earnings go into his own save)
		return true
	if _shut: return false
	var s := JSON.stringify(data)
	_mx.lock()
	_pending = s
	var idle := not _writing
	_writing = true
	_mx.unlock()
	if idle:
		if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)   # (the last one has already finished: this only lets go of it)
		_task = WorkerThreadPool.add_task(_write_loop, true, "save")
	return true

## The disk part runs on a worker: the game saves as every wave starts, and a slow disk, OneDrive or a virus scanner would hold
## up that frame. Only the newest text is written; saves made meanwhile replace the waiting one.
var _mx := Mutex.new()
var _pending := ""
var _writing := false
var _task := -1
func _write_loop() -> void:
	while true:
		_mx.lock()
		var s := _pending
		_pending = ""
		if s == "": _writing = false
		_mx.unlock()
		if s == "": return
		_put(path_of(slot), s)   # (slot only changes after a flush: _go)

## wait until the last save is on disk (quitting)
func flush() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1

func _exit_tree() -> void: flush()

## Same code as V6.2's exportSave(): "KRKR1:" + base64(UTF-8 JSON).
func export_code() -> String:
	return "KRKR1:" + Marshalls.utf8_to_base64(JSON.stringify(data))

func import_code(code: String) -> bool:
	var s := code.strip_edges()
	if s.begins_with("KRKR1:"):
		s = s.substr(6)
	for w in [" ", "\n", "\r", "\t"]: s = s.replace(w, "")   # (a code sent through a chat may come in several lines)
	if s == "" or s.length() % 4 or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(s) == null: return false   # (not a code at all: the engine would log an error)
	var txt := Marshalls.base64_to_raw(s).get_string_from_utf8()
	var j := JSON.new()
	var d: Variant = j.data if txt != "" and j.parse(txt) == OK else null
	if not (d is Dictionary) or not (d.get("rank") is float or d.get("rank") is int):
		return false
	var name_was := _label(data.get("label"))
	data = sanitize(d)
	if _label(data.get("label")) == "" and name_was != "": data.label = name_was
	persist()
	swapped()
	return true

func reset() -> void:
	var keep: Dictionary = data.settings.duplicate(true); var name_was := _label(data.get("label"))
	data = fresh_save()
	data.settings = keep
	if name_was != "": data.label = name_was
	persist()
	swapped()

func swapped() -> void:
	Bus.emit("saveSwapped")

# ---- batch 30: New Game+ ----
func ngp() -> int:
	return int(data.get("ngp", 0))

## true when NG+ applies (not in the title attract)
func ngp_on() -> bool:
	var B := get_node_or_null("/root/Battle")
	return ngp() > 0 and not (B != null and B.get("attract"))

func ngp_k(k: String) -> float:
	return 1.0 + float(_ngp_k.get(k, 0)) * ngp() if ngp_on() else 1.0

func new_game_plus() -> void:
	data.ngp = ngp() + 1; data.ngReady = false
	data.unlocked = 1; data.maps = {}; data.run = null; data.runs = {}; data.checks = {}; data.capXp = 0
	data.castle = fresh_castle()
	persist()
	swapped()

func codex_add(kind: String, id: String) -> bool:
	var arr: Variant = data.codex.get(kind)
	if arr is Array and not arr.has(id):
		arr.append(id)
		return true
	return false
