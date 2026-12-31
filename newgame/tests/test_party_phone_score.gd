## The phone's pages after a game, against a real party host over loopback: the results, the points between games and
## the end of the party. And what Back does on every page after Start.
extends "res://tests/party_phone_case.gd"

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PhoneScore := preload("res://scripts/party/screens/phone_score.gd")


## Made anew for each kind and asked with a party's real message, as the shell's own pages are; an error fails the test.
func test_every_kind_of_page_is_made_laid_out_and_refreshed() -> void:
	await _to_results()
	var safe: Rect2 = SCREENS[0][1]
	for kind: PhoneScore.Kind in PhoneScore.Kind.values():
		var made := PhoneScore.new(kind)
		made.client = _phone().player.client
		# Hidden until it is its turn, as the shell's pages are; showing it refreshes it.
		made.visible = false
		await mount(made, SCREENS[0][0])
		made.lay_out(safe)
		made.visible = true
		eq(made.refreshes, 1, "refreshed, kind %d" % kind)
		# The leader's button, on every kind: "Next game", or "Play again" at the end.
		var main := made.find_child("Again" if kind == PhoneScore.Kind.END else "Next", true, false) as Button
		check(main != null and main.is_visible_in_tree(), "the leader's button, kind %d" % kind)
		check(main.get_global_rect().is_equal_approx(Parts.main_rect(safe)), "laid out, kind %d" % kind)


## The running Rally ends with these places, first to last, by player number.
func _finish(places: Array[int]) -> void:
	var result := Result.new()
	result.places = places
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


## The number of the phone under test: it leads when it joined first.
func _mine(leads: bool) -> int:
	return 1 if leads else 2


## A first game won by this phone, the other one second. `before` is what this phone had already.
func _to_results(screen: Array = SCREENS[0], leads := true, games := 5, before := 0) -> void:
	await _to_game(screen, games, leads)
	hosting.party.player(_mine(leads)).points = before
	await _finish([_mine(leads), 3 - _mine(leads)] as Array[int])


func _to_board(screen: Array = SCREENS[0], leads := true, before := 0) -> void:
	await _to_results(screen, leads, 5, before)
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _watch_moment()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")


## A party of one game, so that it is the last one.
func _to_end(screen: Array = SCREENS[0], leads := true, before := 0) -> void:
	await _to_results(screen, leads, 1, before)
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _watch_moment()
	eq(hosting.party.phase, Party.Phase.END, "end")


func _press(node_name: String) -> void:
	var button := _seen(node_name) as Button
	check(button != null, node_name)
	if button != null:
		button.pressed.emit()
		await _heard()


func _shown() -> Array[String]:
	var out: Array[String] = []
	for node_name: String in ["Place", "Gain", "Points", "LookUp", "Next", "Again", "Fresh"]:
		if _seen(node_name) != null:
			out.append("%s=%s" % [node_name, _words(node_name)])
	return out


func test_results_show_the_leader_place_gain_points_and_next_game() -> void:
	await _to_results(SCREENS[0], true, 5, 4)
	# First of two in a Rally wins 3; 4 + 3 = 7.
	eq(_shown(), ["Place=1st", "Gain=+3", "Points=7", "Next=Next game"] as Array[String], "results")
	check(_seen("Head") != null, "the player's head")


func test_results_tell_the_others_to_look_at_the_big_screen() -> void:
	await _to_results(SCREENS[0], false)
	eq(_shown(), ["Place=1st", "Gain=+3", "Points=3", "LookUp=Look at the big screen"] as Array[String], "results")


func test_the_last_games_results_say_go_on_and_show_the_doubled_gain() -> void:
	await _to_results(SCREENS[0], true, 1)
	# The only game is the last: 3 * 2 = 6.
	eq(_shown(), ["Place=1st", "Gain=+6", "Points=6", "Next=Continue"] as Array[String], "last results")
	await _press("Next")
	eq(hosting.party.phase, Party.Phase.REWARD, "Go on leads on")


func test_a_gold_star_stands_beside_the_phones_gain_and_points() -> void:
	for screen: Array in SCREENS:
		await _to_results(screen, true, 5, 4)
		await _frames()
		for node_name: String in ["Gain", "Points"]:
			var star := _seen(node_name + "Star")
			check(star != null, "%s has a star %s" % [node_name, screen[0]])
			if star != null:
				check(star.get_global_rect().end.x <= _seen(node_name).get_global_rect().position.x + 1.0,
					"%s star left of the number %s" % [node_name, screen[0]])
		var gain := (_seen("Gain") as Label).get_theme_font_size("font_size")
		for other: String in ["Place", "Points"]:
			var px := (_seen(other) as Label).get_theme_font_size("font_size")
			check(gain > px, "the +3 is the largest: %d against %s %d at %s" % [gain, other, px, screen[0]])
		unmount()


func test_the_board_shows_the_points_and_the_leaders_next_game() -> void:
	await _to_board()
	eq(_shown(), ["Points=3", "Next=Next game"] as Array[String], "board")


## As the big screen: the board before the last game says that it brings two floors, over the player's house.
func test_the_board_before_the_last_game_says_so_and_covers_nothing() -> void:
	for screen: Array in SCREENS:
		for leads: bool in [true, false]:
			await _check_last_board(screen, leads)
			unmount()


func _check_last_board(screen: Array, leads: bool) -> void:
	await _to_results(screen, leads, 2)
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _watch_moment()
	var lot := _phone().pages.lot
	for i in 400:
		if lot.is_standing():
			break
		await tree.process_frame
	var size: Vector2i = screen[0]
	var at := "%dx%d, leads %s" % [size.x, size.y, leads]
	var words := _seen("LastGame") as Label
	eq(_words("LastGame"), "Last game! Golden floor!", "words " + at)
	var toy := lot.view.get_node_or_null("Built/Lot0/Toy/Body") as MeshInstance3D
	check(toy != null, "a toy " + at)
	if words == null or toy == null:
		return
	# 40 px on a picture 1080 high.
	var px := words.get_theme_font_size("font_size")
	check(px >= ceili(40.0 * size.y / 1080.0), "%s: %d px" % [at, px])
	eq(words.get_line_count(), 1, "lines " + at)
	var found: Dictionary = Readability.check(shell, Vector2(size))
	var faults: Array[String] = found.faults
	eq(faults, [] as Array[String], "readable " + at)
	var plate := (_seen("LastGameCard") as Control).get_global_rect()
	check(Rect2(Vector2.ZERO, Vector2(size)).encloses(plate), "%s: the plate is whole %s" % [at, plate])
	for node_name: String in ["MyCard", "Next", "LookUp"]:
		var other_thing := _seen(node_name)
		if other_thing != null:
			check(not plate.intersects(other_thing.get_global_rect()), "%s: the words cover %s" % [at, node_name])
	var box := Rect2(lot.view.camera.unproject_position(toy.global_transform * toy.get_aabb().get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		box = box.expand(lot.view.camera.unproject_position(toy.global_transform * toy.get_aabb().get_endpoint(i)))
	check(Rect2(Vector2.ZERO, Vector2(size)).encloses(box), "%s: the toy is seen %s" % [at, box])
	check(not plate.intersects(box), "%s: the words %s cover the toy %s" % [at, plate, box])


func test_the_board_before_an_earlier_game_has_no_such_words() -> void:
	await _to_board()
	eq(_words("LastGame"), "", "no words with 4 games to go")


func test_the_board_tells_the_others_to_look_at_the_big_screen() -> void:
	await _to_board(SCREENS[0], false)
	eq(_shown(), ["Points=3", "LookUp=Look at the big screen"] as Array[String], "board")


func test_the_end_gives_the_leader_play_again_and_new_party() -> void:
	await _to_end()
	# The only game is the last one and counts double: 3 * 2 = 6.
	eq(_shown(), ["Points=6", "Again=Play again", "Fresh=New party"] as Array[String], "end")
	var again := _seen("Again") as Button
	if again != null:
		check(again.has_meta(Parts.MAIN_META), "Play again is the main button")


func test_the_end_tells_the_others_to_look_at_the_big_screen() -> void:
	await _to_end(SCREENS[0], false)
	eq(_shown(), ["Points=6", "LookUp=Look at the big screen"] as Array[String], "end")


## Whether this phone's toy wears the crown: at the end it stands on the street, else it stays on its lot.
func _crowned() -> bool:
	var lot := _phone().pages.lot
	for i in 400:
		if lot.is_standing():
			break
		await tree.process_frame
	for path: String in ["Built/Champ0/Toy/Crown", "Built/Lot0/Toy/Crown"]:
		var crown := lot.view.get_node_or_null(path) as Node3D
		if crown != null and crown.is_visible_in_tree():
			return true
	return false


## A party of one game that the other phone wins (3 * 2 = 6), this one second (2 * 2 = 4) on top of `before`.
func _to_end_second(before: int) -> void:
	await _to_game(SCREENS[0], 1, true)
	hosting.party.player(1).points = before
	await _finish([2, 1] as Array[int])
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _watch_moment()
	eq(hosting.party.phase, Party.Phase.END, "end")


func test_the_champions_phone_wears_the_crown_at_the_end() -> void:
	await _to_end()
	check(await _crowned(), "a crown on the champion's toy")


func test_second_place_has_no_crown() -> void:
	await _to_end_second(0)
	check(not await _crowned(), "no crown for 4 against 6")


## 2 before and 4 for second place make 6, the same as the winner.
func test_equal_points_share_the_crown() -> void:
	await _to_end_second(2)
	check(await _crowned(), "a crown for 6 against 6")


## The other player has left for good. One floor of 3 stars is 5 parts, far under the 24 that 5 games want, so the big
## screen calls the tower great and gives no crown; the phone does the same.
func test_the_one_phone_left_has_no_crown_for_a_low_tower() -> void:
	await _to_game(SCREENS[0], 5, true)
	hosting.party.players.remove_at(1)
	await _finish([1] as Array[int])
	hosting.party.end_party()
	await _heard()
	eq(hosting.party.phase, Party.Phase.END, "end")
	check(not await _crowned(), "no crown for a tower under the crown's height")


func test_the_board_has_no_crown() -> void:
	await _to_board()
	check(not await _crowned(), "none on the board")


func test_next_game_goes_from_the_results_to_the_board_and_on_to_the_card() -> void:
	await _to_results()
	await _press("Next")
	await _watch_moment()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")
	await _press("Next")
	eq(hosting.party.phase, Party.Phase.CARD, "card")


func test_play_again_starts_the_party_over() -> void:
	await _to_end()
	await _press("Again")
	eq(hosting.party.phase, Party.Phase.GOAL, "the goal again")


func test_new_party_goes_to_the_lobby() -> void:
	await _to_end()
	await _press("Fresh")
	eq(hosting.party.phase, Party.Phase.LOBBY, "lobby")


func test_no_back_on_any_page_after_start() -> void:
	await _in_lobby()
	check(_seen("LeaveJoin") != null, "the lobby has Back")
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	check(_seen("LeaveJoin") == null, "none on the card")
	settle(CARD_PICTURES)
	await _heard()
	hosting.party.length = 1
	await _finish([1, 2] as Array[int])
	check(_seen("LeaveJoin") == null, "none on the results")
	await _press("Next")
	check(_seen("LeaveJoin") == null, "none in the moment")
	await _watch_moment()
	eq(hosting.party.phase, Party.Phase.END, "end")
	check(_seen("LeaveJoin") == null, "none at the end")
	await _press("Fresh")
	check(_seen("LeaveJoin") != null, "back in the lobby")


func test_no_back_on_the_board() -> void:
	await _to_board()
	check(_seen("LeaveJoin") == null, "none on the board")


func _back_asks_for_pause(what: String) -> void:
	check(shell.go_back(), what + ": Back is used")
	await _heard()
	eq(hosting.party.paused, true, what + ": paused")
	check(_phone() != null and _phone().player.client.state() == JoinClient.State.PLAYING, what + ": stays")


func test_the_phones_back_on_the_card_pauses_and_stays() -> void:
	await _to_card()
	await _back_asks_for_pause("card")


func test_the_phones_back_on_the_results_pauses_and_stays() -> void:
	await _to_results()
	await _back_asks_for_pause("results")


func test_the_phones_back_on_the_board_pauses_and_stays() -> void:
	await _to_board()
	await _back_asks_for_pause("board")


func test_the_phones_back_at_the_end_leaves_nothing() -> void:
	await _to_end()
	var turn := hosting.party.turn
	check(shell.go_back(), "Back is used")
	await _heard()
	eq([hosting.party.phase, hosting.party.turn, hosting.party.paused], [Party.Phase.END, turn, false], "no change")
	check(_phone() != null and _phone().player.client.state() == JoinClient.State.PLAYING, "stays")


func test_a_finger_that_was_steering_presses_nothing_that_appears_under_it() -> void:
	await _to_game()
	var safe: Rect2 = SCREENS[0][1]
	# Where "Next game" comes once the game is over.
	var at := Parts.main_rect(safe).get_center()
	_touch(0, at, true)
	_mouse(at, true)
	await _finish([1, 2] as Array[int])
	var next := _seen("Next")
	check(next != null and next.get_global_rect().has_point(at), "Next game is under the finger")
	_touch(0, at, false)
	_mouse(at, false)
	await _heard()
	eq(hosting.party.phase, Party.Phase.RESULTS, "the lift presses nothing")
	# A new press does, so the presses above did reach the page.
	_mouse(at, true)
	_mouse(at, false)
	await _heard()
	eq(hosting.party.phase, Party.Phase.REWARD, "a new press")


func test_hidden_score_pages_are_not_refreshed_and_nothing_is_written_twice() -> void:
	await _to_game()
	var pages := _phone().pages
	eq([pages.results.refreshes, pages.board.refreshes, pages.ended.refreshes], [0, 0, 0], "in the game")
	await _finish([1, 2] as Array[int])
	check(pages.results.refreshes > 0, "the results are refreshed")
	eq([pages.board.refreshes, pages.ended.refreshes], [0, 0], "on the results")
	var writes := pages.results.writes
	pages.results.refresh()
	eq(pages.results.writes, writes, "the same message writes nothing")


func test_the_score_pages_are_readable_with_their_buttons_in_the_main_place() -> void:
	for screen: Array in SCREENS:
		for leads: bool in [true, false]:
			# 996 + 3 = 999.
			await _to_results(screen, leads, 5, 996)
			eq(_words("Points"), "999", "three digits")
			await _is_readable(screen, "results %s %s" % [leads, screen[0]], 4)
			unmount()
			await _to_board(screen, leads, 996)
			# The name, the points and the button or "Look at the big screen".
			await _is_readable(screen, "board %s %s" % [leads, screen[0]], 3)
			unmount()
			# The last game's 6.
			await _to_end(screen, leads, 993)
			eq(_words("Points"), "999", "three digits")
			check(await _crowned(), "the winner's crown")
			await _is_readable(screen, "end %s %s" % [leads, screen[0]], 4 if leads else 3)
			unmount()


func _is_readable(screen: Array, what: String, texts: int) -> void:
	await _frames()
	var size_px: Vector2i = screen[0]
	var safe: Rect2 = screen[1]
	var found: Dictionary = Readability.check(shell, Vector2(size_px))
	eq(found.faults, [] as Array[String], what)
	eq(found.seen, texts, what + ": texts")
	var boxes: Array[Rect2] = []
	for node_name: String in ["Place", "Gain", "Points", "LookUp", "Next", "Again", "Fresh", "Head", "MyCard"]:
		var node := _seen(node_name)
		# Over the lot the points stand on the card, which is checked whole.
		if node == null or (node_name == "Points" and _seen("MyCard") != null):
			continue
		var box := node.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s: %s outside the safe area %s" % [what, node_name, box])
		for placed: Rect2 in boxes:
			check(not placed.intersects(box.grow(-1.0)), "%s: %s lies on another part %s" % [what, node_name, box])
		boxes.append(box)
		if node_name in ["Next", "Again"]:
			check(box.is_equal_approx(Parts.main_rect(safe)), "%s: main place %s" % [what, box])
