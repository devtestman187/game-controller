## A whole party of three games with two phones, from the title to the champion, by the buttons on the pages: one game
## paused and gone on with, one skipped, and one phone gone and back.
extends "res://tests/party_whole_case.gd"

const Result := preload("res://scripts/party/party_result.gd")

var _race_ms := 0.0


## Every phone says it is ready, the big screen starts, the card runs out into the first race.
func _to_first_race() -> void:
	await open_big()
	await add_phone("Mia")
	await add_phone("Leo")
	for phone in phones:
		await press(phone, "ImReady")
	await start_three_games()
	eq(party().length, 3, "three games")
	await _to_race()


## The card, then the race: the time to the first race page is printed.
func _to_race() -> void:
	eq(party().phase, Party.Phase.CARD, "card")
	check(big.card != null, "the big card")
	var from := Time.get_ticks_usec()
	var card_pictures := 0
	while big.rally == null and card_pictures < MOST_PICTURES:
		tick(FRAME_MS)
		card_pictures += 1
	await tree.process_frame
	_race_ms = (Time.get_ticks_usec() - from) / 1000.0
	print("NUMBER card to race page: %d pictures of game time, %.0f ms of this PC" % [card_pictures, _race_ms])
	await heard()
	check(big.rally != null and big.rally.is_visible_in_tree(), "the race is on the big screen")
	for phone in phones:
		check(joining(phone).phone.racing(), "a phone has its race controls")


## Times the race to its results, then results to the board and the board on.
func _results_to_board() -> void:
	var from := Time.get_ticks_usec()
	await to_phase(Party.Phase.RESULTS)
	print("NUMBER race to results: %.0f ms of this PC" % ((Time.get_ticks_usec() - from) / 1000.0))
	check(big.results_page != null, "results on the big screen")
	for phone in phones:
		check(joining(phone).phone.pages.results.is_visible_in_tree(), "results on a phone")
	from = Time.get_ticks_usec()
	await press(big, "Next")
	print("NUMBER results to moment: %.0f ms of this PC" % ((Time.get_ticks_usec() - from) / 1000.0))
	await go_on_after_moment(big)
	eq(party().phase, Party.Phase.BOARD, "points")
	check(big.board != null, "the points on the big screen")


func test_a_party_of_three_games_with_two_phones_reaches_its_champion() -> void:
	await _to_first_race()
	# Game 1: paused by a phone, gone on with, raced to the end.
	await press(phones[0], "PausePhone")
	check(party().paused, "paused")
	check(big.pause != null, "Pause on the big screen")
	await press(phones[0], "Keep")
	pictures(40)
	await heard()
	check(not party().paused and big.pause == null, "going on")
	await _results_to_board()
	# Game 2: skipped from Pause.
	await press(phones[0], "Next")
	await _to_race()
	await press(big, "PauseRace")
	await press(big, "Skip")
	check(party().phase != Party.Phase.GAME, "the game is over")
	# Skip goes straight to the points: no results page in between.
	eq(party().phase, Party.Phase.BOARD, "points straight after the skip, no results")
	# The points page's label has the name "Next", so its button is taken from the page.
	await push(big.board.next, "the points' Next game")
	# Game 3: the second phone is put away in the race and comes back.
	await _to_race()
	await _gone_and_back(phones[1])
	await to_phase(Party.Phase.RESULTS)
	# After the last game the results' Next is the end.
	var from := Time.get_ticks_usec()
	await press(phones[0], "Next")
	print("NUMBER to the last moment: %.0f ms of this PC" % ((Time.get_ticks_usec() - from) / 1000.0))
	await go_on_after_moment(phones[0])
	eq(party().phase, Party.Phase.END, "the end")
	check(big.ending != null and big.ending.is_visible_in_tree(), "the end page")
	for phone in phones:
		check(joining(phone).phone.pages.ended.is_visible_in_tree(), "the end on a phone")
	print("NUMBER slowest page change: %.0f ms (%s)" % [slowest_ms, slowest])


func _gone_and_back(phone: Page) -> void:
	var client := joining(phone).phone.player.client
	var number := 0
	for player in party().players:
		if player.seat == client.seat():
			number = player.number
	check(number > 0, "a player holds the seat")
	away.append(phone)
	joining(phone).phone.player.picture(4001)
	for i in MOST_PICTURES:
		if not party().player(number).here:
			break
		tick(FRAME_MS)
	check(not party().player(number).here, "the host sees it gone")
	away.erase(phone)
	for i in MOST_PICTURES:
		if party().player(number).here and client.state() == JoinClient.State.PLAYING:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	await heard()
	check(party().player(number).here, "back")
	eq(client.seat(), party().player(number).seat, "the same seat")
