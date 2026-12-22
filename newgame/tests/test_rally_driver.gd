## The computer driver (step 0 row B2), on loop A with ramps and no hazards.
## A lap is 34.8 tiles, so 24.9 s at the usual 1.4 tiles a second, and 24.9 / speed at a faster setting.
extends "res://tests/case.gd"

const DriverRace := preload("res://tests/rally/driver_race.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## Time limit for a lap at the usual speed: about 1.6 times the 24.9 s of an unbroken run.
const LAP_LIMIT_S := 40.0
## Ramp 1's lip, just before the rabbit's spot.
const LIP := 32.8


func _rules(laps := 1, speed := 1.0, help := SteeringHelp.Help.LIGHT) -> RallySettings:
	var rules := RallySettings.new()
	rules.laps = laps
	rules.speed = speed
	rules.help = help
	return rules


# 100 races of one lap and one car. To keep the suite short they run at 30 steps a second, and most at speed 5: a
# tenth at speed 1 and a tenth at speed 3. The three steering helps take turns. The stall limit stays 3 s.
func _hundred(strength: float) -> void:
	var unfinished: Array[int] = []
	var stalled: Array[int] = []
	var helps: Array[SteeringHelp.Help] = [SteeringHelp.Help.OFF, SteeringHelp.Help.LIGHT, SteeringHelp.Help.STRONG]
	for race_seed in 100:
		var speed := 1.0 if race_seed % 10 == 0 else (3.0 if race_seed % 10 == 5 else 5.0)
		var race := DriverRace.new([strength], race_seed, _rules(1, speed, helps[race_seed % 3]))
		race.dt = 1.0 / 30.0
		race.run(LAP_LIMIT_S / speed)
		if not race.all_finished():
			unfinished.append(race_seed)
		if race.longest_stall_s > DriverRace.STALL_LIMIT_S:
			stalled.append(race_seed)
	eq(unfinished, [] as Array[int], "seeds not finished in time")
	eq(stalled, [] as Array[int], "seeds with a stuck car")


func test_100_seeded_races_finish_at_strength_0() -> void:
	_hundred(0.0)


func test_100_seeded_races_finish_at_strength_half() -> void:
	_hundred(0.5)


func test_100_seeded_races_finish_at_strength_1() -> void:
	_hundred(1.0)


# Four cars, the full 5 laps inside the race's own hard stop of 150 s (divided by the speed).
func test_full_5_lap_races_finish_for_every_car() -> void:
	for speed: float in [1.0, 5.0]:
		var race := DriverRace.new([0.0, 0.0, 0.5, 1.0], 7, _rules(5, speed))
		race.dt = 1.0 / 30.0 if speed == 1.0 else 1.0 / 60.0
		race.run(150.0 / speed)
		eq(race.sim.finish_times_s.size(), 4, "finished at speed %s" % speed)
		for car: RallyCar in race.sim.cars.values():
			eq(car.laps_completed, 5, "laps of %s at speed %s" % [car.id, speed])
		check(race.longest_stall_s <= DriverRace.STALL_LIMIT_S, "stall %s" % race.longest_stall_s)


# On the left straight: in the middle or against a wall, facing the wall or back the way it came, with no steering help.
# The stall rule's 0.5 tile has to be gained within its 3 s.
func test_a_car_turned_the_wrong_way_gets_going_again() -> void:
	for speed: float in [1.0, 5.0]:
		for start: Array in [[0.0, PI / 2.0], [0.0, -PI / 2.0], [0.0, PI], [1.0, PI / 2.0], [-1.0, -PI / 2.0]]:
			for strength: float in [0.0, 1.0]:
				var race := DriverRace.new([strength], 11, _rules(1, speed, SteeringHelp.Help.OFF))
				race.sim.world.rabbit.first_start_s = 1000.0
				var car: RallyCar = race.sim.cars["c0"]
				var at := race.sim.track.point_beside(30.5, start[0])
				var along := race.sim.track.tangent_at(30.5)
				car.x = at.x
				car.y = at.y
				car.heading = atan2(along.y, along.x) + start[1]
				var from := car.race_distance(race.sim.track)
				for i in 180:
					race.step()
				var gained := car.race_distance(race.sim.track) - from
				check(gained > 0.5, "speed %s start %s strength %s: gained %s" % [speed, start, strength, gained])


func test_the_same_seed_and_strength_give_the_same_race() -> void:
	var traces: Array[Array] = []
	for race_seed: int in [5, 5, 6]:
		var race := DriverRace.new([0.4, 0.8], race_seed, _rules())
		race.keep_trace = true
		race.run(LAP_LIMIT_S)
		traces.append(race.trace)
	check(traces[0].size() > 600, "a race was driven: %d steps" % traces[0].size())
	check(traces[0] == traces[1], "same seed, same race")
	check(traces[0] != traces[2], "another seed, another race")


# A car 2 tiles before ramp 1 at 1.4 tiles a second decides about it on the way and is at the lip after about 1.4 s. The
# warnings of crossings at 3.5 and 6.5 s start at 2 s and 5 s (1.5 s before), so up to 1.9 s the two races, and one with
# no rabbit, must look the same.
func test_the_driver_does_not_know_the_rabbit_before_the_warning() -> void:
	var differing: Array[int] = []
	var jumped := 0
	for race_seed in 20:
		var inputs: Array[Array] = []
		for first_start: float in [3.5, 6.5, 1000.0]:
			var race := _before_ramp_1(race_seed, first_start)
			race.keep_trace = true
			while race.sim.time_s < 1.9:
				race.step()
			inputs.append(race.trace)
			jumped += (race.sim.cars["c0"] as RallyCar).jumps
		if inputs[0] != inputs[1] or inputs[0] != inputs[2]:
			differing.append(race_seed)
	eq(differing, [] as Array[int], "seeds that drove differently before the warning")
	# Of 60 races some jumped and some did not: the choice falls inside the time compared.
	check(jumped > 0 and jumped < 60, "jumped in %d of 60" % jumped)


func _before_ramp_1(race_seed: int, rabbit_start_s: float) -> DriverRace:
	var race := DriverRace.new([0.5], race_seed, _rules(3))
	race.sim.world.rabbit.first_start_s = rabbit_start_s
	var car: RallyCar = race.sim.cars["c0"]
	var at := race.sim.track.point_at(LIP - 2.0)
	var along := race.sim.track.tangent_at(LIP - 2.0)
	car.x = at.x
	car.y = at.y
	car.heading = atan2(along.y, along.x)
	return race


# At strength 0 one step of 1/60 s starts a lapse with chance (1/60) / 4 = 1/240: about 1 of 200 drivers.
func test_the_first_step_after_go_counts_as_one_step_toward_a_lapse() -> void:
	var lapsed := 0
	for race_seed in 200:
		var rules := _rules()
		rules.countdown = true
		var race := DriverRace.new([0.0], race_seed, rules)
		# The count is 3 s, which is 180 steps.
		for i in 181:
			race.step()
		lapsed += 1 if race.drivers["c0"]._lapse_until_s > 0.0 else 0
	check(lapsed <= 6, "drivers in a lapse after their first racing step: %d of 200" % lapsed)


func test_the_first_step_after_a_jump_counts_as_one_step_toward_a_lapse() -> void:
	var lapsed := 0
	for race_seed in 200:
		var race := _before_ramp_1(race_seed, 1000.0)
		race.drivers["c0"].strength = 0.0
		race.step()
		var car: RallyCar = race.sim.cars["c0"]
		# 2 tiles at 1.4 tiles a second: 1.4 s in the air.
		car.take_off(2.0, 0.0)
		while car.airborne():
			race.step()
		race.drivers["c0"]._lapse_until_s = 0.0
		race.step()
		lapsed += 1 if race.drivers["c0"]._lapse_until_s > 0.0 else 0
	check(lapsed <= 6, "drivers in a lapse after their first step on the ground: %d of 200" % lapsed)


func _mean_time(strength: float) -> float:
	var sum := 0.0
	for race_seed in 12:
		var race := DriverRace.new([strength], 200 + race_seed, _rules())
		race.dt = 1.0 / 30.0
		race.run(LAP_LIMIT_S)
		sum += race.sim.finish_times_s.get("c0", LAP_LIMIT_S)
	return sum / 12.0


# 12 seeds of a lap each; 0.15 s a lap on average is most of a second over a race.
func test_a_higher_strength_is_faster_on_average() -> void:
	var weak := _mean_time(0.0)
	var middle := _mean_time(0.5)
	var strong := _mean_time(1.0)
	check(weak > middle + 0.15, "0 slower than 0.5: %s, %s" % [weak, middle])
	check(middle > strong + 0.15, "0.5 slower than 1: %s, %s" % [middle, strong])


# Of 40 drivers 2 tiles before ramp 1, how many jump; with the rabbit's warning up or no rabbit at all.
func _jumpers(warning: bool) -> int:
	var jumped := 0
	for race_seed in 40:
		# The warning starts 1.5 s before the crossing.
		var race := _before_ramp_1(race_seed, 1.4 if warning else 1000.0)
		for i in 180:
			race.step()
		jumped += mini((race.sim.cars["c0"] as RallyCar).jumps, 1)
	return jumped


func test_it_takes_the_ramp_sometimes_and_more_often_over_the_rabbit() -> void:
	var calm := _jumpers(false)
	var over_rabbit := _jumpers(true)
	check(calm >= 4 and calm <= 28, "without the rabbit %d of 40" % calm)
	check(over_rabbit >= 32, "with the rabbit warning %d of 40" % over_rabbit)


# A lap has 2 pads and 6 bolts.
func test_it_takes_pads_and_goes_for_bolts() -> void:
	var pads := 0
	var bolts := 0
	for race_seed in 10:
		var race := DriverRace.new([1.0], race_seed, _rules())
		race.run(LAP_LIMIT_S)
		pads += race.pad_boosts
		bolts += (race.sim.cars["c0"] as RallyCar).bolts
	check(pads >= 14, "pads %d of 20" % pads)
	check(bolts >= 40, "bolts %d of 60" % bolts)
