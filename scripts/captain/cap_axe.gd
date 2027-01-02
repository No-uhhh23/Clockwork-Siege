class_name CapAxe
extends RefCounted
## The axes' blows (Dec 30, Noah: "make it feel badass"): choreographed, not random. Every blow is thrown by the whole body: he coils and
## holds for a heartbeat, the head whips through in ~0.1 s, and its weight drags him into a follow-through that is the next blow's coil.
## Two chains of four for the single axe and two for the twin axes, one picked at random each time a chain begins; each ends in a leap that
## buries the axe in the ground. A click out of a sprint is that leap at once, from further off (rush).
## A blow = keys [t, hand, blade, body, (left hand, left blade)], a smooth curve run through them once and baked into a CapMoves move, so
## Captain samples, sweeps and times it like every other cut. The edge looks the way the head travels unless a key says otherwise.
## Space: he faces +Z, his right is -X; spYaw > 0 = wound to his right. Timing, damage and reach live here; weight on contact (the axe
## sticking in what it bites) is Captain.FEEL's bite.

@warning_ignore("shadowed_global_identifier") const CapMoves := preload("res://scripts/captain/cap_moves.gd")
@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")

const STEP := 0.01   # s between baked poses
const LEAD := 0.035   # s the hips and chest run ahead of the hands
const BODY := ["hipY", "hipYaw", "hipPitch", "spYaw", "spPitch", "spRoll", "lt", "lk", "rt", "rk", "la", "ra", "headPitch", "bdUp"]

const CHAINS := { one = [["hew", "rip", "reaper", "fell"], ["hook", "riser", "hew", "fell"]],
	two = [["onetwo", "scissor", "cyclone", "doom"], ["tandem", "back", "scissor", "doom"]] }

## legs: the left foot ahead, the right foot ahead, low
const LF := { lt = 0.42, lk = 0.5, rt = -0.38, rk = 0.42, la = 0.13, ra = 0.13 }
const RF := { lt = -0.42, lk = 0.45, rt = 0.46, rk = 0.55, la = 0.13, ra = 0.13 }
const LOW := { lt = -0.62, lk = 0.85, rt = 0.66, rk = 1.0, la = 0.16, ra = 0.16 }
const TUCK := { lt = 0.75, lk = 1.35, rt = 0.25, rk = 1.15, la = 0.12, ra = 0.12 }

static var _made := {}
static var _chain := 0

## the next blow. first = a new chain; n = its place in the chain; two = an axe in each hand; rush = out of a sprint
static func next(first: bool, n: int, two: bool, rush: bool) -> Dictionary:
	var L: Array = CHAINS.two if two else CHAINS.one
	if first: _chain = randi() % L.size()
	if rush: return blow("doomR" if two else "fellR")
	return blow(L[_chain % L.size()][n % 4])

static func guard() -> CapPose: return blow("guard").from

static func blow(id: String) -> Dictionary:
	if _made.is_empty(): _build()
	return _made[id]

static func _build() -> void:
	# ------------------------------------------------------------- one axe, both hands on the haft
	_bake("hew", { a = 0.14, r = 0.34, dmg = 1.35, step = 1.3, hit = [0.03, 0.15] }, [   # from over the right shoulder down across him
		[0.0, [-0.3, 1.62, -0.06], [-0.55, 0.6, -0.58], [LF, { spYaw = 0.95, hipYaw = 0.4, spPitch = -0.1, spRoll = -0.14, hipY = -0.05 }]],
		[0.035, [-0.26, 1.66, 0.12], [-0.45, 0.85, -0.2], [LF, { spYaw = 0.7, hipYaw = 0.3, spPitch = 0.0, spRoll = -0.12, hipY = -0.07 }]],
		[0.07, [-0.12, 1.46, 0.44], [-0.22, 0.6, 0.77], [RF, { spYaw = 0.2, spPitch = 0.16, hipY = -0.12 }]],
		[0.095, [0.02, 1.18, 0.52], [0.16, -0.02, 0.98], [RF, { spYaw = -0.2, hipYaw = -0.1, spPitch = 0.3, spRoll = 0.06, hipY = -0.18 }]],
		[0.13, [0.2, 0.92, 0.36], [0.72, -0.5, 0.48], [RF, { spYaw = -0.7, hipYaw = -0.3, spPitch = 0.42, spRoll = 0.14, hipY = -0.23 }]],
		[0.22, [0.33, 0.88, 0.08], [0.78, -0.42, -0.46], [RF, { spYaw = -1.0, hipYaw = -0.42, spPitch = 0.42, spRoll = 0.16, hipY = -0.24 }]]])
	_bake("rip", { a = 0.11, r = 0.34, dmg = 1.35, step = 1.0, hit = [0.03, 0.16] }, [   # torn back up the way it came
		[0.0, [0.34, 0.84, 0.0], [0.66, -0.4, -0.64], [RF, { spYaw = -1.08, hipYaw = -0.45, spPitch = 0.44, spRoll = 0.14, hipY = -0.27 }]],
		[0.04, [0.26, 0.86, 0.28], [0.8, -0.42, 0.3], [RF, { spYaw = -0.75, hipYaw = -0.35, spPitch = 0.4, spRoll = 0.1, hipY = -0.25 }]],
		[0.075, [0.06, 1.04, 0.5], [0.3, -0.1, 0.95], [RF, { spYaw = -0.15, spPitch = 0.24, hipY = -0.18 }]],
		[0.105, [-0.12, 1.28, 0.46], [-0.35, 0.3, 0.88], [LF, { spYaw = 0.35, hipYaw = 0.1, spPitch = 0.08, spRoll = -0.06, hipY = -0.12 }]],
		[0.14, [-0.29, 1.52, 0.24], [-0.78, 0.58, 0.22], [LF, { spYaw = 0.8, hipYaw = 0.3, spPitch = -0.08, spRoll = -0.14, hipY = -0.06 }]],
		[0.22, [-0.34, 1.62, 0.0], [-0.66, 0.6, -0.46], [LF, { spYaw = 1.02, hipYaw = 0.42, spPitch = -0.16, spRoll = -0.16, hipY = -0.04 }]]])
	_bake("reaper", { a = 0.15, r = 0.36, dmg = 2.2, step = 1.5, hit = [0.03, 0.38], turn = TAU, wide = 1, heavy = 1, heave = 0.5 }, [   # all the way round
		[0.0, [-0.36, 1.06, -0.08], [-0.76, 0.02, -0.65], [LF, { spYaw = 1.1, hipYaw = 0.5, spPitch = 0.12, spRoll = 0.06, hipY = -0.26 }]],
		[0.05, [-0.24, 1.08, 0.28], [-0.72, 0.0, 0.7], [LF, { spYaw = 0.65, hipYaw = 0.35, spPitch = 0.16, hipY = -0.24 }], [1.0, 0.0, 0.5]],
		[0.1, [-0.07, 1.12, 0.5], [-0.22, 0.0, 0.98], [LF, { spYaw = 0.3, hipYaw = 0.2, spPitch = 0.16, spRoll = 0.1, hipY = -0.2 }], [1.0, 0.0, 0.2]],
		[0.3, [-0.05, 1.14, 0.52], [-0.12, 0.06, 0.99], [LF, { spYaw = 0.22, hipYaw = 0.15, spPitch = 0.12, spRoll = 0.12, hipY = -0.17 }], [1.0, 0.0, 0.1]],
		[0.36, [0.2, 1.2, 0.36], [0.62, 0.14, 0.77], [RF, { spYaw = -0.6, hipYaw = -0.25, spPitch = 0.1, spRoll = 0.08, hipY = -0.18 }]],
		[0.46, [0.33, 1.32, 0.04], [0.76, 0.36, -0.54], [RF, { spYaw = -1.08, hipYaw = -0.45, spPitch = 0.02, spRoll = -0.1, hipY = -0.14 }]]])
	_bake("hook", { a = 0.14, r = 0.34, dmg = 1.4, step = 1.3, hit = [0.03, 0.15], wide = 1 }, [   # level, at the waist, out of a deep stance
		[0.0, [-0.36, 1.0, -0.06], [-0.78, 0.0, -0.62], [LF, { spYaw = 1.08, hipYaw = 0.45, spPitch = 0.2, spRoll = 0.08, hipY = -0.24 }]],
		[0.035, [-0.32, 1.0, 0.16], [-0.97, -0.02, 0.0], [LF, { spYaw = 0.8, hipYaw = 0.35, spPitch = 0.24, hipY = -0.25 }]],
		[0.07, [-0.14, 1.0, 0.46], [-0.42, -0.06, 0.9], [RF, { spYaw = 0.2, spPitch = 0.28, hipY = -0.26 }]],
		[0.095, [0.04, 1.0, 0.52], [0.18, -0.06, 0.98], [RF, { spYaw = -0.25, hipYaw = -0.12, spPitch = 0.28, hipY = -0.26 }]],
		[0.13, [0.26, 1.04, 0.32], [0.86, 0.02, 0.4], [RF, { spYaw = -0.75, hipYaw = -0.32, spPitch = 0.24, spRoll = -0.04, hipY = -0.25 }]],
		[0.22, [0.34, 0.96, 0.04], [0.74, -0.2, -0.62], [RF, { spYaw = -1.05, hipYaw = -0.44, spPitch = 0.3, spRoll = 0.04, hipY = -0.26 }]]])
	_bake("riser", { a = 0.13, r = 0.36, dmg = 1.55, step = 1.2, hit = [0.03, 0.17], heavy = 1, heave = 0.4, fling = { d = 1.1, h = 2.0 } }, [   # from the ankles to the sky
		[0.0, [0.28, 0.82, 0.08], [0.42, -0.55, -0.72], [LOW, { spYaw = -0.95, hipYaw = -0.4, spPitch = 0.62, spRoll = 0.1, hipY = -0.38 }]],
		[0.045, [0.18, 0.86, 0.4], [0.36, -0.8, 0.42], [LOW, { spYaw = -0.55, hipYaw = -0.25, spPitch = 0.5, hipY = -0.36 }]],
		[0.08, [0.05, 0.94, 0.55], [0.1, -0.35, 0.93], [RF, { spYaw = -0.15, spPitch = 0.26, hipY = -0.24 }]],
		[0.11, [-0.05, 1.3, 0.54], [-0.08, 0.4, 0.91], [LF, { spYaw = 0.2, spPitch = 0.02, hipY = -0.1 }]],
		[0.15, [-0.14, 1.68, 0.32], [-0.2, 0.95, 0.2], [LF, { spYaw = 0.5, hipYaw = 0.2, spPitch = -0.18, spRoll = -0.06, hipY = 0.02, headPitch = -0.15 }]],
		[0.24, [-0.22, 1.8, 0.02], [-0.32, 0.76, -0.56], [LF, { spYaw = 0.78, hipYaw = 0.32, spPitch = -0.28, spRoll = -0.1, hipY = 0.04, headPitch = -0.15 }]]])
	for v in [["fell", 1.7, 0.2, 0.3], ["fellR", 3.2, 0.2, 0.46]]:   # the leap that buries it
		_bake(v[0], { a = v[2], r = 0.4, dmg = 2.8, step = v[1], hit = [0.06, 0.19], heavy = 1, end = 1, heave = 0.9, quake = { r = 4.6, dmg = 2.9 }, quake_t = 0.175 }, [
			[0.0, [-0.06, 1.82, -0.06], [-0.08, 0.42, -0.9], [TUCK, { spPitch = -0.34, hipY = 0.02, bdUp = v[3] * 0.8, headPitch = 0.1 }], [0.0, 0.9, 0.42]],   # (the edge already looks where the blow will go: it must not flip on the way)
			[0.06, [-0.02, 1.88, -0.1], [-0.02, 0.2, -0.98], [TUCK, { spPitch = -0.46, hipY = 0.04, bdUp = v[3], headPitch = 0.12 }], [0.0, 0.98, 0.2]],
			[0.1, [0.0, 1.84, 0.24], [0.0, 0.98, 0.18], [LF, { spPitch = -0.1, hipY = -0.04, bdUp = v[3] * 0.8 }]],
			[0.13, [0.0, 1.42, 0.54], [0.0, 0.36, 0.93], [LOW, { spPitch = 0.32, hipY = -0.18, bdUp = v[3] * 0.4 }]],
			[0.16, [0.0, 0.86, 0.6], [0.0, -0.42, 0.9], [LOW, { spPitch = 0.68, hipY = -0.34, bdUp = 0.0 }]],
			[0.175, [0.0, 0.68, 0.56], [0.0, -0.68, 0.73], [LOW, { spPitch = 0.78, hipY = -0.4, bdUp = 0.0, headPitch = -0.2 }]],
			[0.34, [0.0, 0.67, 0.55], [0.0, -0.7, 0.71], [LOW, { spPitch = 0.74, hipY = -0.4, bdUp = 0.0, headPitch = -0.25 }]]])
	# ------------------------------------------------------------- an axe in each hand: + [left hand, left blade, (left edge)]
	_bake("onetwo", { a = 0.13, r = 0.32, dmg = 0.88, step = 1.3, hit = [0.02, 0.23], two = 1 }, [   # right, then left, both from the shoulder
		[0.0, [-0.42, 1.6, -0.08], [-0.4, 0.66, -0.63], [LF, { spYaw = 0.85, hipYaw = 0.35, spPitch = -0.06, spRoll = -0.1, hipY = -0.08 }], null, [0.36, 1.2, 0.22], [0.45, 0.75, 0.48]],
		[0.035, [-0.36, 1.62, 0.16], [-0.35, 0.9, 0.1], [LF, { spYaw = 0.5, hipYaw = 0.2, spPitch = 0.05, hipY = -0.1 }], null, [0.42, 1.4, 0.08], [0.45, 0.85, 0.05]],
		[0.07, [-0.1, 1.24, 0.5], [0.05, 0.1, 0.99], [RF, { spYaw = -0.2, spPitch = 0.24, spRoll = 0.06, hipY = -0.16 }], null, [0.44, 1.6, -0.06], [0.42, 0.75, -0.5]],
		[0.11, [0.1, 0.94, 0.36], [0.66, -0.52, 0.54], [RF, { spYaw = -0.7, hipYaw = -0.3, spPitch = 0.34, spRoll = 0.12, hipY = -0.2 }], null, [0.42, 1.64, 0.02], [0.4, 0.82, -0.35]],
		[0.15, [0.06, 0.88, 0.2], [0.82, -0.52, 0.1], [RF, { spYaw = -0.35, hipYaw = -0.15, spPitch = 0.34, hipY = -0.2 }], null, [0.26, 1.46, 0.4], [0.2, 0.62, 0.75]],
		[0.175, [-0.06, 0.88, 0.14], [0.6, -0.72, 0.0], [LF, { spYaw = 0.1, spPitch = 0.34, hipY = -0.2 }], null, [0.04, 1.14, 0.5], [-0.12, -0.04, 0.99]],
		[0.21, [-0.24, 0.92, 0.08], [0.0, -0.85, -0.3], [LF, { spYaw = 0.65, hipYaw = 0.3, spPitch = 0.4, spRoll = -0.12, hipY = -0.24 }], null, [-0.14, 0.92, 0.36], [-0.72, -0.5, 0.48]],
		[0.29, [-0.38, 0.98, 0.0], [-0.4, -0.6, -0.6], [LF, { spYaw = 0.9, hipYaw = 0.4, spPitch = 0.42, spRoll = -0.14, hipY = -0.26 }], null, [-0.18, 0.92, 0.22], [-0.88, -0.42, 0.1]]])
	_bake("scissor", { a = 0.12, r = 0.34, dmg = 1.0, step = 1.1, hit = [0.02, 0.16], wide = 1 }, [   # crossed low, torn apart
		[0.0, [0.16, 0.92, 0.32], [0.78, -0.16, 0.5], [LOW, { spPitch = 0.52, hipY = -0.32 }], [-0.6, 0.0, 0.8], [-0.16, 1.04, 0.36], [-0.78, -0.16, 0.5], [0.6, 0.0, 0.8]],
		[0.04, [0.1, 0.98, 0.42], [0.62, -0.06, 0.78], [LOW, { spPitch = 0.44, hipY = -0.3 }], null, [-0.1, 1.08, 0.44], [-0.62, -0.06, 0.78]],
		[0.075, [-0.12, 1.12, 0.5], [-0.05, 0.1, 0.99], [LF, { spPitch = 0.2, hipY = -0.2 }], null, [0.12, 1.18, 0.5], [0.05, 0.1, 0.99]],
		[0.105, [-0.38, 1.28, 0.38], [-0.72, 0.28, 0.62], [LF, { spPitch = -0.02, hipY = -0.12 }], null, [0.38, 1.3, 0.38], [0.72, 0.28, 0.62]],
		[0.14, [-0.55, 1.42, 0.1], [-0.93, 0.36, -0.05], [LF, { spPitch = -0.2, hipY = -0.06, headPitch = -0.1 }], null, [0.55, 1.42, 0.1], [0.93, 0.36, -0.05]],
		[0.23, [-0.56, 1.48, -0.08], [-0.76, 0.42, -0.5], [LF, { spPitch = -0.3, hipY = -0.04, headPitch = -0.12 }], null, [0.56, 1.48, -0.08], [0.76, 0.42, -0.5]]])
	_bake("cyclone", { a = 0.14, r = 0.34, dmg = 1.1, step = 1.5, hit = [0.03, 0.4], turn = TAU, wide = 1, heavy = 1, heave = 0.5, multi_t = 0.22 }, [   # round, arms out
		[0.0, [-0.5, 1.12, -0.1], [-0.8, 0.0, -0.6], [LF, { spYaw = 0.95, hipYaw = 0.45, spPitch = 0.2, hipY = -0.26 }], [0.2, 0.0, 1.0], [0.1, 1.12, 0.4], [-0.55, 0.05, 0.83], [-0.5, 0.0, -0.8]],
		[0.07, [-0.56, 1.16, 0.06], [-0.98, 0.02, 0.1], [LF, { spYaw = 0.35, hipYaw = 0.2, spPitch = 0.16, spRoll = 0.12, hipY = -0.24 }], [0.1, 0.0, 1.0], [0.46, 1.16, 0.22], [0.75, 0.05, 0.6], [0.6, 0.0, -0.8]],
		[0.16, [-0.57, 1.24, 0.06], [-0.98, 0.1, 0.08], [LF, { spYaw = 0.2, hipYaw = 0.1, spPitch = 0.1, spRoll = 0.16, hipY = -0.2 }], [0.1, 0.0, 1.0], [0.57, 1.08, 0.06], [0.98, -0.1, 0.08], [0.1, 0.0, -1.0]],
		[0.32, [-0.57, 1.12, 0.06], [-0.98, -0.05, 0.08], [LF, { spYaw = 0.1, spPitch = 0.12, spRoll = -0.12, hipY = -0.2 }], [0.1, 0.0, 1.0], [0.57, 1.24, 0.06], [0.98, 0.1, 0.08], [0.1, 0.0, -1.0]],
		[0.4, [-0.34, 1.16, 0.38], [-0.45, 0.05, 0.9], [RF, { spYaw = -0.4, hipYaw = -0.2, spPitch = 0.12, hipY = -0.2 }], [1.0, 0.0, 0.5], [0.56, 1.3, -0.04], [0.8, 0.3, -0.5], [-0.5, 0.0, -0.85]],
		[0.48, [-0.16, 1.2, 0.42], [0.1, 0.25, 0.96], [RF, { spYaw = -0.7, hipYaw = -0.32, spPitch = 0.08, hipY = -0.16 }], [1.0, 0.0, -0.1], [0.54, 1.42, -0.1], [0.6, 0.55, -0.58], [-0.4, 0.4, -0.8]]])
	_bake("tandem", { a = 0.14, r = 0.32, dmg = 0.98, step = 1.3, hit = [0.02, 0.17], wide = 1 }, [   # both the same way, right to left and down
		[0.0, [-0.52, 1.46, -0.1], [-0.72, 0.42, -0.55], [LF, { spYaw = 1.0, hipYaw = 0.42, spPitch = 0.0, spRoll = -0.1, hipY = -0.12 }], null, [-0.02, 1.34, 0.38], [-0.8, 0.45, 0.4]],
		[0.04, [-0.48, 1.42, 0.14], [-0.9, 0.42, 0.1], [LF, { spYaw = 0.7, hipYaw = 0.3, spPitch = 0.08, hipY = -0.14 }], null, [0.08, 1.34, 0.46], [-0.55, 0.4, 0.74]],
		[0.08, [-0.24, 1.2, 0.46], [-0.3, 0.14, 0.95], [RF, { spYaw = 0.05, spPitch = 0.22, hipY = -0.18 }], null, [0.3, 1.26, 0.44], [0.2, 0.18, 0.97]],
		[0.11, [-0.02, 1.02, 0.5], [0.35, -0.12, 0.93], [RF, { spYaw = -0.4, hipYaw = -0.2, spPitch = 0.3, spRoll = 0.08, hipY = -0.21 }], null, [0.46, 1.12, 0.26], [0.78, -0.02, 0.6]],
		[0.145, [0.12, 0.9, 0.36], [0.85, -0.32, 0.4], [RF, { spYaw = -0.85, hipYaw = -0.36, spPitch = 0.36, spRoll = 0.12, hipY = -0.24 }], null, [0.52, 1.0, 0.06], [0.93, -0.28, -0.1]],
		[0.23, [0.14, 0.88, 0.26], [0.9, -0.36, 0.0], [RF, { spYaw = -1.05, hipYaw = -0.44, spPitch = 0.38, spRoll = 0.14, hipY = -0.26 }], null, [0.5, 0.94, -0.08], [0.7, -0.4, -0.58]]])
	_bake("back", { a = 0.11, r = 0.34, dmg = 0.98, step = 1.0, hit = [0.02, 0.17], wide = 1 }, [   # and back up the other way
		[0.0, [0.1, 0.86, 0.32], [0.8, -0.4, 0.2], [RF, { spYaw = -1.05, hipYaw = -0.45, spPitch = 0.42, spRoll = 0.12, hipY = -0.28 }], null, [0.5, 0.92, -0.08], [0.68, -0.38, -0.62]],
		[0.04, [0.02, 0.92, 0.42], [0.72, -0.32, 0.6], [RF, { spYaw = -0.7, hipYaw = -0.3, spPitch = 0.36, hipY = -0.26 }], null, [0.5, 0.96, 0.14], [0.94, -0.3, 0.1]],
		[0.08, [-0.18, 1.1, 0.48], [0.05, 0.02, 0.99], [RF, { spYaw = -0.05, spPitch = 0.2, hipY = -0.19 }], null, [0.26, 1.08, 0.46], [0.4, -0.04, 0.91]],
		[0.11, [-0.4, 1.3, 0.32], [-0.62, 0.28, 0.73], [LF, { spYaw = 0.45, hipYaw = 0.2, spPitch = 0.04, spRoll = -0.08, hipY = -0.13 }], null, [0.02, 1.22, 0.5], [-0.3, 0.2, 0.93]],
		[0.145, [-0.54, 1.48, 0.06], [-0.88, 0.46, 0.0], [LF, { spYaw = 0.85, hipYaw = 0.35, spPitch = -0.1, spRoll = -0.14, hipY = -0.07 }], null, [-0.1, 1.34, 0.4], [-0.82, 0.38, 0.42]],
		[0.23, [-0.54, 1.56, -0.1], [-0.66, 0.55, -0.5], [LF, { spYaw = 1.02, hipYaw = 0.42, spPitch = -0.16, spRoll = -0.16, hipY = -0.05 }], null, [-0.1, 1.4, 0.36], [-0.88, 0.45, 0.1]]])
	for v in [["doom", 1.8, 0.2, 0.32], ["doomR", 3.4, 0.2, 0.5]]:   # both axes, from as high as he can get them
		_bake(v[0], { a = v[2], r = 0.4, dmg = 1.8, step = v[1], hit = [0.06, 0.19], heavy = 1, end = 1, heave = 0.9, quake = { r = 5.0, dmg = 3.7 }, quake_t = 0.175 }, [
			[0.0, [-0.24, 1.8, -0.08], [-0.2, 0.42, -0.88], [TUCK, { spPitch = -0.36, hipY = 0.02, bdUp = v[3] * 0.8, headPitch = 0.1 }], [0.0, 0.9, 0.42], [0.24, 1.8, -0.08], [0.2, 0.42, -0.88], [0.0, 0.9, 0.42]],
			[0.06, [-0.22, 1.84, -0.12], [-0.14, 0.2, -0.97], [TUCK, { spPitch = -0.48, hipY = 0.04, bdUp = v[3], headPitch = 0.12 }], [0.0, 0.98, 0.2], [0.22, 1.84, -0.12], [0.14, 0.2, -0.97], [0.0, 0.98, 0.2]],
			[0.1, [-0.2, 1.8, 0.22], [-0.06, 0.98, 0.18], [LF, { spPitch = -0.1, hipY = -0.04, bdUp = v[3] * 0.8 }], null, [0.2, 1.8, 0.22], [0.06, 0.98, 0.18]],
			[0.13, [-0.18, 1.4, 0.52], [0.0, 0.36, 0.93], [LOW, { spPitch = 0.34, hipY = -0.18, bdUp = v[3] * 0.4 }], null, [0.18, 1.4, 0.52], [0.0, 0.36, 0.93]],
			[0.16, [-0.18, 0.86, 0.58], [0.04, -0.42, 0.9], [LOW, { spPitch = 0.7, hipY = -0.34, bdUp = 0.0 }], null, [0.18, 0.86, 0.58], [-0.04, -0.42, 0.9]],
			[0.175, [-0.19, 0.68, 0.54], [0.05, -0.68, 0.73], [LOW, { spPitch = 0.8, hipY = -0.4, bdUp = 0.0, headPitch = -0.2 }], null, [0.19, 0.68, 0.54], [-0.05, -0.68, 0.73]],
			[0.34, [-0.19, 0.67, 0.53], [0.05, -0.7, 0.71], [LOW, { spPitch = 0.76, hipY = -0.4, bdUp = 0.0, headPitch = -0.25 }], null, [0.19, 0.67, 0.53], [-0.05, -0.7, 0.71]]])
	# ------------------------------------------------------------- held, thrown, caught
	_bake("guard", { a = 0.1, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1] }, [   # the haft across him, the head by his right shoulder
		[0.0, [-0.2, 1.02, 0.26], [-0.42, 0.88, 0.2], [LF, { spYaw = 0.34, hipYaw = 0.16, spPitch = 0.12, spRoll = -0.03, hipY = -0.12, lt = 0.3, rt = -0.24 }], [0.2, 0.0, 0.98]],
		[0.1, [-0.2, 1.02, 0.26], [-0.42, 0.88, 0.2], [LF, { spYaw = 0.34, hipYaw = 0.16, spPitch = 0.12, spRoll = -0.03, hipY = -0.12, lt = 0.3, rt = -0.24 }], [0.2, 0.0, 0.98]]])
	for w in [["hurl", 0], ["hurl2", 1]]:   # they are gone already: the arm (or both) whips through after them
		var K := []
		for q in [[0.0, [-0.3, 1.64, 0.3], [-0.1, 0.5, 0.86], { spYaw = 0.6, hipYaw = 0.2, spPitch = -0.1, hipY = -0.06 }, [0.36, 1.12, 0.26]],
			[0.06, [-0.12, 1.36, 0.56], [0.05, 0.0, 1.0], { spYaw = -0.35, hipYaw = -0.1, spPitch = 0.3, hipY = -0.16 }, [0.42, 1.0, 0.0]],
			[0.13, [0.14, 0.98, 0.42], [0.5, -0.5, 0.7], { spYaw = -0.85, hipYaw = -0.35, spPitch = 0.46, spRoll = 0.1, hipY = -0.22 }, [0.4, 0.98, -0.2]],
			[0.2, [0.2, 0.92, 0.3], [0.7, -0.5, 0.4], { spYaw = -0.95, hipYaw = -0.4, spPitch = 0.46, spRoll = 0.12, hipY = -0.24 }, [0.4, 0.98, -0.22]]]:
			var b: Dictionary = q[3]
			if w[1]:   # both at once: square, the arms crossing in front
				b = b.duplicate(); b.spYaw = 0.0; b.hipYaw = 0.0
				K.append([q[0], q[1], q[2], [RF, b], null, [-q[1][0], q[1][1] + 0.05, q[1][2]], [-q[2][0], q[2][1], q[2][2]]])
			else: K.append([q[0], q[1], q[2], [RF, b], null, q[4], [0.2, 0.9, 0.3]])
		_bake(w[0], { a = 0.045, r = 0.22, dmg = 0.0, step = 0.0, hit = [0.0, 0.1], open = 1 }, K)
	for w in [["reach", 0.0], ["reach2", 1.0]]:   # an open hand out for it as it comes home
		var fl := [0.42, 1.52, 0.4] if w[1] else [0.36, 1.0, -0.08]
		var P := [0.0, [-0.36, 1.56, 0.44], [-0.2, 0.9, 0.3], [LF, { spYaw = 0.0 if w[1] else -0.4, spPitch = -0.04, hipY = -0.1 }], [0.0, 0.0, 1.0], fl, [0.2, 0.9, 0.3], [0.0, 0.0, 1.0]]
		var P2 := P.duplicate(); P2[0] = 0.1
		_bake(w[0], { a = 0.1, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1], open = 1 }, [P, P2])
	for w in [["catch", 0], ["catch2", 1]]:   # it slams into his palm, drags him round and he brings it to heel
		_bake(w[0], { a = 0.03, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1], open = 1 }, [
			[0.0, [-0.38, 1.54, 0.36], [-0.25, 0.92, 0.3], [LF, { spYaw = 0.1, spPitch = -0.04, hipY = -0.1 }], [0.2, 0.0, 1.0], [0.38, 1.54, 0.36], [0.25, 0.92, 0.3], [-0.2, 0.0, 1.0]],
			[0.07, [-0.5, 1.5, -0.06], [-0.5, 0.72, -0.48], [LF, { spYaw = 0.1 if w[1] else 0.9, hipYaw = 0.0 if w[1] else 0.35, spPitch = -0.24, spRoll = -0.08, hipY = -0.2 }], [0.2, 0.3, 0.9], [0.5, 1.5, -0.06], [0.5, 0.72, -0.48], [-0.2, 0.3, 0.9]],
			[0.17, [-0.46, 1.36, 0.02], [-0.45, 0.85, -0.2], [LF, { spYaw = 0.05 if w[1] else 0.75, hipYaw = 0.0 if w[1] else 0.3, spPitch = 0.02, hipY = -0.24 }], [0.2, 0.1, 1.0], [0.46, 1.36, 0.02], [0.45, 0.85, -0.2], [-0.2, 0.1, 1.0]]])
	# ------------------------------------------------------------- the storm (CapStorm): called, ridden, brought down
	_bake("stormCall", { a = 0.24, r = 0.3, dmg = 0.0, step = 0.0, hit = [0.0, 0.1] }, [   # a crouch, and both thrown up crossed over his head
		[0.0, [-0.34, 0.9, 0.24], [-0.5, -0.3, 0.8], [LOW, { spPitch = 0.5, hipY = -0.34, headPitch = 0.1 }], [0.5, 0.0, 0.6], [0.34, 0.9, 0.24], [0.5, -0.3, 0.8], [-0.5, 0.0, 0.6]],
		[0.12, [-0.32, 1.5, 0.36], [-0.1, 0.8, 0.5], [LF, { spPitch = 0.05, hipY = -0.12 }], [0.6, 0.0, 0.6], [0.32, 1.5, 0.36], [0.1, 0.8, 0.5], [-0.6, 0.0, 0.6]],
		[0.22, [-0.16, 1.96, 0.16], [0.42, 0.9, 0.0], [LF, { spPitch = -0.2, hipY = 0.02, headPitch = -0.35 }], [0.9, -0.3, 0.3], [0.16, 1.96, 0.16], [-0.42, 0.9, 0.0], [-0.9, -0.3, 0.3]],
		[0.6, [-0.16, 2.0, 0.14], [0.46, 0.88, 0.0], [LF, { spPitch = -0.26, hipY = 0.05, headPitch = -0.42 }], [0.9, -0.3, 0.3], [0.16, 2.0, 0.14], [-0.46, 0.88, 0.0], [-0.9, -0.3, 0.3]]])
	var HANG := { lt = 0.1, lk = 0.42, rt = -0.34, rk = 0.75, la = 0.5, ra = 0.55, hipY = 0.0 }   # his legs hang under him, toes down
	_bake("stormFly", { a = 0.1, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1], open = 1 }, [   # the right hand calls a bolt down, the left is flung wide
		[0.0, [-0.44, 1.08, 0.5], [-0.3, 0.6, 0.7], [HANG, { spYaw = -0.3, spPitch = 0.22, headPitch = 0.14, hipPitch = 0.1 }], [0.0, 0.0, 1.0], [0.6, 1.72, -0.06], [0.4, 0.8, 0.0], [0.0, 0.0, 1.0]],
		[0.1, [-0.44, 1.08, 0.5], [-0.3, 0.6, 0.7], [HANG, { spYaw = -0.3, spPitch = 0.22, headPitch = 0.14, hipPitch = 0.1 }], [0.0, 0.0, 1.0], [0.6, 1.72, -0.06], [0.4, 0.8, 0.0], [0.0, 0.0, 1.0]]])
	_bake("stormFlyL", { a = 0.1, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1], open = 1 }, [
		[0.0, [-0.6, 1.72, -0.06], [-0.4, 0.8, 0.0], [HANG, { spYaw = 0.3, spPitch = 0.22, headPitch = 0.14, hipPitch = 0.1 }], [0.0, 0.0, 1.0], [0.44, 1.08, 0.5], [0.3, 0.6, 0.7], [0.0, 0.0, 1.0]],
		[0.1, [-0.6, 1.72, -0.06], [-0.4, 0.8, 0.0], [HANG, { spYaw = 0.3, spPitch = 0.22, headPitch = 0.14, hipPitch = 0.1 }], [0.0, 0.0, 1.0], [0.44, 1.08, 0.5], [0.3, 0.6, 0.7], [0.0, 0.0, 1.0]]])
	_bake("stormReach", { a = 0.1, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1], open = 1 }, [   # both hands out for them
		[0.0, [-0.5, 1.86, 0.0], [-0.14, 0.42, -0.88], [TUCK, { spPitch = -0.34, headPitch = -0.05 }], [0.0, 0.9, 0.42], [0.5, 1.86, 0.0], [0.14, 0.42, -0.88], [0.0, 0.9, 0.42]],
		[0.1, [-0.5, 1.86, 0.0], [-0.14, 0.42, -0.88], [TUCK, { spPitch = -0.34, headPitch = -0.05 }], [0.0, 0.9, 0.42], [0.5, 1.86, 0.0], [0.14, 0.42, -0.88], [0.0, 0.9, 0.42]]])
	_bake("stormDive", { a = 0.08, r = 0.2, dmg = 0.0, step = 0.0, hit = [0.0, 0.1] }, [   # both behind his head, and over as he comes in
		[0.0, [-0.24, 1.84, -0.1], [-0.16, 0.3, -0.94], [TUCK, { spPitch = -0.44, headPitch = 0.12 }], [0.0, 0.95, 0.3], [0.24, 1.84, -0.1], [0.16, 0.3, -0.94], [0.0, 0.95, 0.3]],
		[0.12, [-0.22, 1.86, -0.08], [-0.12, 0.45, -0.88], [TUCK, { spPitch = -0.4, headPitch = 0.14 }], [0.0, 0.9, 0.45], [0.22, 1.86, -0.08], [0.12, 0.45, -0.88], [0.0, 0.9, 0.45]],
		[0.22, [-0.2, 1.74, 0.34], [-0.04, 0.9, 0.42], [LF, { spPitch = 0.1, hipY = -0.06 }], null, [0.2, 1.74, 0.34], [0.04, 0.9, 0.42]]])
	_bake("stormLand", { a = 0.05, r = 0.3, dmg = 0.0, step = 0.0, hit = [0.0, 0.1] }, [   # both to the hafts in the ground, and he kneels behind them
		[0.0, [-0.19, 0.7, 0.55], [0.05, -0.66, 0.75], [LOW, { spPitch = 0.84, hipY = -0.42, headPitch = -0.2 }], [0.0, -0.75, -0.66], [0.19, 0.7, 0.55], [-0.05, -0.66, 0.75], [0.0, -0.75, -0.66]],
		[0.1, [-0.19, 0.66, 0.53], [0.05, -0.7, 0.71], [LOW, { spPitch = 0.88, hipY = -0.45, headPitch = -0.25 }], [0.0, -0.71, -0.7], [0.19, 0.66, 0.53], [-0.05, -0.7, 0.71], [0.0, -0.71, -0.7]],
		[0.38, [-0.19, 0.67, 0.53], [0.05, -0.7, 0.71], [LOW, { spPitch = 0.72, hipY = -0.4, headPitch = -0.45 }], [0.0, -0.71, -0.7], [0.19, 0.67, 0.53], [-0.05, -0.7, 0.71], [0.0, -0.71, -0.7]]])

# ------------------------------------------------------------------ keys -> a move
static func _bake(id: String, o: Dictionary, K: Array) -> void: _made[id] = make(id, o, K)

## line: whose blow it is (M.id): "axe", or "hammer" (CapHam)
static func make(id: String, o: Dictionary, K: Array, line := "axe") -> Dictionary:
	var two: bool = K[0].size() > 5
	var P := []   # the keys as numbers: hand, blade, edge, left hand, left blade, left edge, body
	for k in K:
		var b := {}
		for part in k[3]: b.merge(part, true)
		P.append({ t = float(k[0]), h = _v(k[1]), b = _v(k[2]).normalized(), body = b, e = _v(k[4]) if k.size() > 4 and k[4] != null else null,
			f = _v(k[5]) if two else Vector3(0.3, 0.92, 0.05), bl = _v(k[6]).normalized() if two else Vector3.UP, el = _v(k[7]) if k.size() > 7 and k[7] != null else null })
	for w in [["b", "e"], ["bl", "el"]]:   # the edge goes first
		for i in P.size():
			if P[i][w[1]] == null: P[i][w[1]] = (P[mini(i + 1, P.size() - 1)][w[0]] - P[maxi(i - 1, 0)][w[0]]).normalized()
	var T: float = P[-1].t
	var n := maxi(2, ceili(T / STEP))
	var keys := []
	for i in n + 1:
		var t := T * i / n
		var p := CapPose.new()
		p.h = _cr(P, "h", t); p.q = CapPose.quat(_cr(P, "b", t), _cr(P, "e", t))
		p.free = _cr(P, "f", t); p.qL = CapPose.quat(_cr(P, "bl", t), _cr(P, "el", t))
		p.L = 0.0 if two or o.get("open", 0) else 1.0
		for kk in BODY: p.set(kk, _body(P, kk, minf(T, t + LEAD) if kk != "bdUp" and i > 0 else t))
		keys.append(p)
	var M := { id = line, name = id.capitalize(), kind = id, from = keys[0], a = o.a, r = o.r, dmg = o.dmg, step = o.step, wide = o.get("wide", 0), turn = o.get("turn", 0.0), soft = 1 }
	for k in ["heavy", "fling", "end", "heave", "two", "slam", "kick"]:
		if o.has(k): M[k] = o[k]
	var segs := []
	for i in range(1, n + 1): segs.append({ to = keys[i], d = T / n, ez = CapMoves.Ez.LINEAR })
	M.segs = segs
	CapMoves._timing(M)
	M.hitT0 = o.a + o.hit[0]; M.hitT1 = o.a + o.hit[1]
	if o.has("multi_t"): M.multi = [int(o.multi_t / (T / n))]
	if o.has("quake"): M.quake = o.quake.duplicate(); M.quake.at = clampi(ceili(o.quake_t / (T / n)) - 1, 0, n - 1); M.crack = 1
	return M

static func _v(a) -> Vector3: return Vector3(a[0], a[1], a[2])

static func _seg(P: Array, t: float) -> int:
	var i := 0
	while i < P.size() - 2 and t > P[i + 1].t: i += 1
	return i

## a smooth curve through the keys (cubic, the speed at each key from its neighbours; it starts and ends at rest)
static func _cr(P: Array, k: String, t: float) -> Vector3:
	var i := _seg(P, t)
	var h: float = P[i + 1].t - P[i].t
	var m0: Vector3 = (P[i + 1][k] - P[i - 1][k]) / (P[i + 1].t - P[i - 1].t) if i > 0 else Vector3.ZERO
	var m1: Vector3 = (P[i + 2][k] - P[i][k]) / (P[i + 2].t - P[i].t) if i < P.size() - 2 else Vector3.ZERO
	var u := clampf((t - P[i].t) / h, 0.0, 1.0)
	var u2 := u * u; var u3 := u2 * u
	return P[i][k] * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * h * (u3 - 2.0 * u2 + u) + P[i + 1][k] * (3.0 * u2 - 2.0 * u3) + m1 * h * (u3 - u2)

static func _body(P: Array, k: String, t: float) -> float:
	var i := _seg(P, t)
	return lerpf(P[i].body.get(k, 0.0), P[i + 1].body.get(k, 0.0), smoothstep(0.0, 1.0, clampf((t - P[i].t) / (P[i + 1].t - P[i].t), 0.0, 1.0)))
