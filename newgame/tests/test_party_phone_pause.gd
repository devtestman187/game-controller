## The phone's Pause over every page from the card to the board, against a real party host over loopback: who may do
## what, the question before the party ends, Back, held fingers and a second finger on "Pause".
extends "res://tests/party_phone_case.gd"

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PhoneGame := preload("res://scripts/party/screens/phone_game.gd")
## The longest name of wide letters.
const WIDE_NAME := "WWWWWWWWWW"


func _shown() -> Array[String]:
	var out: Array[String] = []
	for node_name: String in ["Title", "Keep", "Skip", "End", "Yes", "No"]:
		if _seen(node_name) != null:
			out.append(_words(node_name))
	return out


func _press(node_name: String) -> void:
	var button := _seen(node_name) as Button
	check(button != null, node_name)
	if button != null:
		button.pressed.emit()
		await _heard()


func _tap_pause() -> void:
	await _press("PausePhone")
	eq(hosting.party.paused, true, "paused")


func _other_pauses() -> void:
	tap(other, "pause")
	await _heard()
	eq(hosting.party.paused, true, "paused")


func _finish(places: Array[int]) -> void:
	var result := Result.new()
	result.places = places
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


func _focused() -> String:
	var owner := shell.get_viewport().gui_get_focus_owner()
	return "" if owner == null else String(owner.name)


func _back() -> void:
	check(shell.go_back(), "Back is used")
	await _heard()


func test_the_leader_who_paused_has_keep_playing_skip_and_end() -> void:
	await _to_game()
	await _tap_pause()
	eq(_shown(), ["Mia paused", "Keep playing", "Skip this game", "End party"] as Array[String], "pause")
	var safe: Rect2 = SCREENS[0][1]
	var keep := _seen("Keep") as Button
	if keep != null:
		check(keep.has_meta(Parts.MAIN_META), "the main button")
		check(keep.get_global_rect().is_equal_approx(Parts.main_rect(safe)), "the shared place")
		eq(_focused(), "Keep", "focus")
	var face := _seen("Face") as TextureRect
	check(face != null and face.texture == Heads.of(1), "its own face")
	check(_seen("PausePhone") == null and not _phone().player.race.is_visible_in_tree(), "the game page is covered")


func test_a_pauser_who_does_not_lead_has_keep_playing_only() -> void:
	await _to_game(SCREENS[0], 5, false)
	await _tap_pause()
	eq(_shown(), ["Mia paused", "Keep playing"] as Array[String], "pause")


func test_the_others_only_see_who_paused() -> void:
	await _to_game(SCREENS[0], 5, false)
	await _other_pauses()
	eq(_shown(), ["Leo paused"] as Array[String], "pause")
	check(_seen("Face") == null, "the message names no face")


func test_the_leader_sees_all_three_when_another_paused() -> void:
	await _to_game()
	await _other_pauses()
	eq(_shown(), ["Leo paused", "Keep playing", "Skip this game", "End party"] as Array[String], "pause")
	check(_seen("Face") == null, "not its own face for another's pause")


func test_the_big_screens_pause_has_no_name() -> void:
	await _to_game()
	hosting.ask(Asks.What.PAUSE, hosting.party.turn)
	await _heard()
	eq(_words("Title"), "Pause", "no name")


func test_a_pause_that_lost_to_the_big_screens_gives_no_button() -> void:
	await _to_game(SCREENS[0], 5, false)
	# The screen's pause is taken first, so the phone's ask is in an old turn.
	(_seen("PausePhone") as Button).pressed.emit()
	hosting.ask(Asks.What.PAUSE, hosting.party.turn)
	await _heard()
	eq(_shown(), ["Pause"] as Array[String], "not the pauser")


func test_a_pauser_whose_name_the_host_numbered_still_goes_on() -> void:
	await _to_game(SCREENS[0], 5, false)
	hosting.party.player(2).name = "Mia 2"
	await _tap_pause()
	eq(_shown(), ["Mia 2 paused", "Keep playing"] as Array[String], "pause")


func test_skip_this_game_is_on_the_card_and_in_a_game_only() -> void:
	await _to_card()
	await _other_pauses()
	check(_seen("Skip") != null, "on the card")
	unmount()
	await _to_game()
	await _finish([1, 2] as Array[int])
	await _other_pauses()
	eq(_shown(), ["Leo paused", "Keep playing", "End party"] as Array[String], "results")
	check(_seen("Next") == null, "the results are covered")


## "ws" is 0 when the big screen or nobody paused, and a phone that is not playing has seat 0: the two are no match.
func test_a_phone_without_a_seat_is_never_the_pauser() -> void:
	var page := PhoneGame.new()
	page.client = JoinClient.new()
	eq(page.client.seat(), 0, "not playing")
	var told := Message.party()
	told.ws = 0
	eq(page.is_pauser(told), false, "the big screen's pause")
	page.free()


func test_keep_playing_goes_on_and_shows_the_page_again() -> void:
	await _to_game()
	await _tap_pause()
	await _press("Keep")
	eq(hosting.party.paused, false, "goes on")
	check(_seen("PausePhone") != null and _seen("Keep") == null, "the game page")


func test_skip_this_game_ends_the_game() -> void:
	await _to_game()
	await _tap_pause()
	await _press("Skip")
	eq([hosting.party.phase, hosting.party.paused], [Party.Phase.BOARD, false], "skipped")


func test_end_party_asks_first_with_no_focused() -> void:
	await _to_game()
	await _tap_pause()
	await _press("End")
	eq(_shown(), ["End this party?", "Yes", "No"] as Array[String], "the question")
	eq(_focused(), "No", "focus")
	check(_seen("Face") == null, "no face over the question")
	await _press("No")
	eq(_shown(), ["Mia paused", "Keep playing", "Skip this game", "End party"] as Array[String], "back to Pause")
	eq(hosting.party.phase, Party.Phase.GAME, "no end")
	await _press("End")
	await _press("Yes")
	eq(hosting.party.phase, Party.Phase.END, "ended")


func test_back_is_keep_playing_in_pause_and_no_in_the_question() -> void:
	await _to_game()
	await _tap_pause()
	await _press("End")
	await _back()
	eq([hosting.party.paused, _words("Title")], [true, "Mia paused"], "No")
	await _back()
	eq(hosting.party.paused, false, "Keep playing")


func test_the_backs_own_pause_counts_as_having_asked() -> void:
	await _to_card(SCREENS[0], 5, false)
	await _back()
	eq(_shown(), ["Mia paused", "Keep playing"] as Array[String], "the pauser")
	await _back()
	eq(hosting.party.paused, false, "Keep playing")


func test_back_does_nothing_for_a_phone_that_only_watches() -> void:
	await _to_game(SCREENS[0], 5, false)
	await _other_pauses()
	var turn := hosting.party.turn
	await _back()
	eq([hosting.party.paused, hosting.party.turn], [true, turn], "no change")
	check(_phone() != null and _phone().player.client.state() == JoinClient.State.PLAYING, "stays")


func test_a_held_steer_is_let_go_and_its_lift_presses_nothing() -> void:
	await _to_game()
	var race := _phone().player.race
	var safe: Rect2 = SCREENS[0][1]
	# Where "Keep playing" comes.
	var at := Parts.main_rect(safe).get_center()
	_touch(0, at, true)
	_mouse(at, true)
	await _other_pauses()
	eq(race.x(), 0.0, "let go")
	var keep := _seen("Keep")
	check(keep != null and keep.get_global_rect().has_point(at), "Keep playing is under the finger")
	_touch(0, at, false)
	_mouse(at, false)
	await _heard()
	eq(hosting.party.paused, true, "the lift presses nothing")


func test_a_second_finger_presses_pause_while_the_first_steers() -> void:
	await _to_game()
	var race := _phone().player.race
	var pause := _seen("PausePhone") as Button
	# The first finger is also the phone's mouse, held down with it.
	_touch(0, Vector2(100, 250), true)
	_mouse(Vector2(100, 250), true)
	eq(race.x(), -1.0, "steering")
	var at := pause.get_global_rect().get_center()
	_touch(1, at, true)
	eq(race.x(), -1.0, "the second finger does not steer")
	_touch(1, at, false)
	await _heard()
	eq(hosting.party.paused, true, "paused")
	_touch(0, Vector2(100, 250), false)
	_mouse(Vector2(100, 250), false)


func test_covered_pages_are_not_refreshed_and_pause_not_while_hidden() -> void:
	await _to_game()
	var pages := _phone().pages
	eq(pages.pause.refreshes, 0, "Pause is hidden")
	var game := pages.game.refreshes
	await _other_pauses()
	check(pages.pause.refreshes > 0, "Pause is refreshed")
	eq(pages.game.refreshes, game, "the covered game page is not")
	await _press("Keep")
	var shown := pages.pause.refreshes
	await _finish([1, 2] as Array[int])
	eq(pages.pause.refreshes, shown, "hidden again")
	var results := pages.results.refreshes
	await _other_pauses()
	eq(pages.results.refreshes, results, "the covered results are not")


func test_the_pause_pages_are_readable() -> void:
	for screen: Array in SCREENS:
		await _to_game(screen)
		_name_wide(1)
		await _tap_pause()
		_is_readable(screen, "leader %s" % screen[0], 4)
		await _press("End")
		_is_readable(screen, "question %s" % screen[0], 3)
		unmount()
		await _to_game(screen, 5, false)
		_name_wide(2)
		await _tap_pause()
		_is_readable(screen, "pauser %s" % screen[0], 2)
		unmount()
		await _to_game(screen, 5, false)
		hosting.party.player(1).name = WIDE_NAME
		await _other_pauses()
		_is_readable(screen, "other %s" % screen[0], 1)
		unmount()


func _name_wide(number: int) -> void:
	_phone().player.client.set_player_name(WIDE_NAME)
	hosting.party.player(number).name = WIDE_NAME


func _is_readable(screen: Array, what: String, texts: int) -> void:
	var size_px: Vector2i = screen[0]
	var safe: Rect2 = screen[1]
	var found: Dictionary = Readability.check(shell, Vector2(size_px))
	eq(found.faults, [] as Array[String], what)
	eq(found.seen, texts, what + ": texts")
	var boxes: Array[Rect2] = []
	for node_name: String in ["Face", "Title", "Keep", "Skip", "End", "Yes", "No"]:
		var node := _seen(node_name)
		if node == null:
			continue
		var box := node.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s: %s outside the safe area %s" % [what, node_name, box])
		for placed: Rect2 in boxes:
			check(not placed.intersects(box.grow(-1.0)), "%s: %s lies on another part %s" % [what, node_name, box])
		boxes.append(box)
		if node_name in ["Keep", "No"]:
			check(box.is_equal_approx(Parts.main_rect(safe)), "%s: main place %s" % [what, box])
	var card := _seen("PauseBox")
	check(card != null and boxes.all(func(b: Rect2) -> bool: return card.get_global_rect().grow(0.5).encloses(b)),
		what + ": all on the card")
