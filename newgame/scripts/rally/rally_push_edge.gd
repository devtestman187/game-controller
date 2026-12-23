## How far from the road's middle another car's push may take a car: it stops at the road's edge. Only a car that is on
## loop_b's grass already may be pushed about on it, and no farther than its strip.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## A car stopped at the wall margin stays this far inside it, so that loop_a's help does not take it for scraping.
## (loop_b's help takes hold farther in; it only turns a pushed car's nose, and never slows it.)
const INSIDE_MARGIN_TILES := 1e-6
## Halvings that find how far a stopped move may go: a quarter tile comes down to under a millionth.
const HALVINGS := 18


## The farthest from the middle a push may take a car that is on the road.
static func road_edge(track: RallyTrack) -> float:
	return track.road_width / 2.0 - Rules.WALL_SCRAPE_MARGIN_TILES - INSIDE_MARGIN_TILES


## No allowed spot of a push of a car `car_out` from the middle is farther out than this.
static func farthest(track: RallyTrack, car_out: float) -> float:
	if _on_soft_ground(track, car_out):
		return maxf(car_out, track.road_width / 2.0 + Rules.EDGE_GRASS_DEPTH_TILES)
	return maxf(car_out, road_edge(track))


## True when a push may put a car, now `car_out` from the middle, at (to_x, to_y).
static func allows(track: RallyTrack, car_out: float, to_x: float, to_y: float) -> bool:
	var out := track.distance_to_centerline(to_x, to_y)
	# A car already past the margin may always move inward or along.
	if out <= road_edge(track) or out <= car_out:
		return true
	if not _on_soft_ground(track, car_out):
		return false
	var edges := RallyEdges.of(track) as RallyEdges
	var side := signf(track.lateral_offset(to_x, to_y))
	return out <= track.road_width / 2.0 + edges.depth(side, track.nearest_progress(to_x, to_y))


## Takes back the part of a push, made from (was_x, was_y), that the edges do not allow.
static func hold(track: RallyTrack, car: RallyCar, was_x: float, was_y: float) -> void:
	var dx := car.x - was_x
	var dy := car.y - was_y
	if dx == 0.0 and dy == 0.0:
		return
	var car_out := track.distance_to_centerline(was_x, was_y)
	if allows(track, car_out, car.x, car.y):
		return
	var low := 0.0
	var high := 1.0
	for i in HALVINGS:
		var middle := (low + high) / 2.0
		if allows(track, car_out, was_x + dx * middle, was_y + dy * middle):
			low = middle
		else:
			high = middle
	car.x = was_x + dx * low
	car.y = was_y + dy * low


static func _on_soft_ground(track: RallyTrack, car_out: float) -> bool:
	return car_out > track.road_width / 2.0 and RallyEdges.of(track) != null
