## The Join page while playing: one input each picture, the numbers on screen, the link lines, coming back, leaving,
## and the Host page and the Join page together on loopback.
extends "res://tests/join_player_case.gd"


## Keeps every line the engine is asked to print.
class Printed extends Logger:
	var lines: PackedStringArray = []

	func _log_message(message: String, _error: bool) -> void:
		lines.append(message.strip_edges())

	func starting(prefix: String) -> PackedStringArray:
		var out: PackedStringArray = []
		for line in lines:
			if line.begins_with(prefix + " "):
				out.append(line)
		return out


func _inputs_at_host() -> int:
	return events.filter(func(e: String) -> bool: return e.begins_with("input ")).size()


## Lets what is on the way arrive without making pictures on either side.
func _drain() -> void:
	for i in 30:
		server.step(0)
		OS.delay_msec(1)


func test_each_picture_sends_one_input() -> void:
	start()
	await open_join(server.port())
	seat_me()
	_drain()
	var before := [joiner.stats.run.sent if joiner.stats != null else 0, _inputs_at_host()]
	for i in 10:
		joiner.picture(PICTURE_MS)
	_drain()
	check(joiner.stats != null, "counting")
	eq((joiner.stats.run.sent if joiner.stats != null else 0) - int(before[0]), 10, "inputs counted")
	eq(_inputs_at_host() - int(before[1]), 10, "inputs at the host")


func test_shows_the_seat_and_counts_the_states() -> void:
	start()
	await open_join(server.port())
	seat_me()
	eq(shown("Seat"), "Player 1", "seat")
	eq(shown("Status"), "Playing", "status")
	var before := joiner.states_received
	for i in 5:
		server.send_state(1, 100 + i, 0)
	_drain()
	joiner.picture(0)
	eq(joiner.states_received - before, 5, "five more states")
	eq(shown("Received"), "Received %d" % (before + 5), "on screen")


## Worked by hand: three round trips of 10, 20 and 60 ms average 30; nearest rank p95 of three is the third, 60.
func test_shows_sent_lost_and_round_trips() -> void:
	start()
	await open_join(server.port())
	seat_me()
	var stats := joiner.stats
	check(stats != null, "counting")
	if stats == null:
		return
	stats.run.sent = 7
	stats.run.lost = 2
	stats.run.received = 0
	stats.run.max_ms = 0
	for ms: int in [10, 20, 60]:
		stats.run.add_round_trip(ms)
	joiner.picture(PICTURE_MS)
	# The picture sends one more input.
	eq(shown("Sent"), "Sent 8", "sent")
	eq(shown("Lost"), "Lost 2", "lost")
	eq(shown("Average"), "Average 30 ms", "average")
	eq(shown("P95"), "p95 60 ms", "p95")
	eq(shown("Slowest"), "Slowest 60 ms", "slowest")


## The race covers this page: its numbers are written again only once it shows.
func test_numbers_nobody_sees_are_not_written() -> void:
	start()
	await open_join(server.port())
	seat_me()
	joiner.picture(PICTURE_MS)
	var before := shown("Sent")
	joiner.play.visible = false
	for i in 3:
		joiner.picture(PICTURE_MS)
	eq(shown("Sent"), before, "hidden")
	joiner.play.visible = true
	joiner.picture(PICTURE_MS)
	eq(shown("Sent"), "Sent %d" % joiner.stats.run.sent, "shown again")


func test_host_and_join_pages_together_lose_nothing() -> void:
	await open_host()
	await open_join(server.port())
	seat_me()
	eq(taken(), [1] as Array[int], "seat 1 on the Host page")
	for i in 60:
		tick(PICTURE_MS)
	var stats := joiner.stats
	check(stats != null, "counting")
	if stats == null:
		return
	check(stats.run.sent >= 60, "60 inputs sent: %d" % stats.run.sent)
	check(stats.run.received >= 50, "inputs answered: %d" % stats.run.received)
	check(joiner.states_received >= 50, "states: %d" % joiner.states_received)
	eq(stats.run.lost, 0, "lost")
	eq(shown("Lost"), "Lost 0", "lost on screen")


func test_back_closes_the_socket_and_the_host_sees_the_player_leave() -> void:
	start()
	await open_join(server.port())
	seat_me()
	var asked := [0]
	scene.back_requested.connect(func() -> void: asked[0] += 1)
	check(scene.back_button.has_focus(), "Back has focus while playing")
	scene.back_button.pressed.emit()
	eq(asked[0], 1, "back asked")
	scene.get_parent().remove_child(scene)
	eq(joiner.client.state(), JoinClient.State.IDLE, "client closed")
	joiner = null
	check(until(func() -> bool: return events.has("gone 1")), "host saw the player leave")
	scene.free()


func test_a_dropped_line_shows_reconnecting_and_comes_back() -> void:
	start()
	await open_join(server.port())
	seat_me()
	for i in 3:
		joiner.picture(PICTURE_MS)
	var flying := joiner.stats.flying() if joiner.stats != null else 0
	check(flying >= 3, "inputs in flight: %d" % flying)
	# Past the 4000 ms of silence, with the host not stepped.
	joiner.picture(4001)
	eq(joiner.client.state(), JoinClient.State.RECONNECTING, "reconnecting")
	eq(shown("Status"), "Reconnecting...", "status")
	eq(shown("Seat"), "Player 1", "seat still shown")
	check(joiner.play.is_visible_in_tree(), "still the play page")
	check(joiner.stats != null and joiner.stats.flying() == 0, "nothing left in flight")
	check(joiner.stats != null and joiner.stats.run.lost >= flying, "what was in flight is lost")
	check(until(func() -> bool: return joiner.client.state() == JoinClient.State.PLAYING), "back")
	eq(shown("Status"), "Playing", "status again")


func test_frames_drive_the_page_and_keep_fractions() -> void:
	var fresh := PlayerPage.new()
	var total := 0
	# 60 frames of 1/64 s are 937.5 ms.
	for i in 60:
		total += fresh.take_ms(0.015625)
	eq(total, 937, "ms in 60 frames")
	for node: Node in [fresh.client, fresh.form, fresh.found_view, fresh.play, fresh]:
		node.free()
	start()
	await open_join(server.port())
	joiner.set_process(true)
	type_in(LOOPBACK, server.code())
	for i in 200:
		await tree.process_frame
		server.step(1)
		if joiner.client.state() == JoinClient.State.PLAYING and _inputs_at_host() > 0:
			break
		OS.delay_msec(1)
	check(_inputs_at_host() > 0, "joined and sent from frames alone")


## The lines hold numbers only: the exact shape, and none of the code, the secret or the address.
func test_link_lines_hold_no_code_secret_or_address_and_end_once() -> void:
	# A page an earlier test left behind prints its final line when it is freed.
	await settle()
	var printed := Printed.new()
	OS.add_logger(printed)
	start()
	await open_join(server.port())
	seat_me()
	var secret: String = joiner.client.get("_secret")
	var code := server.code()
	for i in 11:
		tick(1000)
	scene.get_parent().remove_child(scene)
	joiner = null
	scene.free()
	OS.remove_logger(printed)
	var shape := RegEx.create_from_string("^LINK(-FINAL)? seat=1 seconds=[0-9.]+ sent=\\d+ received=\\d+ "
		+ "lost=\\d+ flying=\\d+ avg_ms=[0-9.]+ p95_ms=\\d+ max_ms=\\d+$")
	var lines := printed.starting("LINK")
	eq(lines.size(), 1, "one window line in 11 s")
	var finals := printed.starting("LINK-FINAL")
	eq(finals.size(), 1, "one final line")
	for line in lines + finals:
		check(shape.search(line) != null, "shape of: %s" % line)
	check(finals.size() == 1 and finals[0].contains(" flying=0 "), "cut before the final line")
	eq(secret.length(), 32, "a secret was given")
	var all := "\n".join(printed.lines)
	check(not all.contains(secret), "secret not printed")
	check(not all.contains(code), "code not printed")
	check(not all.contains(LOOPBACK), "address not printed")
