## The start on the wide loop: one car a row, ordered by score, ties drawn, computer cars last.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceStart := preload("res://scripts/race/race_start.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const FOUR: Array[String] = ["a", "b", "c", "d"]
const NO_COMPUTERS: Array[String] = []


func _race(ids: Array[String], scores: Dictionary[String, float] = {}, track_id := "loop_b",
		race_seed := 7) -> RaceSession:
	var players: Array[RacePlayer] = []
	for i in ids.size():
		players.append(RacePlayer.new(ids[i], i))
	var options := Options.new()
	options.track_id = track_id
	return RaceSession.new(options, race_seed, players, scores)


# Where a car stands from the start line, which the road crosses heading straight up: x to the right, y back.
func _from_line(race: RaceSession, id: String) -> Vector2:
	var line := race.sim.track.point_at(0.0)
	var car: RallyCar = race.sim.cars[id]
	return Vector2(car.x - line.x, car.y - line.y)


func _behind(race: RaceSession, id: String) -> float:
	return snappedf(-(race.sim.cars[id] as RallyCar).race_distance(race.sim.track), 0.001)


# Rows 1.02 behind the line and 1.07 apart (1.02, 2.09, 3.16, 4.23); lanes 0.55 each side of the middle.
func test_loop_b_starts_one_car_a_row_left_and_right_in_turn() -> void:
	var race := _race(FOUR, {"a": 4.0, "b": 3.0, "c": 2.0, "d": 1.0})
	var want: Array[Vector2] = [Vector2(-0.55, 1.02), Vector2(0.55, 2.09), Vector2(-0.55, 3.16), Vector2(0.55, 4.23)]
	for i in 4:
		var got := _from_line(race, FOUR[i])
		# The last row is at the end of the straight, where the road's spline already leans by under a hundredth of a tile.
		check(got.distance_to(want[i]) < 0.01, "car %s: got %s, want %s" % [FOUR[i], got, want[i]])


func test_a_higher_score_starts_further_forward() -> void:
	var race := _race(FOUR, {"a": 1.0, "b": 9.0, "c": 0.0, "d": 5.0})
	eq(race.places(), ["b", "d", "a", "c"] as Array[String], "front to back")


func test_a_player_with_no_score_counts_as_zero() -> void:
	var race := _race(["a", "b", "c"], {"a": -1.0, "c": 2.0})
	eq(race.places(), ["c", "b", "a"] as Array[String], "front to back")


func test_computer_cars_start_behind_the_player_whatever_the_scores() -> void:
	var race := _race(["s2"], {"cpu1": 100.0, "s2": 0.0})
	eq(race.places(), ["s2", "cpu1", "cpu2", "cpu3"] as Array[String], "front to back")


func test_a_player_alone_starts_in_front() -> void:
	var race := _race(["s2"])
	var got := _from_line(race, "s2")
	check(got.distance_to(Vector2(-0.55, 1.02)) < 0.001, "got %s, want the first row (-0.55, 1.02)" % got)
	eq(race.place(), 1, "place")


func test_tied_players_start_in_the_same_order_for_the_same_seed() -> void:
	for race_seed in 50:
		var first := RaceStart.order(FOUR, NO_COMPUTERS, {}, race_seed)
		eq(first.size(), 4, "cars of seed %d" % race_seed)
		eq(RaceStart.order(FOUR, NO_COMPUTERS, {}, race_seed), first, "seed %d again" % race_seed)


# 4000 races among 4 tied seats: 1000 each, and 150 is more than five standard deviations (27).
func test_each_tied_seat_starts_first_about_equally_often() -> void:
	var firsts: Dictionary[String, int] = {"a": 0, "b": 0, "c": 0, "d": 0}
	for race_seed in 4000:
		var order := RaceStart.order(FOUR, NO_COMPUTERS, {}, race_seed)
		if not order.is_empty():
			firsts[order[0]] += 1
	for id in FOUR:
		check(absi(firsts[id] - 1000) <= 150, "seat %s first %d times, want 850 to 1150" % [id, firsts[id]])


func test_the_draw_settles_only_the_tied_scores() -> void:
	var leaders: Dictionary[String, bool] = {}
	for race_seed in 100:
		var order := RaceStart.order(FOUR, NO_COMPUTERS, {"a": 1.0, "b": 5.0, "c": 5.0}, race_seed)
		eq(order.slice(2), ["a", "d"] as Array[String], "behind the tie, seed %d" % race_seed)
		if not order.is_empty():
			leaders[order[0]] = true
	eq(leaders.size(), 2, "both tied players lead some race: %s" % [leaders.keys()])


func test_the_start_order_leaves_each_car_in_its_seat() -> void:
	eq(_race(FOUR, {"d": 3.0}).sim.cars.keys(), FOUR, "four players")
	eq(_race(["s2"]).sim.cars.keys(), ["cpu1", "cpu2", "cpu3", "s2"] as Array[String], "one player")


# The rabbit comes 1.5 s plus the seed's first draw of its 12 s period; car i's driver is seeded 16 * seed + i.
func test_the_start_order_takes_no_other_draw_from_the_seed() -> void:
	var race := _race(["s2"])
	var draw := RandomNumberGenerator.new()
	draw.seed = 7
	var want := 1.5 + draw.randf() * 12.0
	check(is_equal_approx(race.sim.world.rabbit.first_start_s, want),
			"rabbit: got %s, want %s" % [race.sim.world.rabbit.first_start_s, want])
	for i in 3:
		eq(race.drivers["cpu%d" % (i + 1)]._rng.seed, 112 + i, "driver seed of cpu%d" % (i + 1))


# Loop A: pairs in seat order, computer cars ahead of a lone player, whatever the scores.
func test_loop_a_keeps_its_pairs_in_seat_order() -> void:
	var party := _race(["a", "b", "c"], {"c": 9.0}, "loop_a")
	eq([_behind(party, "a"), _behind(party, "b"), _behind(party, "c")], [0.5, 0.5, 1.3], "party rows")
	var alone := _race(["s2"], {"s2": 9.0}, "loop_a")
	eq([_behind(alone, "cpu1"), _behind(alone, "cpu2"), _behind(alone, "cpu3"), _behind(alone, "s2")],
			[0.5, 0.5, 1.3, 1.3], "rows with one player")
	# The lanes of the pairs, to the last digit: 0.4 each side of the middle.
	for i in 3:
		var id: String = ["a", "b", "c"][i]
		var want := party.sim.track.point_beside(-[0.5, 0.5, 1.3][i], [-0.4, 0.4, -0.4][i])
		var car: RallyCar = party.sim.cars[id]
		eq([car.x, car.y], [want.x, want.y], "%s's spot" % id)
