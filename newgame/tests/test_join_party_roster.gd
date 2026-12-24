## The link's rules and the party both count a lobby player's 30 s away. Here the two counts end one picture apart, in
## either order, with the phone coming back in between: every player is in the party exactly once, under one number.
extends "res://tests/join_case.gd"

const Party := preload("res://scripts/party/party.gd")

## The 30 s of both, and one picture at 60 a second.
const AWAY_MS := 30000
const PICTURE_MS := 16

var party: Party


func _lobby_of_two() -> void:
	start()
	var offered: Array[int] = [0]
	party = Party.new(offered, RandomNumberGenerator.new())
	_arrive(1, "")
	_arrive(2, "")


## A phone arrives, with the code or with its secret, and the party is told what the link gave.
func _arrive(connection: int, secret: String) -> void:
	open(connection)
	var message := Message.join_with_code(host.code()) if secret == "" else Message.join_with_secret(secret)
	for event in host.receive(connection, Codec.encode(message).to_utf8_buffer()):
		if event.kind == HostEvent.Kind.JOINED:
			party.join(event.seat, host.player_of(connection))


## The phone on this connection is gone, at the same moment for both.
func _lose(connection: int) -> void:
	var number := host.player_of(connection)
	host.closed(connection)
	party.set_here(number, false)


## Both clocks run; the other phones keep talking.
func _run(link_ms: int, party_ms: int, talkers: Array[int]) -> void:
	wait_ms(link_ms, talkers)
	party.step(party_ms)


## "number seat" of each, in number order; "away" is added for a player who is.
func _players() -> Array[String]:
	var out: Array[String] = []
	for player in party.players:
		out.append("%d %d%s" % [player.number, player.seat, "" if player.here else " away"])
	out.sort()
	return out


## Secret 1 is "01" 16 times, the first phone's.
func test_the_partys_clock_ends_first() -> void:
	_lobby_of_two()
	_lose(1)
	_run(AWAY_MS - PICTURE_MS, AWAY_MS, [2])
	eq(_players(), ["2 2"] as Array[String], "the party has removed them")
	_arrive(3, "01".repeat(16))
	_run(AWAY_MS, AWAY_MS, [2, 3])
	eq(_players(), ["1 1", "2 2"] as Array[String], "once each")


func test_the_links_clock_ends_first() -> void:
	_lobby_of_two()
	_lose(1)
	_run(AWAY_MS, AWAY_MS - PICTURE_MS, [2])
	eq(_players(), ["1 1 away", "2 2"] as Array[String], "the party still has them")
	_arrive(3, "01".repeat(16))
	_run(AWAY_MS, AWAY_MS, [2, 3])
	eq(_players(), ["1 1", "2 2"] as Array[String], "once each")


## A new phone gets the seat the link has let go, while the party still counts; then the old phone returns.
func test_a_newcomer_takes_the_seat_before_the_party_lets_go() -> void:
	_lobby_of_two()
	_lose(1)
	_run(AWAY_MS, AWAY_MS - PICTURE_MS, [2])
	_arrive(3, "")
	eq(_players(), ["2 2", "3 1"] as Array[String], "the old one has given way")
	_arrive(4, "01".repeat(16))
	_run(AWAY_MS, AWAY_MS, [2, 3, 4])
	eq(_players(), ["1 3", "2 2", "3 1"] as Array[String], "once each, on the lowest free seat")
