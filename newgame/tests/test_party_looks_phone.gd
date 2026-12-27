## The phone's pages show the look the player picked, as the host's last looks say it, not the seat's head; a new
## looks changes it at once, and the lost page keeps the last one.
extends "res://tests/party_phone_case.gd"

const Head := preload("res://tests/flat_head.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## Color 7 and color 6 of the eight, and color 0, which is seat 1's with its ears.
const GREEN := "#2a8448"
const RED := "#f20000"
const SEAT_BLUE := "#3494f3"


## The host's looks reach this phone over the real receive path, with no party message beside them.
func _says(color: int, hat: String) -> void:
	var packet := Codec.encode(Message.looks(PlayerLook.read(color, hat, null, null), "--------")).to_utf8_buffer()
	# `_receive` is the one way in that carries a looks alone.
	_phone().player.client._receive(packet)


## A phone no looks has reached: the real host says them with the welcome, so the kept one is taken away.
func _forget_looks() -> void:
	_phone().player.client._party.looks = null


func _head(color: String, hat: String) -> PackedByteArray:
	var number: int = {GREEN: 7, RED: 6, SEAT_BLUE: 0}[color]
	return Head.of(Color(color), number, hat).get_image().get_data()


func _shows(node_name: String) -> PackedByteArray:
	var node := _seen(node_name)
	if node == null:
		return PackedByteArray()
	var texture := (node as TextureRect).texture
	return PackedByteArray() if texture == null else texture.get_image().get_data()


func _finish(places: Array[int]) -> void:
	var result := Result.new()
	result.places = places
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


func _check_picked(node_name: String, what: String) -> void:
	_says(7, "antenna")
	check(_shows(node_name) == _head(GREEN, "antenna"), what + ": the green head with the antenna, at once")
	_says(6, "ears")
	check(_shows(node_name) == _head(RED, "ears"), what + ": a new looks changes it at once")


func test_the_lobby_shows_the_picked_head() -> void:
	await _in_lobby()
	_check_picked("Head", "lobby")


func test_a_wish_the_real_host_takes_shows_in_the_lobby() -> void:
	await _in_lobby()
	eq(_phone().player.client.wish_look(7, "antenna"), OK, "wished")
	await _heard()
	check(_shows("Head") == _head(GREEN, "antenna"), "the green head with the antenna")


func test_before_any_looks_the_lobby_shows_the_seats_head() -> void:
	await _in_lobby()
	_says(7, "antenna")
	_forget_looks()
	_phone().pages.refresh()
	check(_shows("Head") == _head(SEAT_BLUE, "ears"), "the seat's head")


func test_the_pause_page_shows_the_pausers_own_picked_head() -> void:
	await _to_game()
	var button := _seen("PausePhone") as Button
	button.pressed.emit()
	await _heard()
	check(_shows("Face") == _head(SEAT_BLUE, "ears"), "the host's looks say the seat's so far")
	_check_picked("Face", "pause")


func test_the_results_the_board_and_the_end_show_the_picked_head() -> void:
	await _to_game(SCREENS[0], 1)
	await _finish([1, 2] as Array[int])
	_check_picked("Head", "results")
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	await _watch_moment()
	await _heard()
	eq(hosting.party.phase, Party.Phase.END, "end")
	_says(7, "antenna")
	_check_over_the_lot(GREEN, ["antenna", "dino"], "end")


## Over the lot there is no flat head: the toy wears the look, and the card is edged in its color.
func _check_over_the_lot(color: String, worn: Array[String], what: String) -> void:
	check(_seen("Head") == null, what + ": no flat head")
	var look := _phone().pages.lot.shown_lot().look
	eq([PlayerColors.of(look.color), look.hat, look.animal], [Color(color), worn[0], worn[1]],
		what + ": the toy's look")
	var card := _seen("MyCard") as Panel
	check(card != null, what + ": a card")
	if card != null:
		var edge := card.get_theme_stylebox("panel") as StyleBoxFlat
		eq(edge.border_color, Color(color), what + ": the card's edge")


func test_the_board_shows_the_picked_look_at_once() -> void:
	await _to_game()
	await _finish([1, 2] as Array[int])
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	await _watch_moment()
	await _heard()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")
	_says(7, "antenna")
	_check_over_the_lot(GREEN, ["antenna", "dino"], "board")
	_says(6, "ears")
	# The old "ears" is a bear with no hat.
	_check_over_the_lot(RED, ["none", "bear"], "board, a new looks")


## A page that was hidden when the looks came shows them when it comes up.
func test_a_looks_said_in_the_game_shows_on_the_results() -> void:
	await _to_game()
	_says(7, "antenna")
	await _finish([1, 2] as Array[int])
	check(_shows("Head") == _head(GREEN, "antenna"), "the green head with the antenna")


func test_the_lost_page_keeps_the_last_known_look() -> void:
	await _in_lobby()
	_says(6, "ears")
	_says(7, "antenna")
	var client := _phone().player.client
	server._links[server.connection_of(client.seat())].socket.close(-1)
	for i in MOST_PICTURES:
		if client.state() != JoinClient.State.PLAYING:
			break
		_phone().player.picture(5)
		OS.delay_msec(1)
	await _frames()
	check(_seen("LostFinding") != null, "the line is lost")
	check(_shows("LostFace") == _head(GREEN, "antenna"), "the green head with the antenna")


func _toy() -> PackedByteArray:
	return (shell.find_child("Toy", true, false) as TextureRect).texture.get_image().get_data()


## The leader starts while this phone is picking: the big screen keeps the old look, so the phone is told it again.
func test_a_pick_that_arrives_after_the_lobby_is_answered_with_the_true_look() -> void:
	await _in_lobby(SCREENS[0], 5, true, false)
	var before := _toy()
	var tab := _seen("TabColor").get_global_rect().get_center()
	_mouse(tab, true)
	_mouse(tab, false)
	await _frames()
	check(hosting.ask(Asks.What.START, hosting.party.turn), "started")
	var at := _seen("Color7").get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	check(_toy() != before, "the pick shows at once")
	await _heard()
	check(_toy() == before, "the picking page has the big screen's look again")
