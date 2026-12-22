## Who gets a seat: the code, the secret, and how long a gone player's seat waits.
extends "res://tests/join_case.gd"

const NONE: Array[String] = []


func test_the_code_is_4_digits_from_the_random_source() -> void:
	draws = [42]
	start()
	eq(host.code(), "0042", "code")


func test_a_draw_past_the_last_whole_ten_thousand_is_drawn_again() -> void:
	# 65536 values; 60000 and up would make the low codes likelier. 59999 is the last one used.
	draws = [60000, 65535, 59999]
	start()
	eq(host.code(), "9999", "code")


func test_the_code_seats_players_in_order_with_their_own_secrets() -> void:
	start()
	eq(join(1), welcomed(1, 1, "01"), "first")
	eq(join(2), welcomed(2, 2, "02"), "second")


func test_8_players_fit_and_the_9th_is_full() -> void:
	start()
	for seat in range(1, 9):
		eq(join(seat), welcomed(seat, seat, "0%d" % seat), "seat %d" % seat)
	eq(join(9), turned_away(9, "full"), "9th")


func test_a_wrong_code_is_refused_and_closed() -> void:
	start()
	open(1)
	eq(send(1, Message.join_with_code("0000")), turned_away(1, "wrong_code"), "wrong code")
	eq(send(1, Message.join_with_code("1234")), NONE, "after the close")
	eq(host.code(), "1234", "code kept")


func _guess_wrong(connection: int) -> Array[String]:
	open(connection)
	return send(connection, Message.join_with_code("0000"))


func test_the_5th_wrong_code_in_a_row_makes_a_new_code() -> void:
	start()
	for i in range(1, 5):
		eq(_guess_wrong(i), turned_away(i, "wrong_code"), "guess %d" % i)
	eq(host.code(), "1234", "code after 4")
	eq(_guess_wrong(5), turned_away(5, "too_many_attempts"), "guess 5")
	eq(host.code(), "5678", "code after 5")
	eq(_guess_wrong(6), turned_away(6, "wrong_code"), "the count started again")


func test_the_new_code_is_never_the_old_one() -> void:
	draws = [1234, 1234, 5678]
	start()
	for i in range(1, 6):
		_guess_wrong(i)
	eq(host.code(), "5678", "code")


func test_a_right_code_starts_the_count_again() -> void:
	start()
	for i in range(1, 5):
		_guess_wrong(i)
	join(5)
	for i in range(6, 10):
		eq(_guess_wrong(i), turned_away(i, "wrong_code"), "guess %d" % i)
	eq(host.code(), "1234", "code")


func test_the_secret_brings_a_player_back_to_the_same_seat() -> void:
	start()
	join(1)
	join(2)
	eq(lines(host.closed(1)), ["gone 1 on 1"] as Array[String], "gone")
	eq(rejoin(3, "01".repeat(16)), welcomed(3, 1, "01"), "back")


func test_an_unknown_secret_is_refused_and_the_code_still_works() -> void:
	start()
	eq(rejoin(1, "ff".repeat(16)), [refusal(1, "unknown_secret")] as Array[String], "unknown")
	eq(send(1, Message.join_with_code("1234")), welcomed(1, 1, "01"), "then the code")


func test_a_secret_already_connected_replaces_the_old_connection() -> void:
	start()
	join(1)
	var want: Array[String] = ["close 1", "gone 1 on 1"]
	want.append_array(welcomed(2, 1, "01"))
	eq(rejoin(2, "01".repeat(16)), want, "replaced")
	eq(lines(host.closed(1)), NONE, "the old socket closing later changes nothing")


## 6 minutes: a 5-minute phone lock and a minute to spare.
func test_a_gone_players_seat_waits_6_minutes() -> void:
	start()
	join(1)
	host.closed(1)
	wait_ms(359999, [])
	eq(join(2), welcomed(2, 2, "02"), "seat 1 still waits")


func test_after_6_minutes_a_new_player_gets_the_gone_seat() -> void:
	start()
	join(1)
	host.closed(1)
	wait_ms(360000, [])
	eq(join(2), welcomed(2, 1, "02"), "seat 1 is free")


func test_a_player_whose_seat_was_taken_gets_the_lowest_free_one() -> void:
	start()
	join(1)
	host.closed(1)
	wait_ms(360000, [])
	join(2)
	eq(rejoin(3, "01".repeat(16)), welcomed(3, 2, "01"), "seat 2")


func _fill(last: int) -> void:
	for connection in range(1, last + 1):
		join(connection)


func test_a_waiting_seat_counts_toward_full() -> void:
	start()
	_fill(8)
	host.closed(3)
	eq(join(9), turned_away(9, "full"), "seat 3 waits")
	eq(rejoin(10, "03".repeat(16)), welcomed(10, 3, "03"), "its own player gets in")


func test_the_8_newest_secrets_are_remembered_and_the_longest_gone_is_forgotten() -> void:
	start()
	_fill(8)
	host.closed(2)
	host.step(1)
	host.closed(1)
	wait_ms(360000, [3, 4, 5, 6, 7, 8])
	eq(join(9), welcomed(9, 1, "09"), "takes seat 1")
	eq(rejoin(10, "02".repeat(16)), [refusal(10, "unknown_secret")] as Array[String], "gone longest")
	eq(rejoin(11, "01".repeat(16)), welcomed(11, 2, "01"), "kept, seat 2")
