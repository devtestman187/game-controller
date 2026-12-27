## The picking page in a phone's flow: after the name, before the lobby, and again from one's own toy. Every press is a
## real one through the viewport.
extends "res://tests/party_phone_case.gd"

const FlatHead := preload("res://tests/flat_head.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## Colors and hats no seat starts with, so that a pick is always a change.
const PICK_COLOR := 6
const MOST_DROP_PICTURES := 2000


func _tap(node_name: String) -> void:
	var control := _seen(node_name)
	check(control != null, node_name + " shows")
	if control == null:
		return
	var at := control.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _frames()


func _on_look() -> bool:
	return _seen("ChangeName") != null and _seen("TabColor") != null


## Whether the big head is painted in this color wearing this hat, on the animal the player has by the seat's color.
func _toy_is(color: int, hat: String) -> bool:
	var toy := _seen("Toy") as TextureRect
	if toy == null or toy.texture == null:
		return false
	var times := toy.texture.get_width() / FlatHead.HeadPicture.SIDE
	var own := hosting.party.players[0].look.animal
	var want := FlatHead.HeadPicture.paint(PlayerColors.of(color), FlatHead.Look.new(own, "smile", hat), false, times)
	return toy.texture.get_image().get_data() == want.get_image().get_data()


func _pick_color(color: int) -> void:
	await _tap("TabColor")
	await _tap("Color%d" % color)


## The phone under test is seated in the lobby and has not pressed "Done".
func _on_the_page() -> void:
	await _in_lobby(SCREENS[1], 5, true, false)


func _drop_line() -> void:
	var seat := _phone().player.client.seat()
	server._links[server.connection_of(seat)].socket.close(-1)
	var client := _phone().player.client
	for i in MOST_DROP_PICTURES:
		if client.state() != JoinClient.State.PLAYING:
			break
		_phone().player.picture(5)
		OS.delay_msec(1)
	await _frames()


func test_a_new_name_leads_to_the_picking_page_and_done_to_the_lobby() -> void:
	open_room(0)
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = SCREENS[1][1]
	await mount(shell, SCREENS[1][0])
	await _frames()
	await _tap("Join")
	check(joining(shell).namer != null, "the name page first")
	await _tap("Done")
	var player := _phone().player
	player.set_process(false)
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	player.found_view.code.text = server.code()
	await _tap_join()
	check(_on_look(), "the picking page after the name")
	await _tap("Done")
	check(not _on_look(), "the page is gone")
	eq(_words("YoureIn"), "You're in!", "the lobby")


func _tap_join() -> void:
	var at := _phone().player.found_view.join_button.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	check(until(func() -> bool: return _phone().player.client.party() != null), "the party is told")
	await _heard()


func test_ones_own_toy_in_the_lobby_is_framed_and_opens_the_page_again() -> void:
	await _in_lobby()
	var mine := _seen("MyHead") as Button
	check(mine != null, "the own toy is a button")
	if mine == null:
		return
	var box := mine.get_theme_stylebox("normal") as StyleBoxFlat
	check(box != null and box.border_width_left > 0, "framed, so that it looks tappable")
	await _tap("MyHead")
	check(_on_look(), "the page again")
	await _tap("Done")
	check(not _on_look(), "and away")


## The leader's lobby holds the most: the own toy, the name, "Ready" and "Start".
func test_nothing_of_the_lobby_shows_under_the_picking_page() -> void:
	await _on_the_page()
	check(_on_look(), "the picking page")
	for node_name: String in ["YoureIn", "MyHead", "MyName", "ImReady", "Start"]:
		check(_seen(node_name) == null, node_name + " is hidden under the page")
	await _tap("Done")
	for node_name: String in ["YoureIn", "MyHead", "MyName", "ImReady", "Start"]:
		check(_seen(node_name) != null, node_name + " shows after Done")


func test_back_on_the_picking_page_counts_as_done() -> void:
	await _on_the_page()
	check(shell.go_back(), "Back is used")
	await _frames()
	check(not _on_look(), "Back leaves the page")
	_check_ready_on("after Back")


func _check_ready_on(what: String) -> void:
	var ready := _seen("ImReady") as Button
	check(ready != null and not ready.disabled, "Ready is on " + what)


func test_a_pick_shows_at_once_and_goes_to_the_host() -> void:
	await _on_the_page()
	await _pick_color(PICK_COLOR)
	await _tap("TabHat")
	await _tap("Hat2")
	var hat := CarParts.PICKABLE_HATS[2]
	check(_toy_is(PICK_COLOR, hat), "the toy shows the pick before the host answers")
	await _heard()
	eq(hosting.party.players[0].look.color, PICK_COLOR, "the host has the color")
	eq(hosting.party.players[0].look.hat, hat, "and the hat")
	eq(SavedJson.read(JoinParty.default_look_path, 1).get("hat"), hat, "and it is remembered")


func test_the_page_follows_the_looks_that_arrive() -> void:
	await _on_the_page()
	check(hosting.party.wish(1, PlayerLook.new(PICK_COLOR, CarParts.PICKABLE_HATS[3])), "the host changes the look")
	await _heard()
	check(_toy_is(PICK_COLOR, CarParts.PICKABLE_HATS[3]), "the page follows")


func test_change_name_comes_back_to_the_picking_page() -> void:
	await _on_the_page()
	await _tap("ChangeName")
	check(joining(shell).namer != null, "the name page")
	(_seen("NameField") as LineEdit).text = "Star"
	await _tap("Done")
	await _heard()
	check(joining(shell).namer == null and _on_look(), "the picking page again")
	eq(hosting.party.players[0].name, "Star", "the host has the name")
	await _tap("ChangeName")
	# "Star" is from the list, so one step back leaves the page.
	shell.go_back()
	await _frames()
	check(joining(shell).namer == null and _on_look(), "Back from the name page too")


func test_start_closes_the_page_and_a_return_to_the_lobby_does_not_force_it() -> void:
	await _on_the_page()
	check(_on_look(), "open before the start")
	await _pick_color(PICK_COLOR)
	await _heard()
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	eq(hosting.party.phase, Party.Phase.CARD, "started")
	eq(hosting.party.players[0].look.color, PICK_COLOR, "they play with the look they have")
	check(not _on_look(), "the page is closed")
	hosting.ask(Asks.What.END, hosting.party.turn)
	await _heard()
	hosting.ask(Asks.What.FRESH, hosting.party.turn)
	await _heard()
	eq(hosting.party.phase, Party.Phase.LOBBY, "the lobby again")
	check(not _on_look(), "not forced open")
	eq(_words("YoureIn"), "You're in!", "the lobby shows")
	_check_ready_on("in the next lobby")


func test_a_lost_link_closes_the_page_and_the_return_does_not_force_it() -> void:
	await _on_the_page()
	check(_on_look(), "open before the loss")
	await _drop_line()
	check(not _on_look(), "closed with the link")
	check(until(func() -> bool: return _phone().player.client.state() == JoinClient.State.PLAYING), "back")
	await _heard()
	check(not _on_look(), "the lobby, not the page")
	_check_ready_on("after the loss")
