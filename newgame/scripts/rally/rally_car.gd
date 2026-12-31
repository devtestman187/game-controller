## One car of the simulation. Positions are in tiles, heading in radians (0 points right, positive turns clockwise on
## screen because y grows down).
extends RefCounted

const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const CarEdges := preload("res://scripts/rally/rally_car_edges.gd")
## Float slack, in tiles, when a jump is meant to end exactly on a step.
const JUMP_SLACK_TILES := 1e-9

## Moments the game may react to, each listed once, on the step it happens. PAD_BOOST comes from the items.
enum Event { DRIFT_TIER_1, DRIFT_TIER_2, RELEASE_BOOST, WALL_BUMP, PAD_BOOST, TAKEOFF, LANDING, BUMP }

var id: String
## This car's cruise speed: the usual one times the race's speed setting. Items slow it through speed_scale only.
var cruise: float
var x: float
var y: float
var heading: float
var speed: float
## Outside slow factor (puddles, cones); 1 means none.
var speed_scale := 1.0
var boost_remaining := 0.0
var boost_factor := Rules.BOOST_SPEED_FACTOR
## How fast drift time counts toward the levels (1, or the catch-up factor).
var drift_charge_factor := 1.0
var drift_timing := DriftTiming.Timing.NORMAL
var bolts := 0
var bolts_this_lap := 0
var has_shield := false
var laps_completed := 0
## True once the car has run all the laps of the race.
var finished := false
## True when the computer drives this step: its driver says so each step, and a player's steer says nothing.
var computer_steered := false
## True when the last step pushed the car back onto the road.
var bumped := false
## Jumps this car has taken.
var jumps := 0
## Grass and wall of loop_b: what the look reads (on grass and which side, wall hits).
var edges := CarEdges.new()
# The place and nose handed to the edges and taken back.
var _pose := CarEdges.Pose.new()

# Steer ramp.
var _held := Steer.Kind.NONE
var _held_s := 0.0
# Drift.
var _drift_dir := Steer.Kind.NONE
var _drift_s := 0.0

var _wall_slow_remaining := 0.0
# Jump: its whole length and what is left of it, in tiles of travel; nothing left on the ground.
var _jump_length := 0.0
var _jump_left := 0.0
# Distance followed along the loop, with no wrap at the line.
var _is_tracked := false
var _tracked := 0.0
var _max_tracked := 0.0
# Events of the current step.
var _events: Array[Event] = []


func _init(car_id: String, at_x: float, at_y: float, facing: float, cruise_factor := 1.0) -> void:
	id = car_id
	x = at_x
	y = at_y
	heading = facing
	cruise = Rules.CRUISE_TILES_PER_S * cruise_factor
	speed = cruise


## Progress plus whole laps. Once track_distance has run it is the followed distance; before that, a car behind the
## line counts as negative progress, not almost a full lap.
func race_distance(track: RallyTrack) -> float:
	if _is_tracked:
		return _tracked
	var p := track.nearest_progress(x, y)
	if laps_completed == 0 and p > track.length() / 2.0:
		p -= track.length()
	return p + laps_completed * track.length()


## Follows the car along the loop and counts laps by the farthest distance reached, so going back and forth over the
## line never counts twice. Returns how many laps this call added.
func track_distance(track: RallyTrack) -> int:
	var first := not _is_tracked
	var next := race_distance(track)
	var length := track.length()
	if not first:
		var delta := track.nearest_progress(x, y) - fposmod(_tracked, length)
		if delta > length / 2.0:
			delta -= length
		if delta < -length / 2.0:
			delta += length
		next = _tracked + delta
	_is_tracked = true
	_tracked = next
	if first or next > _max_tracked:
		_max_tracked = next
	var laps := maxi(0, floori(_max_tracked / length))
	var added := 0 if first else laps - laps_completed
	laps_completed = laps
	return added


func drifting() -> bool:
	return _drift_dir != Steer.Kind.NONE


func drift_direction() -> Steer.Kind:
	return _drift_dir


func drift_seconds() -> float:
	return _drift_s


## 0 before level 1, then 1 and 2.
func drift_tier() -> int:
	if not drifting():
		return 0
	if _drift_s >= Rules.DRIFT_TIER_2_S:
		return 2
	return 1 if _drift_s >= DriftTiming.tier_1_s(drift_timing) else 0


## 0 at drift start, rising with the drift time to 1 at level 2; 0 when not drifting.
func drift_charge() -> float:
	return minf(1.0, _drift_s / Rules.DRIFT_TIER_2_S) if drifting() else 0.0


## How far the nose points into the corner while drifting.
func drift_nose_offset_rad() -> float:
	return Steer.sign_of(_drift_dir) * deg_to_rad(Rules.DRIFT_NOSE_DEG)


## Share of the full turn rate the car would use this step if told `steer`.
func steer_factor(steer: Steer.Kind) -> float:
	var held := _held_s if steer == _held else 0.0
	var t := clampf(held / Rules.STEER_RAMP_S, 0.0, 1.0)
	return Rules.STEER_RAMP_START_FACTOR + (1.0 - Rules.STEER_RAMP_START_FACTOR) * t


## Starts or extends a boost. Boosts never stack: the longer one wins.
func grant_boost(seconds: float) -> void:
	boost_remaining = maxf(boost_remaining, seconds)
	boost_factor = Rules.BOOST_SPEED_FACTOR


## True from takeoff to landing.
func airborne() -> bool:
	return _jump_left > 0.0


## How far through its jump the car is, 0..1; 0 on the ground.
func jump_progress() -> float:
	return 1.0 - _jump_left / _jump_length if airborne() else 0.0


## Leaves the ground for `length` tiles of travel, `flown` of them already behind it. A drift ends with no boost, and the
## steer ramp starts over after landing.
func take_off(length: float, flown: float) -> void:
	_jump_length = length
	_jump_left = length - flown
	jumps += 1
	_drift_dir = Steer.Kind.NONE
	_drift_s = 0.0
	_held = Steer.Kind.NONE
	_held_s = 0.0


## Puts an airborne car on the ground where it is.
func land() -> void:
	_jump_left = 0.0


## Advances an airborne car by `dt` seconds: straight ahead, with no steer and no help. Walls still hold it.
func fly(dt: float, track: RallyTrack) -> Array[Event]:
	_start_step(dt)
	_update_speed()
	var travel := speed * dt
	_advance(dt, track, Steer.Kind.NONE)
	_jump_left -= travel
	if _jump_left <= JUMP_SLACK_TILES:
		land()
		_events.append(Event.LANDING)
	return _events.duplicate()


## Advances the car by `dt` seconds and returns the events of this step only.
func step(dt: float, steer: Steer.Kind, track: RallyTrack,
		help := SteeringHelp.Help.LIGHT) -> Array[Event]:
	var bumped_last := bumped
	_start_step(dt)
	var tier_before := drift_tier()
	_update_held(steer)
	_update_speed()
	if help != SteeringHelp.Help.OFF:
		_apply_help(dt, steer, track, help, bumped_last)
	_apply_steering(dt, steer)
	_note_drift_tiers(tier_before)
	_advance(dt, track, steer)
	computer_steered = false
	return _events.duplicate()


# Clears last step's marks and runs the car's own timers, on the ground or in the air.
func _start_step(dt: float) -> void:
	_events.clear()
	bumped = false
	if boost_remaining > 0.0:
		boost_remaining = maxf(0.0, boost_remaining - dt)
	if _wall_slow_remaining > 0.0:
		_wall_slow_remaining = maxf(0.0, _wall_slow_remaining - dt)
	edges.tick(dt)


# Moves along the heading and takes the edges: loop_b's grass and walls, else today's wall.
func _advance(dt: float, track: RallyTrack, steer: Steer.Kind) -> void:
	if CarEdges.RallyEdges.of(track) != null:
		_advance_between_edges(dt, track, steer)
		return
	x += cos(heading) * speed * dt
	y += sin(heading) * speed * dt
	_handle_walls(track)
	if bumped:
		_events.append(Event.WALL_BUMP)
		_wall_slow_remaining = Rules.WALL_SLOW_S
		_end_drift()
		_update_speed()


func _advance_between_edges(dt: float, track: RallyTrack, steer: Steer.Kind) -> void:
	_take_pose()
	edges.before_move(_pose, dt, steer, track)
	_pose.x += cos(_pose.heading) * speed * dt
	_pose.y += sin(_pose.heading) * speed * dt
	bumped = edges.after_move(_pose, dt, steer, track, airborne())
	x = _pose.x
	y = _pose.y
	heading = _pose.heading
	if bumped:
		_events.append(Event.WALL_BUMP)
	if bumped or edges.on_grass():
		_end_drift()
	_update_speed()


func _take_pose() -> void:
	_pose.x = x
	_pose.y = y
	_pose.heading = heading


func _end_drift() -> void:
	_drift_dir = Steer.Kind.NONE
	_drift_s = 0.0


func _note_drift_tiers(tier_before: int) -> void:
	var now := drift_tier()
	if tier_before < 1 and now >= 1:
		_events.append(Event.DRIFT_TIER_1)
	if tier_before < 2 and now >= 2:
		_events.append(Event.DRIFT_TIER_2)


# A changed steer ends a drift and restarts the ramp.
func _update_held(steer: Steer.Kind) -> void:
	if steer == _held:
		return
	if drifting():
		_end_drift_with_boost()
	_held = steer
	_held_s = 0.0


func _end_drift_with_boost() -> void:
	var tier := drift_tier()
	_drift_dir = Steer.Kind.NONE
	_drift_s = 0.0
	if tier == 0:
		return
	grant_boost(Rules.DRIFT_BOOST_TIER_2_S if tier == 2 else Rules.DRIFT_BOOST_TIER_1_S)
	_events.append(Event.RELEASE_BOOST)


func _apply_steering(dt: float, steer: Steer.Kind) -> void:
	if steer == Steer.Kind.NONE:
		return
	var factor := steer_factor(steer)
	var drift := 1.0
	if drifting():
		drift = Rules.COMPUTER_DRIFT_TURN_RATE_FACTOR if computer_steered else Rules.DRIFT_TURN_RATE_FACTOR
	heading += Steer.sign_of(steer) * Rules.STEER_RATE_RAD_PER_S * _turn_scale() * factor * drift * dt
	if drifting():
		_drift_s += dt * _turn_scale() * drift_charge_factor
	_held_s += dt * _turn_scale()
	if (not drifting() and _held_s >= DriftTiming.hold_s(drift_timing)
			and speed > cruise * Rules.DRIFT_MIN_SPEED_FACTOR):
		_drift_dir = steer
		_drift_s = 0.0


# Light and Strong: ease the heading toward the road.
func _apply_help(dt: float, steer: Steer.Kind, track: RallyTrack, help: SteeringHelp.Help, bumped_last: bool) -> void:
	var rate := 0.0
	if bumped_last or _near_edge(track):
		rate = Rules.WALL_TURN_RATE_RAD_PER_S
		# On the grass it beats a held stick by that whole rate, so the car is soon along the road again.
		if edges.on_grass() and steer != Steer.Kind.NONE:
			rate += Rules.STEER_RATE_RAD_PER_S
	elif help == SteeringHelp.Help.STRONG and steer == Steer.Kind.NONE:
		rate = Rules.STRONG_ALIGN_RATE_RAD_PER_S
	else:
		return
	var along := track.tangent_at(track.nearest_progress(x, y))
	# On the grass the way back leads toward the road, not only along it (grass_side is 0 elsewhere).
	var back := edges.grass_side * deg_to_rad(Rules.EDGE_GRASS_HELP_IN_DEG)
	var error := fposmod(atan2(along.y, along.x) - back - heading, TAU)
	if error > PI:
		error -= TAU
	var max_turn := rate * _turn_scale() * dt
	heading += clampf(error, -max_turn, max_turn)


# Where the help takes hold: by the road's edge, and by a wall as much farther in as the wall holds the car.
func _near_edge(track: RallyTrack) -> bool:
	var edges_here := CarEdges.RallyEdges.of(track) as CarEdges.RallyEdges
	var half := track.road_width / 2.0
	var out := track.distance_to_centerline(x, y)
	if edges_here == null:
		return out >= half - Rules.WALL_SCRAPE_MARGIN_TILES
	if out < half - Rules.EDGE_HELP_MARGIN_TILES - Rules.EDGE_WALL_CAR_SIDE_TILES:
		return false
	var side := signf(track.lateral_offset(x, y))
	var hold := edges_here.hold_depth(side, track.nearest_progress(x, y))
	return out >= half + minf(hold, 0.0) - Rules.EDGE_HELP_MARGIN_TILES


# Turn rates grow with the speed setting, so corners keep their shape (1 at the usual speed).
func _turn_scale() -> float:
	return cruise / Rules.CRUISE_TILES_PER_S


func _update_speed() -> void:
	var s := cruise * speed_scale
	if boost_remaining > 0.0:
		s *= boost_factor
	if _wall_slow_remaining > 0.0:
		s *= 1.0 - Rules.WALL_SPEED_LOSS
	speed = s * edges.speed_share()


# Pushes a car that left the road back to the road edge.
func _handle_walls(track: RallyTrack) -> void:
	if track.is_on_road(x, y):
		return
	var c := track.point_at(track.nearest_progress(x, y))
	var dist := sqrt((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y))
	if dist <= 0.0:
		return
	var edge := track.road_width / 2.0
	x = c.x + (x - c.x) / dist * edge
	y = c.y + (y - c.y) / dist * edge
	bumped = true
