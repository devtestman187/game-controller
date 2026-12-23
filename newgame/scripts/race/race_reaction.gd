## What each driver shows, picture by picture: one reaction at a time, and a lean into the bends. It reads the race and
## changes nothing in it. One of these serves one race, so a new race starts plain; a winner holds until it is dropped.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const RoadBend := preload("res://scripts/race/race_road_bend.gd")

## How long each passing reaction shows: a knock taken reads longer than a knock given.
const BUMPED_S := 0.8
const BUMP_S := 0.6
const GAIN_S := 0.9
## A better place counts once it has held this long, so that two cars side by side show nothing.
const GAIN_HOLD_S := 0.5
## From one gain of a car to its next at the earliest, so that a busy pack does not cheer all the time.
const GAIN_PAUSE_S := 2.0
## The pack sorts itself out off the grid; that is no passing to cheer.
const GAIN_AFTER_GO_S := 3.0
## The lean goes all the way in, or out, in this time.
const TURN_EASE_S := 0.2
## A lean starts on a corner tighter than about 4 tiles of radius and ends once the road is wider than about 8. Two
## limits, so that a bend near one of them cannot make it flicker.
const BEND_ON_DEG_PER_TILE := 14.0
const BEND_OFF_DEG_PER_TILE := 7.0
## A car follows the road while it heads this near the road's way; again with a looser limit for a lean that runs.
const FOLLOW_ON_DEG := 35.0
const FOLLOW_OFF_DEG := 50.0
## Float slack, so that pictures adding up to a time reach it.
const SLACK_S := 1e-9
## The time each passing reaction shows.
const SHOWN_S: Dictionary[DriverState.Kind, float] = {
	DriverState.Kind.GAIN: GAIN_S, DriverState.Kind.BUMP: BUMP_S, DriverState.Kind.BUMPED: BUMPED_S}

var _sim: RallySim
var _road: RoadBend
var _states: Dictionary[String, DriverState] = {}


func _init(sim: RallySim) -> void:
	_sim = sim
	_road = RoadBend.new(sim.track)
	for id: String in sim.cars:
		_states[id] = DriverState.new()


## One picture: `delta_s` since the last one, the events of every rule step in between, and car ids from first to last.
func update(delta_s: float, events: Array[RallySimEvent], places: Array[String]) -> void:
	for id in _states:
		_age(_states[id], delta_s)
	for event in events:
		if event.kind == RallyCar.Event.BUMP:
			_offer(event.id, DriverState.Kind.BUMP)
			_offer(event.other_id, DriverState.Kind.BUMPED)
		# Only a track with edges tells a wall once a hit; loop_a says it every step a car scrapes along.
		elif event.kind == RallyCar.Event.WALL_BUMP and RallyEdges.of(_sim.track) != null:
			_offer(event.id, DriverState.Kind.BUMPED)
	for i in places.size():
		_watch_place(places[i], i + 1, delta_s)
	# Finished cars are ahead of all others, the earliest first: the car in front has won if it has finished.
	for id in _states:
		if _sim.cars[id].finished:
			_end(_states[id], DriverState.Kind.WIN if id == places[0] else DriverState.Kind.PLAIN)
		else:
			_lean(_sim.cars[id], _states[id], delta_s)


## That car's driver, the same object for the whole race.
func of(id: String) -> DriverState:
	return _states[id]


func _age(state: DriverState, delta_s: float) -> void:
	state.since_s += delta_s
	state.gain_wait_s -= delta_s
	if SHOWN_S.has(state.kind) and state.since_s >= SHOWN_S[state.kind] - SLACK_S:
		state.show(DriverState.Kind.PLAIN)


# A stronger reaction takes over; a weaker or equal one is dropped. A finished car takes none.
func _offer(id: String, kind: DriverState.Kind) -> void:
	var state := _states[id]
	if kind > state.kind and not _sim.cars[id].finished:
		state.show(kind)
		state.side = 0
		state.turn = 0.0
		state.leaning = false


func _end(state: DriverState, kind: DriverState.Kind) -> void:
	state.show(kind)
	state.side = 0
	state.turn = 0.0
	state.leaning = false


func _watch_place(id: String, place: int, delta_s: float) -> void:
	var state := _states[id]
	if place != state.seen_place:
		state.seen_place = place
		state.held_s = 0.0
		if state.settled_place == 0:
			state.settled_place = place
		return
	state.held_s += delta_s
	if state.held_s < GAIN_HOLD_S - SLACK_S or place == state.settled_place:
		return
	var gained := place < state.settled_place
	state.settled_place = place
	if gained and state.gain_wait_s <= SLACK_S and _sim.race_time_s >= GAIN_AFTER_GO_S:
		if DriverState.Kind.GAIN > state.kind:
			_offer(id, DriverState.Kind.GAIN)
			state.gain_wait_s = GAIN_PAUSE_S


func _lean(car: RallyCar, state: DriverState, delta_s: float) -> void:
	if state.kind > DriverState.Kind.TURN:
		return
	var wanted := _wanted_side(car, state.leaning)
	state.leaning = wanted != 0
	var step := delta_s / TURN_EASE_S
	# A lean to the other side waits until this one has eased out.
	if wanted != 0 and (state.side == wanted or state.side == 0):
		state.side = wanted
		state.turn = minf(1.0, state.turn + step)
	else:
		state.turn = maxf(0.0, state.turn - step)
		if state.turn <= SLACK_S:
			state.turn = 0.0
			state.side = 0
	state.show(DriverState.Kind.TURN if state.turn > 0.0 else DriverState.Kind.PLAIN)


# The inside of the bend under the car, -1 or 1, or 0 where it has no reason to lean.
func _wanted_side(car: RallyCar, leaning: bool) -> int:
	# Before the first racing step the rules have not placed the cars along the loop, and none moves.
	if _sim.race_time_s <= 0.0 or _sim.race_over():
		return 0
	var progress := car.race_distance(_sim.track)
	var bend := _road.bend_deg_per_tile(progress)
	if absf(bend) < (BEND_OFF_DEG_PER_TILE if leaning else BEND_ON_DEG_PER_TILE):
		return 0
	var off := absf(angle_difference(_road.heading_rad(progress), car.heading))
	if off > deg_to_rad(FOLLOW_OFF_DEG if leaning else FOLLOW_ON_DEG):
		return 0
	return 1 if bend > 0.0 else -1
