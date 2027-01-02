## The Rally's numbers per human player (rally_count.gd): events counted by hand, and the cars read from a real race.
## Expected values are counted by hand from the event list and the cars set below; computer cars have no entry.
extends "res://tests/case.gd"

const RallyCount := preload("res://scripts/stats/rally_count.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")


## Two human seats, "you" as player 1 and "mate" as player 2; the computer cars fill the rest.
func _race() -> RaceSession:
	var seats: Array[RacePlayer] = [RacePlayer.new("you"), RacePlayer.new("mate")]
	return RaceSession.new(Options.new(), 1, seats)


func _counter(session: RaceSession) -> RallyCount:
	var count: RallyCount = RallyCount.new()
	count.begin(null, PackedInt32Array([1, 2]))
	count.seat(1, "you")
	count.seat(2, "mate")
	count.read_session(session)
	return count


func _event(car_id: String, kind: RallyCar.Event) -> RallySimEvent:
	return RallySimEvent.new(car_id, kind)


func _bump(bumper: String, bumped: String) -> RallySimEvent:
	var event := RallySimEvent.new(bumper, RallyCar.Event.BUMP)
	event.other_id = bumped
	return event


func test_events_count_for_the_human_who_has_them() -> void:
	var count := _counter(_race())
	var events: Array[RallySimEvent] = [
		_event("you", RallyCar.Event.WALL_BUMP), _event("you", RallyCar.Event.WALL_BUMP),
		_event("you", RallyCar.Event.DRIFT_TIER_1), _event("you", RallyCar.Event.DRIFT_TIER_2),
		_event("you", RallyCar.Event.RELEASE_BOOST),
		_event("you", RallyCar.Event.PAD_BOOST), _event("you", RallyCar.Event.PAD_BOOST),
		_event("you", RallyCar.Event.TAKEOFF), _event("you", RallyCar.Event.LANDING),
		_bump("you", "mate"), _bump("cpu1", "you"), _event("cpu1", RallyCar.Event.WALL_BUMP),
	]
	count.rally_events(events)
	count.finish(null)
	var you: Dictionary = count.each.get(1, {})
	var mate: Dictionary = count.each.get(2, {})
	# Hand count for "you": 2 wall hits, 1 tier-1 and 1 tier-2 drift, 1 boost after a drift, 2 pads,
	# 1 bump given (to "mate"), 1 bump taken (from cpu1). The landing is not counted.
	eq(you.get("wallHits"), 2, "you wallHits")
	eq(you.get("drift1"), 1, "you drift1")
	eq(you.get("drift2"), 1, "you drift2")
	eq(you.get("driftBoosts"), 1, "you driftBoosts")
	eq(you.get("pads"), 2, "you pads")
	eq(you.get("hitsGiven"), 1, "you hitsGiven")
	eq(you.get("hitsTaken"), 1, "you hitsTaken")
	# "mate" was bumped once by "you" and did nothing else.
	eq(mate.get("hitsTaken"), 1, "mate hitsTaken")
	eq(mate.get("hitsGiven"), 0, "mate hitsGiven")
	eq(mate.get("wallHits"), 0, "mate wallHits")
	eq(mate.get("pads"), 0, "mate pads")
	eq(count.each.size(), 2, "only the two human players have an entry")


## The race turns ramps on by itself, so this race switches them off to check the key is then left out.
func test_jumps_key_is_left_out_while_ramps_are_off() -> void:
	var session := _race()
	session.sim.settings.ramps = false
	var count := _counter(session)
	count.rally_events([_event("you", RallyCar.Event.TAKEOFF)])
	count.finish(null)
	var you: Dictionary = count.each.get(1, {})
	check(not you.has("jumps"), "jumps key is left out with ramps off, got keys %s" % [you.keys()])


func test_jumps_count_each_takeoff_when_ramps_are_on() -> void:
	var session := _race()
	session.sim.settings.ramps = true
	var count := _counter(session)
	var you: Dictionary = count.each.get(1, {})
	eq(you.get("jumps"), 0, "jumps starts at zero when ramps are on")
	count.rally_events([
		_event("you", RallyCar.Event.TAKEOFF), _event("you", RallyCar.Event.LANDING),
		_event("you", RallyCar.Event.TAKEOFF),
	])
	count.finish(null)
	var after: Dictionary = count.each.get(1, {})
	eq(after.get("jumps"), 2, "two takeoffs make two jumps; the landing is not one")


func test_place_laps_and_bolts_come_from_the_cars() -> void:
	var session := _race()
	# Hand-set cars: "you" has 1 lap done and 3 bolts; "mate" has 2 laps done, so "mate" is ahead of "you".
	session.sim.cars["you"].laps_completed = 1
	session.sim.cars["you"].bolts = 3
	session.sim.cars["mate"].laps_completed = 2
	var count := _counter(session)
	var you: Dictionary = count.each.get(1, {})
	eq(you.get("laps"), 1, "you laps done")
	eq(you.get("bolts"), 3, "you bolts")
	eq(you.get("place"), 2, "you place behind mate with two laps")
	var mate: Dictionary = count.each.get(2, {})
	eq(mate.get("laps"), 2, "mate laps done")
	eq(mate.get("place"), 1, "mate place first with two laps")
	# After the race is gone the last values stay.
	count.finish(null)
	var kept: Dictionary = count.each.get(1, {})
	eq(kept.get("place"), 2, "place is kept after the finish")


## A host may change the setting between two races of a party, so each round says which drift it was driven with.
func test_each_round_says_which_drift_it_had() -> void:
	for drift: int in [0, 1]:
		var options := Options.new()
		options.drift = drift
		var seats: Array[RacePlayer] = [RacePlayer.new("you"), RacePlayer.new("mate")]
		var session := RaceSession.new(options, 1, seats)
		eq(_counter(session).round_values.get("newDrift"), drift, "the round's drift")
		var words := "new drift on" if drift == 1 else "new drift off"
		check(session.start_line().contains(words), "log line: %s" % session.start_line())
