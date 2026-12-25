## The standings kept from one ask to the next, by the rules' own ranking. In most steps and pictures nobody has passed
## anybody: then each car is only seen to be still ahead of the next, and nothing is made or sorted.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyRanking := preload("res://scripts/rally/rally_ranking.gd")
const RallyCatchup := preload("res://scripts/rally/rally_catchup.gd")
const RankInput := preload("res://scripts/rally/rank_input.gd")

## How often the cars have been sorted.
var sorts := 0
## How often the order has been worked out from the cars, sorted again or not.
var reads := 0

## The cars' facts, from first place to last as last sorted, their ids in that order and the back half of those.
var _standing: Array[RankInput] = []
var _ids: Array[String] = []
var _back: Array[String] = []


## Car ids from first place to last. The list is the caller's own.
func ids(cars: Dictionary[String, RallyCar], track: RallyTrack, finish_ticks: Dictionary[String, int],
		tie_winner: String) -> Array[String]:
	_work_out(cars, track, finish_ticks, tie_winner)
	return _ids.duplicate()


## The back half of the field. The list is the kept one: not to be changed, and good until the next ask.
func back_half(cars: Dictionary[String, RallyCar], track: RallyTrack, finish_ticks: Dictionary[String, int],
		tie_winner: String) -> Array[String]:
	_work_out(cars, track, finish_ticks, tie_winner)
	return _back


## Each car's facts as they are now, in no promised order.
func facts(cars: Dictionary[String, RallyCar], track: RallyTrack, finish_ticks: Dictionary[String, int],
		tie_winner: String) -> Array[RankInput]:
	if _standing.is_empty():
		for id: String in cars:
			_standing.append(RankInput.new(id, _standing.size(), 0.0, 0))
	for input in _standing:
		var car: RallyCar = cars[input.id]
		input.distance = car.race_distance(track)
		input.bolts = car.bolts
		input.finished_tick = finish_ticks.get(input.id, RankInput.NOT_FINISHED)
		input.wins_ties = input.id == tie_winner
	return _standing


func _work_out(cars: Dictionary[String, RallyCar], track: RallyTrack, finish_ticks: Dictionary[String, int],
		tie_winner: String) -> void:
	reads += 1
	facts(cars, track, finish_ticks, tie_winner)
	if _ids.is_empty() or not RallyRanking.in_order(_standing):
		_sort()


func _sort() -> void:
	sorts += 1
	RallyRanking.sort(_standing)
	_ids.clear()
	for input in _standing:
		_ids.append(input.id)
	_back = RallyCatchup.back_half(_ids)
