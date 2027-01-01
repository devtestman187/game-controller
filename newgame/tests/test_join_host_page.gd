## The Host page on loopback: what it shows, one state each picture to each seat, and its sockets' end.
extends "res://tests/join_page_case.gd"


## Keeps every line the engine is asked to print.
class Printed extends Logger:
	var lines: PackedStringArray = []

	func _log_message(message: String, _error: bool) -> void:
		lines.append(message)


func test_shows_the_code_large_and_the_address_to_type() -> void:
	await open_host()
	eq(text_of("Code"), server.code(), "code")
	eq(text_of("Code").length(), 4, "4 digits")
	eq(text_of("Address"), "Address: " + MADE_UP, "address")
	var size := (host.view.find_child("Code", true, false) as Label).get_theme_font_size("font_size")
	# A fifth of the 800 px height.
	eq(size, 160, "code font px")


func test_says_when_there_is_no_private_address() -> void:
	await open_host(Vector2i(1280, 800), ["203.0.113.9"])
	eq(text_of("Address"), "No Wi-Fi address", "address line")


## The code and the join number have to hold on every device a child may pick up.
const NUMBER_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800),
	Vector2i(1920, 1080)]


func _label(node_name: String) -> Label:
	return host.view.find_child(node_name, true, false) as Label


func test_shows_the_join_number_beside_the_code_and_as_large() -> void:
	# The 192.168 address is the one picked, so its last part is the number, not the 172.16 one's 9.
	await open_host(Vector2i(1280, 800), ["172.16.0.9", "192.168.1.37"])
	eq(text_of("JoinNumber"), "37", "join number")
	eq(text_of("NumberCaption"), "Number", "its caption")
	eq(text_of("Caption"), "Code", "the code's caption")
	eq(text_of("Address"), "Address: 192.168.1.37", "full address stays")
	# A fifth of the 800 px height, as the code.
	eq(_label("JoinNumber").get_theme_font_size("font_size"), 160, "number font px")


func test_shows_no_number_without_a_private_address() -> void:
	await open_host(Vector2i(1280, 800), ["203.0.113.9"])
	check(not _label("JoinNumber").is_visible_in_tree(), "no number")
	check(not _label("NumberCaption").is_visible_in_tree(), "no number caption")
	# Alone, the code keeps the middle of the 1280 px width.
	eq(_label("Code").get_global_rect().get_center().x, 640.0, "code centered")


func test_number_and_code_are_side_by_side_and_readable_at_four_sizes() -> void:
	for size: Vector2i in NUMBER_SIZES:
		await open_host(size, ["192.168.200.254"])
		var code := _label("Code").get_global_rect()
		var number := _label("JoinNumber").get_global_rect()
		check(code.end.x <= number.position.x, "code left of number at %s" % size)
		eq(number.position.y, code.position.y, "same row at %s" % size)
		_read(size, "a join number")
		_apart(size)


func test_shows_which_seats_are_taken() -> void:
	await open_host()
	eq(taken(), [] as Array[int], "none at first")
	eq(text_of("Count"), "0 of 8 players", "count")
	var first := player()
	player()
	eq(taken(), [1, 2] as Array[int], "two taken")
	eq(text_of("Count"), "2 of 8 players", "count")
	first.socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "first gone")
	tick(TICK_MS)
	eq(taken(), [2] as Array[int], "seat 1 free again")
	eq(text_of("Count"), "1 of 8 players", "count")


func test_shows_the_new_code_after_five_wrong_ones() -> void:
	await open_host()
	var old := server.code()
	var wrong := "0000" if old != "0000" else "0001"
	for i in 5:
		var client := connect_client()
		client.socket.send_text(Codec.encode(Message.join_with_code(wrong)))
		check(shut(client), "turned away")
		# All from loopback, one device: after 3 wrong codes it waits 5 s before the host looks at another.
		if i == 2:
			server.step(5000)
	check(server.code() != old, "host made a new code")
	eq(text_of("Code"), server.code(), "page shows it")


func test_each_picture_sends_one_state_to_each_seat() -> void:
	await open_host()
	var one := player()
	var two := player()
	check(until(func() -> bool: return states(one).size() >= 2 and states(two).size() >= 1), "states come")
	# Let what is on the way arrive, then count over exactly 10 pictures.
	_drain()
	var before := [states(one).size(), states(two).size()]
	for i in 10:
		tick(PICTURE_MS)
	_drain()
	eq(states(one).size() - int(before[0]), 10, "seat 1 states")
	eq(states(two).size() - int(before[1]), 10, "seat 2 states")
	var seqs := states(one).map(func(m: Message) -> int: return m.seq)
	eq(seqs, range(1, seqs.size() + 1), "seq counts from 1")


## Reads what is on the way without making pictures.
func _drain() -> void:
	for i in 50:
		for client in clients:
			client.poll()
		OS.delay_msec(1)


func test_ack_is_the_last_applied_input_and_starts_again_on_rejoin() -> void:
	await open_host()
	var client := player()
	var secret := Codec.decode(client.messages[0].to_utf8_buffer()).message.secret
	check(until(func() -> bool: return not states(client).is_empty()), "a state")
	eq(states(client)[0].ack, 0, "nothing applied yet")
	client.socket.send_text(Codec.encode(Message.input(7, 0.0, 0.0, 0)))
	check(until(func() -> bool: return states(client).back().ack == 7), "ack 7")
	client.socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	var again := connect_client()
	again.socket.send_text(Codec.encode(Message.join_with_secret(secret)))
	check(until(func() -> bool: return not states(again).is_empty()), "states after coming back")
	eq(states(again)[0].ack, 0, "ack starts again")
	eq(states(again)[0].seq, 1, "seq starts again")


func test_a_frame_steps_the_server() -> void:
	await open_host()
	host.set_process(true)
	var client := Client.new()
	clients.append(client)
	client.socket.connect_to_url("ws://%s:%d" % [LOOPBACK, server.port()])
	for i in 200:
		await tree.process_frame
		client.poll()
		if client.state() == WebSocketPeer.STATE_OPEN and client.messages.is_empty():
			client.socket.send_text(join_text())
		if not states(client).is_empty():
			break
		OS.delay_msec(1)
	check(not states(client).is_empty(), "joined and got a state from frames alone")


func test_frame_time_keeps_its_fractions() -> void:
	# A page outside the tree, so no real frame has left a remainder behind.
	var fresh := HostPage.new()
	var total := 0
	# 60 frames of 1/64 s are 937.5 ms; whole ms handed on must be 937, not 60 times 15.
	for i in 60:
		total += fresh.take_ms(0.015625)
	eq(total, 937, "ms in 60 frames")
	fresh.server.free()
	fresh.view.free()
	fresh.free()


func test_a_taken_port_is_shown() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "port held")
	await open_host(Vector2i(1280, 800), [MADE_UP], holder.get_local_port())
	eq(text_of("Problem"), "Can't host now.\nClose the other game.", "message")
	check((host.view.find_child("Problem", true, false) as Label).is_visible_in_tree(), "shown")
	check(not (host.view.find_child("Code", true, false) as Label).is_visible_in_tree(), "no code")
	tick(TICK_MS)
	holder.stop()


func test_leaving_the_tree_frees_the_port_and_drops_players() -> void:
	await open_host()
	var client := player()
	var port := server.port()
	page.get_parent().remove_child(page)
	for i in 100:
		client.poll()
		OS.delay_msec(1)
	eq(client.state(), WebSocketPeer.STATE_CLOSED, "player dropped")
	check(port_is_free(port), "port free")
	page.free()


func test_prints_no_code_and_no_secret() -> void:
	var printed := Printed.new()
	OS.add_logger(printed)
	await open_host()
	var client := player()
	var welcome := Codec.decode(client.messages[0].to_utf8_buffer()).message
	var code := server.code()
	client.socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	# Leaving prints the last lines of the trial's two logs, so that they are looked through as well.
	page.get_parent().remove_child(page)
	page.free()
	OS.remove_logger(printed)
	var all := "".join(printed.lines)
	for start_of: String in ["FIND-HOST ms=", "LINK-FINAL side=host seat=1 "]:
		check(all.contains(start_of), "the host page prints its line %s" % start_of)
	eq(welcome.secret.length(), 32, "a secret was given")
	check(not all.contains(welcome.secret), "secret not printed")
	check(not all.contains(code), "code not printed")


func test_readable_with_no_players_and_with_eight_and_rally_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		await open_host(size, ["192.168.200.200"])
		_read(size, "0 players")
		for i in 8:
			player()
		eq(taken().size(), 8, "all taken at %s" % size)
		# With phones in, "Rally" is one more text.
		_read(size, "8 players", 18)
		var rally := page.find_child("Rally", true, false) as Button
		check(rally != null and rally.is_visible_in_tree(), "the Rally button shows at %s" % size)
		eq(rally.text if rally != null else "", "Rally", "its word")


func test_no_text_box_covers_another_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		await open_host(size)
		_apart(size)


func _apart(size: Vector2i) -> void:
	var texts: Array[Control] = []
	for node in page.find_children("*", "Control", true, false):
		var c := node as Control
		if (c is Label or c is Button) and c.is_visible_in_tree():
			texts.append(c)
	for i in texts.size():
		for j in range(i + 1, texts.size()):
			check(not texts[i].get_global_rect().intersects(texts[j].get_global_rect()),
				"%s covers %s at %s" % [texts[i].name, texts[j].name, size])


## Title, code word, code, number word, number, address, 8 seats, count, "Laps" and Back: 17 texts, and 18 with a phone
## in, when "Rally" shows too.
func _read(size: Vector2i, what: String, texts := 17) -> void:
	var r: Dictionary = Readability.check(page, Vector2(size))
	eq(r.faults, [] as Array[String], "faults with %s at %s" % [what, size])
	eq(r.seen, texts, "texts seen")


func test_busy_message_is_readable_at_three_sizes() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "port held")
	for size: Vector2i in SIZES:
		await open_host(size, [MADE_UP], holder.get_local_port())
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		eq(r.seen, 3, "title, message and Back")
	holder.stop()


func test_everything_stays_inside_the_safe_area() -> void:
	await open_page(Vector2i(844, 390))
	var safe := Rect2(50, 10, 744, 350)
	page.safe = safe
	page.host_button.pressed.emit()
	await settle()
	var seen := 0
	for node in page.find_children("*", "Control", true, false):
		var c := node as Control
		if (c is Label or c is Button) and c.is_visible_in_tree():
			seen += 1
			check(safe.grow(0.5).encloses(c.get_global_rect()), "%s inside: %s" % [c.name, c.get_global_rect()])
	eq(seen, 17, "texts on the Host page")
