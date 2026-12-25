## Where to draw the pictures of cars that bunch, so that every head is in sight. It works on the screen's plane, in
## head widths (x to the right, y up), and keeps each car's offset from one picture to the next, so that offsets grow
## and shrink bit by bit. Display only: no rules, no nodes.
extends RefCounted

## Heads are pushed until their middles are this far apart, in head widths; above what a child needs to tell them apart.
const APART := 0.95
## One head over another needs more room than side by side, because of the hats: this many times as much.
const TALL := 1.3
## The most a picture stands aside, in head widths: about half a road.
const MOST := 1.2
## Below this an offset is none, in head widths.
const NONE := 0.01
## What an offset keeps of itself from one picture to the next before the cars push again: it dies away once they part.
const KEPT := 0.9
## Rounds of pushing: enough for four heads at one point to settle.
const ROUNDS := 40
## Tells apart heads at the very same point: each leans its own way by this much, in head widths.
const LEAN := 0.0001
## Pictures that stand the wrong way round (one car has driven through another on a straight) go round each other, not
## through: at most this far round in one picture, in radians, so that they stay apart on the way.
const SWING_MOST_RAD := PI / 16.0
## Pictures further apart than this many times APART are not bunched and are left alone.
const SWING_NEAR := 1.5

## How many rounds of pushing the last offsets() ran.
var rounds_run := 0
## A move no longer than this, in head widths, is not seen: the pushing ends once no head would move further. 0 pushes
## until nothing moves at all.
var still_widths := 0.0

var _offsets: Dictionary[String, Vector2] = {}


## Drops what is kept, for a new race.
func forget() -> void:
	_offsets.clear()


## True when offsets() would give every head no offset, whatever the step: none is kept, every room holds its head's
## own place, and no two heads are near enough to push. It costs far less, and then offsets() need not be asked. The
## margin is more than the leaning can bring two heads nearer.
func rests(heads: Dictionary[String, Vector2], room: Dictionary[String, Rect2]) -> bool:
	for kept: Vector2 in _offsets.values():
		if kept != Vector2.ZERO:
			return false
	var ids: Array[String] = heads.keys()
	var squash := Vector2(1.0, 1.0 / TALL)
	for i in ids.size():
		if room.has(ids[i]) and Vector2.ZERO.clamp(room[ids[i]].position, room[ids[i]].end) != Vector2.ZERO:
			return false
		for j in range(i + 1, ids.size()):
			if ((heads[ids[j]] - heads[ids[i]]) * squash).length() < APART + 3.0 * LEAN:
				return false
	return true


## The offset of each head, from where each one truly is. No offset changes by more than `max_step` in one call, but to
## stay inside `room`: the offsets a head named there may have.
func offsets(heads: Dictionary[String, Vector2], max_step: float,
		room: Dictionary[String, Rect2] = {}) -> Dictionary[String, Vector2]:
	var ids: Array[String] = heads.keys()
	var squash := Vector2(1.0, 1.0 / TALL)
	var at: Array[Vector2] = []
	var within: Array[Rect2] = []
	for i in ids.size():
		var lean := Vector2.from_angle(PI / 4.0 + PI / 2.0 * i) * LEAN
		at.append((heads[ids[i]] + _offsets.get(ids[i], Vector2.ZERO) * KEPT) * squash + lean)
		var free: Rect2 = room.get(ids[i], Rect2(-MOST, -MOST, 2.0 * MOST, 2.0 * MOST))
		within.append(Rect2((heads[ids[i]] + free.position) * squash, free.size * squash))
	_swing(at, ids, heads, max_step)
	_push(at, within)
	var out: Dictionary[String, Vector2] = {}
	for i in ids.size():
		var was: Vector2 = _offsets.get(ids[i], Vector2.ZERO)
		var want := (at[i] / squash - heads[ids[i]]).limit_length(MOST)
		var now := was + (want - was).limit_length(max_step)
		if room.has(ids[i]):
			now = now.clamp(room[ids[i]].position, room[ids[i]].end)
		out[ids[i]] = now if now.length() >= NONE else Vector2.ZERO
	_offsets = out
	return out


# Turns each bunched pair whose pictures stand the wrong way round about its middle, toward the way the cars stand.
func _swing(at: Array[Vector2], ids: Array[String], heads: Dictionary[String, Vector2], max_step: float) -> void:
	for i in at.size():
		for j in range(i + 1, at.size()):
			var between := at[j] - at[i]
			var truly := (heads[ids[j]] - heads[ids[i]]) * Vector2(1.0, 1.0 / TALL)
			if between.length() >= APART * SWING_NEAR or between.dot(truly) >= 0.0:
				continue
			var round_rad := minf(max_step / maxf(between.length() / 2.0, APART / 2.0), SWING_MOST_RAD)
			var half := between.rotated(round_rad if between.cross(truly) >= 0.0 else -round_rad) / 2.0
			var middle := (at[i] + at[j]) / 2.0
			at[i] = middle - half
			at[j] = middle + half


# Each round first brings every head back into its room, so that at an edge the others give way instead.
func _push(at: Array[Vector2], within: Array[Rect2]) -> void:
	rounds_run = 0
	var moved := true
	var was: Array[Vector2] = at.duplicate()
	# The first round that moves no head far enough to be seen is the last one.
	while moved and rounds_run < ROUNDS:
		rounds_run += 1
		for i in at.size():
			at[i] = at[i].clamp(within[i].position, within[i].end)
		for i in at.size():
			for j in range(i + 1, at.size()):
				var between := at[j] - at[i]
				var far := between.length()
				if far >= APART:
					continue
				var push := between.normalized() * (APART - far) / 2.0
				at[i] -= push
				at[j] += push
		# A head's move over the whole round, back on the screen's plane.
		moved = false
		for i in at.size():
			if ((at[i] - was[i]) * Vector2(1.0, TALL)).length() > still_widths:
				moved = true
			was[i] = at[i]
