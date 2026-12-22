extends SceneTree
## Headless audio check (brief 6): every V6.2 sound name has a baked sound, every Bus event that had a sound plays one,
## stingers exist for every track, and the music director starts, moves between cues on the battle's pace and ends.
## Run: godot --headless --path . --script tests/audio_test.gd     (prints AUDIO PASS / AUDIO FAIL)

## Every name V6.2's SFX table answered to (Object.keys(SFX) in V6.2's page).
const V62_SOUNDS := ["ui", "select", "confirm", "deny", "unlock", "coin", "relicDrop", "relicPick", "enshrine", "castleUp", "leap", "jump", "splash",
	"gemPick", "towerHurt", "capHurt", "capBeat", "capDown", "horn", "scout", "trebLaunch", "siegeShot", "siegeHit", "towerBreak", "repair", "enhance",
	"villager", "gearDrop", "gearGet", "prep", "linkVolley", "build", "upgrade", "vow", "pwLayer", "ascend", "godMode", "godA", "godB", "godC",
	"vowOpen", "waveStart", "waveClear", "gateHit", "gateBreak", "plateBreak", "boom", "rocketLaunch", "boomBig", "pillar", "thunder", "railShot",
	"heartSting", "defeatSting", "storyToll", "storyBlade", "storySlam", "zap", "shot", "scatter", "bow", "ballista", "fireball", "cast", "cannon",
	"cannonBig", "mortar", "salvo", "sniper", "ray", "shard", "voidcast", "bloodcast", "collapse", "bloom", "doom", "moonLance", "gust", "hook",
	"sweep", "trap", "drum", "volley", "beam", "wisp", "slash", "whoosh", "parry", "iai", "iaiReady", "iaiCut", "quake", "dodge", "tele",
	"slashBig", "stab", "slam", "bite", "unitDie", "bossHorn", "shellClank", "hatch", "bossBell", "rewind", "bossAim", "clockTick", "clockWind",
	"waveGo", "kageWind", "kageSlam", "bossRoar", "bossDie", "possessIn", "possessOut", "hitTick", "weakHit", "killConfirm", "chargeStart",
	"breechLoad", "lock", "timeStop", "dash", "rally", "overdrive", "spellSpirit", "spellFire", "spellStorm", "spellVoid", "cutHit", "cutKill",
	"projHit", "levelUp", "ramStep", "spiderStep", "ramVoice", "waveCall", "chargeCall", "heartCall", "dreadCall", "warlordCall", "giantCall",
	"standCall", "siege50", "musket", "rifle", "sniperRifle", "volleyGun", "slingRel", "slingshotRel", "chisteraRel", "spearThrow", "rlQuiver",
	"rlNock", "rlDraw", "rlRam", "rlPowder", "rlCock", "rlTurn", "rlPouch", "rlBand", "rlBall", "rlPot", "rlRocket", "rlBolt", "rlBoltIn", "rlSpear"]
## V6.2 called these with no sound on purpose before the foley engine was ready (silent stubs), so they may be missing.
const OPTIONAL := []

var fails: Array = []

func wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0: await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)

func _init() -> void:
	await process_frame
	var sfx: Node = root.get_node("Sfx")
	var music: Node = root.get_node("Music")
	var bus: Node = root.get_node("Bus")
	music.feed_auto = false
	# 1. every sound name has a baked sound (with its usual options)
	var variants := {"cutHit": {"size": "M"}, "cutKill": {"size": "L"}, "projHit": {"k": "arrow"}, "ramStep": {"size": "XL"}, "ramVoice": {"fam": "tora"}}
	for n in V62_SOUNDS:
		check(sfx.has_sound(n, variants.get(n, {})) or n in OPTIONAL, "no sound for " + n)
	# every take of every sound list is on disk, and every loop runs its whole length
	var man: Dictionary = sfx._man
	var takes := 0
	for k: String in man:
		if man[k].has("n") and k.find(":") < 0:
			for i in int(man[k].n):
				takes += 1
				check(ResourceLoader.exists(sfx._take_path(k, i)), "missing take %s.%d" % [k, i])
	for f in ["rip_gun_7", "mini_fire", "horde_feet", "horde_iron"]:
		var lp: AudioStreamWAV = sfx._loop(f)
		check(lp != null and absf(lp.loop_end / float(lp.mix_rate) - lp.get_length()) < 0.01, "loop %s is cut short" % f)
	# 2. every Bus event that had a sound in V6.2 plays one
	var evs: Array = sfx.BUS_SOUNDS.keys() + ["waveStart", "scout"]
	for ev in evs:
		var n0: int = sfx.stats.played
		sfx._recent.clear()
		bus.emit(ev, 7 if ev == "waveStart" else {"x": 0.0, "z": 0.0})
		for i in 3:
			await process_frame
		check(sfx.stats.played > n0, "Bus '%s' played nothing" % ev)
	# a kill, a far shot (falls off) and a near one
	sfx.set_listener(Vector3.ZERO, Vector3.RIGHT)
	var n1: int = sfx.stats.played
	sfx.kill(2.0, 1.0, "M")
	sfx.play("cannon", {"x": 3.0, "z": 0.0})
	sfx.play("cannon", {"x": 500.0, "z": 0.0})   # beyond 125 m: silent
	await process_frame
	await process_frame
	check(sfx.stats.played - n1 == 2, "kill + near cannon should play, far cannon not (played %d)" % (sfx.stats.played - n1))
	var sp: Dictionary = sfx.space({"x": 40.0, "z": 0.0})
	check(sp.pan > 0.8 and sp.g < 0.2 and sp.g > 0.05, "space() falloff/pan wrong: %s" % sp)
	# rate limits: a burst of 200 shots in one frame plays at most the class burst
	var n2: int = sfx.stats.played
	for i in 200:
		sfx.play("musket", {"x": randf() * 6.0, "z": randf() * 6.0 + i * 0.01})
	await process_frame
	await process_frame
	check(sfx.stats.played - n2 <= 9, "fight burst not limited (%d)" % (sfx.stats.played - n2))
	# 3. every stinger exists, and every piece of the score has its layers, all the same length, looping
	var st: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/music/stings/stings.json"))
	var seq: Dictionary = root.get_node("KsData").table("sting_seq")
	for nm in seq.keys() + ["_defeat", "_lift", "victory"]:
		if seq.has(nm) and seq[nm].parts.all(func(p): return p[0] == "~arp"): continue
		check(st.has(nm) and ResourceLoader.exists("res://assets/music/stings/%s.ogg" % nm), "no stinger %s" % nm)
	check(music.SCORE.size() == 15, "score: %d pieces (want 12 realms + 3 bosses)" % music.SCORE.size())
	for id in music.SCORE:
		for l in music.SCORE[id].layers:
			var s := load("res://assets/music/score/%s_%s.ogg" % [id, l]) as AudioStreamOggVorbis
			check(s != null and s.loop and absf(s.get_length() - music.SCORE[id].dur) < 0.002, "layer %s_%s missing, not looping or the wrong length" % [id, l])
	# 4. the music director
	music.title()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame
	check(music.cur != null and music.mode == "title", "title music not playing")
	music.feed_auto = false
	music.want_map(0)
	music.feed.merge({"active": true, "state": "between", "between_t": 60.0}, true)
	music.battle()
	await wait(4.0)
	check(music.cur != null and music.cur.T.id == "kofu", "realm 1's piece not playing")
	check(music.heat < 0.1 and music.cur.g.drive < 0.01 and music.cur.g.calm > 1.0, "calm: only the calm layer (%s)" % music.state())
	music.feed.merge({"state": "wave", "threat": 30.0, "wall": 2}, true)
	await wait(7.0)
	check(music.cur.g.drive > 0.7 and music.cur.g.war > 0.6 and music.cur.g.epic < 0.01, "a solid fight: drive + war (%s)" % music.state())
	music.feed.merge({"castle_hit": true, "gate_low": true}, true)
	music.surge()
	await wait(4.5)
	check(music.cur.g.epic > 0.8, "a surge brings the full orchestra (%s)" % music.state())
	music.feed.boss_frac = 0.8
	await wait(3.0)
	check(music.cur.T.id == "oni" and music.cur.g.b1 < 0.01, "the boss's own piece (%s)" % music.state())
	music.feed.boss_frac = 0.2
	await wait(3.0)
	check(music.cur.g.b1 > 0.9 and music.cur.g.b2 > 0.9, "a dying boss: every layer (%s)" % music.state())
	music.surge_t = 0.0
	music.feed.merge({"boss_frac": null, "state": "between", "threat": 0.0, "wall": 0, "castle_hit": false, "gate_low": false}, true)
	await wait(16.0)
	check(music.cur.T.id == "kofu" and music.cur.g.war < 0.05 and music.cur.g.epic < 0.01 and music.heat < 0.12, "it cools off again (%s)" % music.state())
	music.hold(true)
	await wait(1.5)
	check(music.cur == null and music.voices.is_empty(), "hold() silences the score")
	music.hold(false)
	await wait(1.0)
	check(music.cur != null and music.cur.T.id == "kofu", "hold(false) starts it again")
	check(music.sting("levelUp"), "levelUp stinger refused")
	music.victory()
	await process_frame
	check(music.mode == "victory", "victory")
	music.defeat()
	await process_frame
	check(music.mode == "defeat", "defeat")
	print("AUDIO ", "PASS" if fails.is_empty() else "FAIL", ": %d sound names, %d takes, %d Bus events, %d stingers" % [V62_SOUNDS.size(), takes, evs.size(), st.size()])
	for f in fails:
		print("  - ", f)
	quit(0 if fails.is_empty() else 1)
