## The Join page when the phone comes back: it passes the app's notifications on, offers "Try again" after giving up,
## says when the seat is gone, and numbers the link lines with the seat held now.
extends "res://tests/join_player_case.gd"


func _notify(what: int) -> void:
	joiner.propagate_notification(what)


func _give_up() -> void:
	for i in 40:
		joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.FAILED, "gave up")


## A new host on the same port knows no secret.
func _new_host() -> void:
	var port := server.port()
	server.close()
	eq(server.start(LOOPBACK, port), OK, "a new host")
	check(is_state(JoinClient.State.NEEDS_CODE), "asks for the code: state %d" % joiner.client.state())


func test_the_page_passes_background_and_resume_to_the_client() -> void:
	start()
	await open_join(server.port())
	seat_me()
	_notify(Node.NOTIFICATION_APPLICATION_PAUSED)
	server.step(4001)
	for i in 300:
		joiner.picture(1000)
	check(joiner.client.state() != JoinClient.State.FAILED, "not given up: state %d" % joiner.client.state())
	_notify(Node.NOTIFICATION_APPLICATION_RESUMED)
	eq(joiner.client.state(), JoinClient.State.CONNECTING, "at once")
	check(is_state(JoinClient.State.PLAYING), "back")


func test_focus_in_starts_over_while_the_client_waits() -> void:
	start()
	await open_join(server.port())
	seat_me()
	joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.RECONNECTING, "waiting")
	_notify(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	eq(joiner.client.state(), JoinClient.State.CONNECTING, "at once")


func test_after_giving_up_try_again_gets_the_seat_back() -> void:
	start()
	await open_join(server.port())
	check(not joiner.form.again.visible, "not offered before joining")
	seat_me()
	_give_up()
	check(joiner.form.again.is_visible_in_tree(), "offered")
	eq(says(), "Lost the game.", "message")
	eq(joiner.get_viewport().gui_get_focus_owner(), joiner.form.again, "a remote's OK tries again")
	joiner.form.again.pressed.emit()
	check(is_state(JoinClient.State.PLAYING), "back: state %d" % joiner.client.state())
	eq(joiner.client.seat(), 1, "same seat")
	check(not joiner.form.again.visible, "gone again")


func test_a_gone_seat_is_said_and_the_code_joins_again() -> void:
	start()
	await open_join(server.port())
	seat_me()
	_new_host()
	eq(says(), "Your seat is gone. Type the code.", "told")
	type_in(LOOPBACK, server.code())
	check(is_state(JoinClient.State.PLAYING), "joined again")


func test_the_link_lines_carry_the_seat_held_now() -> void:
	start()
	await open_join(server.port())
	seat_me()
	_new_host()
	# Another phone takes seat 1 of the new host first.
	player()
	type_in(LOOPBACK, server.code())
	check(is_state(JoinClient.State.PLAYING), "joined again")
	eq(joiner.client.seat(), 2, "a different seat")
	var line := joiner.stats.finish(100000)
	check(line.begins_with("LINK-FINAL seat=2 "), "line: %s" % line)


func test_try_again_and_the_longest_messages_are_readable_at_three_sizes() -> void:
	start()
	for size: Vector2i in SIZES:
		await open_join(server.port(), size)
		seat_me()
		_give_up()
		joiner.form.message.text = "Your seat is gone. Type the code."
		await settle()
		var r: Dictionary = Readability.check(scene, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		eq(r.seen, 6, "two captions, Join, Try again, message and Back")
		var again := joiner.form.again.get_global_rect()
		check(again.size.y >= 48.0 and again.end.y <= size.y * 0.5, "tall enough, upper half at %s: %s" % [size, again])
		for other: Control in [joiner.form.button, joiner.form.address, joiner.form.code, joiner.form.message]:
			check(not again.intersects(other.get_global_rect()), "clear of %s at %s" % [other.name, size])
		check(Rect2(Vector2.ZERO, size).encloses(again), "on screen at %s: %s" % [size, again])
		scene.get_parent().remove_child(scene)
		scene.queue_free()
