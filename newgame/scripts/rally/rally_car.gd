## One car of the simulation. Positions are in tiles, heading in radians (0 points right, positive turns clockwise on
## screen because y grows down).
extends RefCounted

const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const CarLap := preload("res://scripts/rally/rally_car_lap.gd")
const CarEdges := preload("res://scripts/rally/rally_car_edges.gd")
const CarHelp := preload("res://scripts/rally/rally_car_help.gd")
const NewDrift := preload("res://scripts/rally/rally_new_drift.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")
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
## The share of the speed a hard bump leaves the car that ran in (rally_kick.gd); 1 means all of it.
var hit_scale := 1.0
## True while the computer drives for a player who is away.
var stand_in := false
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
## The "New" drift; null in a race with today's.
var new_drift: NewDrift = null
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
var lap := CarLap.new()
# Events of the current step.
var _events: Array[Event] = []


func _init(car_id: String, at_x: float, at_y: float, facing: float, cruise_factor := 1.0) -> void:
	id = car_id
	x = at_x
	y = at_y
	heading = facing
	cruise = Rules.CRUISE_TILES_PER_S * cruise_factor
	speed = cruise


## Gives the car the new drift, on the track with these bends.
func use_new_drift(turns: Array[Turns.Turn]) -> void:
	new_drift = NewDrift.new(turns, cruise / Rules.CRUISE_TILES_PER_S)
	cruise *= Rules.NEW_BASE_SPEED_FACTOR
	speed = cruise


## Progress plus whole laps; a car behind the line counts as negative until track_distance has run.
func race_distance(track: RallyTrack) -> float:
	return lap.distance(track, x, y, laps_completed)


## Follows the car along the loop. Returns how many laps this call added.
func track_distance(track: RallyTrack) -> int:
	var first := not lap.is_tracked
	var laps := lap.follow(track, x, y, laps_completed)
	var added := 0 if first else laps - laps_completed
	laps_completed = laps
	return added


func drifting() -> bool:
	return new_drift.drifting() if new_drift != null else _drift_dir != Steer.Kind.NONE


func drift_direction() -> Steer.Kind:
	return _drift_dir if drifting() else Steer.Kind.NONE


func drift_seconds() -> float:
	return _drift_s if drifting() else 0.0


## 0 before level 1, then 1 and 2.
func drift_tier() -> int:
	if not drifting():
		return 0
	if new_drift != null:
		return new_drift.tier()
	if _drift_s >= Rules.DRIFT_TIER_2_S:
		return 2
	return 1 if _drift_s >= DriftTiming.tier_1_s(drift_timing) else 0


## 0 at drift start, rising with the drift time to 1 at level 2; 0 when not drifting.
func drift_charge() -> float:
	if new_drift != null:
		return new_drift.charge() if drifting() else 0.0
	return minf(1.0, _drift_s / Rules.DRIFT_TIER_2_S) if drifting() else 0.0


## How far the nose points into the corner while drifting.
func drift_nose_offset_rad() -> float:
	return Steer.sign_of(drift_direction()) * deg_to_rad(Rules.DRIFT_NOSE_DEG)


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
	if new_drift != null:
		new_drift.broken()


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
	var heading_before := heading
	if new_drift == null:
		_update_held(steer)
	else:
		_update_new_held(steer, track)
	_update_speed()
	if help != SteeringHelp.Help.OFF:
		_apply_help(dt, steer, track, help, bumped_last)
	_apply_steering(dt, steer, track)
	_note_drift_tiers(tier_before)
	_advance(dt, track, steer)
	if new_drift != null:
		_after_new_move(dt, angle_difference(heading_before, heading), track)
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
	if new_drift != null:
		new_drift.tick(dt, drift_charge_factor)


# Moves along the heading and takes the edges: loop_b's grass and walls, else today's wall.
func _advance(dt: float, track: RallyTrack, steer: Steer.Kind) -> void:
	if track.edges != null:
		_advance_between_edges(dt, track, steer)
		return
	x += cos(heading) * speed * dt
	y += sin(heading) * speed * dt
	_pose.take(x, y, heading)
	bumped = CarEdges.push_back(_pose, track)
	x = _pose.x
	y = _pose.y
	if bumped:
		_events.append(Event.WALL_BUMP)
		_wall_slow_remaining = Rules.WALL_SLOW_S
		_end_drift()
		_update_speed()


func _advance_between_edges(dt: float, track: RallyTrack, steer: Steer.Kind) -> void:
	_pose.take(x, y, heading)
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


func _end_drift() -> void:
	_drift_dir = Steer.Kind.NONE
	_drift_s = 0.0
	if new_drift != null:
		new_drift.broken()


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


# The new drift's press: a changed steer may pay, and looks for its bend.
func _update_new_held(steer: Steer.Kind, track: RallyTrack) -> void:
	if steer == _held:
		return
	_held = steer
	_held_s = 0.0
	if new_drift.press(Steer.sign_of(steer), track.nearest_progress(x, y), track.length(), speed):
		_events.append(Event.RELEASE_BOOST)


func _after_new_move(dt: float, turned: float, track: RallyTrack) -> void:
	new_drift.note_turning(dt, turned, speed)
	if _held != Steer.Kind.NONE and (bumped or edges.against_wall()):
		new_drift.leaned()
	if new_drift.after_move(dt, track.nearest_progress(x, y), track.length()):
		_events.append(Event.RELEASE_BOOST)


func _end_drift_with_boost() -> void:
	var tier := drift_tier()
	_drift_dir = Steer.Kind.NONE
	_drift_s = 0.0
	if tier == 0:
		return
	grant_boost(Rules.DRIFT_BOOST_TIER_2_S if tier == 2 else Rules.DRIFT_BOOST_TIER_1_S)
	_events.append(Event.RELEASE_BOOST)


func _apply_steering(dt: float, steer: Steer.Kind, track: RallyTrack) -> void:
	if steer == Steer.Kind.NONE:
		return
	if new_drift != null and new_drift.following():
		_pose.take(x, y, heading)
		heading = NewDrift.follow_heading(_pose, track, speed, Rules.STEER_RATE_RAD_PER_S * _turn_scale() * dt)
		new_drift.look(track.nearest_progress(x, y), track.length())
		if drifting():
			_drift_s += dt
		return
	var factor := steer_factor(steer)
	var drift := 1.0
	if drifting():
		drift = Rules.COMPUTER_DRIFT_TURN_RATE_FACTOR if computer_steered else Rules.DRIFT_TURN_RATE_FACTOR
	heading += Steer.sign_of(steer) * Rules.STEER_RATE_RAD_PER_S * _turn_scale() * factor * drift * dt
	if drifting():
		_drift_s += dt * _turn_scale() * drift_charge_factor
	_held_s += dt * _turn_scale()
	if new_drift != null:
		var fast := speed > cruise * Rules.DRIFT_MIN_SPEED_FACTOR
		if new_drift.hold(dt, DriftTiming.hold_s(drift_timing), track.nearest_progress(x, y), track.length(), fast):
			_drift_dir = steer
			_drift_s = 0.0
	elif (not drifting() and _held_s >= DriftTiming.hold_s(drift_timing)
			and speed > cruise * Rules.DRIFT_MIN_SPEED_FACTOR):
		_drift_dir = steer
		_drift_s = 0.0


# Light and Strong: ease the heading toward the road.
func _apply_help(dt: float, steer: Steer.Kind, track: RallyTrack, help: SteeringHelp.Help, bumped_last: bool) -> void:
	var rate := CarHelp.rate(bumped_last or CarEdges.near_edge(track, x, y), help, steer != Steer.Kind.NONE, edges.on_grass())
	if rate > 0.0:
		_pose.take(x, y, heading)
		heading = CarHelp.eased(_pose, track, edges.grass_side, rate * _turn_scale() * dt)


# Turn rates grow with the speed setting, so corners keep their shape (1 at the usual speed).
func _turn_scale() -> float:
	return cruise / Rules.CRUISE_TILES_PER_S


func _update_speed() -> void:
	var s := cruise * speed_scale * hit_scale
	var boost := boost_factor if boost_remaining > 0.0 else 1.0
	if new_drift != null:
		# A drift's pay never stacks with a pad or bolt boost: the larger one wins.
		boost = maxf(boost, new_drift.pay_factor())
	s *= boost
	if _wall_slow_remaining > 0.0:
		s *= 1.0 - Rules.WALL_SPEED_LOSS
	speed = s * edges.speed_share()
	if new_drift != null:
		speed *= new_drift.speed_share()
