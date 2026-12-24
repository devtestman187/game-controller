## The Join page and a client that waits out a party: the host answered, so the typed number is settled.
extends "res://tests/join_player_case.gd"


func test_a_waiting_client_settles_the_typed_number() -> void:
	start()
	await open_join(server.port())
	joiner._typed_join.targets = PackedStringArray(["10.0.0.5", "192.168.1.5"])
	joiner.client.state_changed.emit(JoinClient.State.WAITING)
	eq(joiner._typed_join.targets.size(), 0, "no other network to try")
