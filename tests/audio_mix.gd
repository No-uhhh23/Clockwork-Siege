extends Node
## A rendered mix of a whole fight, to judge the score by ear and by numbers: the real buses, director and stingers.
## Run under Movie Maker so the audio is rendered offline, frame by frame:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 64x64 --write-movie /tmp/mix.avi --fixed-fps 60 \
##     res://tests/audio_mix.tscn -- [--map=0] [--nosfx] [--defeat]
##   ffmpeg -i /tmp/mix.avi -vn -c:a libvorbis -q:a 5 mix.ogg
## Timeline (s): 0 the realm at rest | 14 wave 1, a light fight | 28 a full fight | 42 a surge at the gates | 56 the wave is
## cleared, it cools off | 72 the boss | 84 under half its health | 94 near death | 104 it falls | 112 victory (or defeat) | 132 end

const LEN := 132.0
var t := 0.0
var sfx := true
var lose := false
var map := 0
var _done := {}
var _log := 0.0

func at(sec: float, key: String) -> bool:
	if t >= sec and not _done.has(key):
		_done[key] = true
		return true
	return false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--nosfx": sfx = false
		elif a == "--defeat": lose = true
		elif a.begins_with("--map="): map = int(a.substr(6))
	Music.feed_auto = false
	Music.want_map(map)
	Sfx.set_listener(Vector3.ZERO, Vector3.RIGHT)

func _fight(rate: int, near: float) -> void:
	if not sfx: return
	if Engine.get_process_frames() % rate == 0:
		var a := randf() * TAU
		Sfx.play(["shot", "cannon", "bow", "musket", "cast", "zap"][randi() % 6], {"x": cos(a) * randf_range(near, 40), "z": sin(a) * randf_range(near, 40)})
	if Engine.get_process_frames() % (rate * 4) == 0:
		Sfx.kill(randf_range(-20, 20), randf_range(near, 20), ["S", "M", "L"][randi() % 3])

func _process(dt: float) -> void:
	t += dt
	var F: Dictionary = Music.feed
	Sfx.set_listener(Vector3.ZERO, Vector3.RIGHT)
	if at(0.5, "open"):
		F.merge({"active": true, "state": "prep"}, true)
		Music.battle()
	if at(14.0, "w1"):
		F.merge({"state": "wave", "threat": 3.0}, true)
		Music.sting("waveStart")
	if t > 14.0 and t < 28.0: F.threat = 3.0 + (t - 14.0) * 0.2; _fight(24, 15.0)
	if t > 28.0 and t < 42.0: F.merge({"threat": 20.0, "wall": 2}, true); _fight(8, 8.0)
	if t > 42.0 and t < 56.0: F.merge({"threat": 40.0, "wall": 6, "castle_hit": true}, true); _fight(4, 3.0)
	if at(33.0, "lvl"): Music.sting("levelUp")
	if at(56.0, "clear"):
		F.merge({"state": "between", "threat": 0.0, "wall": 0, "castle_hit": false, "between_t": 16.0, "next_big": true}, true)
		Music.sting("waveClear")
	if F.state == "between": F.between_t = maxf(0.0, 72.0 - t)
	if at(72.0, "boss"): F.merge({"state": "wave", "threat": 10.0, "boss_frac": 0.9}, true); Music.sting("waveStart")
	if t > 72.0 and t < 104.0: _fight(6, 5.0)
	if at(84.0, "half"): F.boss_frac = 0.45
	if at(94.0, "low"): F.boss_frac = 0.2
	if at(104.0, "dead"): F.merge({"boss_frac": null, "threat": 2.0}, true); Music.sting("bossDie")
	if at(112.0, "end"):
		F.state = "defeat" if lose else "victory"
		if lose: Music.defeat()
		else: Music.victory()
	if t >= _log:
		_log += 2.0
		var s: Dictionary = Music.state()
		print("mix %5.1f heat %.2f %s %s" % [t, s.intensity, s.track, s.playing])
	if t >= LEN: get_tree().quit()
