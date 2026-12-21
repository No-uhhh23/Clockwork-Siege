extends SceneTree
var sig := {}; var acc := {}; var frames := 0; var wmax := 0.0; var wfr := []
func _init():
	var s := TCPServer.new(); s.listen(int(OS.get_environment("PORT")), "127.0.0.1")
	while not s.is_connection_available(): OS.delay_msec(20)
	var c := s.take_connection(); var p := PacketPeerStream.new(); p.input_buffer_max_size = 1 << 26; p.stream_peer = c
	p.put_var(["profiler:servers", 1, [true, [16384, true]]])
	var on := false
	while true:
		c.poll()
		if c.get_status() != 2: break
		var any := false
		while p.get_available_packet_count() > 0:
			any = true
			var m = p.get_var()
			if not (m is Array) or m.size() < 3: continue
			var d: Array = m[2]
			if m[0] == "servers:function_signature": sig[d[1]] = d[0]
			elif m[0] == "output":
				for t in d[0]:
					if "SFX" in t: print(t.strip_edges())
					if "SFX towers" in t: on = true
					if "SFX START" in t: acc.clear(); frames = 0; wmax = 0.0
			elif m[0] == "servers:profile_frame":
				frames += 1
				var i := 6; var ns: int = d[i]; i += 1
				for k in ns:
					i += 1; var nf: int = d[i]; i += 1 + nf
				var n: int = d[i]; i += 1
				var fr := []; var cu := 0.0
				for k in n / 5:
					var a: Array = acc.get(d[i], [0, 0.0, 0.0, 0.0]); a[0] += d[i+1]; a[1] += d[i+2]; a[2] += d[i+3]; a[3] = maxf(a[3], d[i+3]); acc[d[i]] = a
					fr.append([d[i], d[i+1], d[i+2], d[i+3]])
					if str(sig.get(d[i], '')).ends_with(OS.get_environment('KEY')): cu = d[i+3]
					i += 5
				if cu > wmax: wmax = cu; wfr = fr
			elif m[0] == "debug_enter": p.put_var(["continue", m[1], []])
		if not any: OS.delay_msec(2)
	var ks := acc.keys(); ks.sort_custom(func(a, b): return acc[a][1] > acc[b][1])
	print("frames ", frames, " funcs ", ks.size())
	for k in ks.slice(0, int(OS.get_environment("TOP"))):
		var a: Array = acc[k]
		print("%8.3f self  %8.3f total  %7.2f worst ms  %7.1f calls  %s" % [a[1] * 1000 / frames, a[2] * 1000 / frames, a[3] * 1000, float(a[0]) / frames, sig.get(k, str(k))])
	print("--- worst frame of ", OS.get_environment("KEY"), " ", wmax * 1000)
	wfr.sort_custom(func(a, b): return a[2] > b[2])
	for w in wfr.slice(0, 45): print("  F %7.2f self %7.2f total %5d calls %s" % [w[2] * 1000, w[3] * 1000, w[1], sig.get(w[0], "")])
	print("--- by worst")
	ks.sort_custom(func(a, b): return acc[a][3] > acc[b][3])
	for k in ks.slice(0, 60):
		var a: Array = acc[k]
		print("%7.2f worst  %8.3f total %7.1f calls  %s" % [a[3] * 1000, a[2] * 1000 / frames, float(a[0]) / frames, sig.get(k, str(k))])
	quit()
