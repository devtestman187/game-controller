## How far from the road's middle another car's push may take a car: it stops at the road's edge. Only a car that is on
## loop_b's grass already may be pushed about on it, and no farther than its strip.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## A car stopped at the wall margin stays this far inside it, so that loop_a's help does not take it for scraping.
## (loop_b's help takes hold farther in; it only turns a pushed car's nose, and never slows it.)
const INSIDE_MARGIN_TILES := 1e-6
## Halvings that find how far a stopped move may go: a quarter tile comes down to under a millionth.
const HALVINGS := 18


## The farthest from the middle a push may take a car that is on the road; by a wall it is less (_road_edge_at).
static func road_edge(track: RallyTrack) -> float:
	return track.road_width / 2.0 - Rules.WALL_SCRAPE_MARGIN_TILES - INSIDE_MARGIN_TILES


# road_edge() at (x, y): where a wall stands, the car's side is held clear of it.
static func _road_edge_at(track: RallyTrack, x: float, y: float) -> float:
	var edges := track.edges
	if edges == null:
		return road_edge(track)
	var side := signf(track.lateral_offset(x, y))
	return road_edge(track) + minf(edges.hold_depth(side, track.nearest_progress(x, y)), 0.0)


## No allowed spot of a push of a car `car_out` from the middle is farther out than this.
static func farthest(track: RallyTrack, car_out: float) -> float:
	if _on_soft_ground(track, car_out):
		return maxf(car_out, track.road_width / 2.0 + Rules.EDGE_GRASS_DEPTH_TILES)
	return maxf(car_out, road_edge(track))


## How far a car on soft ground at (x, y), `car_out` from the middle, is past its own limit; 0 for any other car.
## Asked once for a move, before `allows`.
static func past_limit(track: RallyTrack, car_out: float, x: float, y: float) -> float:
	if not _on_soft_ground(track, car_out):
		return 0.0
	return past_ground(track, car_out, x, y)


## The same for any car on a track with soft edges: how far it is past where its own driving may have it.
static func past_ground(track: RallyTrack, car_out: float, x: float, y: float) -> float:
	return maxf(0.0, car_out - _limit(track, x, y))


## Handed to `allows` and `farthest` as the car's distance from the middle, it lets a push take a car from the road onto
## the gravel, as far as the car's own driving may: a wall still stops it.
static func as_on_gravel(track: RallyTrack, car_out: float) -> float:
	return maxf(car_out, track.road_width / 2.0 + INSIDE_MARGIN_TILES)


## True when a push may put a car, now `car_out` from the middle and `past` its limit, at (to_x, to_y).
static func allows(track: RallyTrack, car_out: float, past: float, to_x: float, to_y: float) -> bool:
	var out := track.distance_to_centerline(to_x, to_y)
	var edge := road_edge(track)
	if out <= edge - Rules.EDGE_WALL_CAR_SIDE_TILES:
		return true
	if out <= edge and out <= _road_edge_at(track, to_x, to_y):
		return true
	if not _on_soft_ground(track, car_out):
		# A car already past the margin may always move inward or along.
		return out <= car_out
	# The grass tapers along the road, so the limit is the one where the car would end up, even for a move along it.
	# A car already past its own limit may still move, as long as it gets no farther out, nor farther past.
	var limit := _limit(track, to_x, to_y)
	return out <= minf(limit + past, maxf(car_out, limit))


# The farthest from the middle a car's own driving may have it on soft ground at (x, y).
static func _limit(track: RallyTrack, x: float, y: float) -> float:
	var side := signf(track.lateral_offset(x, y))
	return track.road_width / 2.0 + track.edges.hold_depth(side, track.nearest_progress(x, y))


## Takes back the part of a push, made from (was_x, was_y), that the edges do not allow.
static func hold(track: RallyTrack, car: RallyCar, was_x: float, was_y: float) -> void:
	var dx := car.x - was_x
	var dy := car.y - was_y
	if dx == 0.0 and dy == 0.0:
		return
	var car_out := track.distance_to_centerline(was_x, was_y)
	var past := past_limit(track, car_out, was_x, was_y)
	if allows(track, car_out, past, car.x, car.y):
		return
	var low := 0.0
	var high := 1.0
	for i in HALVINGS:
		var middle := (low + high) / 2.0
		if allows(track, car_out, past, was_x + dx * middle, was_y + dy * middle):
			low = middle
		else:
			high = middle
	car.x = was_x + dx * low
	car.y = was_y + dy * low


static func _on_soft_ground(track: RallyTrack, car_out: float) -> bool:
	return car_out > track.road_width / 2.0 and track.edges != null
