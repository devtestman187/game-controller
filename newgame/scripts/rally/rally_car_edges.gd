## One car at loop_b's edges: what it is doing there, kept between steps. The car hands in its place and nose as a Pose
## before and after each move. The look reads on_grass(), grass_side, slowed_by_grass(), wall_hits and wall_hit_*.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
## Float slack, in tiles, for a car exactly at its limit.
const SLACK_TILES := 1e-9


class Pose extends RefCounted:
	var x: float
	var y: float
	var heading: float

	func take(at_x: float, at_y: float, facing: float) -> void:
		x = at_x
		y = at_y
		heading = facing


## -1 or 1 while the car's middle is past the road's edge on the ground, else 0.
var grass_side := 0.0
## Wall hits so far, and where and on which side the last one touched the road's edge.
var wall_hits := 0
var wall_hit_side := 0.0
var wall_hit_x := 0.0
var wall_hit_y := 0.0

var _grass_left_s := 0.0
var _slow_left_s := 0.0
var _turn_left_s := 0.0
var _back_left_tiles := 0.0
# The side of the wall or grass end the car is against, 0 for none, and which of the two it is.
var _against := 0.0
var _against_kind := RallyEdges.Kind.WALL
var _since_touch_s := 0.0
var _held_into := false


func on_grass() -> bool:
	return grass_side != 0.0


## Where the steering help takes hold of a car at (x, y): by the road's edge, and by a wall as much farther in as the
## wall holds the car.
static func near_edge(track: RallyTrack, x: float, y: float) -> bool:
	var half := track.road_width / 2.0
	var out := track.distance_to_centerline(x, y)
	if track.edges == null:
		return out >= half - Rules.WALL_SCRAPE_MARGIN_TILES
	if out < half - Rules.EDGE_HELP_MARGIN_TILES - Rules.EDGE_WALL_CAR_SIDE_TILES:
		return false
	var side := signf(track.lateral_offset(x, y))
	var hold := track.edges.hold_depth(side, track.nearest_progress(x, y))
	return out >= half + minf(hold, 0.0) - Rules.EDGE_HELP_MARGIN_TILES


## True on the grass and for a moment after the return.
func slowed_by_grass() -> bool:
	return _grass_left_s > SLACK_TILES


## A track without edges (today's wall): puts a car that left the road back to the road's edge. True if it did.
static func push_back(pose: Pose, track: RallyTrack) -> bool:
	if track.is_on_road(pose.x, pose.y):
		return false
	var edge := track.at_distance(pose.x, pose.y, track.road_width / 2.0)
	if edge == null:
		return false
	pose.x = edge.x
	pose.y = edge.y
	return true


## True while the car touches a wall, or the end of the grass, or is held into one.
func against_wall() -> bool:
	return _against != 0.0


## The share of the speed the edges leave the car.
func speed_share() -> float:
	if slowed_by_grass():
		return Rules.EDGE_GRASS_SPEED_SHARE
	var sliding := _held_into and _against_kind == RallyEdges.Kind.WALL
	return Rules.EDGE_WALL_SPEED_SHARE if sliding or _slow_left_s > SLACK_TILES else 1.0


func tick(dt: float) -> void:
	_grass_left_s = maxf(0.0, _grass_left_s - dt)
	_slow_left_s = maxf(0.0, _slow_left_s - dt)


## Before the move: the bounce off a wall, and the nose turned along the road at a wall or the grass's end.
func before_move(pose: Pose, dt: float, steer: Steer.Kind, track: RallyTrack) -> void:
	if _against == 0.0:
		return
	var into := Steer.sign_of(steer) * _against > 0.0
	if _turn_left_s <= SLACK_TILES and not into:
		return
	var along := track.tangent_at(track.nearest_progress(pose.x, pose.y))
	var forward := cos(pose.heading) * along.x + sin(pose.heading) * along.y
	if _outward(pose, track, _against) <= 0.0 and forward > 0.0:
		_turn_left_s = 0.0
		return
	var error := angle_difference(pose.heading, atan2(along.y, along.x))
	var share := minf(1.0, dt / _turn_left_s) if _turn_left_s > SLACK_TILES else 1.0
	pose.heading += error * share
	_turn_left_s = maxf(0.0, _turn_left_s - dt)


## After the move: holds the car inside its limit. True on the step a wall hit begins.
func after_move(pose: Pose, dt: float, steer: Steer.Kind, track: RallyTrack, airborne: bool) -> bool:
	var half := track.road_width / 2.0
	var over := track.distance_to_centerline(pose.x, pose.y) - half
	var into := Steer.sign_of(steer) * _against > 0.0
	_held_into = false
	grass_side = 0.0
	# Clear of a wall is that much farther in than clear of the road's edge, as the wall holds the car farther in.
	var clear := Rules.EDGE_CLEAR_TILES
	if _against != 0.0 and _against_kind == RallyEdges.Kind.WALL:
		clear += Rules.EDGE_WALL_CAR_SIDE_TILES
	if over <= -clear and not into:
		_release()
	if over <= -Rules.EDGE_CLEAR_TILES and _against == 0.0:
		return false
	var progress := track.nearest_progress(pose.x, pose.y)
	var side := signf(track.lateral_offset(pose.x, pose.y))
	var edges := track.edges
	var kind := edges.kind(side, progress)
	if _against != 0.0 and (side != _against or kind != _against_kind):
		_release()
		into = false
	var limit := edges.hold_depth(side, progress)
	var stopped := over > limit + SLACK_TILES
	if stopped:
		_clamp(pose, track, half + limit)
		over = limit
	if kind == RallyEdges.Kind.GRASS and not airborne and over > SLACK_TILES:
		grass_side = side
		_grass_left_s = Rules.EDGE_GRASS_AFTER_S
	var hit := stopped and kind == RallyEdges.Kind.WALL and _against == 0.0
	# A held stick could circle a car back on itself by the edge, so one turned round there is turned forward too.
	if stopped or _turned_round(pose, track, side):
		_touch(pose, track, side, kind)
	if hit:
		_hit(pose, side)
	# From the step after the hit, so that the hit itself is at the road's edge.
	if not hit and _back_left_tiles > SLACK_TILES:
		_set_back(pose, dt, track)
	_follow(dt, into)
	return hit


# The car is against the wall or the grass's end: its nose starts to turn along the road.
func _touch(pose: Pose, track: RallyTrack, side: float, kind: RallyEdges.Kind) -> void:
	_against = side
	_against_kind = kind
	_since_touch_s = 0.0
	if _turn_left_s <= SLACK_TILES and (_outward(pose, track, side) > 0.0 or _turned_round(pose, track, side)):
		_turn_left_s = Rules.EDGE_NOSE_TURN_S


func _hit(pose: Pose, side: float) -> void:
	wall_hits += 1
	wall_hit_side = side
	wall_hit_x = pose.x
	wall_hit_y = pose.y
	_slow_left_s = Rules.EDGE_WALL_SLOW_S
	_back_left_tiles = Rules.EDGE_SET_BACK_TILES
	_turn_left_s = Rules.EDGE_NOSE_TURN_S


# A hit lasts while the car touches or the stick is held into it.
func _follow(dt: float, into: bool) -> void:
	if _against == 0.0:
		return
	_held_into = into
	if into:
		_since_touch_s = 0.0
		return
	_since_touch_s += dt
	if _since_touch_s > Rules.EDGE_REARM_S:
		_release()


func _release() -> void:
	_against = 0.0
	_turn_left_s = 0.0
	_back_left_tiles = 0.0
	_held_into = false


# The wall's limit draws back from the road's edge over EDGE_SET_BACK_S, holding the car while its nose turns.
func _set_back(pose: Pose, dt: float, track: RallyTrack) -> void:
	_back_left_tiles = maxf(0.0, _back_left_tiles - Rules.EDGE_SET_BACK_TILES * dt / Rules.EDGE_SET_BACK_S)
	var limit := track.road_width / 2.0 - Rules.EDGE_WALL_CAR_SIDE_TILES - (Rules.EDGE_SET_BACK_TILES - _back_left_tiles)
	if track.distance_to_centerline(pose.x, pose.y) > limit:
		_clamp(pose, track, limit)


# Puts the car `away` tiles from the road's middle, on the side it is on.
func _clamp(pose: Pose, track: RallyTrack, away: float) -> void:
	var to := track.at_distance(pose.x, pose.y, away)
	if to == null:
		return
	pose.x = to.x
	pose.y = to.y


# How much of the nose points away from the road on `side` (the right of the way is (-ty, tx)).
func _outward(pose: Pose, track: RallyTrack, side: float) -> float:
	var t := track.tangent_at(track.nearest_progress(pose.x, pose.y))
	return side * (-t.y * cos(pose.heading) + t.x * sin(pose.heading))


# At the edge, heading out and back the way the car came.
func _turned_round(pose: Pose, track: RallyTrack, side: float) -> bool:
	var t := track.tangent_at(track.nearest_progress(pose.x, pose.y))
	return cos(pose.heading) * t.x + sin(pose.heading) * t.y < 0.0 and _outward(pose, track, side) > 0.0
