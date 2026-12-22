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
	# 3. stingers for every track
	var st: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/music/stings/stings.json"))
	check(st.size() == 13, "stinger tracks: %d (want 13)" % st.size())
	for id in st:
		for nm in ["waveStart", "levelUp", "_victory", "_defeat"]:
			check(st[id].has(nm), "no stinger %s for %s" % [nm, id])
	# 4. the music director
	music.title()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame
	check(music.cur != null and music.mode == "title", "title music not playing")
	music.feed.merge({"active": true, "state": "wave", "threat": 30.0, "wall": 5, "kills": 0}, true)
	music.battle()
	await process_frame
	music.feed.boss_frac = 0.8
	for i in 30:
		await process_frame
	check(music.want == "D", "boss should want the climax (want %s)" % music.want)
	check(music.sting("levelUp"), "levelUp stinger refused")
	music.victory()
	await process_frame
	check(music.mode == "victory", "victory")
	music.defeat()
	await process_frame
	check(music.mode == "defeat", "defeat")
	print("AUDIO ", "PASS" if fails.is_empty() else "FAIL", ": %d sound names, %d takes, %d Bus events, %d stinger tracks" % [V62_SOUNDS.size(), takes, evs.size(), st.size()])
	for f in fails:
		print("  - ", f)
	quit(0 if fails.is_empty() else 1)
