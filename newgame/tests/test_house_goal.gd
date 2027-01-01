## The goal page's picture as plain numbers: what is how high and how far after `t` seconds. A pale floor has one
## star's height, 3 parts of 0.656 = 1.968, and three of them are 5.904.
extends "res://tests/case.gd"

const HouseEnd := preload("res://scripts/house/house_end.gd")
const HouseGoal := preload("res://scripts/house/house_goal.gd")

const NEAR := 0.001
## Seconds, floors grown (of 3), the toys' lift, how much of the floors is seen, the crown's way down.
const AT: Array[Array] = [
	[0.0, 0.0, 0.0, 1.0, 0.0],
	[0.6, 0.0, 0.0, 1.0, 0.0],
	# The first floor has had its 0.7 s.
	[1.3, 1.0, 1.968, 1.0, 0.0],
	[2.7, 3.0, 5.904, 1.0, 0.0],
	# The crown is down from 3.2 to 3.5.
	[3.3, 3.0, 5.904, 1.0, 1.0],
	[4.0, 3.0, 5.904, 1.0, 0.0],
	[5.0, 3.0, 0.0, 0.0, 0.0],
]


func test_heights_and_times_at_any_moment_in_any_order() -> void:
	for i: int in [4, 0, 6, 2, 5, 1, 3, 0]:
		var row := AT[i]
		var t: float = row[0]
		var grown := HouseGoal.grown(t)
		eq(grown.size(), 3, "floors at %s s" % t)
		_near(_sum(grown), row[1], "floors grown at %s s" % t)
		_near(HouseGoal.lift(t), row[2], "toys' lift at %s s" % t)
		_near(HouseGoal.seen(t), row[3], "floors seen at %s s" % t)
		_near(HouseGoal.crown_down(t), row[4], "crown's way at %s s" % t)


func test_the_line_to_build_up_to_is_where_the_crown_is_won() -> void:
	# 3 games: 4 floors of 2 stars, 4 parts of 0.656 each, over 1.19 and under 0.656; 7 games: 8 floors.
	_near(HouseGoal.crown_height(3), 12.342, "3 games")
	_near(HouseGoal.crown_height(7), 22.838, "7 games")
	for games: int in [3, 5, 7]:
		eq(HouseGoal.crown_height(games), HouseEnd.crown_high(games), "%d games, line and crown" % games)


func test_the_floors_rise_one_after_the_other() -> void:
	# Halfway through the second floor's 0.7 s: 1.3 + 0.35.
	var grown := HouseGoal.grown(1.65)
	eq(grown.size(), 3, "floors")
	if grown.size() == 3:
		_near(grown[0], 1.0, "first")
		_near(grown[1], 0.5, "second")
		_near(grown[2], 0.0, "third")


func test_floors_fade_and_toys_glide_down_together() -> void:
	# Halfway through the last second.
	_near(HouseGoal.seen(4.5), 0.5, "seen")
	_near(HouseGoal.lift(4.5), 2.952, "lift: half of 5.904")


func test_the_crown_sinks_and_lifts_again() -> void:
	# Halfway down (2.7 to 3.2) and halfway up (3.5 to 4.0).
	_near(HouseGoal.crown_down(2.95), 0.5, "sinking")
	_near(HouseGoal.crown_down(3.75), 0.5, "lifting")


func test_a_late_page_finds_nothing_left() -> void:
	for t: float in [5.0, 6.0, 500.0]:
		_near(HouseGoal.lift(t), 0.0, "lift at %s" % t)
		_near(HouseGoal.seen(t), 0.0, "seen at %s" % t)
		_near(HouseGoal.crown_down(t), 0.0, "crown at %s" % t)


func _sum(values: Array[float]) -> float:
	var out := 0.0
	for each in values:
		out += each
	return out


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])
