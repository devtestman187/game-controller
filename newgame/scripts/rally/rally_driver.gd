## The computer driver of one car, after the bots of today's tuning tests: it follows the road toward a point a little
## ahead, goes for bolts and pads, sometimes takes a ramp, drifts corners and makes small mistakes. It holds only what a
## player can hold and reads only what a player sees. Its random numbers are its own, never the race's.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyCorner := preload("res://scripts/rally/rally_corner.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Plan := preload("res://scripts/rally/rally_driver_plan.gd")
const Line := preload("res://scripts/rally/rally_driver_line.gd")
const Bends := preload("res://scripts/rally/rally_driver_bend.gd")

## How far ahead the driver aims, at strength 0 and 1.
const LOOK_WEAK_TILES := 0.75
const LOOK_STRONG_TILES := 1.1
## Never aim closer than this, or the car weaves.
const LOOK_MIN_TILES := 0.6
## Heading error let be before it steers, at strength 0 and 1.
const DEADBAND_WEAK_RAD := 0.25
const DEADBAND_STRONG_RAD := 0.12
## A heading error past this counts as facing back.
const TURN_BACK_RAD := 2.6
## How late a strength 0 driver acts at the usual speed; a faster car gets a shorter delay, so it stays drivable.
const REACTION_WEAK_S := 0.15
## The aim wanders by up to this, at strength 0 and 1, and picks a new error this often.
const WOBBLE_WEAK_RAD := 0.45
const WOBBLE_STRONG_RAD := 0.03
const WOBBLE_MIN_S := 0.6
const WOBBLE_MAX_S := 1.8
## A lapse holds one steer, whatever the road does, for this long; a strength 0 driver has one this often on average.
const LAPSE_S := 0.3
const LAPSE_EVERY_S := 4.0
## A drift starts this far before a corner's apex, and only if the start is noticed within the window.
const DRIFT_LEAD_TILES := 1.3
const DRIFT_WINDOW_TILES := 0.3
## The drift lets go when the nose is this close to the road after the corner, which is this far past the apex.
const DRIFT_RELEASE_RAD := 0.1
const DRIFT_EXIT_TILES := 1.6
## It also lets go this close to the road edge, and after this long at the usual speed.
const DRIFT_WALL_MARGIN_TILES := 0.2
## On soft edges, where the hedge holds a car's side, a driver with a line ends a drift this far in instead. It also
## steers off a side once it is SIDE_SHY_TILES from the middle and not yet turned SIDE_TURNED_IN_RAD back in.
const SOFT_DRIFT_WALL_MARGIN_TILES := 0.5
const SIDE_SHY_TILES := 0.65
const SIDE_TURNED_IN_RAD := -0.15
const DRIFT_MAX_S := 2.0
## Without this much gain for this long (both at the usual speed) the driver drops all its habits and just gets out.
const STUCK_GAIN_TILES := 0.3
const STUCK_S := 1.0

var car_id: String
var strength: float

var _rng := RandomNumberGenerator.new()
var _plan: Plan
var _line: Line
# The big bends, with the new drift.
var _bends: Bends
# Decisions waiting out the reaction delay, oldest first: when made and what.
var _queue_s: Array[float] = []
var _queue: Array[Steer.Kind] = []
var _out := Steer.Kind.NONE
var _wobble_rad := 0.0
var _next_wobble_s := 0.0
var _lapse_until_s := 0.0
var _lapse_steer := Steer.Kind.NONE
var _back_turn := Steer.Kind.NONE
var _drift_corner: RallyCorner = null
var _drift_start_s := 0.0
var _last_corner := ""
var _stuck_from_tiles := 0.0
var _stuck_from_s := 0.0
var _time_s := 0.0


func _init(of_car: String, how_strong: float, driver_seed: int) -> void:
	car_id = of_car
	strength = clampf(how_strong, 0.0, 1.0)
	_rng.seed = driver_seed
	_line = Line.new(driver_seed)
	_bends = Bends.new(strength, driver_seed)
	_plan = Plan.new(strength, _rng, _line)


## In place of steer() for a step in which someone else holds the wheel. Only the clock runs on; what the driver was in
## the middle of is dropped, since the race will have moved on by the time it takes over.
func wait(sim: RallySim) -> void:
	_time_s = sim.time_s
	_queue.clear()
	_queue_s.clear()
	_out = Steer.Kind.NONE
	_lapse_until_s = 0.0
	_back_turn = Steer.Kind.NONE
	_drift_corner = null
	_bends.drop()
	_stuck_from_s = 0.0


## What this driver holds for the coming step of `sim`.
func steer(sim: RallySim) -> Steer.Kind:
	var car: RallyCar = sim.cars[car_id]
	car.computer_steered = true
	# The clock moves on every call, also while there is nothing to hold, so that the first step after "Go" or a
	# landing does not count the whole wait toward a lapse.
	var step_s := sim.time_s - _time_s
	_time_s = sim.time_s
	if car.finished or car.airborne() or sim.phase != RallySim.Phase.RACING:
		return Steer.Kind.NONE
	var pace := sim.settings.speed
	var progress := sim.track.nearest_progress(car.x, car.y)
	var stuck := _is_stuck(sim, car, pace)
	var turning_back := _turn_back(sim, car, progress)
	if stuck or turning_back != Steer.Kind.NONE:
		_queue.clear()
		_queue_s.clear()
		_drift_corner = null
		_bends.drop()
		_out = turning_back
		if _out == Steer.Kind.NONE:
			_out = _toward(car, sim.track.point_at(progress + LOOK_MIN_TILES), 0.0)
		return _without_drift(car, _out)
	var wanted := Steer.Kind.NONE
	if car.new_drift == null:
		wanted = _drift_steer(sim, car, progress, pace)
	else:
		var held := _bends.steer(car, sim.track, progress, step_s)
		if _bends.busy:
			# The press at a bend has its own lateness: only a lapse comes on top of it.
			_queue.clear()
			_queue_s.clear()
			_out = _lapsed(held, step_s, pace)
			return _out
	if wanted == Steer.Kind.NONE:
		wanted = _line_steer(sim, car, progress)
	if wanted == Steer.Kind.NONE and _minds_the_side(sim):
		wanted = _off_the_side(sim, car, progress)
	_out = _delayed(_lapsed(wanted, step_s, pace), pace)
	return _out if _drift_corner != null else _without_drift(car, _out)


# Which way to turn while facing back along the road, else NONE. Both ways are as far, so the driver picks the one away
# from the nearer wall and stays with it until the car is across the road, instead of dithering between the two.
func _turn_back(sim: RallySim, car: RallyCar, progress: float) -> Steer.Kind:
	var along := sim.track.tangent_at(progress)
	var off := absf(wrapf(atan2(along.y, along.x) - car.heading, -PI, PI))
	if off < PI / 2.0:
		_back_turn = Steer.Kind.NONE
	elif off > TURN_BACK_RAD and _back_turn == Steer.Kind.NONE:
		# Facing back, the car's right is the road's left.
		var on_right := sim.track.lateral_offset(car.x, car.y) >= 0.0
		_back_turn = Steer.Kind.RIGHT if on_right else Steer.Kind.LEFT
	return _back_turn


# True on a track whose edges hold a car's side, for a driver that keeps a line.
func _minds_the_side(sim: RallySim) -> bool:
	return sim.settings.driver_lines and sim.track.edges != null


# A car far to one side and not yet turned back steers in before the hedge or the grass gets it.
func _off_the_side(sim: RallySim, car: RallyCar, progress: float) -> Steer.Kind:
	var lateral := sim.track.lateral_offset(car.x, car.y)
	var along := sim.track.tangent_at(progress)
	# How far the nose points toward that side.
	var out_rad := wrapf(car.heading - atan2(along.y, along.x), -PI, PI) * signf(lateral)
	if absf(lateral) <= SIDE_SHY_TILES or out_rad <= SIDE_TURNED_IN_RAD:
		return Steer.Kind.NONE
	return Steer.Kind.LEFT if lateral > 0.0 else Steer.Kind.RIGHT


# A player ends a drift they did not want by letting go for a moment.
func _without_drift(car: RallyCar, wanted: Steer.Kind) -> Steer.Kind:
	return Steer.Kind.NONE if car.drifting() else wanted


func _is_stuck(sim: RallySim, car: RallyCar, pace: float) -> bool:
	var at := car.race_distance(sim.track)
	if at > _stuck_from_tiles + STUCK_GAIN_TILES or _stuck_from_s == 0.0:
		_stuck_from_tiles = at
		_stuck_from_s = sim.time_s
	return sim.time_s - _stuck_from_s > STUCK_S / pace


func _line_steer(sim: RallySim, car: RallyCar, progress: float) -> Steer.Kind:
	if sim.time_s >= _next_wobble_s:
		var most := lerpf(WOBBLE_WEAK_RAD, WOBBLE_STRONG_RAD, strength)
		_wobble_rad = _rng.randf_range(-most, most)
		_next_wobble_s = sim.time_s + _rng.randf_range(WOBBLE_MIN_S, WOBBLE_MAX_S) / sim.settings.speed
	var want := _plan.aim(sim, car, progress)
	var look := clampf(want.y, LOOK_MIN_TILES, lerpf(LOOK_WEAK_TILES, LOOK_STRONG_TILES, strength))
	var target := sim.track.point_beside(progress + look, want.x)
	return _toward(car, target, _wobble_rad)


func _toward(car: RallyCar, target: RallyVec, off_rad: float) -> Steer.Kind:
	var error := wrapf(atan2(target.y - car.y, target.x - car.x) + off_rad - car.heading, -PI, PI)
	var deadband := lerpf(DEADBAND_WEAK_RAD, DEADBAND_STRONG_RAD, strength)
	if error > deadband:
		return Steer.Kind.RIGHT
	return Steer.Kind.LEFT if error < -deadband else Steer.Kind.NONE


# The corner's direction while a drift is on, else NONE. Stronger drivers drift more of the flagged corners.
func _drift_steer(sim: RallySim, car: RallyCar, progress: float, pace: float) -> Steer.Kind:
	if _drift_corner != null:
		var held := _corner_steer(_drift_corner)
		var margin := SOFT_DRIFT_WALL_MARGIN_TILES if _minds_the_side(sim) else DRIFT_WALL_MARGIN_TILES
		var edge := sim.track.road_width / 2.0 - margin
		var near_wall := sim.track.distance_to_centerline(car.x, car.y) >= edge
		var to_go := _exit_error(sim, car, _drift_corner) * Steer.sign_of(held)
		if to_go > DRIFT_RELEASE_RAD and not near_wall and sim.time_s - _drift_start_s < DRIFT_MAX_S / pace:
			return held
		_drift_corner = null
		return Steer.Kind.NONE
	var length := sim.track.length()
	for corner: RallyCorner in sim.track.corners:
		if not corner.drift_allowed:
			continue
		var past := fposmod(progress - corner.progress + DRIFT_LEAD_TILES, length)
		if past > DRIFT_WINDOW_TILES:
			continue
		var key := "%d %f" % [car.laps_completed, corner.progress]
		if key == _last_corner:
			continue
		_last_corner = key
		var held := _corner_steer(corner)
		# A bolt on the way out is worth more than the drift that would carry the car past it.
		if _plan.bolt_between(sim, car, corner.progress, DRIFT_EXIT_TILES):
			continue
		if _rng.randf() < strength and _exit_error(sim, car, corner) * Steer.sign_of(held) > DRIFT_RELEASE_RAD:
			_drift_corner = corner
			_drift_start_s = sim.time_s
			return held
	return Steer.Kind.NONE


func _corner_steer(corner: RallyCorner) -> Steer.Kind:
	return Steer.Kind.RIGHT if corner.turn == RallyCorner.Turn.RIGHT else Steer.Kind.LEFT


# Heading error to the road that follows the corner; positive turns right.
func _exit_error(sim: RallySim, car: RallyCar, corner: RallyCorner) -> float:
	var along := sim.track.tangent_at(corner.progress + DRIFT_EXIT_TILES)
	return wrapf(atan2(along.y, along.x) - car.heading, -PI, PI)


# Small mistakes: now and then a weak driver keeps one steer for a moment.
func _lapsed(wanted: Steer.Kind, step_s: float, pace: float) -> Steer.Kind:
	if _time_s < _lapse_until_s:
		return _lapse_steer
	if _rng.randf() < (1.0 - strength) * step_s * pace / LAPSE_EVERY_S:
		_lapse_until_s = _time_s + LAPSE_S / pace
		_lapse_steer = _out
	return wanted


func _delayed(wanted: Steer.Kind, pace: float) -> Steer.Kind:
	_queue_s.append(_time_s)
	_queue.append(wanted)
	var due := _time_s - (1.0 - strength) * REACTION_WEAK_S / pace + RallySim.TIMER_SLACK_S
	var out := _out
	while not _queue.is_empty() and _queue_s[0] <= due:
		out = _queue.pop_front()
		_queue_s.pop_front()
	return out
