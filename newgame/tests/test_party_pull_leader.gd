## The leader pulled out, and then everybody, through the real pages: the next in seat order gets the buttons, a party
## with nobody waits, and the first one back can go on.
extends "res://tests/party_pull_case.gd"

## Ten seconds of pictures, far longer than the card or the count lasts.
const WAIT_PICTURES := 100


func test_the_next_one_gets_the_buttons_in_every_phase() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	check(seen(leo, "Start") == null, "Leo has no Start while Mia is there")
	await drop(mia)
	check(seen(leo, "Start") != null, "Leo has Start")
	await come_back(mia)
	check(seen(leo, "Start") == null and seen(mia, "Start") != null, "Mia leads again")
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	await drop(mia)
	await press(leo, "PausePhone")
	check(seen(leo, "Skip") != null and seen(leo, "End") != null, "Leo has the leader's Skip and End")
	await press(leo, "Keep")
	eq(party().paused, false, "Leo went on")
	await to_phase(Party.Phase.RESULTS)
	await press(leo, "Next")
	await go_on_after_moment(leo)
	eq(party().phase, Party.Phase.BOARD, "Leo's Next on the results")
	await press(leo, "Next")
	eq(party().phase, Party.Phase.CARD, "Leo's Next on the board")
	for game_number in 2:
		await to_phase(Party.Phase.RESULTS)
		await press(leo, "Next")
		await go_on_after_moment(leo)
		if game_number == 0:
			await press(leo, "Next")
	eq(party().phase, Party.Phase.END, "the end")
	check(seen(leo, "Again") != null and seen(leo, "Fresh") != null, "Leo has both buttons at the end")
	await come_back(mia)
	check(seen(mia, "Again") != null and seen(leo, "Again") == null, "and they are Mia's again")


func test_with_everybody_gone_from_a_game_it_waits_and_the_first_back_goes_on() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	await race_on()
	var before := who()
	await drop(mia)
	await drop(leo)
	eq([party().paused, party().paused_by], [true, Party.NOBODY], "the party paused itself")
	pictures(WAIT_PICTURES)
	await settle()
	eq([party().phase, party().paused], [Party.Phase.GAME, true], "it waits")
	check(big.pause != null and big.pause.is_visible_in_tree(), "Pause on the big screen")
	check(big._pause._away.is_visible_in_tree(), "with who is away")
	await come_back(leo)
	check_lands(leo, "the first one back")
	await press(leo, "Keep")
	eq(party().paused, false, "goes on")
	check_lands(leo, "going on")
	await come_back(mia)
	check_lands(mia, "the second one back")
	eq(who(), before, "numbers, seats, names and points")


func test_with_everybody_gone_from_a_card_it_waits_and_then_starts_by_itself() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	await start_short(both)
	await drop(mia)
	await drop(leo)
	var run_ms := party().card_ms
	pictures(WAIT_PICTURES)
	await settle()
	eq([party().phase, party().card_ms], [Party.Phase.CARD, run_ms], "the card waits")
	await come_back(leo)
	check_lands(leo, "the first one back")
	await to_phase(Party.Phase.GAME)
	check_lands(leo, "the game")


## Both phones go and the party waits where it is, however long; each lands back on it with nothing lost.
func _all_out_and_in(both: Array[Page], what: String) -> void:
	var before := who()
	var at: Array = [party().phase, party().paused, party().paused_by]
	await drop(both[0])
	await drop(both[1])
	pictures(WAIT_PICTURES)
	await settle()
	eq([party().phase, party().paused, party().paused_by], at, what + ": it waits")
	await come_back(both[1])
	check_lands(both[1], what + ", the first back")
	await come_back(both[0])
	check_lands(both[0], what + ", the second back")
	eq(who(), before, what + ": numbers, seats, names and points")


func test_with_everybody_gone_from_the_lobby_results_board_or_end_it_waits() -> void:
	var both := await two_in_the_lobby()
	var leo := both[1]
	await _all_out_and_in(both, "lobby")
	await start_short(both)
	await to_phase(Party.Phase.RESULTS)
	check(mine(leo).points > 0, "points to lose")
	await _all_out_and_in(both, "results")
	await next_after_results()
	await _all_out_and_in(both, "board")
	await push(big.board.next, "points' Next")
	for game_number in 2:
		await to_phase(Party.Phase.RESULTS)
		await next_after_results()
		if game_number == 0:
			await push(big.board.next, "points' Next")
	eq(party().phase, Party.Phase.END, "the end")
	await _all_out_and_in(both, "end")


func test_with_everybody_gone_from_an_asked_pause_it_stays_the_askers_pause() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	await race_on()
	await press(mia, "PausePhone")
	eq([party().paused, party().paused_by], [true, mine(mia).number], "Mia paused")
	await _all_out_and_in(both, "asked pause")
	await press(mia, "Keep")
	eq(party().paused, false, "goes on")


func test_with_everybody_gone_during_the_count_the_party_pauses_itself() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	await race_on()
	await press(mia, "PausePhone")
	await press(big, "Keep")
	check(big.host.party_host.resume_left_ms > 0, "the 3-2-1 is counting")
	var before := who()
	await drop(mia)
	await drop(leo)
	pictures(WAIT_PICTURES)
	await settle()
	eq([party().phase, party().paused, party().paused_by], [Party.Phase.GAME, true, Party.NOBODY], "paused itself")
	await come_back(leo)
	check_lands(leo, "the first back")
	await press(leo, "Keep")
	eq(party().paused, false, "goes on")
	await come_back(mia)
	check_lands(mia, "the second back")
	eq(who(), before, "numbers, seats, names and points")


## Mia leads; she goes on the card, which runs out as ever, and Leo has the leader's buttons until she is back.
func test_the_leader_gone_from_a_card_leaves_it_running_and_leo_leads() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	await start_short(both)
	var before := who()
	await drop(mia)
	await to_phase(Party.Phase.GAME)
	await press(leo, "PausePhone")
	check(seen(leo, "Skip") != null and seen(leo, "End") != null, "Leo has the leader's Skip and End")
	await press(leo, "Keep")
	await come_back(mia)
	check_lands(mia, "Mia back")
	eq(who(), before, "numbers, seats, names and points")


func test_the_leader_gone_from_her_own_pause_lets_leo_go_on() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	var leo := both[1]
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	await race_on()
	await press(mia, "PausePhone")
	var asker := mine(mia).number
	var before := who()
	check(seen(leo, "Keep") == null, "Leo has no Keep while Mia is there")
	await drop(mia)
	eq([party().paused, party().paused_by], [true, asker], "still Mia's pause")
	check(seen(leo, "Skip") != null and seen(leo, "End") != null, "Leo has Skip and End")
	await press(leo, "Keep")
	eq(party().paused, false, "Leo went on")
	await come_back(mia)
	check_lands(mia, "Mia back")
	eq(who(), before, "numbers, seats, names and points")
