## One car of a recorded race driven again with the ported rules, in the order the Dart sim takes a step: the car, then
## its items, then its lap count and finish.
extends RefCounted

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyItems := preload("res://scripts/rally/rally_items.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const EVENT_NAMES: Dictionary[int, String] = {
	RallyCar.Event.DRIFT_TIER_1: "driftTier1",
	RallyCar.Event.DRIFT_TIER_2: "driftTier2",
	RallyCar.Event.RELEASE_BOOST: "releaseBoost",
	RallyCar.Event.WALL_BUMP: "wallBump",
	RallyCar.Event.PAD_BOOST: "padBoost",
}

var car: RallyCar
var items: RallyCarItems
var world: RallyItems
## The item marks of the last step, named as the recorder names them.
var marks: Array[String] = []

var _trace: RallyTrace
var _index: int
var _track: RallyTrack
var _time_s := 0.0
var _frozen: int


func _init(trace: RallyTrace, index: int) -> void:
	_trace = trace
	_index = index
	_track = RallyTrack.by_id(trace.track_id())
	_frozen = _countdown_steps()
	var row: Array = trace.states()[0]["cars"][index]
	var speed: float = trace.setting("speed")
	var seat: String = trace.seats()[index]
	car = RallyCar.new(seat, row[trace.column("x")], row[trace.column("y")], row[trace.column("heading")], speed)
	var timing: String = trace.setting("drift")
	car.drift_timing = DriftTiming.Timing.keys().find(timing.to_upper()) as DriftTiming.Timing
	var car_size: float = trace.setting("carSize")
	var rabbit: RallyRabbit = RallyRabbit.from_draw(trace.draws()[0])
	world = RallyItems.new(_track, rabbit, car_size)
	items = RallyCarItems.new(car, world)


## Takes step `step` (1 is the first) and returns the names of the car's events.
func step(step_number: int) -> Array[String]:
	marks.clear()
	_time_s += _trace.dt()
	var names: Array[String] = []
	if step_number <= _frozen or car.finished:
		return names
	var events := _drive(step_number)
	var was_bolts := car.bolts
	var was_shield := car.has_shield
	var was_slow := items.slow_remaining()
	var was_taken := items.taken_items()
	events.append_array(items.update(_trace.dt(), _time_s, _back_half(step_number)))
	if car.track_distance(_track) > 0:
		items.lap_started()
	var laps: float = _trace.setting("laps")
	car.finished = car.laps_completed >= laps
	_note_hazards(was_slow, was_taken)
	_note_pickups(was_bolts, was_shield)
	for event in events:
		names.append(EVENT_NAMES[event])
	return names


func _drive(step_number: int) -> Array[RallyCar.Event]:
	var named: String = _trace.setting("help")
	var help := SteeringHelp.Help.keys().find(named.to_upper()) as SteeringHelp.Help
	var steer := _trace.steer(car.id, step_number) as Steer.Kind
	if _trace.dropped_at(car.id) <= step_number:
		help = SteeringHelp.Help.STRONG
		steer = Steer.Kind.NONE
	return car.step(_trace.dt(), steer, _track, help)


## Ranking is not ported yet, so the back half is read from the places last recorded before this step.
func _back_half(step_number: int) -> bool:
	var place := 0.0
	for state: Dictionary in _trace.states():
		if roundi(state["step"]) >= step_number:
			break
		place = state["cars"][_index][_trace.column("place")]
	return place > (_trace.seats().size() + 1) >> 1


func _note_pickups(was_bolts: int, was_shield: bool) -> void:
	var front: Array[String] = []
	if car.bolts > was_bolts:
		front.append("bolt")
	if car.has_shield and not was_shield:
		front.append("shield")
	if was_shield and not car.has_shield:
		front.append("shieldPop")
	marks = front + marks


# Which hazard slowed the car: a new cone in the taken list, a puddle by its own length, anything else is the rabbit.
func _note_hazards(was_slow: float, was_taken: Array[int]) -> void:
	var new_cone := items.taken_items().any(func(i: int) -> bool:
		return not was_taken.has(i) and _track.items[i].kind == ItemSpec.Kind.CONE)
	var slowed := items.slow_remaining() > was_slow
	var puddle := slowed and items.slow_remaining() == Rules.PUDDLE_S
	if new_cone and slowed:
		marks.append("cone")
	if puddle:
		marks.append("puddle")
	if slowed and not new_cone and not puddle and world.rabbit.active_at(_time_s):
		marks.append("rabbit")


func _countdown_steps() -> int:
	if not _trace.setting("countdown"):
		return 0
	var left := float(Rules.COUNTDOWN_S)
	var count := 0
	while left > 1e-9:
		left -= _trace.dt()
		count += 1
	return count
