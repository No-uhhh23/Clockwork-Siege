class_name KsShow
extends RefCounted
## Co-op: what a captain tells his friend's copy to draw (Captain.tell -> KsCoop.show -> KsMateShow). Names nothing else, so the battle may look in here.

enum { CALL, BOLT, FLY, STROKE, GATHER, DIVE, LAND, END, FULL, ZAP, HOP, LEAP, SLAM, SHOT }
const SIZE := [0, 3, 0, 5, 0, 0, 2, 0, 0, 3, 6, 3, 4, 6]   # numbers each carries
const MOST := 48                                           # in one message (20 a second): what is over that is not sent
const BURN := [0.0, 0.1, 0.25, 0.35, 0.45, 0.8, 0.9, 1.0]  # how hard the hammer's engines burn: three bits of the pose

static func burn_i(v: float) -> int:
	var b := 0
	for i in BURN.size(): if absf(BURN[i] - v) < absf(BURN[b] - v): b = i
	return b

## from the wire: a list of [kind, numbers], each as long as it must be and all of them real places
static func fits(d: Variant) -> bool:
	if not (d is Array) or d.size() > MOST: return false
	for m in d:
		if not (m is Array and m.size() == 2 and m[0] is int and m[0] >= 0 and m[0] < SIZE.size() and m[1] is PackedFloat32Array and m[1].size() == SIZE[m[0]]): return false
		for v in m[1]: if not is_finite(v) or absf(v) > 2000.0: return false
	return true
