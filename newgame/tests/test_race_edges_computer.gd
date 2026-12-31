## Computer cars are hardly worse off for loop_b's soft edges: over five-lap races of four of them they are at the
## road's edge or past it little more than before, and their laps take about as long (rally/edge_races.gd).
##
## Since the cars bump by their shape, the hedge holds a car's side, 0.155 tiles farther in than the plain wall did, and
## cars pass each other where they drove through each other. So a few more touches are let be than before, and laps may
## differ by four percent (chaotic traffic: one other pass changes a whole race).
##
## The figures from before are those of commit 5593cbb41, whose game had a plain wall at the road's edge: the same file
## rally/edge_races.gd run on that commit's scripts, four seeds at each of three car speeds. "At the edge" counts, for
## each step and each car still racing, a middle at or past the road's edge or a wall bump.
extends "res://tests/rally/rally_case.gd"

const Races := preload("res://tests/rally/edge_races.gd")

const SEEDS: Array[int] = [1, 2, 3, 4]
## Lap time may differ from before by this share, in each race.
const LAP_SHARE := 0.04
## Over the four seeds at one speed: 16 cars' races, so about one more touch for every other one.
const MORE_TOUCHES := 8
const MORE_STEPS := 10
const CARS := 4

# Before, added over the four seeds.
const BEFORE_STEPS: Dictionary[int, int] = {1: 0, 2: 11, 5: 20}
const BEFORE_TOUCHES: Dictionary[int, int] = {1: 0, 2: 3, 5: 11}
# Before, per seed: the four cars' mean lap times added, in seconds.
const BEFORE_LAPS_S: Dictionary[int, Array] = {
	1: [133.2033, 133.3700, 134.9367, 133.2233],
	2: [63.6033, 62.7567, 63.9733, 62.2833],
	5: [22.3833, 22.1833, 22.8600, 22.2300],
}


func test_computer_cars_at_slow_pace() -> void:
	_as_before(1)


func test_computer_cars_at_the_starting_pace() -> void:
	_as_before(2)


func test_computer_cars_at_fast_pace() -> void:
	_as_before(5)


func _as_before(car_speed: int) -> void:
	var steps := 0
	var touches := 0
	for i in SEEDS.size():
		var race := Races.run(car_speed, SEEDS[i])
		steps += race.touch_steps
		touches += race.touches
		var what := "speed %d seed %d" % [car_speed, SEEDS[i]]
		eq(race.finished, CARS, "%s: cars finished" % what)
		var before: float = BEFORE_LAPS_S[car_speed][i]
		near(race.lap_sum_s, before, before * LAP_SHARE, "%s: lap times added" % what)
	var most_steps := BEFORE_STEPS[car_speed] + MORE_STEPS
	var most_touches := BEFORE_TOUCHES[car_speed] + MORE_TOUCHES
	check(steps <= most_steps, "speed %d steps at the edge: got %d, want at most %d" % [car_speed, steps, most_steps])
	check(touches <= most_touches, "speed %d separate touches: got %d, want at most %d" % [car_speed, touches,
		most_touches])
