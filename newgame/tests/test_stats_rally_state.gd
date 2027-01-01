## The Rally's numbers read from car state (rally_count.gd): lap times, gravel, puddles, cones, shields, stand-in
## seconds, the changes of first place and the gap at the finish. The race is a real one; cars and times are set by hand,
## and every expected number is counted by hand from those settings.
extends "res://tests/case.gd"

const RallyCount := preload("res://scripts/stats/rally_count.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")


## Two human seats, "you" as player 1 and "mate" as player 2.
func _race(track_id := "loop_b", names := ["you", "mate"]) -> RaceSession:
	var options := Options.new()
	options.track_id = track_id
	var seats: Array[RacePlayer] = []
	for name: String in names:
		seats.append(RacePlayer.new(name))
	return RaceSession.new(options, 1, seats)


func _counter(session: RaceSession) -> RallyCount:
	var count: RallyCount = RallyCount.new()
	count.begin(null, PackedInt32Array([1, 2]))
	count.seat(1, "you")
	count.seat(2, "mate")
	count.read_session(session)
	return count


## One picture at this many seconds of racing. The places are asked anew, as after a rules step.
func _at(count: RallyCount, session: RaceSession, time_s: float) -> void:
	session.sim.race_time_s = time_s
	session._step_places.clear()
	count.read_session(session)


## Puts the car this many laps along, which orders the cars.
func _laps(session: RaceSession, id: String, laps: int) -> void:
	session.sim.cars[id].laps_completed = laps


## Puts "you" on the item (or far off every item) and lets the rules' items see it.
func _visit(session: RaceSession, index: int) -> void:
	var car := session.sim.cars["you"]
	car.x = -50.0 if index < 0 else session.sim.world.positions[index].x
	car.y = -50.0 if index < 0 else session.sim.world.positions[index].y
	session.sim.car_items["you"].update(0.01, 0.0, false)


func _items_of(session: RaceSession, kind: ItemSpec.Kind) -> Array[int]:
	var out: Array[int] = []
	for i in session.sim.track.items.size():
		if session.sim.track.items[i].kind == kind:
			out.append(i)
	return out


func test_each_lap_time_is_kept_once_in_seconds() -> void:
	var session := _race()
	var count := _counter(session)
	var length := session.sim.track.length()
	# The line is passed at 31.25 s and again at 60.0 s: laps of 31.25 and 28.75 s.
	session._times.note("you", length + 0.01, 31.25)
	_at(count, session, 31.25)
	_at(count, session, 31.5)
	session._times.note("you", 2.0 * length + 0.01, 60.0)
	_at(count, session, 60.0)
	_at(count, session, 60.25)
	count.finish(null)
	var you: Dictionary = count.each.get(1, {})
	var mate: Dictionary = count.each.get(2, {})
	eq(you.get("lapS"), [31.25, 28.75], "you lap times")
	eq(mate.get("lapS"), [], "mate has no lap")


func test_trips_into_the_gravel_and_the_seconds_there() -> void:
	var session := _race()
	session.sim.race_time_s = 1.0
	var count := _counter(session)
	var edges := session.sim.cars["you"].edges
	edges.grass_side = 1.0
	_at(count, session, 1.5)
	edges.grass_side = 0.0
	_at(count, session, 2.0)
	edges.grass_side = -1.0
	_at(count, session, 2.25)
	count.finish(null)
	var you: Dictionary = count.each.get(1, {})
	var mate: Dictionary = count.each.get(2, {})
	eq(you.get("gravelTrips"), 2, "you trips")
	eq(you.get("gravelS"), 0.75, "0.5 and 0.25 s")
	eq([mate.get("gravelTrips"), mate.get("gravelS")], [0, 0.0], "mate stayed on the road")


func test_seconds_with_the_computer_driving_for_the_player() -> void:
	var session := _race()
	session.sim.race_time_s = 1.0
	var count := _counter(session)
	var car := session.sim.cars["you"]
	car.stand_in = true
	_at(count, session, 1.5)
	_at(count, session, 3.0)
	car.stand_in = false
	_at(count, session, 3.5)
	count.finish(null)
	var you: Dictionary = count.each.get(1, {})
	var mate: Dictionary = count.each.get(2, {})
	eq(you.get("standInS"), 2.0, "0.5 and 1.5 s")
	eq(mate.get("standInS"), 0.0, "mate drove all along")


func test_puddles_cones_and_used_shields() -> void:
	var session := _race()
	session.sim.world.hazards = true
	var count := _counter(session)
	var puddles := _items_of(session, ItemSpec.Kind.PUDDLE)
	var cone: int = _items_of(session, ItemSpec.Kind.CONE)[0]
	var shield: int = _items_of(session, ItemSpec.Kind.SHIELD)[0]
	# Into one puddle, two pictures inside, out and in again: 2 puddles.
	for index: int in [puddles[0], puddles[0], -1, puddles[0], -1]:
		_visit(session, index)
		_at(count, session, 2.0)
	# A cone, two pictures; a new lap brings it back: 2 cones.
	for index: int in [cone, cone, -1]:
		_visit(session, index)
		_at(count, session, 3.0)
	session.sim.car_items["you"].lap_started()
	_at(count, session, 3.0)
	_visit(session, cone)
	_at(count, session, 3.0)
	# A shield, then another puddle, which pops it: 1 shield used, 3 puddles.
	for index: int in [-1, shield, -1, puddles[1]]:
		_visit(session, index)
		_at(count, session, 4.0)
	count.finish(null)
	var you: Dictionary = count.each.get(1, {})
	eq(you.get("puddles"), 3, "puddles")
	eq(you.get("cones"), 2, "cones")
	eq(you.get("shields"), 1, "shields used")
	var mate: Dictionary = count.each.get(2, {})
	eq([mate.get("puddles"), mate.get("cones"), mate.get("shields")], [0, 0, 0], "mate")


func test_what_the_race_does_not_have_is_left_out() -> void:
	# The party's race has no hazards; loop_a has no gravel.
	var wide := _counter(_race("loop_b"))
	var narrow := _counter(_race("loop_a"))
	wide.finish(null)
	narrow.finish(null)
	var on_wide: Dictionary = wide.each.get(1, {})
	for key: String in ["puddles", "cones", "shields"]:
		check(not on_wide.has(key), "%s is left out without hazards" % key)
	eq(on_wide.get("gravelTrips"), 0, "loop_b has gravel")
	var on_narrow: Dictionary = narrow.each.get(1, {})
	eq(on_narrow.get("standInS"), 0.0, "counted on loop_a")
	for key: String in ["gravelTrips", "gravelS"]:
		check(not on_narrow.has(key), "%s is left out on loop_a" % key)


func test_a_change_of_first_place_counts_after_a_second_once_held_half_a_second() -> void:
	var session := _race()
	_laps(session, "mate", 1)
	var count := _counter(session)
	# In the first second the lead changes twice: not counted. "mate" leads at the end of it.
	_laps(session, "you", 2)
	_at(count, session, 0.2)
	_laps(session, "mate", 3)
	_at(count, session, 0.75)
	eq(count.round_values.get("leads"), 0, "none in the first second")
	# "you" ahead for 0.25 s only, then "mate" again.
	_laps(session, "you", 4)
	_at(count, session, 1.5)
	_laps(session, "mate", 5)
	_at(count, session, 1.75)
	_at(count, session, 2.25)
	eq(count.round_values.get("leads"), 0, "a lead not held")
	_laps(session, "you", 6)
	_at(count, session, 2.5)
	_at(count, session, 2.75)
	eq(count.round_values.get("leads"), 0, "held 0.25 s")
	_at(count, session, 3.0)
	eq(count.round_values.get("leads"), 1, "held 0.5 s")
	_laps(session, "mate", 7)
	_at(count, session, 4.0)
	_at(count, session, 4.5)
	_at(count, session, 5.0)
	count.finish(null)
	eq(count.round_values.get("leads"), 2, "and back again")


## 0.02 s is less than the time between two looks at the places.
func test_a_race_that_ends_is_read_at_once() -> void:
	var session := _race()
	session.sim.race_time_s = 10.0
	var count := _counter(session)
	_laps(session, "mate", 1)
	session.sim.phase = session.sim.Phase.FINISHED
	_at(count, session, 10.02)
	var mate: Dictionary = count.each.get(2, {})
	eq([mate.get("laps"), mate.get("place")], [1, 1], "the finishing values")


func test_the_gap_is_between_the_first_and_second_human_at_the_finish() -> void:
	var session := _race()
	var count := _counter(session)
	session.sim.finish_times_s["mate"] = 40.0
	_at(count, session, 40.0)
	check(not count.round_values.has("gapS"), "one finished: left out")
	session.sim.finish_times_s["you"] = 42.5
	_at(count, session, 42.5)
	count.finish(null)
	eq(count.round_values.get("gapS"), 2.5, "40.0 to 42.5 s")


func test_a_race_for_one_has_no_gap() -> void:
	var session := _race("loop_b", ["you"])
	var count: RallyCount = RallyCount.new()
	count.begin(null, PackedInt32Array([1]))
	count.seat(1, "you")
	for id: String in session.sim.cars:
		session.sim.finish_times_s[id] = 40.0
	count.read_session(session)
	count.finish(null)
	check(count.round_values.has("leads"), "the race is counted")
	check(not count.round_values.has("gapS"), "computer cars make no gap")
