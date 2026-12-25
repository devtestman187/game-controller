## When a phone is told: on a change and after a welcome, at most ten a second, again if the link did not take it, and
## with no message made when nothing changed.
extends "res://tests/party_phones_case.gd"

const Codec := preload("res://scripts/join/codec.gd")


func test_a_phone_is_told_once_until_something_changes() -> void:
	_room(2)
	for i in 50:
		_tick()
	eq([_count(1), _count(2)], [1, 1], "told once")
	party.set_length(5)
	_tick()
	eq([_count(1), _count(2)], [2, 2], "told the change")
	eq(_told(1).games, 5, "games")


func test_a_welcome_is_answered_though_nothing_changed() -> void:
	_room(1)
	_tick()
	phones.came(1, 1)
	_tick()
	eq(_count(1), 2, "told after the second welcome")


func test_a_phone_that_is_gone_is_not_told() -> void:
	_room(2)
	_tick()
	phones.gone(2)
	party.set_length(5)
	_tick()
	eq([_count(1), _count(2)], [2, 1], "told")


func test_at_most_ten_a_second_go_to_a_phone() -> void:
	_room(1)
	# A change in every picture of one second, 100 pictures of 10 ms: told at 10, 110, ... 910 ms. The looks take one
	# of those ten turns.
	for i in 100:
		party.set_length(5 if i % 2 == 0 else 3)
		phones.step(10)
	eq(_count(1) + looked_to.count(1), 10, "messages in a second")


func test_a_welcome_does_not_break_the_ten_a_second() -> void:
	_room(1)
	phones.step(10)
	phones.came(1, 1)
	phones.step(10)
	eq(_count(1), 1, "20 ms in")
	phones.step(90)
	eq(_count(1), 2, "110 ms in")


func test_what_the_link_did_not_take_is_made_again_as_the_party_then_stands() -> void:
	_room(1)
	_tick()
	party.set_length(5)
	taking = false
	_tick()
	party.set_length(7)
	taking = true
	_tick()
	eq(_count(1), 2, "messages taken")
	eq(_told(1).games, 7, "games")


func test_a_refused_welcome_is_tried_again() -> void:
	_room(1)
	taking = false
	_tick()
	taking = true
	_tick()
	eq(_count(1), 1, "told")


func test_nothing_changed_makes_no_message() -> void:
	_room(4)
	phones.asked(1, "start", 0)
	for number: int in [1, 2, 3, 4]:
		phones.asked(number, "ready", 0)
	phones.asked(1, "start", 0)
	party.step(CARD_MS)
	_costs_nothing("game")
	var result := Result.new()
	result.places = [2, 1, 3, 4]
	party.game_done(result)
	_costs_nothing("results, with a winner's name")
	phones.asked(1, "pause", party.turn)
	_costs_nothing("paused, with the pauser's name")


func _costs_nothing(when: String) -> void:
	# The party's news, then in the next turn any looks still owed.
	_tick()
	_tick()
	var made := phones.made
	var encodings := Codec.encodings
	var messages := sent.size() + looked.size()
	check(made > 0 and messages > 0, "%s: the phones were told first, got %d made" % [when, made])
	for i in 100:
		phones.step(16)
	eq([phones.made - made, Codec.encodings - encodings, sent.size() + looked.size() - messages], [0, 0, 0], when)
