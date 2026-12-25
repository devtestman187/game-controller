## A phone pulled out and back in every phase of a party, during a pause and during the 3-2-1, through the real pages:
## its number, seat, name and points stay, and it lands on the page the party is on.
extends "res://tests/party_pull_case.gd"


## Leo drops and comes back while the party stays where it is.
func _out_and_in(leo: Page, what: String) -> void:
	var before := who()
	var phase := party().phase
	var paused := party().paused
	await drop(leo)
	await come_back(leo)
	eq([party().phase, party().paused], [phase, paused], what + ": the party stayed")
	eq(who(), before, what + ": numbers, seats, names and points")
	check_lands(leo, what)


func test_a_phone_back_in_the_lobby_the_card_the_game_a_pause_and_the_count() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	await _out_and_in(leo, "lobby")
	await start_short(both)
	eq(party().phase, Party.Phase.CARD, "on the card")
	await _out_and_in(leo, "card")
	await to_phase(Party.Phase.GAME)
	await _out_and_in(leo, "game")
	await race_on()
	await press(mia, "PausePhone")
	eq(party().paused, true, "paused")
	await _out_and_in(leo, "pause")
	await press(big, "Keep")
	check(big.host.party_host.resume_left_ms > 0, "the 3-2-1 is counting")
	await drop(leo)
	check(big.host.party_host.resume_left_ms > 0, "still counting while he is away")
	await come_back(leo)
	check(big.host.party_host.resume_left_ms > 0, "still counting when he is back")
	eq(party().paused, false, "the count goes on")
	check_lands(leo, "count")


func test_a_phone_back_on_the_results_the_board_a_later_card_and_the_end() -> void:
	var both := await two_in_the_lobby()
	var leo := both[1]
	await start_short(both)
	await to_phase(Party.Phase.RESULTS)
	check(mine(leo).points > 0, "points to keep")
	await _out_and_in(leo, "results")
	await push(big.results_page.next, "results' Next")
	await _out_and_in(leo, "board")
	await push(big.board.next, "points' Next")
	await _out_and_in(leo, "the second card")
	for game_number in 2:
		await to_phase(Party.Phase.RESULTS)
		await push(big.results_page.next, "results' Next")
		if game_number == 0:
			await push(big.board.next, "points' Next")
	eq(party().phase, Party.Phase.END, "the end")
	await _out_and_in(leo, "end")
