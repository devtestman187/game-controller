extends "res://tests/case.gd"

## Ports the old app's touch counters (packages/metrics segment_test.dart) to the touch counter's rules. Units:
## the old tests used millimetres; the map below is the same picture with 1 unit per mm, and one test puts
## the same picture at 4 units per mm. Every expected value is worked out by hand in its comment.

const TouchCount := preload("res://scripts/stats/touch_count.gd")


## Buttons in mm: a = 90..110 x 10..30, b = 10..30 x 10..30, start = 50..70 x 40..50. The area is 120 x 60 mm,
## so a grid cell is 20 mm wide and 20 mm high.
func _counter() -> TouchCount:
	var c := TouchCount.new(120.0, 60.0, 1.0)
	c.add_button("a", 90.0, 10.0, 20.0, 20.0)
	c.add_button("b", 10.0, 10.0, 20.0, 20.0)
	c.add_button("start", 50.0, 40.0, 20.0, 10.0)
	return c


func _playing() -> TouchCount:
	var c := _counter()
	c.begin(0.0)
	return c


func test_a_tap_on_a_button_counts_a_touch_and_nothing_else() -> void:
	var c := _playing()
	c.touch_down(0, 100.0, 20.0, 1.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["t"], 1, "touches")
	eq(r["em"], {}, "no empty tap")
	eq(r["nm"], {}, "no near miss")


func test_a_tap_on_nothing_counts_its_grid_cell() -> void:
	# x 60 / 20 = column 3, y 5 / 20 = row 0.
	var c := _playing()
	c.touch_down(0, 60.0, 5.0, 1.0)
	eq(c.result()["em"], {"3,0": 1}, "cell")


func test_a_tap_outside_the_area_is_clamped_into_the_grid() -> void:
	# x -5 is column 0, y 200 is row 2 (the last).
	var c := _playing()
	c.touch_down(0, -5.0, 200.0, 1.0)
	eq(c.result()["em"], {"0,2": 1}, "clamped cell")


func test_a_tap_3_mm_from_a_button_is_a_near_miss_and_an_empty_tap() -> void:
	# a's right edge is at 110; 113 is 3 mm away. 113 / 20 = column 5, 20 / 20 = row 1.
	var c := _playing()
	c.touch_down(0, 113.0, 20.0, 1.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["nm"], {"a": 1}, "near miss next to a")
	eq(r["em"], {"5,1": 1}, "empty cell")


func test_a_tap_exactly_8_mm_from_a_button_is_a_near_miss() -> void:
	# 118 is 8 mm from a's edge at 110.
	var c := _playing()
	c.touch_down(0, 118.0, 20.0, 1.0)
	eq(c.result()["nm"], {"a": 1}, "near miss at the limit")


func test_a_tap_8_5_mm_from_a_button_is_not_a_near_miss() -> void:
	# 118.5 is 8.5 mm from a's edge: past the limit, so only the empty cell counts.
	var c := _playing()
	c.touch_down(0, 118.5, 20.0, 1.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["nm"], {}, "no near miss past 8 mm")
	eq(r["em"], {"5,1": 1}, "empty cell")


func test_the_near_miss_limit_is_in_the_units_given_per_mm() -> void:
	# 4 units per mm: the same picture as a 1-unit-per-mm map, scaled by 4. Area 480 x 240 units; a is
	# 360..440 x 40..120. A tap 3 mm from a's edge is at x 452, and one 8.5 mm away at x 474 (not a near miss).
	# Columns are 80 units wide and rows 80 units high, so both taps are in cell 5,1.
	var c := TouchCount.new(480.0, 240.0, 4.0)
	c.add_button("a", 360.0, 40.0, 80.0, 80.0)
	c.begin(0.0)
	c.touch_down(0, 452.0, 80.0, 1.0)
	c.touch_down(1, 474.0, 80.0, 2.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["nm"], {"a": 1}, "only the 3 mm tap is a near miss")
	eq(r["em"], {"5,1": 2}, "both taps are empty")


func test_presses_and_hold_times_per_button() -> void:
	# a: held 1.0 to 1.6 (0.6 s), then 2.0 to the finish at 2.5 (0.5 s): 2 presses, 1.1 s in all, longest 0.6 s.
	# b: held 1.1 to 1.3 (0.2 s): 1 press, 0.2 s.
	var c := _playing()
	c.press("a", 1.0)
	c.press("b", 1.1)
	c.release("b", 1.3)
	c.release("a", 1.6)
	c.press("a", 2.0)
	c.finish(2.5)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["pr"], {"a": 2, "b": 1}, "presses")
	eq(r["hs"], {"a": 1.1, "b": 0.2}, "total hold seconds")
	eq(r["hm"], {"a": 0.6, "b": 0.2}, "longest hold seconds")


func test_a_press_while_already_held_counts_once() -> void:
	# One hold from 1.0 to 1.5: 0.5 s.
	var c := _playing()
	c.press("a", 1.0)
	c.press("a", 1.2)
	c.release("a", 1.5)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["pr"], {"a": 1}, "one press")
	eq(r["hs"], {"a": 0.5}, "one hold")


func test_a_release_without_a_press_changes_nothing() -> void:
	var c := _playing()
	c.release("a", 1.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["pr"], {}, "no press")
	eq(r["hs"], {}, "no hold")


func test_a_name_that_is_no_button_changes_nothing() -> void:
	var c := _playing()
	c.press("zz", 1.0)
	c.release("zz", 2.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["pr"], {}, "no press for an unknown name")
	eq(r["hs"], {}, "no hold for an unknown name")


func test_a_hold_of_6_ms_is_shown_as_0_01_seconds() -> void:
	# 1.006 - 1.0 = 0.006 s; rounded to the nearest 0.01 s.
	var c := _playing()
	c.press("b", 1.0)
	c.release("b", 1.006)
	eq(c.result()["hs"], {"b": 0.01}, "rounded hold")


func test_a_slide_off_counts_a_finger_that_leaves_its_button_for_nothing() -> void:
	# The finger starts on a, moves to 60,5 (on nothing), then moves on within nothing: one slide-off.
	var c := _playing()
	c.touch_down(0, 100.0, 20.0, 1.0)
	c.touch_move(0, 60.0, 5.0)
	c.touch_move(0, 60.0, 6.0)
	eq(c.result()["so"], {"a": 1}, "one slide-off from a")


func test_a_finger_that_moves_from_one_button_to_another_is_no_slide_off() -> void:
	var c := _playing()
	c.touch_down(0, 100.0, 20.0, 1.0)
	c.touch_move(0, 20.0, 20.0)
	eq(c.result()["so"], {}, "button to button")


func test_a_finger_that_starts_on_nothing_and_reaches_a_button_is_no_slide_off() -> void:
	var c := _playing()
	c.touch_down(0, 60.0, 5.0, 1.0)
	c.touch_move(0, 100.0, 20.0)
	eq(c.result()["so"], {}, "nothing to button")


func test_four_taps_on_one_spot_within_a_second_are_one_rapid_tap() -> void:
	# Six taps on b at 0.15 s steps: the fourth reaches the count of 4 once; the fifth and sixth do not.
	# Then four taps 0.6 s apart are not within one second of each other: no more rapid taps.
	var c := _playing()
	for i in 6:
		c.touch_down(0, 20.0, 20.0, 1.0 + i * 0.15)
	for i in 4:
		c.touch_down(0, 20.0, 20.0, 5.0 + i * 0.6)
	eq(c.result()["rp"], {"b": 1}, "one rapid tap on b")


func test_four_taps_on_nothing_within_a_second_are_one_rapid_tap_on_empty() -> void:
	var c := _playing()
	for i in 4:
		c.touch_down(0, 60.0, 5.0, 1.0 + i * 0.1)
	eq(c.result()["rp"], {"empty": 1}, "rapid on empty")


func test_taps_more_than_6_mm_apart_are_not_one_spot() -> void:
	# Taps alternate between (20, 20) and (20, 27), which are 7 mm apart: no tap has four on its spot.
	var c := _playing()
	c.touch_down(0, 20.0, 20.0, 1.0)
	c.touch_down(0, 20.0, 27.0, 1.1)
	c.touch_down(0, 20.0, 20.0, 1.2)
	c.touch_down(0, 20.0, 27.0, 1.3)
	eq(c.result()["rp"], {}, "no rapid tap")


func test_stick_use_and_time_at_the_edge() -> void:
	# Used: 0.5 + 0.25 = 0.75 s. At the edge (0.95 or more): 0.3 s at 0.96 and 0.1 s at exactly 0.95; the 0.94 step is not.
	var c := _playing()
	c.stick_used(0.5)
	c.stick_used(0.25)
	c.stick_deflection(0.2, 0.0)
	c.stick_deflection(0.3, 0.96)
	c.stick_deflection(0.4, 0.94)
	c.stick_deflection(0.1, 0.95)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["ss"], 0.75, "seconds used")
	eq(r["se"], 0.4, "seconds at the edge")


func test_seconds_playing_run_from_begin_to_finish() -> void:
	# 25.5 - 10.0 = 15.5 s.
	var c := _counter()
	c.begin(10.0)
	c.finish(25.5)
	eq(c.result()["ps"], 15.5, "seconds playing")


func test_a_touch_before_begin_is_not_counted() -> void:
	var c := _counter()
	c.touch_down(0, 100.0, 20.0, 5.0)
	c.begin(10.0)
	c.finish(20.0)
	eq(c.result()["t"], 0, "touches before begin")


func test_calls_after_finish_change_nothing() -> void:
	# Begin 0.0, finish 2.0: the touch and the press at 3.0 come after the game and count for nothing.
	var c := _counter()
	c.begin(0.0)
	c.touch_down(0, 100.0, 20.0, 1.0)
	c.finish(2.0)
	c.touch_down(0, 100.0, 20.0, 3.0)
	c.press("a", 3.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["t"], 1, "touches")
	eq(r["pr"], {}, "press after the finish")
	eq(r["ps"], 2.0, "seconds playing")


func test_a_wrong_input_changes_nothing() -> void:
	# Finger 10 and finger -1 are out of range; NaN is no position; a negative time is no time.
	var c := _playing()
	c.touch_down(10, 100.0, 20.0, 1.0)
	c.touch_down(-1, 100.0, 20.0, 1.0)
	c.touch_down(0, NAN, 20.0, 1.0)
	c.touch_down(0, 100.0, 20.0, -1.0)
	c.stick_used(-1.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["t"], 0, "touches")
	eq(r["ss"], 0.0, "stick seconds")


func test_seconds_stop_at_the_most() -> void:
	# The most is 36000 s; 40000 s of stick use is cut to it.
	var c := _playing()
	c.stick_used(20000.0)
	c.stick_used(20000.0)
	eq(c.result()["ss"], 36000.0, "seconds capped")


func test_touches_stop_at_the_most() -> void:
	# The most is 100000 touches; 100001 taps on the same empty spot give 100000 in total and in its cell.
	var c := _playing()
	for i in 100001:
		c.touch_down(0, 60.0, 5.0, 0.0)
	var r: Dictionary[String, Variant] = c.result()
	eq(r["t"], 100000, "touches capped")
	eq(r["em"], {"3,0": 100000}, "cell capped")
