## Who stands on the Rally's podium and where, from the race's order.
extends "res://tests/case.gd"

const Cast := preload("res://scripts/race/race_podium_cast.gd")

const ORDER: Array[String] = ["c2", "s1", "c1", "s2"]


func _who(humans: Array[String]) -> Array[String]:
	return Cast.who(ORDER, humans)


func test_a_lone_player_has_the_computers_beside_them() -> void:
	eq(_who(["s1"]), ORDER, "one player")


func test_two_players_stand_alone_in_the_races_order() -> void:
	var want: Array[String] = ["s1", "s2"]
	eq(_who(["s2", "s1"]), want, "two players")


func test_three_and_four_players_stand_without_computers() -> void:
	var three: Array[String] = ["s1", "c1", "s2"]
	eq(_who(["s1", "s2", "c1"]), three, "three")
	eq(_who(["s1", "s2", "c1", "c2"]), ORDER, "four")


func test_first_in_the_middle_second_left_third_right() -> void:
	var spots := Cast.spots(3)
	eq(spots.size(), 3, "three steps")
	if spots.size() != 3:
		return
	eq([spots[0].x, spots[1].x < 0.0, spots[2].x > 0.0], [0.0, true, true], "middle, left, right")
	check(spots[0].y > spots[1].y and spots[1].y > spots[2].y, "first highest, then second, then third")


func test_two_steps_stand_about_the_middle_on_a_smaller_raft() -> void:
	var spots := Cast.spots(2)
	eq(spots.size(), 2, "two steps")
	if spots.size() == 2:
		check(is_equal_approx(spots[0].x, -spots[1].x) and spots[1].x < 0.0, "about the middle, second left")
	check(Cast.raft_wide(2) < Cast.raft_wide(3), "a smaller raft")
	# Not wider than its steps (brief): three steps of STEP_WIDE side by side.
	check(Cast.raft_wide(3) <= 3.0 * Cast.STEP_WIDE, "raft within the steps")
