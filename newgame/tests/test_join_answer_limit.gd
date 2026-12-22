## How often a host answers: 20 a second in all, and no one sender can take another's share.
extends "res://tests/case.gd"

const AnswerLimit := preload("res://scripts/join/answer_limit.gd")

const FLOODER := "192.168.0.66"


func _phone(number: int) -> String:
	return "10.0.%d.%d" % [number / 250, number % 250 + 1]


## How many of `count` questions from the sender at that time are answered.
func _answered(limit: AnswerLimit, sender: String, count: int, now_ms: int) -> int:
	var answered := 0
	for i in count:
		if limit.allow(sender, now_ms):
			answered += 1
	return answered


func test_the_20th_answer_in_a_second_goes_out_and_the_21st_does_not() -> void:
	var limit := AnswerLimit.new()
	for i in 19:
		limit.allow(_phone(i), i)
	eq(limit.allow(_phone(19), 500), true, "20th")
	eq(limit.allow(_phone(20), 500), false, "21st")


func test_the_next_second_answers_again() -> void:
	var limit := AnswerLimit.new()
	for i in 20:
		limit.allow(_phone(i), 0)
	eq(limit.allow(_phone(20), 999), false, "at 999 ms")
	eq(limit.allow(_phone(20), 1000), true, "at 1000 ms")


func test_one_sender_gets_2_answers_a_second() -> void:
	var limit := AnswerLimit.new()
	eq(_answered(limit, FLOODER, 50, 0), 2, "first second")
	eq(_answered(limit, FLOODER, 50, 999), 0, "at 999 ms")
	eq(_answered(limit, FLOODER, 50, 1000), 2, "at 1000 ms")


func test_a_flooder_cannot_starve_8_phones() -> void:
	var limit := AnswerLimit.new()
	var flooded := 0
	var phones := 0
	# 10 s: the flooder asks every 10 ms, then each of 8 phones asks once a second, spread over it.
	for now_ms in range(0, 10000, 10):
		if limit.allow(FLOODER, now_ms):
			flooded += 1
		var turn := now_ms % 1000
		if turn % 100 == 50 and turn < 800 and limit.allow(_phone(turn / 100), now_ms):
			phones += 1
	eq(phones, 80, "8 phones for 10 s")
	eq(flooded, 20, "the flooder, 2 a second")


func test_refused_questions_use_up_nothing() -> void:
	var limit := AnswerLimit.new()
	_answered(limit, FLOODER, 100, 0)
	var others := 0
	for i in 30:
		others += _answered(limit, _phone(i), 1, 1)
	# 20 in all, less the flooder's 2.
	eq(others, 18, "answers left for others")


func test_no_more_than_20_senders_are_remembered() -> void:
	var limit := AnswerLimit.new()
	for i in 500:
		limit.allow(_phone(i), 0)
	eq(limit.remembered(), 20, "within one second")
	for i in 500:
		limit.allow(_phone(i), 1000 + i * 1000)
	eq(limit.remembered(), 1, "old ones are forgotten")
