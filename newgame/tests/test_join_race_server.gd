## What the party race asks of the host's sockets: a race message to one seat, and which player a seat has.
extends "res://tests/join_net_case.gd"


func _race_message() -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = Message.PHASE_RACE
	message.place = 2
	message.of = 3
	message.lap = 1
	message.laps = 3
	message.bolts = 4
	message.color = 1
	return message


func test_a_race_message_goes_to_the_seat_asked_for() -> void:
	start()
	var first := player()
	var second := player()
	check(server.send_race(2, _race_message()), "sent")
	check(got(second, 2), "arrived")
	eq(second.messages.slice(1), [
		'{"v":4,"t":"race","phase":"race","place":2,"of":3,"lap":1,"laps":3,"bolts":4,"color":1}'
	] as Array[String], "seat 2")
	eq(first.messages.size(), 1, "seat 1 got only its welcome")
	check(not server.send_race(3, _race_message()), "an empty seat takes nothing")


func test_a_seat_tells_which_player_it_has() -> void:
	start()
	player()
	player()
	eq([server.player_of(1), server.player_of(2), server.player_of(3)], [1, 2, 0], "players by seat")
