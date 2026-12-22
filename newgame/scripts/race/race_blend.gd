## The two ends of the race's last rule step, for drawing between them. It only reads the rules' cars.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const Pose := preload("res://scripts/race/race_pose.gd")

var _before: Dictionary[String, Pose] = {}
var _after: Dictionary[String, Pose] = {}
var _now: Dictionary[String, Pose] = {}
var _before_s := 0.0
var _after_s := 0.0


func before_step(sim: RallySim) -> void:
	_before_s = sim.time_s
	_take(_before, sim)


func after_step(sim: RallySim) -> void:
	_after_s = sim.time_s
	_take(_after, sim)


## The car as it stands now: the end to draw toward.
func to_of(id: String, sim: RallySim) -> Pose:
	if not _now.has(id):
		_now[id] = Pose.new()
	_now[id].take(sim.cars[id], sim.track)
	return _now[id]


## The end to draw from, for the car `to` that to_of() gave. A car that something other than the last step has moved
## has no way there to draw: it is where it is.
func from_of(id: String, to: Pose) -> Pose:
	return _before[id] if _after.has(id) and _same(_after[id], to) else to


## The race's time of what is drawn, `share` of the way from the one end to the other.
func time_s(sim: RallySim, share: float) -> float:
	return lerpf(_before_s, _after_s, share) if sim.time_s == _after_s else sim.time_s


# True when both show the same car in the same place: nothing has moved it in between.
static func _same(a: Pose, b: Pose) -> bool:
	return a.at == b.at and a.heading == b.heading and a.nose == b.nose and a.jump_progress == b.jump_progress


func _take(into: Dictionary[String, Pose], sim: RallySim) -> void:
	for id: String in sim.cars:
		if not into.has(id):
			into[id] = Pose.new()
		into[id].take(sim.cars[id], sim.track)
