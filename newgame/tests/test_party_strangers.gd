## A number or a seat the party does not know changes nothing and stops nothing: who asks is checked before, but a signal
## that was missed must not end a race.
extends "res://tests/party_case.gd"

const Acks := preload("res://scripts/party/party_acks.gd")
const HostServer := preload("res://scripts/join/host_server.gd")


## Notes the states instead of sending them.
class Recorder extends HostServer:
	var told: Array[Vector3i] = []

	func send_state(seat: int, seq: int, ack: int) -> bool:
		told.append(Vector3i(seat, seq, ack))
		return true


func test_ready_of_a_number_nobody_has() -> void:
	var party := _party(2)
	party.set_ready(9, true)
	party.set_ready(2, true)
	eq([party.player(1).ready, party.player(2).ready], [false, true], "ready")


func test_an_input_of_a_seat_that_never_came() -> void:
	var server := Recorder.new()
	var acks := Acks.new(server)
	acks.came(1)
	acks.applied(3, 7)
	acks.applied(1, 5)
	acks.step(Acks.GAP_MS)
	# One state, the first on its connection, for input 5 of seat 1.
	eq(server.told, [Vector3i(1, 1, 5)] as Array[Vector3i], "told")
	server.free()
