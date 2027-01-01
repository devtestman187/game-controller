## What the Join page says to a player whose device must wait.
extends "res://tests/join_player_case.gd"

const PlayerWords := preload("res://scripts/join/player_words.gd")


func test_a_wait_is_said_and_the_code_is_asked_again() -> void:
	start()
	await open_join(server.port())
	for i in 3:
		type_in(LOOPBACK, wrong_code())
		check(is_state(JoinClient.State.NEEDS_CODE), "asked again %d" % (i + 1))
	type_in(LOOPBACK, server.code())
	check(until(func() -> bool: return joiner.client.problem() == "wait"),
		"problem: got '%s', want 'wait'" % joiner.client.problem())
	eq(joiner.client.state(), JoinClient.State.NEEDS_CODE, "state")
	eq(says(), "Too many tries. Wait a little.", "message")


func test_the_wait_message_is_readable_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		await open_join(1, size)
		joiner.form.message.text = PlayerWords.wait_words()
		await settle()
		eq(PlayerWords.wait_words(), "Too many tries. Wait a little.", "words")
		var r: Dictionary = Readability.check(scene, Vector2(size))
		eq(r.faults, [] as Array[String], "readable at %s" % size)
		unmount()
