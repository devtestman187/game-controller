## Joining closed (a party is on), what a seated phone says and asks, and phones that wait for the next lobby.
extends "res://tests/join_case.gd"

## The longest party the limits are checked for, and how often a waiting phone asks again (plan, "Joining").
const TEN_MINUTES_MS := 600000
const ASK_AGAIN_MS := 3000
## A seated phone pings once a second.
const PING_EVERY_MS := 1000
const PLAYERS := 4
## Secrets of the four players are "01" to "04"; this one the host never gave.
const STALE_SECRET := "abababababababababababababababab"


func _hello(name_base64: String) -> String:
	return '{"v":3,"t":"hello","name":"%s"}' % name_base64


func _raw_events(connection: int, text: String) -> Array[HostEvent]:
	return host.receive(connection, text.to_utf8_buffer())


func _closed_party_of(players: int) -> void:
	start()
	for connection in range(1, players + 1):
		join(connection)
	# A fresh host numbers its players as their connections.
	var numbers: Array[int] = []
	numbers.assign(range(1, players + 1))
	host.close_joining(numbers)


func test_while_closed_a_right_code_hears_party_on() -> void:
	_closed_party_of(1)
	eq(join(2), turned_away(2, "party_on"), "new phone")


func test_a_full_closed_party_says_party_on_not_full() -> void:
	start()
	host.set_cap(1)
	join(1)
	host.close_joining([1])
	eq(join(2), turned_away(2, "party_on"), "new phone")


func test_while_closed_a_wrong_code_is_still_a_wrong_code() -> void:
	_closed_party_of(1)
	open(2)
	# The first draw of the source is 1234.
	eq(send(2, Message.join_with_code("9999")), turned_away(2, "wrong_code"), "wrong")


func test_a_phone_turned_away_by_a_party_gets_in_at_the_next_lobby() -> void:
	_closed_party_of(1)
	join(2)
	host.open_joining()
	# It used no secret up: the second secret is the first one given after the party.
	eq(join(3), welcomed(3, 2, "02"), "in")


func test_an_unknown_secret_during_a_party_hears_so_then_party_on() -> void:
	_closed_party_of(1)
	eq(rejoin(2, STALE_SECRET), [refusal(2, "unknown_secret")] as Array[String], "secret")
	eq(send(2, Message.join_with_code(host.code())), turned_away(2, "party_on"), "then the code")


func test_a_hello_is_handed_up_with_the_connections_player_number() -> void:
	start()
	join(1)
	join(2)
	# "Wm/Dqw==" is base64 of the UTF-8 of "Zoë".
	var events := _raw_events(2, _hello("Wm/Dqw=="))
	eq(events.size(), 1, "one event")
	if events.size() == 1:
		eq(events[0].kind, HostEvent.Kind.HELLO, "kind")
		eq(events[0].number, 2, "player number")
		eq(events[0].seat, 2, "seat")
		eq(events[0].name, "Zoë", "name")


func test_an_ask_is_handed_up_with_what_and_turn() -> void:
	start()
	join(1)
	host.closed(1)
	wait_ms(30000, [])
	# Seat 1 again, but the second player ever: number and seat differ.
	join(2)
	var events := _raw_events(2, '{"v":3,"t":"ask","what":"next","turn":1005}')
	eq(events.size(), 1, "one event")
	if events.size() == 1:
		eq(events[0].kind, HostEvent.Kind.ASK, "kind")
		eq(events[0].number, 2, "player number")
		eq(events[0].seat, 1, "seat")
		eq(events[0].message.what, "next", "what")
		eq(events[0].message.turn, 1005, "turn")


## Whether an ask is allowed now is the page's to judge: the host does not know the party's phase.
func test_an_ask_that_is_only_too_late_keeps_the_link() -> void:
	_closed_party_of(1)
	_raw_events(1, '{"v":3,"t":"ask","what":"start","turn":0}')
	eq(host.player_of(1), 1, "still seated")


func test_hello_before_a_seat_is_a_bad_message() -> void:
	start()
	open(1)
	eq(say(1, _hello("TGVv")), turned_away(1, "bad_message"), "hello")


func test_ask_before_a_seat_is_a_bad_message() -> void:
	start()
	open(1)
	eq(say(1, '{"v":3,"t":"ask","what":"ready","turn":1}'), turned_away(1, "bad_message"), "ask")


## The answer to each ask of a waiting phone, on a connection of its own.
func _ask_again(connection: int) -> void:
	eq(send(connection, Message.join_with_code(host.code())), turned_away(connection, "party_on"), "ask %d" % connection)


## Every 3 s both waiting phones open a new connection before either has spoken: the most that wait at once. Their
## first try is with a secret from an earlier party. 600 s / 3 s = 200 asks each, 400 in all.
func test_4_players_and_2_waiting_phones_are_all_served_for_ten_minutes() -> void:
	start()
	host.set_cap(PLAYERS)
	for connection in range(1, PLAYERS + 1):
		join(connection)
	host.close_joining([1, 2, 3, 4])
	var next := PLAYERS + 1
	var asks := 0
	var gone: Array[String] = []
	for passed in range(0, TEN_MINUTES_MS, PING_EVERY_MS):
		if passed % ASK_AGAIN_MS == 0:
			var first := next
			next += 2
			eq(open(first) + open(first + 1), [] as Array[String], "both may wait at %d" % passed)
			for connection: int in [first, first + 1]:
				if passed == 0:
					send(connection, Message.join_with_secret(STALE_SECRET))
				_ask_again(connection)
				asks += 1
		gone.append_array(pass_ms(PING_EVERY_MS))
		for player in range(1, PLAYERS + 1):
			gone.append_array(send(player, Message.ping(0, true)))
	eq(asks, 400, "asks")
	eq(gone, [] as Array[String], "nothing closed or lost")
	for player in range(1, PLAYERS + 1):
		eq(host.player_of(player), player, "player %d stays" % player)
