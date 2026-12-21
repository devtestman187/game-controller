## One car's place in the standings.
extends RefCounted

const RankInput := preload("res://scripts/rally/rank_input.gd")

var id: String
## Unique, 1..N.
var place: int
## The sim tick the car finished on, or RankInput.NOT_FINISHED.
var finished_tick: int


func _init(car_id: String, car_place: int, tick := RankInput.NOT_FINISHED) -> void:
	id = car_id
	place = car_place
	finished_tick = tick
