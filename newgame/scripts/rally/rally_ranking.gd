## The standings: finished cars first by earlier finish tick; the rest by more distance. A tie goes to more bolts, then
## at the finish to the car that wins ties, then the lower slot, so places are unique.
extends RefCounted

const RankInput := preload("res://scripts/rally/rank_input.gd")
const RallyPlace := preload("res://scripts/rally/rally_place.gd")


static func rank_cars(cars: Array[RankInput]) -> Array[RallyPlace]:
	var sorted := cars.duplicate()
	sort(sorted)
	var out: Array[RallyPlace] = []
	for car: RankInput in sorted:
		out.append(RallyPlace.new(car.id, out.size() + 1, car.finished_tick))
	return out


## Puts them into the standings' order.
static func sort(cars: Array[RankInput]) -> void:
	# sort_custom is not stable; that cannot show, because no two cars share a slot.
	cars.sort_custom(_ahead)


## True when sort() would leave them as they are: each is ahead of the next, and no two are level.
static func in_order(cars: Array[RankInput]) -> bool:
	for i in range(1, cars.size()):
		if not _ahead(cars[i - 1], cars[i]):
			return false
	return true


static func _ahead(a: RankInput, b: RankInput) -> bool:
	var a_done := a.finished_tick != RankInput.NOT_FINISHED
	var b_done := b.finished_tick != RankInput.NOT_FINISHED
	if a_done != b_done:
		return a_done
	if a_done:
		if a.finished_tick != b.finished_tick:
			return a.finished_tick < b.finished_tick
	elif a.distance != b.distance:
		return a.distance > b.distance
	if a.bolts != b.bolts:
		return a.bolts > b.bolts
	# Only at the finish: on the grid two cars are level too, and the last seat starts last.
	if a_done and a.wins_ties != b.wins_ties:
		return a.wins_ties
	return a.slot < b.slot
