## The time measurement of the tests' shared case: it goes again until the limit is met, and keeps the smallest.
extends "res://tests/case.gd"

## Another test beside this one keeps the PC busy about so long.
const BUSY_MS := 1000

## What each go costs, in turn; the last stands for every go after it.
var _given: Array[Array] = []
var _asked := 0


func _next() -> Array[float]:
	var out: Array[float] = []
	out.assign(_given[mini(_asked, _given.size() - 1)])
	_asked += 1
	return out


func test_it_stops_at_the_first_go_within_the_limit() -> void:
	_given = [[9.0], [7.0], [1.0]]
	eq(await smallest(_next, 8.0), [7.0] as Array[float], "the smallest so far")
	eq(_asked, 2, "goes")


func test_a_go_at_the_limit_is_within_it() -> void:
	_given = [[8.0], [1.0]]
	eq(await smallest(_next, 8.0), [8.0] as Array[float], "the smallest so far")
	eq(_asked, 1, "goes")


func test_it_gives_up_after_12_goes_and_keeps_the_smallest() -> void:
	_given = [[11.0], [9.0], [10.0]]
	eq(await smallest(_next, 8.0), [9.0] as Array[float], "the smallest of all")
	eq(_asked, 12, "goes")


# The first part is within the limit only in the second go, the other only in the first.
func test_each_part_keeps_its_own_smallest() -> void:
	_given = [[9.0, 5.0], [6.0, 11.0]]
	eq(await smallest(_next, 8.0), [6.0, 5.0] as Array[float], "each part's smallest")
	eq(_asked, 2, "goes")


func test_a_busy_second_does_not_spoil_every_go() -> void:
	var from := Time.get_ticks_msec()
	var busy := func() -> Array[float]: return [9.0 if Time.get_ticks_msec() - from < BUSY_MS else 1.0] as Array[float]
	eq(await smallest(busy, 2.0), [1.0] as Array[float], "the smallest, with the PC busy for the first second")
