## What a driver shows. The events and places are written by hand; the bends come from an ellipse of half axes 8 and 5
## tiles, whose curvature is a*b / (a*a*sin(t)^2 + b*b*cos(t)^2)^1.5: 18.3 deg a tile at t = 0 (40 / 125 rad), 10.5 at
## t = 32.6 (40 / 36.3^1.5) and 4.5 at t = 90 (40 / 512). Heading grows with t, so the inside is on the right.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceReaction := preload("res://scripts/race/race_reaction.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RallyItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const RallyCorner := preload("res://scripts/rally/rally_corner.gd")

const PLAIN := DriverState.Kind.PLAIN
const TURN := DriverState.Kind.TURN
const GAIN := DriverState.Kind.GAIN
const BUMP := DriverState.Kind.BUMP
const BUMPED := DriverState.Kind.BUMPED
const WIN := DriverState.Kind.WIN
## One picture at 60 a second.
const FRAME_S := 1.0 / 60.0
const HALF_X := 8.0
const HALF_Y := 5.0
const MIDDLE := Vector2(10.0, 8.0)
const GRID: Array[String] = ["cpu1", "cpu2", "cpu3", "you"]
## The same cars after "you" passed cpu3, and after it passed cpu2 too.
const YOU_THIRD: Array[String] = ["cpu1", "cpu2", "you", "cpu3"]
const YOU_SECOND: Array[String] = ["cpu1", "you", "cpu2", "cpu3"]


# A race 10 s old whose cars all face backwards, so that no bend makes anyone lean.
func _session() -> RaceSession:
	var session := RaceSession.new(Options.new(), 1)
	session.sim.race_time_s = 10.0
	for car: RallyCar in session.sim.cars.values():
		var along := session.sim.track.tangent_at(session.sim.track.nearest_progress(car.x, car.y))
		car.heading = atan2(-along.y, -along.x)
	return session


# `count` pictures with nothing happening.
func _wait(reaction: RaceReaction, seconds: float, places: Array[String] = GRID) -> void:
	for i in roundi(seconds / FRAME_S):
		reaction.update(FRAME_S, [], places)


func _bump(bumper: String, bumped: String) -> RallySimEvent:
	var event := RallySimEvent.new(bumper, RallyCar.Event.BUMP)
	event.other_id = bumped
	return event


func test_a_bump_shows_on_the_bumper_for_600_ms_and_on_the_bumped_for_800_ms() -> void:
	var reaction := RaceReaction.new(_session().sim)
	reaction.update(FRAME_S, [_bump("you", "cpu1")], GRID)
	eq(reaction.of("you").kind, BUMP, "the bumper")
	eq(reaction.of("cpu1").kind, BUMPED, "the bumped car")
	eq(reaction.of("cpu2").kind, PLAIN, "a bystander")
	# 35 pictures are 0.583 s, 37 are 0.617 s.
	_wait(reaction, 35 * FRAME_S)
	eq(reaction.of("you").kind, BUMP, "the bumper before 0.6 s")
	check(absf(reaction.of("you").since_s - 35 * FRAME_S) < 1e-6, "since the bump: %f" % reaction.of("you").since_s)
	_wait(reaction, 2 * FRAME_S)
	eq(reaction.of("you").kind, PLAIN, "the bumper after 0.6 s")
	# 47 pictures are 0.783 s, 49 are 0.817 s.
	_wait(reaction, 10 * FRAME_S)
	eq(reaction.of("cpu1").kind, BUMPED, "the bumped car before 0.8 s")
	_wait(reaction, 2 * FRAME_S)
	eq(reaction.of("cpu1").kind, PLAIN, "the bumped car after 0.8 s")


func test_two_that_bump_each_other_are_both_bumped() -> void:
	var reaction := RaceReaction.new(_session().sim)
	reaction.update(FRAME_S, [_bump("you", "cpu1"), _bump("cpu1", "you")], GRID)
	eq(reaction.of("you").kind, BUMPED, "one of the pair")
	eq(reaction.of("cpu1").kind, BUMPED, "the other")


func test_a_stronger_reaction_takes_over_at_once() -> void:
	var reaction := RaceReaction.new(_session().sim)
	reaction.update(FRAME_S, [_bump("you", "cpu1")], GRID)
	_wait(reaction, 0.2)
	reaction.update(FRAME_S, [_bump("cpu2", "you")], GRID)
	eq(reaction.of("you").kind, BUMPED, "bumped over bump")
	eq(reaction.of("you").since_s, 0.0, "it starts anew")


func test_a_weaker_or_equal_reaction_is_dropped() -> void:
	var reaction := RaceReaction.new(_session().sim)
	reaction.update(FRAME_S, [_bump("cpu1", "you")], GRID)
	_wait(reaction, 0.5)
	reaction.update(FRAME_S, [_bump("cpu2", "you"), _bump("you", "cpu3")], GRID)
	eq(reaction.of("you").kind, BUMPED, "still the first")
	# 0.5 s + 1 picture + 0.3 s is past 0.8 s: neither the second knock nor the bump was kept.
	_wait(reaction, 0.3)
	eq(reaction.of("you").kind, PLAIN, "nothing restarted or waited")


func test_a_place_held_for_500_ms_shows_a_gain_for_900_ms() -> void:
	var reaction := RaceReaction.new(_session().sim)
	_wait(reaction, 1.0)
	# The first picture of the new place starts the hold at 0: 29 more are 0.483 s, 31 are 0.517 s.
	_wait(reaction, 30 * FRAME_S, YOU_THIRD)
	eq(reaction.of("you").kind, PLAIN, "not held long enough yet")
	_wait(reaction, 2 * FRAME_S, YOU_THIRD)
	eq(reaction.of("you").kind, GAIN, "held")
	eq(reaction.of("cpu3").kind, PLAIN, "nothing for a lost place")
	_wait(reaction, 50 * FRAME_S, YOU_THIRD)
	eq(reaction.of("you").kind, GAIN, "before 0.9 s")
	_wait(reaction, 4 * FRAME_S, YOU_THIRD)
	eq(reaction.of("you").kind, PLAIN, "after 0.9 s")


func test_a_car_shows_at_most_one_gain_in_2_s() -> void:
	var reaction := RaceReaction.new(_session().sim)
	_wait(reaction, 1.0)
	_wait(reaction, 1.0, YOU_THIRD)
	# Passed again 1 s after the first pass, so this gain would start 1 s after that one.
	_wait(reaction, 0.7, YOU_SECOND)
	eq(reaction.of("you").kind, PLAIN, "the second gain within 2 s")
	_wait(reaction, 1.5, YOU_SECOND)
	eq(reaction.of("you").kind, PLAIN, "and it does not come later")
	_wait(reaction, 1.0, YOU_THIRD)
	_wait(reaction, 0.7, YOU_SECOND)
	eq(reaction.of("you").kind, GAIN, "a pass after the 2 s")


func test_nothing_is_gained_in_the_first_3_s_after_go() -> void:
	var session := _session()
	session.sim.race_time_s = 1.0
	var reaction := RaceReaction.new(session.sim)
	_wait(reaction, 0.2)
	_wait(reaction, 0.7, YOU_THIRD)
	eq(reaction.of("you").kind, PLAIN, "a pass held at 1.9 s")
	session.sim.race_time_s = 3.5
	_wait(reaction, 0.7, YOU_THIRD)
	eq(reaction.of("you").kind, PLAIN, "it is not saved up")
	_wait(reaction, 0.6, YOU_SECOND)
	eq(reaction.of("you").kind, GAIN, "a pass after 3 s")


func test_two_cars_swapping_places_every_200_ms_show_nothing() -> void:
	var reaction := RaceReaction.new(_session().sim)
	_wait(reaction, 1.0)
	var shown := 0
	for swap in 20:
		_wait(reaction, 0.2, YOU_THIRD if swap % 2 == 0 else GRID)
		for id in GRID:
			shown += 0 if reaction.of(id).kind == PLAIN else 1
	eq(shown, 0, "reactions seen while they swapped")
	# The check above can see a gain: one that holds is shown.
	_wait(reaction, 0.6, YOU_THIRD)
	eq(reaction.of("you").kind, GAIN, "once one of them stays ahead")


func test_the_first_to_finish_wins_and_holds_it_while_later_finishers_are_plain() -> void:
	var session := _session()
	var reaction := RaceReaction.new(session.sim)
	_wait(reaction, 0.5)
	session.sim.cars["cpu2"].finished = true
	reaction.update(FRAME_S, [_bump("cpu1", "cpu2")], ["cpu2", "cpu1", "cpu3", "you"])
	eq(reaction.of("cpu2").kind, WIN, "the first finisher")
	reaction.update(FRAME_S, [_bump("you", "cpu1")], ["cpu2", "cpu1", "cpu3", "you"])
	session.sim.cars["cpu1"].finished = true
	reaction.update(FRAME_S, [], ["cpu2", "cpu1", "cpu3", "you"])
	eq(reaction.of("cpu1").kind, PLAIN, "the second finisher, bumped just before")
	session.sim.phase = RallySim.Phase.FINISHED
	_wait(reaction, 30.0, ["cpu2", "cpu1", "cpu3", "you"])
	eq(reaction.of("cpu2").kind, WIN, "until the race is put away")


func test_a_new_race_starts_plain() -> void:
	var first := _session()
	var reaction := RaceReaction.new(first.sim)
	first.sim.cars["you"].finished = true
	reaction.update(FRAME_S, [_bump("cpu1", "cpu2")], ["you", "cpu1", "cpu2", "cpu3"])
	eq(reaction.of("you").kind, WIN, "the old race")
	eq(reaction.of("cpu2").kind, BUMPED, "the old race's knock")
	var next := RaceReaction.new(_session().sim)
	next.update(FRAME_S, [], GRID)
	for id in GRID:
		eq(next.of(id).kind, PLAIN, "%s in the new race" % id)


func test_a_computer_car_reacts_like_a_players() -> void:
	var reaction := RaceReaction.new(_session().sim)
	reaction.update(FRAME_S, [_bump("cpu1", "cpu2"), _bump("you", "cpu3")], GRID)
	eq(reaction.of("cpu1").kind, reaction.of("you").kind, "bumpers")
	eq(reaction.of("cpu2").kind, reaction.of("cpu3").kind, "bumped")
	eq(reaction.of("cpu1").kind, BUMP, "a computer bumper")


static func _ellipse(backwards: bool) -> RallyTrack:
	var points: Array[RallyVec] = []
	for i in 48:
		var t := TAU * (48 - i if backwards else i) / 48.0
		points.append(RallyVec.new(MIDDLE.x + HALF_X * cos(t), MIDDLE.y + HALF_Y * sin(t)))
	var no_items: Array[RallyItemSpec] = []
	var no_corners: Array[RallyCorner] = []
	return RallyTrack.new("ellipse", points, no_items, no_corners, 0.0)


# The car at ellipse parameter `t_deg`, heading `off_deg` to the right of the road.
func _place(car: RallyCar, t_deg: float, off_deg := 0.0, backwards := false) -> void:
	var t := deg_to_rad(t_deg)
	car.x = MIDDLE.x + HALF_X * cos(t)
	car.y = MIDDLE.y + HALF_Y * sin(t)
	var way := -1.0 if backwards else 1.0
	car.heading = atan2(HALF_Y * cos(t) * way, -HALF_X * sin(t) * way) + deg_to_rad(off_deg)


# A race on the ellipse with "you" at parameter `t_deg`; the other cars face backwards.
func _on_ellipse(t_deg: float, off_deg := 0.0, backwards := false) -> RaceSession:
	var session := _session()
	session.sim.track = _ellipse(backwards)
	for id in GRID:
		_place(session.sim.cars[id], 90.0, 180.0, backwards)
	_place(session.sim.cars["you"], t_deg, off_deg, backwards)
	return session


func test_the_driver_leans_to_the_inside_eased_in_and_out_over_200_ms() -> void:
	var session := _on_ellipse(0.0)
	var reaction := RaceReaction.new(session.sim)
	_wait(reaction, 6 * FRAME_S)
	var you := reaction.of("you")
	eq(you.kind, TURN, "on the bend")
	eq(you.side, 1, "to the right")
	# 6 pictures are 0.1 s of 0.2.
	check(absf(you.turn - 0.5) < 1e-6, "half way in: %f" % you.turn)
	_wait(reaction, 12 * FRAME_S)
	eq(you.turn, 1.0, "all the way in")
	_place(session.sim.cars["you"], 90.0)
	_wait(reaction, 6 * FRAME_S)
	eq(you.kind, TURN, "still easing out")
	check(absf(you.turn - 0.5) < 1e-6, "half way out: %f" % you.turn)
	_wait(reaction, 7 * FRAME_S)
	eq(you.kind, PLAIN, "on the straighter road")
	eq(you.side, 0, "no lean")


func test_a_left_bend_leans_left() -> void:
	var reaction := RaceReaction.new(_on_ellipse(0.0, 0.0, true).sim)
	_wait(reaction, 0.3)
	eq(reaction.of("you").side, -1, "the ellipse driven the other way")


func test_a_bend_between_the_two_limits_keeps_a_lean_but_starts_none() -> void:
	var session := _on_ellipse(32.6)
	var reaction := RaceReaction.new(session.sim)
	_wait(reaction, 0.3)
	eq(reaction.of("you").kind, PLAIN, "10.5 deg a tile starts nothing")
	_place(session.sim.cars["you"], 0.0)
	_wait(reaction, 0.3)
	_place(session.sim.cars["you"], 32.6)
	_wait(reaction, 0.3)
	eq(reaction.of("you").turn, 1.0, "but keeps what began on the sharp end")


func test_a_car_must_follow_the_road_to_lean() -> void:
	var session := _on_ellipse(0.0, 42.0)
	var reaction := RaceReaction.new(session.sim)
	_wait(reaction, 0.3)
	eq(reaction.of("you").kind, PLAIN, "42 deg off the road starts nothing")
	_place(session.sim.cars["you"], 0.0)
	_wait(reaction, 0.3)
	_place(session.sim.cars["you"], 0.0, 42.0)
	_wait(reaction, 0.3)
	eq(reaction.of("you").turn, 1.0, "but keeps a lean")
	_place(session.sim.cars["you"], 0.0, 60.0)
	_wait(reaction, 0.3)
	eq(reaction.of("you").kind, PLAIN, "60 deg off ends it")


func test_a_reaction_takes_the_lean_over_and_it_eases_in_again_after() -> void:
	var reaction := RaceReaction.new(_on_ellipse(0.0).sim)
	_wait(reaction, 0.3)
	reaction.update(FRAME_S, [_bump("you", "cpu1")], GRID)
	eq(reaction.of("you").kind, BUMP, "a bump over a turn")
	eq(reaction.of("you").turn, 0.0, "no lean under it")
	# The bump ends 0.6 s on; 0.1 s later the lean is half way in again.
	_wait(reaction, 0.7)
	eq(reaction.of("you").kind, TURN, "the bend goes on")
	check(reaction.of("you").turn < 0.7, "eased in anew: %f" % reaction.of("you").turn)


func test_no_one_leans_after_the_race() -> void:
	var session := _on_ellipse(0.0)
	var reaction := RaceReaction.new(session.sim)
	_wait(reaction, 0.3)
	eq(reaction.of("you").kind, TURN, "while it runs")
	session.sim.phase = RallySim.Phase.FINISHED
	_wait(reaction, 0.3)
	eq(reaction.of("you").kind, PLAIN, "once it is over")


func test_the_session_hands_over_the_events_of_all_steps_since_the_last_take() -> void:
	var session := RaceSession.new(Options.new(), 1)
	var told: Array[RallySimEvent] = []
	var taken := 0
	# Ten pictures between two takes, over the first 20 s.
	for i in 120:
		for picture in 10:
			told.append_array(session.run_for(FRAME_S))
		for event in session.take_events():
			check(taken < told.size() and told[taken] == event, "event %d is the step's" % taken)
			taken += 1
	check(taken > 0, "something happened")
	eq(taken, told.size(), "every event once")
	eq(session.take_events().size(), 0, "nothing is handed over twice")


func test_a_real_race_reaches_the_drivers_through_events_and_places() -> void:
	var options := Options.new()
	options.laps = 2
	var session := RaceSession.new(options, 1)
	var reaction := RaceReaction.new(session.sim)
	var seen: Dictionary[DriverState.Kind, bool] = {}
	var missed := 0
	# 12000 pictures are 200 s: two laps end well before.
	for i in 12000:
		if session.race_over():
			break
		session.run_for(FRAME_S)
		var events := session.take_events()
		reaction.update(FRAME_S, events, session.places())
		for id in GRID:
			seen[reaction.of(id).kind] = true
		for event in events:
			if event.kind == RallyCar.Event.BUMP and not session.sim.cars[event.other_id].finished:
				missed += 0 if reaction.of(event.other_id).kind == BUMPED else 1
	check(session.race_over(), "the race ended")
	eq(missed, 0, "bumped cars that did not show it")
	for kind: DriverState.Kind in [TURN, GAIN, BUMP, BUMPED, WIN]:
		check(seen.has(kind), "a race shows %s" % DriverState.Kind.find_key(kind))
	var first := ""
	for id: String in session.sim.finish_ticks:
		if first.is_empty() or session.sim.finish_ticks[id] < session.sim.finish_ticks[first]:
			first = id
	eq(reaction.of(first).kind if not first.is_empty() else PLAIN, WIN, "the first finisher")
