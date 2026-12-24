## What a player reads when the host says bye: the lost game's words and the way to try again.
extends "res://tests/join_player_case.gd"


func _read_after_bye(reason: String) -> void:
	start()
	await open_join(server.port())
	seat_me()
	server.close(reason)
	check(is_state(JoinClient.State.FAILED), "ended: state %d" % joiner.client.state())
	eq(joiner.client.problem(), reason, "why")
	eq(says(), "Lost the game.", "message")
	check(joiner.form.again.is_visible_in_tree(), "try again is offered")


func test_an_ended_party_reads_as_a_lost_game() -> void:
	await _read_after_bye("ended")


func test_a_closing_host_reads_as_a_lost_game() -> void:
	await _read_after_bye("closing")
