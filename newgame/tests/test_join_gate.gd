## What one address may do: how fast it may guess the code, and how many connections it may keep waiting.
extends "res://tests/join_case.gd"

const NONE: Array[String] = []
## The one address the tests crowd; every other connection is a phone of its own.
const ONE := "192.168.0.7"


var _next := 100


## A wrong code from the address, on a connection of its own; returns the reason it was refused with.
func _guess(address: String) -> String:
	_next += 1
	open(_next, address)
	var answer := send(_next, Message.join_with_code("0000"))
	return _reason(answer)


func _reason(answer: Array[String]) -> String:
	var first := answer[0] if not answer.is_empty() else ""
	return first.get_slice('"reason":"', 1).get_slice('"', 0)


func _three_wrong(address: String) -> void:
	for i in 3:
		_guess(address)


func test_after_3_wrong_codes_that_address_waits_even_with_the_right_one() -> void:
	start()
	for i in 3:
		eq(_guess(ONE), "wrong_code", "guess %d" % (i + 1))
	eq(join(1, ONE), turned_away(1, "wait"), "the right code during the wait")


func test_others_join_while_one_address_waits() -> void:
	start()
	_three_wrong(ONE)
	eq(join(1), welcomed(1, 1, "01"), "another address")


func test_the_first_wait_is_5_s() -> void:
	start()
	_three_wrong(ONE)
	pass_ms(4999)
	eq(join(1, ONE), turned_away(1, "wait"), "at 4999 ms")
	pass_ms(1)
	eq(join(2, ONE), welcomed(2, 1, "01"), "at 5000 ms")


func test_the_wait_doubles_up_to_60_s() -> void:
	start()
	# 5 doubled: 10, 20, 40; 80 is over the most, so 60, and 60 again.
	for wait: int in [5000, 10000, 20000, 40000, 60000, 60000]:
		for i in 3:
			check(_guess(ONE) != "wait", "guess %d before the %d ms wait is looked at" % [i + 1, wait])
		pass_ms(wait - 1)
		eq(_guess(ONE), "wait", "1 ms before %d ms are over" % wait)
		pass_ms(1)


func test_tries_refused_by_the_wait_do_not_count_for_a_new_code() -> void:
	start()
	_three_wrong(ONE)
	for i in 10:
		eq(_guess(ONE), "wait", "refused try %d" % (i + 1))
	eq(host.code(), "1234", "code after 3 counted and 10 refused")
	eq(_guess("192.168.0.8"), "wrong_code", "the 4th counted")
	eq(_guess("192.168.0.8"), "too_many_attempts", "the 5th counted")
	eq(host.code(), "5678", "new code")


func test_a_right_code_forgets_the_addresss_wrong_ones() -> void:
	start()
	_guess(ONE)
	_guess(ONE)
	join(1, ONE)
	_guess(ONE)
	_guess(ONE)
	eq(join(2, ONE), welcomed(2, 2, "02"), "2 wrong, right, 2 wrong: no wait")


func test_a_secret_gets_in_while_its_address_waits() -> void:
	start()
	join(1, ONE)
	host.closed(1)
	_three_wrong(ONE)
	eq(rejoin(2, "01".repeat(16), ONE), welcomed(2, 1, "01"), "back")


## A connection over the limit has 2000 ms to say its join.
func test_a_3rd_waiting_connection_of_an_address_is_closed_after_2_s() -> void:
	start()
	for connection: int in [1, 2, 3]:
		open(connection, ONE)
	eq(pass_ms(2000), NONE, "2000 ms")
	eq(pass_ms(1), turned_away(3, "full"), "2001 ms: only the 3rd")


func test_a_connection_over_the_limit_may_join_at_once() -> void:
	start()
	open(1, ONE)
	open(2, ONE)
	eq(join(3, ONE), welcomed(3, 1, "01"), "3rd with the code")


func test_a_closed_connection_gives_its_place_back() -> void:
	start()
	open(1, ONE)
	open(2, ONE)
	host.closed(1)
	open(3, ONE)
	eq(pass_ms(2001), NONE, "the 3rd holds the freed place")


func test_a_returning_player_gets_in_when_all_8_waiting_places_are_taken() -> void:
	start()
	join(1)
	host.closed(1)
	for connection in range(2, 10):
		open(connection)
	eq(rejoin(20, "01".repeat(16)), welcomed(20, 1, "01"), "back")


func test_over_the_limit_an_unknown_secret_is_turned_away() -> void:
	start()
	open(1, ONE)
	open(2, ONE)
	eq(rejoin(3, "ff".repeat(16), ONE), turned_away(3, "full"), "no place to type a code in")


func test_pings_do_not_extend_the_time_over_the_limit() -> void:
	start()
	for connection: int in [1, 2, 3]:
		open(connection, ONE)
	pass_ms(1500)
	send(3, Message.ping(1, false))
	eq(pass_ms(501), turned_away(3, "full"), "2001 ms after it opened")


func test_pings_do_not_extend_the_5_minutes_to_join() -> void:
	start()
	open(1)
	for i in 75:
		pass_ms(4000)
		send(1, Message.ping(i, false))
	eq(pass_ms(1), ["close 1"] as Array[String], "300001 ms")


## Room for many new codes: the source's usual list runs out after 4 and would then repeat one for ever.
func _start_with_many_codes() -> void:
	draws.assign(range(1000, 1100))
	start()


## Wrong codes that no address's own limit sees: each from an address used once.
func _wrong_from_many(count: int) -> void:
	for i in count:
		var answer := _guess("10.0.0.%d" % (_next % 250))
		check(answer != "wait", "wrong code %d of %d is looked at: got %s" % [i + 1, count, answer])


## The sum: 8 people with 3 slips each is 24 wrong codes, here all at one moment.
func test_8_people_with_3_slips_each_all_get_in() -> void:
	_start_with_many_codes()
	for person in range(1, 9):
		for slip in 3:
			var answer := _guess("192.168.0.%d" % person)
			check(answer != "wait", "person %d slip %d is looked at: got %s" % [person, slip + 1, answer])
	# Their own 3rd slip makes each of them wait 5 s.
	pass_ms(5000)
	for person in range(1, 9):
		eq(join(person, "192.168.0.%d" % person), welcomed(person, person, "%02d" % person), "person %d" % person)


func test_after_29_wrong_codes_from_many_addresses_a_new_one_joins() -> void:
	_start_with_many_codes()
	_wrong_from_many(29)
	eq(join(1), welcomed(1, 1, "01"), "after 29")


func test_after_30_wrong_codes_from_many_addresses_a_new_one_waits_10_s() -> void:
	_start_with_many_codes()
	_wrong_from_many(30)
	eq(join(1), turned_away(1, "wait"), "at once")
	pass_ms(9999)
	eq(join(2), turned_away(2, "wait"), "at 9999 ms")
	pass_ms(1)
	eq(join(3), welcomed(3, 1, "01"), "at 10000 ms")


## 10 s earn one more wrong code, not another 30.
func test_after_the_wait_one_wrong_code_brings_the_next_wait() -> void:
	_start_with_many_codes()
	_wrong_from_many(30)
	pass_ms(10000)
	_wrong_from_many(1)
	eq(join(1), turned_away(1, "wait"), "after the 31st counted")


func test_quiet_time_never_saves_up_more_than_30() -> void:
	_start_with_many_codes()
	pass_ms(3600000)
	_wrong_from_many(30)
	eq(join(1), turned_away(1, "wait"), "after 30 following a quiet hour")


func test_tries_refused_by_the_wait_for_all_do_not_lengthen_it() -> void:
	_start_with_many_codes()
	_wrong_from_many(30)
	for i in 10:
		eq(_guess("10.0.1.%d" % i), "wait", "refused try %d" % (i + 1))
	pass_ms(10000)
	eq(join(1), welcomed(1, 1, "01"), "10 s after the 30th")


## 3 counted and 40 refused are 3 toward the limit for all, so 26 more leave room.
func test_one_waiting_address_does_not_use_up_the_limit_for_all() -> void:
	_start_with_many_codes()
	_three_wrong(ONE)
	for i in 40:
		_guess(ONE)
	_wrong_from_many(26)
	eq(join(1), welcomed(1, 1, "01"), "after 29 counted")


func test_a_secret_gets_in_while_all_addresses_wait() -> void:
	_start_with_many_codes()
	join(1)
	host.closed(1)
	_wrong_from_many(30)
	eq(rejoin(2, "01".repeat(16)), welcomed(2, 1, "01"), "back")


## 2 places and 8 more on their way to join: one for each seat, as when a whole game arrives from one address.
func test_an_address_keeps_at_most_8_over_the_limit_and_the_oldest_goes() -> void:
	start()
	for connection in range(1, 11):
		eq(open(connection, ONE), NONE, "open %d" % connection)
	eq(open(11, ONE), turned_away(3, "full"), "the 11th pushes out the 3rd")
