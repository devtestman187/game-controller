## What a step did that its events do not say, worked out from the state before and after it, as
## packages/rally_game/test/rally_trace_marks.dart does for the recorded races.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")


class Before:
	var bolts: int
	var shield: bool
	var slow_s: float
	var taken: Array[int]
	var tier: int
	var laps: int
	var finished: bool

	func _init(car: RallyCar, items: RallyCarItems) -> void:
		bolts = car.bolts
		shield = car.has_shield
		slow_s = items.slow_remaining()
		taken = items.taken_items()
		tier = car.drift_tier()
		laps = car.laps_completed
		finished = car.finished


static func snapshot(sim: RallySim) -> Dictionary[String, Before]:
	var out: Dictionary[String, Before] = {}
	for id: String in sim.cars:
		out[id] = Before.new(sim.cars[id], sim.car_items[id])
	return out


## The marks of the step just taken, each as "id name". `events` are that step's "id name" events.
static func of_step(sim: RallySim, before: Dictionary[String, Before], last_call_before: bool,
		events: Array[String]) -> Array[String]:
	var out: Array[String] = []
	if not last_call_before and sim.last_call_remaining_s() > 0.0:
		out.append(" lastCallStart")
	for id: String in sim.cars:
		for name in _car_marks(sim, id, before[id], events):
			out.append("%s %s" % [id, name])
	return out


static func _car_marks(sim: RallySim, id: String, was: Before, events: Array[String]) -> Array[String]:
	var car := sim.cars[id]
	var out: Array[String] = []
	if car.bolts > was.bolts:
		out.append("bolt")
	if car.has_shield and not was.shield:
		out.append("shield")
	if not car.has_shield and was.shield:
		out.append("shieldPop")
	out.append_array(_slow_marks(sim, id, was))
	if events.has(id + " releaseBoost"):
		out.append("boost%d" % was.tier)
	var tier_up := events.has(id + " driftTier1") or events.has(id + " driftTier2")
	if tier_up and car.drift_charge_factor > 1.0:
		out.append("catchUp")
	if car.laps_completed > was.laps:
		out.append("lap")
	if car.finished and not was.finished:
		out.append("finish")
	return out


# Which hazard slowed the car: a new cone in the taken list, a puddle by its own length, anything else is the rabbit.
static func _slow_marks(sim: RallySim, id: String, was: Before) -> Array[String]:
	var items := sim.car_items[id]
	var new_cone := items.taken_items().any(func(i: int) -> bool:
		return not was.taken.has(i) and sim.track.items[i].kind == ItemSpec.Kind.CONE)
	var slowed := items.slow_remaining() > was.slow_s
	var puddle := slowed and items.slow_remaining() == Rules.PUDDLE_S
	var out: Array[String] = []
	if new_cone and slowed:
		out.append("cone")
	if puddle:
		out.append("puddle")
	if slowed and not new_cone and not puddle and sim.world.rabbit.active_at(sim.time_s):
		out.append("rabbit")
	return out
