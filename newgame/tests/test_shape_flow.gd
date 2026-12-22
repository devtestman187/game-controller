## Which screen of the Shape Race play loop shows, and the 3-2-1 before a round.
extends "res://tests/case.gd"

const Flow := preload("res://scripts/shape/shape_flow.gd")
## Exact in binary, so sums of steps are exact.
const DT := 0.0625


func _steps(flow: Flow, count: int) -> int:
	var began := 0
	for i in count:
		began += int(flow.step(DT))
	return began


func test_the_loop_starts_at_the_choice() -> void:
	eq(Flow.new().screen, Flow.Screen.CHOOSE, "first screen")


func test_a_pick_counts_three_two_one_a_second_each() -> void:
	var flow := Flow.new()
	flow.count_down()
	eq(flow.screen, Flow.Screen.COUNT, "counting")
	eq(flow.number(), 3, "at once")
	_steps(flow, 15)
	eq(flow.number(), 3, "after 0.9375 s")
	_steps(flow, 1)
	eq(flow.number(), 2, "after 1 s")
	_steps(flow, 16)
	eq(flow.number(), 1, "after 2 s")


func test_play_starts_once_after_exactly_three_seconds() -> void:
	var flow := Flow.new()
	flow.count_down()
	eq(_steps(flow, 47), 0, "not before 3 s")
	eq(flow.screen, Flow.Screen.COUNT, "still counting at 2.9375 s")
	check(flow.step(DT), "the 48th step starts the round")
	eq(flow.screen, Flow.Screen.PLAY, "playing")
	check(not flow.step(DT), "and only that one")


func test_a_stall_counts_as_a_tenth_of_a_second() -> void:
	var flow := Flow.new()
	flow.count_down()
	check(not flow.step(5.0), "one long step")
	eq(flow.number(), 3, "2.9 s left")


func test_the_ending_has_its_own_screen_and_counts_nothing_here() -> void:
	var flow := Flow.new()
	flow.play()
	flow.celebrate()
	eq(flow.screen, Flow.Screen.ENDING, "ending")
	check(not flow.step(DT), "no count")
	eq(flow.screen, Flow.Screen.ENDING, "stays")


func test_nothing_counts_on_the_choice_or_the_end() -> void:
	var flow := Flow.new()
	check(not flow.step(DT), "choice")
	eq(flow.screen, Flow.Screen.CHOOSE, "stays")
	flow.finish()
	eq(flow.screen, Flow.Screen.END, "ended")
	check(not flow.step(DT), "end")
	flow.choose()
	eq(flow.screen, Flow.Screen.CHOOSE, "back")
