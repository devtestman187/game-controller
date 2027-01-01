## Computer cars are seldom at loop_b's soft edges: over five-lap races of four of them they are at the road's edge or
## past it hardly ever, and their laps take about as long as they did (rally/edge_races.gd).
##
## The traffic is chaotic: one other pass changes a whole race, and single races have spent 80 steps and more at an
## edge. So nothing is judged by a single race. The figures of one speed are added over its seeds.
##
## The limits come from races of seeds 1 to 48 at each speed, run on two versions of the game: commit 18c260b20 (before
## the starting grid) and commit bf7ae9094 (with it). Each limit's comment gives the worst of the six groups of eight
## seeds of either version. With the help by loop_b's edge switched off, speeds 2 and 5 are far over them.
extends "res://tests/rally/rally_case.gd"

const Races := preload("res://tests/rally/edge_races.gd")

## Eight races at each speed take the file about 40 s, most of it at the slow pace.
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const CARS := 4

## The most steps at the edge, as a share of all steps the cars drove, in percent.
## Worst of eight: 0.040 at speed 1, 0.084 at speed 2, 0.134 at speed 5.
const MOST_SHARE_PERCENT: Dictionary[int, float] = {1: 0.06, 2: 0.11, 5: 0.2}
## The most separate touches per car and lap.
## Worst of eight: 0.094 at speed 1, 0.20 at speed 2, 0.29 at speed 5.
const MOST_TOUCHES: Dictionary[int, float] = {1: 0.14, 2: 0.24, 5: 0.4}
## The four cars' mean lap times added, as a mean over the seeds, in seconds: the middle of the means of all the groups
## of eight of both versions (133.78 to 135.03, 63.93 to 65.01, 22.62 to 23.12).
const LAPS_S: Dictionary[int, float] = {1: 134.4, 2: 64.47, 5: 22.87}
## The mean may differ from that by this share. The groups themselves reach 0.5, 0.8 and 1.1 percent.
const LAP_SHARE := 0.02


func test_computer_cars_at_slow_pace() -> void:
	_seldom_at_the_edge(1)


func test_computer_cars_at_the_starting_pace() -> void:
	_seldom_at_the_edge(2)


func test_computer_cars_at_fast_pace() -> void:
	_seldom_at_the_edge(5)


func _seldom_at_the_edge(car_speed: int) -> void:
	var at_edge := 0
	var driven := 0
	var touches := 0
	var laps_s := 0.0
	for race_seed in SEEDS:
		var race := Races.run(car_speed, race_seed)
		at_edge += race.touch_steps
		driven += race.car_steps
		touches += race.touches
		laps_s += race.lap_sum_s
		eq(race.finished, CARS, "speed %d seed %d: cars finished" % [car_speed, race_seed])
	var share := 100.0 * at_edge / driven
	var per_lap := float(touches) / (CARS * Races.LAPS * SEEDS.size())
	check(share <= MOST_SHARE_PERCENT[car_speed], "speed %d steps at the edge: got %.4f %% (%d of %d), want at most %.2f"
		% [car_speed, share, at_edge, driven, MOST_SHARE_PERCENT[car_speed]])
	check(per_lap <= MOST_TOUCHES[car_speed], "speed %d touches per car and lap: got %.3f, want at most %.2f" % [
		car_speed, per_lap, MOST_TOUCHES[car_speed]])
	var mean_s := laps_s / SEEDS.size()
	near(mean_s, LAPS_S[car_speed], LAPS_S[car_speed] * LAP_SHARE, "speed %d: mean lap times added" % car_speed)
	print("speed %d: %.4f %% at the edge, %.3f touches per car and lap, laps %.3f s" % [car_speed, share, per_lap,
		mean_s])
