## The standings' car ids for whoever asks in a running picture, by the rules' own ranking. In most pictures nobody has
## passed anybody: then each car is only seen to be still ahead of the next, and nothing is made or sorted.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyRanking := preload("res://scripts/rally/rally_ranking.gd")
const RankInput := preload("res://scripts/rally/rank_input.gd")

## How often the cars have been sorted.
var sorts := 0
## How often the order has been worked out from the cars, sorted again or not.
var reads := 0

## The cars' facts, from first place to last as last sorted, and their ids in that order.
var _standing: Array[RankInput] = []
var _ids: Array[String] = []


## The list is the caller's own.
func ids(sim: RallySim) -> Array[String]:
	reads += 1
	if _standing.is_empty():
		for id: String in sim.cars:
			_standing.append(RankInput.new(id, _standing.size(), 0.0, 0))
	for input in _standing:
		var car: RallyCar = sim.cars[input.id]
		input.distance = car.race_distance(sim.track)
		input.bolts = car.bolts
		input.finished_tick = sim.finish_ticks.get(input.id, RankInput.NOT_FINISHED)
		input.wins_ties = input.id == sim.tie_winner

	if _ids.is_empty() or not RallyRanking.in_order(_standing):
		_sort()
	return _ids.duplicate()


func _sort() -> void:
	sorts += 1
	RallyRanking.sort(_standing)
	_ids.clear()
	for input in _standing:
		_ids.append(input.id)
