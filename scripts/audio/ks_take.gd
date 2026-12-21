class_name KsTake
extends AudioStream
## One baked sound take that starts for next to nothing. Godot sets up a fresh Ogg Vorbis decoder on every play()
## (~0.5 ms each on the main thread: several shots, deaths and blasts in one frame were a 3-10 ms hitch in a surge). A KsTake
## keeps its decoders and hands a finished one out again (~0.05 ms), so what is heard is the same samples as before.
## Get one with KsAu.take(path).

var src: AudioStream
var _pb: Array[AudioStreamPlayback] = []

func _init(s: AudioStream = null) -> void: src = s

## make n decoders ahead of time (Sfx warms the common battle sounds on a worker thread, before the take is shared)
func warm(n: int) -> void:
	while _pb.size() < n: _pb.append(src.instantiate_playback())

func _instantiate_playback() -> AudioStreamPlayback:
	for p in _pb:
		if p.get_reference_count() > 2: continue   # 2 = this array and `p`: no player and no mixer holds it any more
		# a Vorbis decoder that ran to its end stays silent for its first mix after a restart: spend that mix here
		p.start(0.0); p.mix_audio(1.0, 256); p.stop()
		return p
	var q := src.instantiate_playback()
	_pb.append(q)
	return q

func _get_length() -> float: return src.get_length()
func _get_stream_name() -> String: return src.resource_path.get_file()
func _is_monophonic() -> bool: return false
