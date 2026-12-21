## The standings, with the cases of today's rally_ranking_test.dart and rally_catchup_test.dart.
extends "res://tests/rally/rally_case.gd"

const Ranking := preload("res://scripts/rally/rally_ranking.gd")
const RankInput := preload("res://scripts/rally/rank_input.gd")
const RallyPlace := preload("res://scripts/rally/rally_place.gd")


func _ids(places: Array[RallyPlace]) -> Array:
	return places.map(func(p: RallyPlace) -> String: return p.id)


func _car(id: String, slot: int, distance: float, bolts := 0, tick := RankInput.NOT_FINISHED) -> RankInput:
	return RankInput.new(id, slot, distance, bolts, tick)


func _order(cars: Array[RankInput]) -> Array:
	return _ids(Ranking.rank_cars(cars))


func test_finished_cars_come_first_by_finish_tick() -> void:
	var places := Ranking.rank_cars(
			[_car("a", 0, 50.0), _car("b", 1, 180.0, 0, 4000), _car("c", 2, 180.0, 0, 3900)])
	eq(_ids(places), ["c", "b", "a"], "order")
	eq(places.map(func(p: RallyPlace) -> int: return p.place), [1, 2, 3], "places")
	eq(places.map(func(p: RallyPlace) -> int: return p.finished_tick), [3900, 4000, -1], "ticks")


func test_a_finished_car_ranks_ahead_of_a_farther_car_still_running() -> void:
	eq(_order([_car("a", 0, 90.0, 9), _car("b", 1, 4.0, 0, 0)]), ["b", "a"], "order")


func test_running_cars_rank_by_distance_before_bolts() -> void:
	eq(_order([_car("a", 0, 10.0, 9), _car("b", 1, 30.0), _car("c", 2, 20.0)]), ["b", "c", "a"], "order")


func test_the_smallest_lead_in_distance_counts() -> void:
	eq(_order([_car("a", 0, 7.0, 9), _car("b", 1, 7.000000000000001)]), ["b", "a"], "order")


func test_a_car_behind_the_line_ranks_last() -> void:
	eq(_order([_car("a", 0, -0.5), _car("b", 1, 0.0), _car("c", 2, -0.25)]), ["b", "c", "a"], "order")


func test_a_same_tick_finish_goes_to_bolts_not_distance() -> void:
	eq(_order([_car("a", 0, 181.0, 2, 100), _car("b", 1, 180.0, 5, 100)]), ["b", "a"], "order")


func test_equal_bolts_go_to_the_lower_slot() -> void:
	var finished: Array[RankInput] = [_car("a", 3, 180.0, 4, 100), _car("b", 1, 180.0, 4, 100),
			_car("c", 2, 180.0, 4, 100)]
	eq(_order(finished), ["b", "c", "a"], "finished")
	eq(_order([_car("a", 2, 7.0, 1), _car("b", 1, 7.0, 3), _car("c", 0, 7.0, 1)]), ["b", "c", "a"], "running")


func test_places_are_unique_for_8_cars_that_all_tie() -> void:
	var cars: Array[RankInput] = []
	for i in 8:
		cars.append(_car("p%d" % i, i, 0.0, 0, 7 if i % 2 == 0 else RankInput.NOT_FINISHED))
	var places := Ranking.rank_cars(cars)
	eq(_ids(places), ["p0", "p2", "p4", "p6", "p1", "p3", "p5", "p7"], "order")
	eq(places.map(func(p: RallyPlace) -> int: return p.place), [1, 2, 3, 4, 5, 6, 7, 8], "places")


func test_ranking_leaves_the_given_list_in_its_order() -> void:
	var cars: Array[RankInput] = [_car("a", 0, 1.0), _car("b", 1, 2.0)]
	eq(_order(cars), ["b", "a"], "ranked")
	eq([cars[0].id, cars[1].id], ["a", "b"], "given")


func test_one_car_is_first_and_no_cars_give_no_places() -> void:
	eq(_order([_car("a", 0, 1.0)]), ["a"], "one car")
	eq(_order([] as Array[RankInput]), [], "none")
