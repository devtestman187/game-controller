## The big bends of a track, read from its own centerline, for the new drift (rally_new_drift.gd). A race reads them
## once, when it starts.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")


class Turn extends RefCounted:
	var start: float
	var length: float
	## -1 left, 1 right.
	var side: float
	## Total heading change, radians, no sign.
	var angle: float
	## Heading change done at every sample from the start.
	var done := PackedFloat64Array()

	func done_at(past: float) -> float:
		return done[clampi(int(past / Rules.NEW_BEND_SAMPLE_TILES), 0, done.size() - 1)]


## Every bend of `track` that is big enough to drift in, by its start. Bends close together on one side are one.
static func of(track: RallyTrack) -> Array[Turn]:
	var count := int(round(track.length() / Rules.NEW_BEND_SAMPLE_TILES))
	var step := track.length() / count
	var changes := _changes(track, count, step)
	var curved := Rules.NEW_BEND_CURVE_RAD_PER_TILE * step
	# Start on a straight, so that no bend is cut in two by the line.
	var first := 0
	while absf(changes[first]) > curved:
		first += 1
	# Each run: its first and last sample from `first`, and its side.
	var runs: Array[PackedInt32Array] = []
	for k in count:
		var change := changes[(first + k) % count]
		if absf(change) <= curved:
			continue
		var side := int(signf(change))
		if not runs.is_empty() and runs[-1][2] == side and (k - runs[-1][1]) * step <= Rules.NEW_BEND_JOIN_TILES:
			runs[-1][1] = k
		else:
			runs.append(PackedInt32Array([k, k, side]))
	var out: Array[Turn] = []
	for run in runs:
		var turn := _turn(changes, first, run, step)
		turn.start = fposmod(turn.start, track.length())
		if turn.angle >= deg_to_rad(Rules.NEW_BEND_LEAST_DEG):
			out.append(turn)
	out.sort_custom(func(a: Turn, b: Turn) -> bool: return a.start < b.start)
	return out


static func _changes(track: RallyTrack, count: int, step: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in count:
		var a := track.tangent_at(i * step)
		var b := track.tangent_at((i + 1) * step)
		out.append(angle_difference(atan2(a.y, a.x), atan2(b.y, b.x)))
	return out


static func _turn(changes: PackedFloat64Array, first: int, run: PackedInt32Array, step: float) -> Turn:
	var turn := Turn.new()
	turn.start = (first + run[0]) * step
	turn.length = (run[1] - run[0] + 1) * step
	turn.side = run[2]
	var sum := 0.0
	for k in range(run[0], run[1] + 1):
		sum += changes[(first + k) % changes.size()] * turn.side
		turn.done.append(sum)
	turn.angle = sum
	return turn
