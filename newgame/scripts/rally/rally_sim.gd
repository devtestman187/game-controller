## The race world: a track and its cars, the start countdown, laps, the last call and the ranking. A step takes its
## length and the inputs; random numbers come from the draw passed in (seeded_draw in play, a recording in a replay).
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyItems := preload("res://scripts/rally/rally_items.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const RallyRanking := preload("res://scripts/rally/rally_ranking.gd")
const RankInput := preload("res://scripts/rally/rank_input.gd")
const RallyPlace := preload("res://scripts/rally/rally_place.gd")
const RallyCatchup := preload("res://scripts/rally/rally_catchup.gd")
const RallyBump := preload("res://scripts/rally/rally_bump.gd")
const RallySeed := preload("res://scripts/rally/rally_seed.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

enum Phase { COUNTDOWN, RACING, FINISHED }

## Float slack when a countdown or a timer is meant to hit exactly zero.
const TIMER_SLACK_S := 1e-9

var track: RallyTrack
var settings: RallySettings
## Stable from the track and the round.
var race_seed: int
var world: RallyItems
## Cars and what each has taken, by seat id, in slot order (slot 0 is the front row, left lane).
var cars: Dictionary[String, RallyCar] = {}
var car_items: Dictionary[String, RallyCarItems] = {}
var phase := Phase.RACING
## Steps simulated so far, the countdown included; finish order uses it.
var tick := 0
var time_s := 0.0
## Seconds of racing, after the countdown.
var race_time_s := 0.0
## The tick and the racing time each finished car crossed its last line.
var finish_ticks: Dictionary[String, int] = {}
var finish_times_s: Dictionary[String, float] = {}
## The steering help of cars that do not take the race's setting.
var help_of: Dictionary[String, SteeringHelp.Help] = {}
## The car that takes an exact tie at the finish; with none, the lower seat does.
var tie_winner := ""

var _slots: Array[RallySlot]
var _contact: RallyBump
var _dropped: Array[String] = []
var _countdown_left_s := 0.0
var _last_call_on := false
var _last_call_left_s := 0.0


func _init(on_track: RallyTrack, slots: Array[RallySlot], rules: RallySettings, draw: Callable) -> void:
	track = on_track
	settings = rules
	_slots = slots.duplicate()
	race_seed = RallySeed.race_seed(track.id, rules.race_round)
	if rules.countdown:
		phase = Phase.COUNTDOWN
		_countdown_left_s = Rules.COUNTDOWN_S
	# The first and only draw of a race: the rabbit's phase.
	var first_draw: float = draw.call()
	var rabbit: RallyRabbit = RallyRabbit.from_draw(first_draw)
	world = RallyItems.new(track, rabbit, rules.car_size, rules.hazards)
	# A grid of one car a row reaches back over the rabbit's path.
	if _slots.any(func(s: RallySlot) -> bool: return s.start_row != RallySlot.IN_PAIRS):
		rabbit.keep_away()
	for slot in _slots.size():
		var id := _slots[slot].id
		cars[id] = _spawn(id, slot)
		car_items[id] = RallyCarItems.new(cars[id], world)
	var computers: Array[String] = []
	for slot in _slots:
		if slot.kind == RallySlot.Kind.CPU:
			computers.append(slot.id)
	_contact = RallyBump.new(track, settings, computers)


## The draw of a race in play: a generator seeded with `from_seed`, giving 0..1 on each call.
static func seeded_draw(from_seed: int) -> Callable:
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed
	# A lambda keeps the generator alive; a bare method reference would not.
	return func() -> float: return rng.randf()


func _spawn(id: String, slot: int) -> RallyCar:
	var start_row := _slots[slot].start_row
	var paired := start_row == RallySlot.IN_PAIRS
	var row := slot >> 1 if paired else start_row
	# Left and right in turn: within a row of a pair, or row by row where each car has its own.
	var lane := -1.0 if (slot if paired else start_row) % 2 == 0 else 1.0
	var first := Rules.GRID_FIRST_ROW_TILES if paired else Rules.ONE_PER_ROW_FIRST_ROW_TILES
	var apart := Rules.GRID_ROW_SPACING_TILES if paired else Rules.ONE_PER_ROW_SPACING_TILES
	var progress := -(first + row * apart)
	var p := track.point_at(progress)
	var t := track.tangent_at(progress)
	# The right of the heading is (-ty, tx).
	var lateral := lane * (Rules.GRID_LANE_OFFSET_TILES if paired else Rules.ONE_PER_ROW_LANE_OFFSET_TILES)
	return RallyCar.new(id, p.x - t.y * lateral, p.y + t.x * lateral, atan2(t.y, t.x), settings.speed)


## Steps every car and returns what happened, in seat order. A seat missing from `inputs` steers straight. In the
## countdown cars stay frozen. A finished car stays where it finished.
func step(dt: float, inputs: Dictionary[String, Steer.Kind]) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	if race_over():
		return events
	tick += 1
	if phase == Phase.COUNTDOWN:
		_count_down(dt)
		return events
	if _last_call_on:
		_last_call_left_s = maxf(0.0, _last_call_left_s - dt)
	# The back half is taken from the standings before anyone moves.
	var back := back_half_ids()
	var running: Array[RallyCar] = []
	for car: RallyCar in cars.values():
		if not car.finished:
			running.append(car)
	var from := _progress_on_ground(running)
	var driven := _drive(dt, inputs, running, back)
	var bumps := _contact.step(dt, running)
	_take_off(running, from, driven)
	time_s += dt
	race_time_s += dt
	for car in running:
		events.append_array(_after_move(dt, car, driven[car.id], back.has(car.id)))
	_let_rabbit_back()
	events.append_array(bumps)
	_check_end()
	return events


func _count_down(dt: float) -> void:
	time_s += dt
	_countdown_left_s -= dt
	if _countdown_left_s <= TIMER_SLACK_S:
		_countdown_left_s = 0.0
		phase = Phase.RACING


# Moves the running cars and returns each one's driving events by id.
func _drive(dt: float, inputs: Dictionary[String, Steer.Kind], running: Array[RallyCar],
		back: Array[String]) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for car in running:
		car.drift_charge_factor = RallyCatchup.charge_factor(back.has(car.id))
		car.drift_timing = settings.drift
		if car.airborne():
			out[car.id] = car.fly(dt, track)
		elif is_dropped(car.id):
			out[car.id] = car.step(dt, Steer.Kind.NONE, track, SteeringHelp.Help.STRONG)
		else:
			var steer: Steer.Kind = inputs.get(car.id, Steer.Kind.NONE)
			out[car.id] = car.step(dt, steer, track, help_of.get(car.id, settings.help))
	return out


# Where each car on the ground is along the loop before it moves; empty when this race has no ramps.
func _progress_on_ground(running: Array[RallyCar]) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	if settings.ramps:
		for car in running:
			if not car.airborne():
				out[car.id] = track.nearest_progress(car.x, car.y)
	return out


# Sends up every car that drove over a lip in this step, after the pushes, and adds TAKEOFF to its events.
func _take_off(running: Array[RallyCar], from: Dictionary[String, float], driven: Dictionary[String, Array]) -> void:
	for car in running:
		if not from.has(car.id):
			continue
		var to := track.nearest_progress(car.x, car.y)
		for ramp in track.ramps:
			# How far across the car is costs a search: asked only once it is over the lip, taken to be on the ramp's half.
			if ramp.passed_by(track.length(), from[car.id], to, ramp.side) < 0.0:
				continue
			var flown := ramp.passed_by(track.length(), from[car.id], to, track.lateral_offset(car.x, car.y))
			if flown >= 0.0:
				car.take_off(ramp.jump_length(settings.jump_tiles), flown)
				driven[car.id].append(RallyCar.Event.TAKEOFF)


# Items, the lap count and the finish of one car, after every car has moved.
func _after_move(dt: float, car: RallyCar, driven: Array, back_half: bool) -> Array[RallySimEvent]:
	var items := car_items[car.id]
	var kinds := driven + items.update(dt, time_s, back_half)
	if car.track_distance(track) > 0:
		items.lap_started()
	if car.laps_completed >= settings.laps:
		_finish(car)
	var out: Array[RallySimEvent] = []
	for kind: RallyCar.Event in kinds:
		out.append(RallySimEvent.new(car.id, kind))
	return out


# A rabbit that keeps away comes back once the last car is clear of its path.
func _let_rabbit_back() -> void:
	if not world.rabbit.kept_away():
		return
	# The rabbit's spot as a car from behind the line meets it, plus the reach of its hit.
	var clear := track.rabbit_progress - track.length() + Rules.RABBIT_HIT_HALF_LENGTH_TILES * settings.car_size
	if cars.values().all(func(c: RallyCar) -> bool: return c.race_distance(track) >= clear):
		world.rabbit.come_back(time_s)


func _finish(car: RallyCar) -> void:
	car.finished = true
	# A finished car stays where it is, so it cannot be left hanging in the air.
	car.land()
	finish_ticks[car.id] = tick
	finish_times_s[car.id] = race_time_s
	if not _last_call_on:
		_last_call_on = true
		_last_call_left_s = Rules.LAST_CALL_S


# Every car (computer cars too) finished ends the race on this tick; else the last call or the hard stop does.
func _check_end() -> void:
	var all_finished := not cars.is_empty() and cars.values().all(func(c: RallyCar) -> bool: return c.finished)
	var called := _last_call_on and _last_call_left_s <= TIMER_SLACK_S
	var limit_s := Rules.hard_stop_s(settings.laps, track.length()) * settings.timer_scale
	var stopped := race_time_s >= limit_s - TIMER_SLACK_S
	if all_finished or called or stopped:
		phase = Phase.FINISHED
		_last_call_on = false
		_last_call_left_s = 0.0


func race_over() -> bool:
	return phase == Phase.FINISHED


## Seconds of the countdown left; 0 once the race runs.
func countdown_remaining_s() -> float:
	return _countdown_left_s if phase == Phase.COUNTDOWN else 0.0


## Gives a countdown that is still running its whole length again; nothing once the race runs.
func restart_countdown() -> void:
	if phase == Phase.COUNTDOWN:
		_countdown_left_s = Rules.COUNTDOWN_S


## Seconds of the last call left; 0 when it has not started or has ended.
func last_call_remaining_s() -> float:
	return _last_call_left_s


## Says whether the computer is driving a player's car for now.
func set_away(id: String, away: bool) -> void:
	_contact.set_away(id, away)


## A dropped phone: its car drives on with no steering under Strong help, still races and still gets a place.
func mark_dropped(id: String) -> void:
	if not _dropped.has(id):
		_dropped.append(id)


func is_dropped(id: String) -> bool:
	return _dropped.has(id)


## Everyone's place, first to last. Places are unique 1..N.
func ranking() -> Array[RallyPlace]:
	var inputs: Array[RankInput] = []
	for id: String in cars:
		var car := cars[id]
		var finished_tick: int = finish_ticks.get(id, RankInput.NOT_FINISHED)
		var input := RankInput.new(id, inputs.size(), car.race_distance(track), car.bolts, finished_tick)
		input.wins_ties = id == tie_winner
		inputs.append(input)
	return RallyRanking.rank_cars(inputs)


## The places of phone seats only, each with its real place; a computer car takes its place but is not listed.
func human_places() -> Array[RallyPlace]:
	var humans: Array[String] = []
	for slot in _slots:
		if slot.kind == RallySlot.Kind.PHONE:
			humans.append(slot.id)
	return ranking().filter(func(p: RallyPlace) -> bool: return humans.has(p.id))


## Seat ids from first place to last.
func place_order() -> Array[String]:
	var out: Array[String] = []
	for place in ranking():
		out.append(place.id)
	return out


## The back half of the field: places ceil(N/2)+1 to N.
func back_half_ids() -> Array[String]:
	return RallyCatchup.back_half(ranking())
