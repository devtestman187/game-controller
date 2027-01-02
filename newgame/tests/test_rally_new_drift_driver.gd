extends "res://tests/case.gd"
## The computer driver with the new drift, on loop_b: it presses toward each big bend a little late, holds to its end and
## lets go after it. Weak drivers are about 0.45 s late, strong ones about 0.1 s.

const DriverRace := preload("res://tests/rally/driver_race.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")

const DT := 1.0 / 60.0
const LAPS := 5
## Five laps of loop_b's six big bends.
const BENDS := 30


## What one car did at the big bends of a race.
class Seen:
	var pays := 0
	## Pays that came by themselves while the bend's side was still held: the bend's end.
	var held_to_the_end := 0
	## Seconds after its bend's start at which each drift's press began.
	var late_s: Array[float] = []


func _race(strengths: Array[float], speed := 2.0, laps := LAPS, seed_of := 3) -> DriverRace:
	var rules := RallySettings.new()
	rules.laps = laps
	rules.speed = speed
	rules.new_drift = true
	rules.driver_lines = true
	return DriverRace.new(strengths, seed_of, rules, "loop_b")


func _watch(strength: float) -> Seen:
	var race := _race([strength])
	var seen := Seen.new()
	var car: RallyCar = race.sim.cars["c0"]
	var track := race.sim.track
	var bends := Turns.of(track)
	var held := Steer.Kind.NONE
	var pressed_at := 0.0
	while not race.sim.race_over() and race.sim.race_time_s < 150.0:
		var input := race.drivers["c0"].steer(race.sim)
		if input != held:
			held = input
			pressed_at = track.nearest_progress(car.x, car.y)
		for event in race.sim.step(DT, {"c0": input}):
			if event.kind == RallyCar.Event.DRIFT_TIER_1:
				seen.late_s.append(_past_nearest_start(bends, pressed_at, track.length()) / car.speed)
			elif event.kind == RallyCar.Event.RELEASE_BOOST:
				seen.pays += 1
				seen.held_to_the_end += int(input != Steer.Kind.NONE)
	eq(race.sim.finish_times_s.size(), 1, "finished at strength %s" % strength)
	return seen


func _past_nearest_start(bends: Array[Turns.Turn], at: float, length: float) -> float:
	var best := INF
	for bend in bends:
		var past := fposmod(at - bend.start + length / 2.0, length) - length / 2.0
		if absf(past) < absf(best):
			best = past
	return best


func _mean(of: Array[float]) -> float:
	var sum := 0.0
	for one in of:
		sum += one
	return sum / maxi(1, of.size())


func test_a_strong_driver_drifts_the_bends_and_holds_to_their_end() -> void:
	var seen := _watch(1.0)
	check(seen.pays >= BENDS * 4 / 5, "strong: paid %d of %d" % [seen.pays, BENDS])
	check(seen.held_to_the_end >= seen.pays * 4 / 5, "held at %d of %d pays" % [seen.held_to_the_end, seen.pays])


func test_a_weak_driver_presses_later_and_is_paid_less_often() -> void:
	var weak := _watch(0.0)
	var strong := _watch(1.0)
	check(weak.pays >= BENDS / 4, "weak: paid %d" % weak.pays)
	var weak_s := _mean(weak.late_s)
	var strong_s := _mean(strong.late_s)
	check(strong_s > 0.0 and strong_s < 0.25, "strong presses %.2f s late" % strong_s)
	check(weak_s > 0.28 and weak_s < 0.6, "weak presses %.2f s late" % weak_s)


func test_four_cars_get_round_at_speeds_1_2_and_3() -> void:
	for speed: float in [1.0, 2.0, 3.0]:
		var race := _race([0.0, 0.5, 0.5, 1.0], speed)
		race.run(300.0)
		# The race ends 20 s after the first car is home, so the weakest may still be on its last lap.
		for id: String in race.sim.cars:
			var laps := race.sim.cars[id].race_distance(race.sim.track) / race.sim.track.length()
			check(laps >= 4.0, "%s ran %.2f laps at speed %s" % [id, laps, speed])
		check(race.longest_stall_s <= DriverRace.STALL_LIMIT_S, "stall %s at speed %s" % [race.longest_stall_s, speed])


func test_the_stand_in_of_an_away_player_drifts_too() -> void:
	var options := Options.new()
	options.track_id = "loop_b"
	options.drift = 1
	options.laps = 2
	options.car_speed = 2.0
	var session := RaceSession.new(options, 4)
	session.set_away(RaceSession.PLAYER_ID, true)
	var pays := 0
	for i in 20000:
		if session.race_over():
			break
		for event in session.advance(DT, Steer.Kind.NONE):
			pays += int(event.id == RaceSession.PLAYER_ID and event.kind == RallyCar.Event.RELEASE_BOOST)
	# Half of the twelve bends of two laps at the least.
	check(pays >= 6, "the stand-in was paid %d times" % pays)
