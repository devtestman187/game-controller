## Drives one car through a bend of loop_b on many lines, to find the fastest one that stays on the road and the fastest
## one that cuts over the grass inside. The car is the game's own, steered left, right or not at all toward a line that
## starts wide, goes to a depth inside the bend between an entry and an exit, and comes back. Help is off: it would only
## turn a cutting car back.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Help := preload("res://scripts/rally/steering_help.gd")

const DT := 1.0 / 60.0
## The stretch timed: this far before the bend's middle and this far after it.
const BEFORE_TILES := 3.0
const AFTER_TILES := 3.0
## A run that takes longer has lost its way.
const MOST_STEPS := 600
## The nose may be this far off the line before the car steers.
const DEAD_RAD := 0.05
## A tapping driver lets go after this many steps of one steer, short of the 0.3 s that starts a drift.
const TAP_STEPS := 15

## Two grids of lines, each a list of values: how far inside the road's middle the line goes (the road's edge is at 1,
## so under 1 stays on the road), where it turns in and back out in tiles before and after the bend's middle, how far
## ahead the driver aims, and whether they tap (never drifting). The first turns in early and holds long, the second
## turns in late and lets go soon; a much wider search found its best lines within these.
const DEPTHS: Array[float] = [0.7, 0.93, 1.1, 1.2, 1.3]
const ENTRIES: Array[float] = [1.4, 1.8, 2.4]
const EXITS: Array[float] = [1.6, 3.4]
const LOOKS: Array[float] = [0.8, 1.1]
const SHORT_DEPTHS: Array[float] = [0.7, 0.93, 1.1, 1.3]
const SHORT_ENTRIES: Array[float] = [1.1, 1.8]
const SHORT_EXITS: Array[float] = [0.3, 1.0]
const SHORT_LOOKS: Array[float] = [0.4, 0.8]
## The second grid also starts this far out from the road's middle.
const SHORT_WIDES: Array[float] = [0.0, 0.7]


class Bend extends RefCounted:
	var spot: Vector2
	## Progress of the bend's middle.
	var apex: float
	## The inside: 1 right of the way, -1 left.
	var side: float


class Line extends RefCounted:
	var depth: float
	var wide: float
	var entry: float
	var exit: float
	var look: float
	var tap: bool


class Best extends RefCounted:
	var road_s := INF
	var cut_s := INF
	## How far past the road's edge the fastest cut went, in tiles.
	var cut_over := 0.0
	var cut_line: Line
	var cuts := 0


## The corners of loop_b with grass on their inside.
static func bends(track: RallyTrack) -> Array[Bend]:
	var edges := RallyEdges.of(track) as RallyEdges
	var out: Array[Bend] = []
	for corner: Vector3 in LoopB.CORNERS:
		var bend := Bend.new()
		bend.spot = Vector2(corner.x, corner.y)
		var spot := bend.spot + LoopB.SHIFT
		bend.apex = track.nearest_progress(spot.x, spot.y)
		var before := track.tangent_at(bend.apex - 1.0)
		var after := track.tangent_at(bend.apex + 1.0)
		bend.side = signf(Vector2(before.x, before.y).angle_to(Vector2(after.x, after.y)))
		if edges.kind(bend.side, bend.apex) == RallyEdges.Kind.GRASS:
			out.append(bend)
	return out


## Every line of the search.
static func lines() -> Array[Line]:
	var out := _grid([DEPTHS, ENTRIES, EXITS, LOOKS], 0.0, false)
	for wide in SHORT_WIDES:
		for tap: bool in [false, true]:
			out.append_array(_grid([SHORT_DEPTHS, SHORT_ENTRIES, SHORT_EXITS, SHORT_LOOKS], wide, tap))
	return out


# `values` are the depths, entries, exits and looks.
static func _grid(values: Array[Array], wide: float, tap: bool) -> Array[Line]:
	var out: Array[Line] = []
	for depth: float in values[0]:
		for entry: float in values[1]:
			for exit: float in values[2]:
				for look: float in values[3]:
					out.append(line_of([depth, wide, entry, exit, look], tap))
	return out


## `values` are depth, wide, entry, exit and look.
static func line_of(values: Array[float], tap: bool) -> Line:
	var line := Line.new()
	line.depth = values[0]
	line.wide = values[1]
	line.entry = values[2]
	line.exit = values[3]
	line.look = values[4]
	line.tap = tap
	return line


## The fastest run on the road and the fastest over the grass among `tried`, boosted for `boost_s` from the start.
static func search(track: RallyTrack, bend: Bend, tried: Array[Line], boost_s: float) -> Best:
	var best := Best.new()
	for line in tried:
		_drive(track, bend, line, boost_s, best)
	return best


static func _drive(track: RallyTrack, bend: Bend, line: Line, boost_s: float, best: Best) -> void:
	var from := bend.apex - BEFORE_TILES
	var at := track.point_beside(from, -bend.side * line.wide)
	var way := track.tangent_at(from)
	var car := RallyCar.new("c", at.x, at.y, atan2(way.y, way.x))
	if boost_s > 0.0:
		car.grant_boost(boost_s)
	var over := 0.0
	var grassed := false
	var done := 0.0
	var held := 0
	var last := Steer.Kind.NONE
	for i in MOST_STEPS:
		# Slower already than both bests: this run can change neither.
		if i * DT > maxf(best.road_s, best.cut_s):
			return
		var progress := track.nearest_progress(car.x, car.y)
		var steer := _toward(track, bend, line, car, progress)
		held = held + 1 if steer == last else 0
		if line.tap and held >= TAP_STEPS:
			steer = Steer.Kind.NONE
		last = steer
		car.step(DT, steer, track, Help.Help.OFF)
		grassed = grassed or car.edges.on_grass()
		over = maxf(over, track.distance_to_centerline(car.x, car.y) - track.road_width / 2.0)
		var now := _past(track, track.nearest_progress(car.x, car.y), from)
		if now >= BEFORE_TILES + AFTER_TILES:
			var share := (BEFORE_TILES + AFTER_TILES - done) / (now - done)
			_keep(best, (i + share) * DT, line, grassed, over)
			return
		done = now


static func _keep(best: Best, seconds: float, line: Line, grassed: bool, over: float) -> void:
	if not grassed:
		best.road_s = minf(best.road_s, seconds)
		return
	best.cuts += 1
	if seconds < best.cut_s:
		best.cut_s = seconds
		best.cut_over = over
		best.cut_line = line


# Tiles along the road from `from`, between minus and plus half a lap.
static func _past(track: RallyTrack, progress: float, from: float) -> float:
	var length := track.length()
	return fposmod(progress - from + length / 2.0, length) - length / 2.0


static func _toward(track: RallyTrack, bend: Bend, line: Line, car: RallyCar, progress: float) -> Steer.Kind:
	var ahead := _past(track, progress, bend.apex) + line.look
	var inside := ahead >= -line.entry and ahead <= line.exit
	var lateral := bend.side * line.depth if inside else -bend.side * line.wide
	var aim := track.point_beside(bend.apex + ahead, lateral)
	var error := angle_difference(car.heading, atan2(aim.y - car.y, aim.x - car.x))
	if absf(error) <= DEAD_RAD:
		return Steer.Kind.NONE
	return Steer.Kind.RIGHT if error > 0.0 else Steer.Kind.LEFT
