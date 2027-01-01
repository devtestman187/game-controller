## What the Rally's lines still say when their turn comes after a wait: a leader who changed meanwhile is not
## announced. The race is made by hand: teal (p0), purple (p1) and blue (p2), in that order at first.
extends "res://tests/case.gd"

const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const Ear := preload("res://tests/hosts_ear.gd")
const Race := preload("res://tests/hosts_race.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const TEAL := 3
const PURPLE := 2
const BLUE := 0
## The step of the made-up time.
const STEP_S := 0.1

var _ear: Ear
var _rally: Rally
var _race: Race


func _make(laps := 3) -> void:
	var colors: Array[int] = [TEAL, PURPLE, BLUE]
	var people: Array[RacePlayer] = []
	for i in colors.size():
		people.append(RacePlayer.new("p%d" % i, colors[i]))
	_ear = Ear.new()
	_rally = Rally.new(_ear)
	_race = Race.new(laps, people)
	# Well apart, early in the first lap.
	for i in colors.size():
		_race.place_at("p%d" % i, 6.0 - 2.0 * i)
		_race.gap("p%d" % i, -1.0 if i == 0 else 1.0 * i)
	_race.sim.race_time_s = 10.0
	_rally.picture(_race, 0)
	_ear.told.clear()
	# The talk is busy: what is told waits for its turn().
	_ear.deaf = true


func unmount() -> void:
	super()
	if _ear != null:
		_ear.free()
		_ear = null


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_race.sim.race_time_s += STEP_S
		_rally.picture(_race, 0)


func _order(ids: Array[String]) -> void:
	_race.order = ids
	_run(STEP_S)


# The latest moment told with that lead.
func _waiting(slug: String) -> Moment:
	var at := _ear.leads().rfind(slug)
	check(at >= 0, "told: %s in %s" % [slug, _ear.leads()])
	return null if at < 0 else _ear.told[at]


# Whether it starts while nothing changed, and whether after the order became this.
func _before_and_after(slug: String, ids: Array[String]) -> Array[bool]:
	var moment := _waiting(slug)
	if moment == null:
		return []
	var before := _ear.turn(moment)
	_order(ids)
	return [before, _ear.turn(moment)]


func test_a_new_leader_who_lost_the_lead_while_waiting_is_not_announced() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_run(1.0)
	eq(_before_and_after("man-purple-takes-the-lead", ["p2", "p1", "p0"]), [true, false] as Array[bool], "starts")


func test_a_leader_far_ahead_who_lost_the_lead_while_waiting_is_not_out_in_front() -> void:
	_make()
	_race.gap("p1", 2.5)
	_run(1.0)
	eq(_before_and_after("man-teal-is-out-in-front", ["p1", "p0", "p2"]), [true, false] as Array[bool], "starts")


func test_after_a_long_quiet_a_leader_who_lost_the_lead_while_waiting_is_not_out_in_front() -> void:
	_make()
	_race.gap("p1", 0.5)
	_run(12.4)
	var moment := _waiting("man-teal-is-out-in-front")
	# The one of the long quiet comes with her answer.
	check(moment != null and moment.reply.is_valid(), "the long quiet's")
	eq(_before_and_after("man-teal-is-out-in-front", ["p1", "p0", "p2"]), [true, false] as Array[bool], "starts")


func _gravel(id: String, on: bool) -> void:
	var car: RallyCar = _race.sim.cars[id]
	car.edges.grass_side = 1.0 if on else 0.0


func _trip(id: String) -> void:
	_gravel(id, true)
	_run(0.5)
	_gravel(id, false)
	_run(1.5)


func test_going_to_be_close_starts_only_while_the_gap_is_0_5_s_at_most() -> void:
	_make()
	_race.gap("p1", 0.4)
	_race.place_at("p0", 2.82 * _race.sim.track.length())
	_run(0.3)
	var moment := _waiting("man-its-going-to-be-close")
	if moment == null:
		return
	_race.gap("p1", 0.5)
	var at_the_limit := _ear.turn(moment)
	_race.gap("p1", 0.6)
	eq([at_the_limit, _ear.turn(moment)], [true, false], "starts at 0.5 s and at 0.6 s")


func test_the_leader_s_gravel_is_not_told_of_a_car_that_leads_no_more() -> void:
	_make()
	_gravel("p0", true)
	_run(STEP_S)
	eq(_before_and_after("man-oh-no-the-leaders-in-the-gravel", ["p1", "p0", "p2"]), [true, false] as Array[bool],
			"starts")


func test_three_trips_so_far_is_not_said_after_a_fourth() -> void:
	_make()
	for trip in 3:
		_trip("p2")
	var moment := _waiting("woman-thats-three-trips-into-the-gravel-so-far")
	if moment == null:
		return
	var after_three := _ear.turn(moment)
	_trip("p2")
	eq([after_three, _ear.turn(moment)], [true, false], "starts after 3 and after 4")


## Whether the race is gone from memory once the hosts have left it and nobody else holds it.
func _let_go() -> bool:
	var race: WeakRef = weakref(_race)
	_ear.told.clear()
	_rally.leave()
	_race = null
	return race.get_ref() == null


## A whole race's cars and track stayed for every race that had such news. Each case is told and never said, so it is
## kept to be told again when the race is left.
func test_a_race_with_news_kept_to_be_told_again_is_let_go() -> void:
	_make()
	check(_let_go(), "a race with no news")
	_ear.free()
	_make()
	_order(["p1", "p0", "p2"])
	_run(1.0)
	_waiting("man-purple-takes-the-lead")
	check(_let_go(), "after a new leader")
	_ear.free()
	_make()
	for trip in 3:
		_trip("p2")
	_waiting("woman-thats-three-trips-into-the-gravel-so-far")
	check(_let_go(), "after a third trip")
	_ear.free()
	_make()
	_race.place_at("p1", 5.99)
	_run(1.5)
	_waiting("man-theyre-side-by-side")
	check(_let_go(), "after two side by side")
	_ear.free()
	_make()
	_race.gap("p1", 0.4)
	_race.place_at("p0", 2.82 * _race.sim.track.length())
	_run(0.3)
	_waiting("man-its-going-to-be-close")
	check(_let_go(), "after a close end")


func test_news_that_waited_more_than_1_s_does_not_start() -> void:
	_make()
	_order(["p1", "p0", "p2"])
	_run(1.0)
	var moment := _waiting("man-purple-takes-the-lead")
	if moment != null:
		eq([_ear.turn(moment, 0.9), _ear.turn(moment, 1.1)], [true, false], "starts")
