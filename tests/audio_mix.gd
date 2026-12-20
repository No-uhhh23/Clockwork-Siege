extends Node
## A short rendered mix of the audio port (brief 6): a battle on the Ash realm score with V6.2's director driving it.
## Run under Movie Maker so the audio is rendered offline, frame by frame:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --write-movie /tmp/mix.avi --fixed-fps 60 res://tests/audio_mix.tscn
##   ffmpeg -i /tmp/mix.avi -vn -c:a libvorbis -q:a 5 mix.ogg
## Timeline (s): 0 battle opens (prep) | 3 wave 1: horn call, the fight heats up, towers fire | 13 a burst of foes dies |
## 18 the wave clears, the calm (cue C) | 24 the wave clock ticks in | 27 wave 2 | 31 a boss walks (the climax, D) |
## 39 level up stinger | 42 boss low (a semitone up) | 47 victory | 60 end

const LEN := 60.0
var t := 0.0
var _done := {}

func at(sec: float, key: String) -> bool:
	if t >= sec and not _done.has(key):
		_done[key] = true
		return true
	return false

func _ready() -> void:
	Music.feed_auto = false
	Music.want_map(10)   # Ash
	Sfx.set_listener(Vector3.ZERO, Vector3.RIGHT)

func _process(dt: float) -> void:
	t += dt
	var F: Dictionary = Music.feed
	Sfx.set_listener(Vector3.ZERO, Vector3.RIGHT)
	if at(0.1, "open"):
		F.merge({"active": true, "state": "prep"}, true)
		Music.battle()
		Sfx.ambience("ash")
	if at(3.0, "w1"):
		F.state = "wave"
		Bus.emit("waveStart", 1)
	if t > 3.0 and t < 18.0:
		F.threat = minf(40.0, (t - 3.0) * 3.0)
		F.wall = int(clampf((t - 8.0) / 2.0, 0, 5))
		if Engine.get_process_frames() % 6 == 0:
			var a := randf() * TAU
			var name: String = ["shot", "cannon", "bow", "musket", "cast", "zap"][randi() % 6]
			Sfx.play(name, {"x": cos(a) * randf_range(4, 40), "z": sin(a) * randf_range(4, 40)})
			Music.fire(name)
		if Engine.get_process_frames() % 20 == 0:
			Sfx.play("ramStep", {"x": randf_range(-20, 20), "z": 15.0, "size": "XL"})
	if t > 13.0 and t < 15.0 and Engine.get_process_frames() % 4 == 0:
		F.kills += 1
		Sfx.kill(randf_range(-10, 10), randf_range(3, 12), ["S", "M", "L"][randi() % 3])
		Sfx.play("killConfirm", {"size": "M"})
	if at(18.0, "clear"):
		F.merge({"state": "between", "threat": 0.0, "wall": 0, "between_t": 12.0}, true)
		Bus.emit("waveClear", 1)
	if F.state == "between":
		F.between_t = maxf(0.0, 30.0 - t - 2.6)
	if at(27.4, "w2"):
		F.merge({"state": "wave", "threat": 20.0}, true)
		Bus.emit("waveStart", 5)
	if at(31.0, "boss"):
		Bus.emit("bossIncoming")
		F.boss_frac = 0.9
	if t > 31.0 and t < 47.0 and Engine.get_process_frames() % 5 == 0:
		Sfx.play(["cannonBig", "boom", "shot", "slash"][randi() % 4], {"x": randf_range(-15, 15), "z": randf_range(-15, 15)})
	if at(39.0, "lvl"):
		Sfx.play("levelUp")
	if at(42.0, "low"):
		F.boss_frac = 0.2
	if at(47.0, "win"):
		F.boss_frac = null
		F.state = "victory"
		Music.victory()
	if int(t * 60.0) % 120 == 0:
		print("mix %4.1fs %s sfx=%d" % [t, Music.state(), Sfx.stats.played])
	if t >= LEN:
		get_tree().quit()
