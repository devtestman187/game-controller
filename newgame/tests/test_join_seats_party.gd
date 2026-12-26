## Seats for a whole party: hashed secrets, the cap, the lobby's 30 s, closed joining, and reading seats out and back.
extends "res://tests/join_case.gd"

const Player := preload("res://scripts/join/seat_player.gd")

## SHA-256 of the first two secrets ("01" and "02" 16 times each), worked out with sha256sum, not by the game.
const HASH_1 := "015a198ef7f44f5e19aeee0c127af5e0fdc1862da849ed87f70ec7138c6055d1"
const HASH_2 := "a54071e66da85e81b24c4dfede71a400dccbf31fed7d9ea57391d7796a6a0f60"


func _secret(byte: String) -> String:
	return byte.repeat(16)


## What the host would save, one "number seat hash" line per player.
func _saved() -> Array[String]:
	var out: Array[String] = []
	for player in host.saved_players():
		out.append("%d %d %s" % [player.number, player.seat, player.secret_hash])
	return out


func _player(number: int, seat: int, secret_hash: String) -> Player:
	var player := Player.new()
	player.number = number
	player.seat = seat
	player.secret_hash = secret_hash
	return player


func _fill(last: int) -> void:
	for connection in range(1, last + 1):
		join(connection)


func test_only_the_secrets_sha_256_is_held() -> void:
	start()
	join(1)
	join(2)
	eq(_saved(), ["1 1 " + HASH_1, "2 2 " + HASH_2] as Array[String], "saved")


func test_a_hashed_secret_still_brings_its_player_back() -> void:
	start()
	join(1)
	host.closed(1)
	eq(rejoin(2, _secret("01")), welcomed(2, 1, "01"), "back")


func test_a_cap_of_4_turns_the_5th_away() -> void:
	start()
	host.set_cap(4)
	_fill(4)
	eq(join(5), turned_away(5, "full"), "5th")


func test_a_seat_that_waits_counts_against_the_cap() -> void:
	start()
	host.set_cap(4)
	_fill(4)
	host.closed(2)
	eq(join(5), turned_away(5, "full"), "seat 2 waits")


func test_a_waiting_player_comes_back_into_a_full_cap() -> void:
	start()
	host.set_cap(4)
	_fill(4)
	host.closed(2)
	eq(rejoin(5, _secret("02")), welcomed(5, 2, "02"), "already counted")


## 4 seats taken by others, so seat 5 and up are free but the cap is not.
func test_a_lapsed_player_counts_against_the_cap_like_a_new_one() -> void:
	start()
	host.set_cap(4)
	_fill(4)
	host.closed(2)
	wait_ms(30000, [1, 3, 4])
	join(5)
	eq(rejoin(6, _secret("02")), turned_away(6, "full"), "4 others")


func test_a_player_turned_away_as_full_gets_in_when_a_seat_frees() -> void:
	start()
	host.set_cap(4)
	_fill(4)
	host.closed(2)
	wait_ms(30000, [1, 3, 4])
	join(5)
	rejoin(6, _secret("02"))
	host.closed(5)
	wait_ms(30000, [1, 3, 4])
	eq(rejoin(7, _secret("02")), welcomed(7, 2, "02"), "seat 2 again")


## The phone of the Host and join page that sleeps longer than the 30 s: nobody took its seat, so it is still its own.
func test_a_phone_asleep_for_10_minutes_comes_back_when_its_seat_is_free() -> void:
	start()
	join(1)
	join(2)
	host.closed(1)
	wait_ms(600000, [2])
	eq(rejoin(3, _secret("01")), welcomed(3, 1, "01"), "back")


func test_closed_joining_keeps_a_gone_players_seat_past_30_s() -> void:
	start()
	join(1)
	host.close_joining([1])
	host.closed(1)
	wait_ms(3600000, [])
	eq(_saved(), ["1 1 " + HASH_1] as Array[String], "still held after an hour")
	eq(rejoin(2, _secret("01")), welcomed(2, 1, "01"), "back")


## Nobody else gets a gone player's seat until the party ends: a newcomer is turned away however long it has been, and
## once the party is over and the player let go, the seat is free.
func test_a_gone_players_seat_goes_to_nobody_else_until_the_party_ends() -> void:
	start()
	join(1)
	join(2)
	host.close_joining([1, 2])
	host.closed(1)
	wait_ms(3600000, [2])
	eq(join(3), turned_away(3, "party_on"), "no newcomer")
	eq(_saved(), ["1 1 " + HASH_1, "2 2 " + HASH_2] as Array[String], "seat 1 is still the gone player's")
	host.keep_only([2])
	host.open_joining()
	eq(join(4), welcomed(4, 1, "03"), "free after the party")


func test_closing_forgets_a_lapsed_players_secret() -> void:
	start()
	join(1)
	join(2)
	host.closed(1)
	wait_ms(30000, [2])
	host.close_joining([2])
	eq(rejoin(3, _secret("01")), [refusal(3, "unknown_secret")] as Array[String], "lapsed")
	eq(_saved(), ["2 2 " + HASH_2] as Array[String], "the party")


## The link's 30 s is over, but the party still has the player, so they stay with their seat.
func test_closing_keeps_a_listed_player_gone_past_30_s() -> void:
	start()
	join(1)
	host.closed(1)
	wait_ms(30000, [])
	host.close_joining([1])
	wait_ms(30000, [])
	host.close_joining([1])
	eq(rejoin(2, _secret("01")), welcomed(2, 1, "01"), "kept, also when closed twice")


## The party has removed them already: the link's 30 s are not over, yet they are forgotten.
func test_closing_forgets_an_unlisted_player_gone_less_than_30_s() -> void:
	start()
	join(1)
	join(2)
	host.closed(1)
	wait_ms(29999, [2])
	host.close_joining([2])
	eq(rejoin(3, _secret("01")), [refusal(3, "unknown_secret")] as Array[String], "forgotten")
	eq(_saved(), ["2 2 " + HASH_2] as Array[String], "the party")


## New party: a player the party has let go gives the seat up at once, not after the lobby's 30 s, and a phone that comes
## back later is new. Cap 2, so the held seat alone would turn the newcomer away as full.
func test_a_player_let_go_by_the_party_frees_the_seat_at_once() -> void:
	start()
	host.set_cap(2)
	join(1)
	join(2)
	host.closed(1)
	wait_ms(1000, [2])
	host.keep_only([2])
	eq(join(3), welcomed(3, 1, "03"), "newcomer takes seat 1")
	eq(rejoin(4, _secret("01")), [refusal(4, "unknown_secret")] as Array[String], "a phone back later is new")


## A phone still on its connection is not let go, even when the party's numbers leave it out: it is still in the room.
func test_keep_only_does_not_drop_a_connected_player() -> void:
	start()
	join(1)
	host.keep_only([])
	eq(host.player_of(1), 1, "still on its connection")


func test_open_again_a_long_gone_players_seat_is_free() -> void:
	start()
	join(1)
	host.close_joining([1])
	host.closed(1)
	wait_ms(30000, [])
	host.open_joining()
	eq(join(2), welcomed(2, 1, "02"), "seat 1")


func test_the_host_says_whether_joining_is_closed() -> void:
	start()
	eq(host.is_closed(), false, "at first")
	host.close_joining([])
	eq(host.is_closed(), true, "closed")
	host.open_joining()
	eq(host.is_closed(), false, "open again")


## Three joined and one of them is forgotten at the close: its number is still used up.
func test_the_number_counter_is_read_out() -> void:
	start()
	_fill(3)
	host.closed(3)
	wait_ms(30000, [1, 2])
	host.close_joining([1, 2])
	eq(host.numbered(), 3, "numbered")


func test_put_back_players_are_the_party_before_any_phone_is_heard() -> void:
	start()
	var party: Array[Player] = [_player(3, 2, HASH_1), _player(5, 4, HASH_2)]
	eq(host.restore(party, 7), true, "taken")
	eq(host.is_closed(), true, "a party is on")
	wait_ms(3600000, [])
	eq(_saved(), ["3 2 " + HASH_1, "5 4 " + HASH_2] as Array[String], "held")
	eq(host.numbered(), 7, "counter")
	eq(rejoin(1, _secret("02")), welcomed(1, 4, "02"), "its seat")
	eq(host.player_of(1), 5, "its number")


func test_after_putting_back_a_new_player_gets_a_new_number() -> void:
	start()
	var party: Array[Player] = [_player(3, 1, HASH_1)]
	host.restore(party, 7)
	host.open_joining()
	join(1)
	eq(host.player_of(1), 8, "after 7")


func test_a_counter_below_a_put_back_number_is_raised_to_it() -> void:
	start()
	var party: Array[Player] = [_player(9, 1, HASH_1)]
	host.restore(party, 2)
	eq(host.numbered(), 9, "never given twice")


func test_putting_back_refuses_seats_and_numbers_that_cannot_be() -> void:
	start()
	var bad: Array[Array] = [
		[_player(1, 0, HASH_1)],
		[_player(1, 9, HASH_1)],
		[_player(0, 1, HASH_1)],
		[_player(1, 1, HASH_1), _player(2, 1, HASH_2)],
		[_player(1, 1, HASH_1), _player(1, 2, HASH_2)],
	]
	for i in bad.size():
		var party: Array[Player] = []
		party.assign(bad[i])
		eq(host.restore(party, 2), false, "case %d" % i)
	eq(_saved(), [] as Array[String], "nothing taken")
	eq(host.is_closed(), false, "still a lobby")
