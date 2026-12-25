## Where across the road a computer driver wants to be: over a ramp or beside it, or through a bolt or a pad. It reads
## only what a player sees: the road, the items on it, which of them its car already has, and the rabbit's warning.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyRamp := preload("res://scripts/rally/rally_ramp.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Line := preload("res://scripts/rally/rally_driver_line.gd")

## How far ahead a ramp is seen and decided about.
const RAMP_SIGHT_TILES := 3.5
## How far ahead an item is steered for.
const ITEM_SIGHT_TILES := 2.5
## An item this close is past steering for; the aim moves on to what follows.
const ITEM_DONE_TILES := 0.15
## A ramp whose lip is this close before the rabbit's spot jumps the car over the rabbit.
const RAMP_CLEARS_RABBIT_TILES := 2.0
## Lateral aim, in tiles right of the middle: onto a ramp, and clear of one not wanted.
const ONTO_RAMP_TILES := 0.5
const OFF_RAMP_TILES := 0.4
## The farthest from the middle the driver aims for an item, so it does not scrape the wall.
const AIM_LIMIT_TILES := 0.6
## Share of passes a driver takes a ramp for fun, at strength 0 and 1.
const RAMP_CHANCE_WEAK := 0.25
const RAMP_CHANCE_STRONG := 0.45
## Share of passes it jumps when the ramp clears a rabbit it has been warned of.
const RAMP_CHANCE_RABBIT := 0.95
## Share of bolts and pads it bothers to steer for, at strength 0 and 1.
const ITEM_CHANCE_WEAK := 0.3
const ITEM_CHANCE_STRONG := 1.0

var _strength: float
var _rng: RandomNumberGenerator
var _line: Line
# By ramp number: the number drawn for the pass under way. It jumps when the draw is under the chance of that moment.
var _ramp_draws: Dictionary[int, float] = {}
# By item number: whether the pass under way goes for it.
var _item_wanted: Dictionary[int, bool] = {}
# The bolts and pads of the item list looked over: their numbers in it, ascending, and their places along the road.
var _looked_over: Array[ItemSpec] = []
var _target_items := PackedInt32Array()
var _target_progresses := PackedFloat64Array()


func _init(how_strong: float, rng: RandomNumberGenerator, line: Line) -> void:
	_strength = how_strong
	_rng = rng
	_line = line


## The lateral aim for a car at `progress`: `x` tiles right of the middle, at `y` tiles ahead at the most.
func aim(sim: RallySim, car: RallyCar, progress: float) -> Vector2:
	var ramp_aim := _ramp_aim(sim, progress)
	if ramp_aim.y >= 0.0:
		return ramp_aim
	var want := _item_aim(sim, car, progress)
	want.x = _line.around(sim, car, progress, want.x)
	return want


## True when a bolt the car can still take lies within `reach` tiles of road after `from`.
func bolt_between(sim: RallySim, car: RallyCar, from: float, reach: float) -> bool:
	var taken := sim.car_items[car.id].taken_items()
	for i in sim.track.items.size():
		var spec: ItemSpec = sim.track.items[i]
		var bolt := spec.kind == ItemSpec.Kind.BOLT and not taken.has(i)
		if bolt and fposmod(spec.progress - from, sim.track.length()) <= reach:
			return true
	return false


# (lateral, distance to the lip) while a ramp is near, else a negative distance.
func _ramp_aim(sim: RallySim, progress: float) -> Vector2:
	var out := Vector2(0.0, -1.0)
	if not sim.settings.ramps:
		return out
	var length := sim.track.length()
	for i in sim.track.ramps.size():
		var ramp: RallyRamp = sim.track.ramps[i]
		var to_lip := fposmod(ramp.lip_progress - progress, length)
		if to_lip > RAMP_SIGHT_TILES:
			_ramp_draws.erase(i)
			continue
		if not _ramp_draws.has(i):
			_ramp_draws[i] = _rng.randf()
		var wanted := _ramp_draws[i] < _ramp_chance(sim, ramp)
		var lateral := ramp.side * ONTO_RAMP_TILES if wanted else -ramp.side * OFF_RAMP_TILES
		out = Vector2(lateral, to_lip)
	return out


func _ramp_chance(sim: RallySim, ramp: RallyRamp) -> float:
	var rabbit := sim.world.rabbit
	var warned := rabbit.warning_at(sim.time_s) or rabbit.active_at(sim.time_s)
	var before := fposmod(sim.track.rabbit_progress - ramp.lip_progress, sim.track.length())
	if warned and before < RAMP_CLEARS_RABBIT_TILES:
		return RAMP_CHANCE_RABBIT
	return lerpf(RAMP_CHANCE_WEAK, RAMP_CHANCE_STRONG, _strength)


# The nearest bolt or pad ahead that the car can still take and the driver wants; the driver's own line without one.
func _item_aim(sim: RallySim, car: RallyCar, progress: float) -> Vector2:
	var taken := sim.car_items[car.id].taken_items()
	var length := sim.track.length()
	var best := Vector2(_line.home(sim, car),ITEM_SIGHT_TILES)
	if not is_same(_looked_over, sim.track.items):
		_look_over(sim.track.items)
	for k in _target_progresses.size():
		var away := fposmod(_target_progresses[k] - progress, length)
		if away > ITEM_SIGHT_TILES:
			_item_wanted.erase(_target_items[k])
			continue
		if away < ITEM_DONE_TILES or away >= best.y:
			continue
		var i := _target_items[k]
		if taken.has(i):
			continue
		if not _item_wanted.has(i):
			_item_wanted[i] = _rng.randf() < lerpf(ITEM_CHANCE_WEAK, ITEM_CHANCE_STRONG, _strength)
		if _item_wanted[i]:
			best = Vector2(clampf(sim.track.items[i].lateral, -AIM_LIMIT_TILES, AIM_LIMIT_TILES), away)
	return best


# A track's items do not change once it has them, so the bolts and pads among them are picked out once: every driver
# asks in every step. A track given another list is looked over again.
func _look_over(items: Array[ItemSpec]) -> void:
	_looked_over = items
	_target_items.clear()
	_target_progresses.clear()
	for i in items.size():
		var spec: ItemSpec = items[i]
		if spec.kind == ItemSpec.Kind.BOLT or spec.kind == ItemSpec.Kind.PAD:
			_target_items.append(i)
			_target_progresses.append(spec.progress)
