## A picture asks who leads several times, and in most pictures nobody has passed anybody: then the cars are not sorted
## again. The list is always the one the rules' own ranking gives, which sorts every time it is asked.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Cars := preload("res://tests/test_race_cars_same.gd")

const STEP_S := 1.0 / 60.0
## Half a minute after a countdown of a few seconds: the bunched start and many passes.
const PICTURES := 35 * 60
const ASKS := 100


func test_a_driven_race_has_the_rules_own_order_in_every_picture() -> void:
	var session := Cars._race(4)
	var wrong := 0
	var changes := 0
	var last: Array[String] = []
	for i in PICTURES:
		session.run_for(STEP_S)
		var got := session.places()
		wrong += 0 if got == session.sim.place_order() else 1
		changes += 0 if got == last else 1
		last = got
	eq(wrong, 0, "pictures with another order than the rules'")
	check(changes > 3, "the order changed %d times" % changes)
	eq(session._order.sorts, changes, "sorts: one for each new order, the first included")


func test_nothing_is_sorted_while_nobody_passes() -> void:
	var session := Cars._race(4)
	for i in ASKS:
		session.places()
	eq(session._order.sorts, 1, "sorts for %d asks on the grid" % ASKS)


# Finished cars lead, the earlier tick first; then more distance, then more bolts.
func test_a_finish_and_a_bolt_reorder_at_once() -> void:
	var session := Cars._race(4)
	var grid := session.places()
	var last := grid[3]
	session.sim.finish_ticks[last] = 7
	eq(session.places()[0], last, "the only car that has finished")
	var third := grid[2]
	session.sim.finish_ticks[third] = 6
	eq(session.places().slice(0, 2), [third, last], "the earlier finish")
	session.sim.finish_ticks[third] = 7
	session.sim.cars[last].bolts = 1
	session.sim.cars[third].bolts = 2
	eq(session.places().slice(0, 2), [third, last], "a level finish, more bolts")
	session.sim.cars[last].bolts = 3
	eq(session.places().slice(0, 2), [last, third], "bolts passed")
	session.sim.cars[third].bolts = 3
	var seats := session.sim.cars.keys()
	var low: String = third if seats.find(third) < seats.find(last) else last
	var high: String = last if low == third else third
	eq(session.places().slice(0, 2), [low, high], "level in all: the lower seat")
	session.sim.tie_winner = high
	eq(session.places().slice(0, 2), [high, low], "the car that wins ties")
	eq(session.places(), session.sim.place_order(), "the rules' own order")


func test_the_list_is_the_askers_own() -> void:
	var session := Cars._race(4)
	var first := session.places()
	var kept := first.duplicate()
	first.reverse()
	eq(session.places(), kept, "after an asker turned its list round")
