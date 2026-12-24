## What the party asks of the host's sockets: the cap, closing and opening joining, the saved players and the counter,
## and putting a saved party back.
extends "res://tests/join_net_case.gd"

const Player := preload("res://scripts/join/seat_player.gd")


func _saved_player(number: int, seat: int) -> Player:
	var player := Player.new()
	player.number = number
	player.seat = seat
	player.secret_hash = "f".repeat(64)
	return player


## What the host would save, one "number seat" line per player.
func _saved() -> Array[String]:
	var out: Array[String] = []
	for player in server.saved_players():
		out.append("%d %d" % [player.number, player.seat])
	return out


func test_asking_before_start_is_harmless() -> void:
	server = HostServer.new()
	server.set_cap(4)
	server.close_joining([1])
	server.open_joining()
	server.close(Message.BYE_ENDED)
	eq(_saved(), [] as Array[String], "saved players")
	eq(server.numbered(), 0, "counter")
	var party: Array[Player] = [_saved_player(1, 1)]
	eq(server.restore(party, 1), false, "nothing to put back into")


func test_a_saved_party_is_put_back_right_after_start() -> void:
	start()
	var party: Array[Player] = [_saved_player(3, 2)]
	eq(server.restore(party, 7), true, "taken")
	eq(_saved(), ["3 2"] as Array[String], "held")
	eq(server.numbered(), 7, "counter")


func test_after_the_first_step_nothing_is_put_back() -> void:
	start()
	server.step(TICK_MS)
	var party: Array[Player] = [_saved_player(3, 2)]
	eq(server.restore(party, 7), false, "too late")
	eq(_saved(), [] as Array[String], "nothing taken")
	eq(server.numbered(), 0, "counter")


func test_a_new_start_takes_a_saved_party_again() -> void:
	start()
	server.step(TICK_MS)
	server.close()
	eq(server.start(LOOPBACK, 0), OK, "started again")
	var party: Array[Player] = [_saved_player(3, 2)]
	eq(server.restore(party, 7), true, "taken")


func test_the_cap_reaches_the_seats() -> void:
	start()
	server.set_cap(1)
	player()
	eq(player().messages, refused("full"), "2nd")


func test_closed_joining_turns_a_new_phone_away_until_it_opens() -> void:
	start()
	player()
	server.close_joining([1])
	eq(player().messages, refused("party_on"), "while closed")
	server.open_joining()
	eq(server.player_of(2), 0, "nobody on seat 2 yet")
	player()
	eq(server.player_of(2), 2, "in")


func test_closing_forgets_the_players_not_listed() -> void:
	start()
	player()
	player()
	server.close_joining([2])
	eq(_saved(), ["2 2"] as Array[String], "the party")
