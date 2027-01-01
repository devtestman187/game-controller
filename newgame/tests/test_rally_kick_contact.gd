## The kick in the contact itself (rally_bump.gd): edges, ramps, no chains, and nothing at all at strength 0. On
## loop_b's left straight the hedge is on the left (-) and holds a middle at 0.845, the gravel on the right (+) reaches
## to 1.45, and a plain push stops at 0.95. A body is 0.553 wide and 1.193 long.
extends "res://tests/rally/rally_car_case.gd"

const Bump := preload("res://scripts/rally/rally_bump.gd")
const Settings := preload("res://scripts/rally/rally_settings.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const NEAR := 1e-4
## A nose turned 45 degrees into a flank touches from this far across: 0.3202 x sin 45 + 0.553 = 0.779.
const NOSE_IN_TILES := 0.76
const TURN_RAD := PI / 4.0


func _bump(track: RallyTrack, strength: float) -> Bump:
	var rules := Settings.new()
	rules.bump = true
	rules.ramps = true
	rules.kick_strength = strength
	return Bump.new(track, rules)


func _car(track: RallyTrack, id: String, progress: float, lateral: float, turn := 0.0) -> RallyCar:
	var at := track.point_beside(progress, lateral)
	var along := track.tangent_at(progress)
	return RallyCar.new(id, at.x, at.y, atan2(along.y, along.x) + turn)


# A car at `lateral` is hit toward `side` by one turned 45 degrees into it at 2.8 tiles/s: 1.98 across, a full
# hit. Only the contact moves them. Returns where the hit car is farthest out.
func _side_hit(track: RallyTrack, strength: float, progress: float, lateral: float, side := 1.0) -> float:
	var hit := _car(track, "hit", progress, lateral)
	var runs_in := _car(track, "runs_in", progress, lateral - side * NOSE_IN_TILES, side * TURN_RAD)
	runs_in.speed = 2.8
	var bump := _bump(track, strength)
	var cars: Array[RallyCar] = [hit, runs_in]
	var out := -INF
	for i in 40:
		bump.step(DT, cars)
		out = maxf(out, side * track.lateral_offset(hit.x, hit.y))
	return out


func _straight() -> float:
	return _b().nearest_progress(1.55, 6.0)


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func test_a_kick_goes_onto_the_gravel_where_a_push_stops_at_the_roads_edge() -> void:
	var none := _side_hit(_b(), 0.0, _straight(), 0.8)
	check(none <= 0.95 + NEAR, "no kick: %s out, want at most 0.95" % none)
	# 0.8 and the kick's 0.35 and at most the 0.1 of parting and hop.
	var kicked := _side_hit(_b(), 1.0, _straight(), 0.8)
	check(kicked > 1.14 and kicked < 1.26, "kicked: %s out, want 1.15 to 1.25" % kicked)


func test_no_kick_goes_past_the_hedge_or_the_gravels_end_anywhere_on_the_loop() -> void:
	var track := _b()
	var on_gravel := 0
	for at in int(track.length()):
		for side: float in [-1.0, 1.0]:
			var from := minf(0.8, 1.0 + track.edges.hold_depth(side, at))
			var out := _side_hit(track, 2.0, at, side * from, side)
			# The car is thrown across its own way; on a bend that also takes it a little along the edge.
			var limit := -INF
			for near_by in 9:
				limit = maxf(limit, 1.0 + track.edges.hold_depth(side, at + (near_by - 4) * 0.1))
			check(out <= limit + 1e-3, "%s out at %d, side %s, limit %s" % [out, at, side, limit])
			on_gravel += 1 if out > 1.0 else 0
	check(on_gravel > 10, "only %d of the hits reached the gravel" % on_gravel)


func test_no_kick_takes_a_car_onto_a_ramp_from_the_side() -> void:
	var track := RallyTrack.new("ramped", Data.loop_a_waypoints(), [], [], 0.0)
	track.road_width = 100.0
	track.ramps = [RampSpec.new(4.0, 1.0, 1.0)]
	# The ramp is the right half from 0.9375 before its lip at 4.0; 2.3 is short of it.
	var beside := _side_hit(track, 2.0, 3.5, -1e-9)
	check(absf(beside) < 0.001, "beside the ramp: %s" % beside)
	var short_of_it := _side_hit(track, 2.0, 2.3, -1e-9)
	check(short_of_it > 0.6, "no ramp there: %s" % short_of_it)


func test_from_behind_the_front_car_gets_the_kicks_way_and_no_nudge_besides() -> void:
	# In line, 1.15 apart: in each other by 0.043. The rear at 2.8 closes at 1.4 on the front's 1.4: full.
	# At 0 today's nudge of at most 0.05; else 0.2 at 1 and twice that at 2.
	for strength: float in [0.0, 1.0, 2.0]:
		var cars: Array[RallyCar] = [RallyCar.new("rear", 5.0, 2.0, 0.0), RallyCar.new("front", 6.15, 2.0, 0.0)]
		cars[0].speed = 2.8
		var bump := _bump(wide(), strength)
		for i in 40:
			bump.step(DT, cars)
		var on := cars[1].x - 6.15
		if strength == 0.0:
			check(on > 0.0 and on <= 0.05 + NEAR, "today: %s" % on)
			near(cars[0].hit_scale, 1.0, NEAR, "rear keeps its speed")
		else:
			near(on, 0.2 * strength, NEAR, "front at %s" % strength)
		near(cars[0].x, 5.0, NEAR, "rear is not taken back")


func test_a_throw_is_on_top_of_the_steps_contact_limit() -> void:
	# b is kicked to its right by a full hit told by hand: at 2, 0.7 tiles, the first step 0.7 x (1 - (23/24)^2) =
	# 0.0571. c lies 0.1 to its left, deep in it: the contact takes b its whole 0.15 the same way.
	var bump := _bump(wide(), 2.0)
	var b := RallyCar.new("b", 5.0, 2.0, 0.0)
	var c := RallyCar.new("c", 5.0, 1.9, 0.0)
	bump._kicks.hit(RallyCar.new("a", 5.0, 1.0, 0.0), b, Vector2(0.0, 1.0), 1.4, 0.0)
	bump.step(DT, [b, c] as Array[RallyCar])
	near(b.y, 2.2071, NEAR, "thrown and parted")


func test_a_car_thrown_into_a_third_kicks_it_not() -> void:
	# b stands between; c is 0.6 to its right, so the throw puts b into c. None of them drives toward c.
	var hit := RallyCar.new("b", 5.0, 2.0, 0.0)
	var third := RallyCar.new("c", 5.0, 2.6, 0.0)
	var runs_in := RallyCar.new("a", 5.0, 2.0 - NOSE_IN_TILES, TURN_RAD)
	runs_in.speed = 2.8
	var bump := _bump(wide(), 1.0)
	var kicked_third := false
	var who := []
	for i in 60:
		for event in bump.step(DT, [runs_in, hit, third] as Array[RallyCar]):
			who.append([event.id, event.other_id])
		kicked_third = kicked_third or bump._kicks.throws("c")
	eq(who, [["a", "b"]], "bumps")
	check(third.y > 2.65, "c was never reached: %s" % third.y)
	check(not kicked_third, "c was kicked")


func test_the_race_marks_the_cars_of_players_who_are_away() -> void:
	var session := RaceSession.new(RaceSession.Options.new(), 1,
			[RacePlayer.new("p1", 0), RacePlayer.new("p2", 1)] as Array[RacePlayer])
	session.set_away("p2", true)
	session.run_for(DT)
	eq([session.sim.cars["p1"].stand_in, session.sim.cars["p2"].stand_in], [false, true], "away")
	session.set_away("p2", false)
	session.run_for(DT)
	eq(session.sim.cars["p2"].stand_in, false, "back")
	session.sim.mark_dropped("p1")
	eq(session.sim.cars["p1"].stand_in, true, "a dropped phone")
