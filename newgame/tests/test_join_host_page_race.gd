## The hidden Host page behind the big screen's race: nothing on it is set while it cannot be seen, all of it is right
## when it shows again, and a picture in which nothing changed sets nothing.
extends "res://tests/join_page_case.gd"

const NOTE := ". Below: skipped/dropped"

## What was drawn anew or had a theme override set since _watch().
var touched: Array[String] = []


func _label(node_name: String) -> Label:
	return host.view.find_child(node_name, true, false) as Label


func _watch() -> void:
	touched.clear()
	for node: Node in host.view.find_children("*", "Control", true, false):
		var control := node as Control
		var path := str(host.view.get_path_to(control))
		control.draw.connect(func() -> void: touched.append("draw " + path))
		control.theme_changed.connect(func() -> void: touched.append("theme " + path))


## One phone in and the big screen's race open.
func _open_race() -> Client:
	await open_host()
	var first := player()
	tick(TICK_MS)
	host.rally.start()
	check(host.rally.racing(), "racing")
	await settle()
	return first


# The page is seen: phones in and link numbers shown, so the count carries its note.
func test_a_picture_in_which_nothing_changed_sets_nothing() -> void:
	await open_host()
	player()
	player()
	server.state_skipped.emit(1)
	tick(TICK_MS)
	await settle()
	eq(text_of("Count"), "2 of 8 players" + NOTE, "count with its note")
	_watch()
	for i in 3:
		tick(TICK_MS)
		await settle()
	eq(touched, [] as Array[String], "set with nothing changed")
	# The same watch sees a change, so an empty list above means something.
	player()
	tick(TICK_MS)
	await settle()
	check(touched.has("draw Count"), "a third phone redraws the count: %s" % [touched])
	eq(text_of("Count"), "3 of 8 players" + NOTE, "the note stays")


func test_nothing_on_the_hidden_page_is_set_while_racing() -> void:
	await _open_race()
	var code := text_of("Code")
	_watch()
	player()
	server.state_skipped.emit(1)
	tick(TICK_MS)
	await settle()
	eq(touched, [] as Array[String], "theme set while racing")
	eq(text_of("Count"), "1 of 8 players", "count as it was")
	eq(taken(), [1] as Array[int], "seats as they were")
	check(not _label("Link1").visible, "no link numbers yet")
	eq(text_of("Code"), code, "code as it was")


func test_a_phone_that_joined_during_the_race_shows_at_once_after_it() -> void:
	await _open_race()
	player()
	tick(TICK_MS)
	host.rally.go_back()
	eq(taken(), [1, 2] as Array[int], "seats")
	eq(text_of("Count"), "2 of 8 players", "count")


func test_a_phone_that_left_during_the_race_shows_at_once_after_it() -> void:
	var first := await _open_race()
	first.socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	tick(TICK_MS)
	host.rally.go_back()
	eq(taken(), [] as Array[int], "seats")
	eq(text_of("Count"), "0 of 8 players", "count")


func test_a_code_changed_during_the_race_shows_at_once_after_it() -> void:
	await _open_race()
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
	host.rally.go_back()
	eq(text_of("Code"), server.code(), "page shows it")


# Two states skipped and one packet dropped during the race.
func test_link_numbers_grown_during_the_race_show_at_once_after_it() -> void:
	await _open_race()
	server.state_skipped.emit(1)
	server.state_skipped.emit(1)
	server.packet_dropped.emit(1)
	tick(TICK_MS)
	host.rally.go_back()
	check(_label("Link1").is_visible_in_tree(), "seen")
	eq(text_of("Link1"), "2/1", "skipped/dropped")
	eq(text_of("Count"), "1 of 8 players" + NOTE, "count with its note")
