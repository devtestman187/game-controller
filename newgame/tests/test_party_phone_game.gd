## The phone's pages on the card and in the game, against a real party host over loopback: the small get-ready card,
## today's race controls with a small "Pause" that doesn't steer, and a held finger let go when the page changes.
extends "res://tests/party_phone_case.gd"


func test_the_card_is_the_big_screens_card_without_its_button() -> void:
	await _to_card()
	eq(_words("Game"), "Game 1 of 5", "which game")
	eq(_words("Kind"), "Rally", "the game")
	eq(_words("GetReady"), "Get ready!", "ready")
	check(_seen("Cars") != null and _seen("Controls") != null, "both pictures")
	check(_seen("PauseCard") == null, "no button on the card")
	check(_seen("ImReady") == null and not _phone().player.play.is_visible_in_tree(), "lobby and play view away")


func test_the_game_is_todays_race_controls_with_a_small_pause() -> void:
	await _to_game()
	check(_phone().player.race.is_visible_in_tree(), "the race controls")
	check(not _phone().player.play.is_visible_in_tree(), "not the play view")
	var pause := _seen("PausePhone") as Button
	eq(_words("PausePhone"), "Pause", "its word")
	check(_seen("LeaveJoin") == null, "no Back in a game")
	check(_seen("GetReady") == null, "the card is away")
	if pause != null:
		var box := pause.get_global_rect()
		var safe: Rect2 = SCREENS[0][1]
		check(box.end.y < safe.size.y * 0.25 and box.position.x > safe.get_center().x, "top right corner %s" % box)
		check(box.size.x < safe.size.x * 0.25, "small %s" % box)


func test_pause_asks_the_party_and_does_not_steer() -> void:
	await _to_game()
	var pause := _seen("PausePhone") as Button
	check(pause != null, "Pause")
	if pause == null:
		return
	var at := pause.get_global_rect().get_center()
	_touch(0, at, true)
	eq(_phone().player.race.x(), 0.0, "a finger on Pause steers nowhere")
	_mouse(at, true)
	_mouse(at, false)
	_touch(0, at, false)
	await _heard()
	eq(hosting.party.paused, true, "paused")


func test_the_phones_back_in_a_game_pauses_and_stays() -> void:
	await _to_game()
	check(shell.go_back(), "Back is used")
	await _heard()
	eq(hosting.party.paused, true, "paused")
	check(_phone() != null and _phone().player.client.state() == JoinClient.State.PLAYING, "still in the party")


func test_a_held_steer_is_let_go_when_the_game_ends() -> void:
	await _to_game()
	var race := _phone().player.race
	_touch(0, Vector2(100, 250), true)
	eq(race.x(), -1.0, "held")
	await _skip()
	eq(race.x(), 0.0, "let go")
	_touch(1, Vector2(850, 250), true)
	eq(race.x(), 0.0, "a covered race page takes no finger")
	_touch(0, Vector2(120, 250), false)
	_touch(1, Vector2(850, 250), false)


func test_a_page_that_is_hidden_is_not_refreshed() -> void:
	await _in_lobby()
	eq([_phone().pages.card.builds, _phone().pages.game.refreshes], [0, 0], "in the lobby")
	var lobby := _phone().lobby.refreshes
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	eq([_phone().pages.card.builds, _phone().pages.game.refreshes], [1, 0], "on the card")
	settle(CARD_PICTURES)
	await _heard()
	var game := _phone().pages.game.refreshes
	check(game > 0, "the game page is refreshed")
	eq([_phone().lobby.refreshes, _phone().pages.card.builds], [lobby, 1], "in the game")


func test_the_card_and_the_game_are_readable() -> void:
	for screen: Array in SCREENS:
		for games: int in [5, 1]:
			await _to_card(screen, games)
			var what := "card %d %s" % [games, screen[0]]
			# The game, its kind and "Get ready!"; no Back.
			_is_readable(screen, what, 3)
			eq(_words("Game"), "Game 1 of 5" if games == 5 else "Last game! Golden floor!", what)
			unmount()
		await _to_game(screen)
		# The place (number and suffix), the lap (number and "of n"), the bolts and Pause.
		_is_readable(screen, "game %s" % screen[0], 6)
		unmount()


func _is_readable(screen: Array, what: String, texts: int) -> void:
	var size_px: Vector2i = screen[0]
	var safe: Rect2 = screen[1]
	var found: Dictionary = Readability.check(shell, Vector2(size_px))
	eq(found.faults, [] as Array[String], what)
	eq(found.seen, texts, what + ": texts")
	for node_name: String in ["Game", "Kind", "GetReady", "Cars", "Controls", "PausePhone"]:
		var node := _seen(node_name)
		if node != null:
			check(safe.grow(0.5).encloses(node.get_global_rect()), "%s: %s outside the safe area" % [what, node_name])
