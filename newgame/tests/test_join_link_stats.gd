## The link numbers: what was sent, answered and lost, and the round trips. Every time is passed in, and every
## expected value is worked out by hand beside it.
extends "res://tests/case.gd"

const LinkStats := preload("res://scripts/join/link_stats.gd")


## sent, received, lost, in flight, then average, p95 and slowest round trip.
func _numbers(stats: LinkStats) -> Array:
	var run := stats.run
	return [run.sent, run.received, run.lost, stats.flying(), snappedf(run.avg_ms(), 0.01), run.p95_ms(), run.max_ms]


func test_nothing_sent_is_all_zero() -> void:
	var stats := LinkStats.new(1)
	stats.step(100)
	eq(_numbers(stats), [0, 0, 0, 0, 0.0, 0, 0], "empty")


func test_one_answered_input() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 1000)
	stats.answered(1, 1012)
	eq(_numbers(stats), [1, 1, 0, 0, 12.0, 12, 12], "1012 - 1000 = 12")


## The host applies every input in order, so an ack answers its own input and all the older ones.
func test_an_ack_answers_every_older_input_too() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.sent(2, 16)
	stats.sent(3, 33)
	stats.answered(3, 40)
	# 40, 24 and 7 ms: 71 / 3 = 23.67; rank ceil(2.85) = 3 of 7, 24, 40.
	eq(_numbers(stats), [3, 3, 0, 0, 23.67, 40, 40], "all three answered")


## With the host's count of the inputs it got: what the ack passes beyond the count never arrived, and the trip is the
## acked input's own, since the older ones only waited for the state.
func test_a_count_short_of_the_ack_loses_the_difference() -> void:
	var stats := LinkStats.new(1)
	for i in range(1, 6):
		stats.sent(i, i * 100)
	stats.answered(5, 512, 4)
	# Sent at 500, answered at 512: 12 ms each, for the four that arrived.
	eq(_numbers(stats), [5, 4, 1, 0, 12.0, 12, 12], "one of five lost")
	stats.sent(6, 600)
	stats.answered(6, 620, 5)
	# (4 x 12 + 20) / 5 = 13.6; rank ceil(4.75) = 5 of 5.
	eq(_numbers(stats), [6, 5, 1, 0, 13.6, 20, 20], "the count goes on")


func test_after_a_cut_the_count_starts_again() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.answered(1, 10, 1)
	stats.cut()
	stats.sent(2, 100)
	# The new connection has got one input.
	stats.answered(2, 110, 1)
	eq(_numbers(stats), [2, 2, 0, 0, 10.0, 10, 10], "both counted")


func test_p95_is_the_nearest_rank() -> void:
	var stats := LinkStats.new(1)
	for i in range(1, 21):
		stats.sent(i, i * 100)
		stats.answered(i, i * 100 + i)
	# Round trips 1 to 20 ms: 210 / 20 = 10.5; rank ceil(20 * 0.95) = 19.
	eq(_numbers(stats), [20, 20, 0, 0, 10.5, 19, 20], "1 to 20 ms")


func test_a_stale_double_or_unknown_ack_changes_nothing() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.sent(2, 10)
	stats.answered(1, 5)
	stats.answered(1, 50)
	stats.answered(0, 50)
	stats.answered(9, 50)
	eq(_numbers(stats), [2, 1, 0, 1, 5.0, 5, 5], "only input 1 answered")


func test_an_input_is_in_flight_up_to_5_seconds_and_lost_after() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.step(5000)
	eq(_numbers(stats), [1, 0, 0, 1, 0.0, 0, 0], "still in flight at 5000 ms")
	stats.step(5001)
	eq(_numbers(stats), [1, 0, 1, 0, 0.0, 0, 0], "lost at 5001 ms")


func test_an_answer_at_5_seconds_still_counts() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.answered(1, 5000)
	eq(_numbers(stats), [1, 1, 0, 0, 5000.0, 5000, 5000], "answered")


func test_an_answer_after_5_seconds_is_too_late() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.answered(1, 5001)
	eq(_numbers(stats), [1, 0, 1, 0, 0.0, 0, 0], "lost")


## A new connection's acks say nothing about what went down the old one.
func test_a_cut_line_loses_what_was_in_flight() -> void:
	var stats := LinkStats.new(1)
	stats.sent(1, 0)
	stats.sent(2, 16)
	stats.cut()
	stats.sent(3, 100)
	stats.answered(3, 108)
	eq(_numbers(stats), [3, 1, 2, 0, 8.0, 8, 8], "two lost, the third answered")


func test_an_input_that_was_not_sent_or_noted_twice_is_not_counted() -> void:
	var stats := LinkStats.new(1)
	stats.sent(0, 0)
	stats.sent(5, 0)
	stats.sent(5, 1)
	stats.sent(4, 2)
	eq(_numbers(stats), [1, 0, 0, 1, 0.0, 0, 0], "only input 5")


## 600 is 10 s of pictures: however many are never answered, no more are held.
func test_no_more_than_600_inputs_wait_for_an_answer() -> void:
	var stats := LinkStats.new(1)
	for i in range(1, 1001):
		stats.sent(i, 0)
	eq(_numbers(stats), [1000, 0, 400, 600, 0.0, 0, 0], "the oldest 400 given up")


func test_a_line_every_10_seconds_and_one_for_the_whole_run() -> void:
	var stats := LinkStats.new(3)
	stats.sent(1, 0)
	stats.answered(1, 12)
	eq(stats.step(9999), "", "no line before 10 s")
	eq(stats.step(10000),
		"LINK seat=3 seconds=10.0 sent=1 received=1 lost=0 flying=0 avg_ms=12.0 p95_ms=12 max_ms=12", "first 10 s")
	stats.sent(2, 10500)
	stats.answered(2, 10520)
	eq(stats.step(20000),
		"LINK seat=3 seconds=10.0 sent=1 received=1 lost=0 flying=0 avg_ms=20.0 p95_ms=20 max_ms=20", "next 10 s")
	# (12 + 20) / 2 = 16; rank ceil(1.9) = 2 of 12, 20.
	eq(stats.finish(25000),
		"LINK-FINAL seat=3 seconds=25.0 sent=2 received=2 lost=0 flying=0 avg_ms=16.0 p95_ms=20 max_ms=20", "run")
