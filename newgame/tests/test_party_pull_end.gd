## "End party", then Yes, then the big screen opened again, through the real pages: a party ended early leaves no save,
## so nothing is asked.
extends "res://tests/party_pull_case.gd"

const PartySave := preload("res://scripts/party/party_save.gd")


## Closes the big screen and opens it again: with no save it goes straight to the lobby.
func _opens_without_a_question(killed: bool, what: String) -> void:
	close_big(killed)
	eq(SavedJson.read(HostPage.default_save_path, PartySave.VERSION), {}, what + ": no save")
	await open_big()
	check(seen(big, "GoOn") == null, what + ": no \"Go on\" question")
	check(big.lobby != null and big.lobby.is_visible_in_tree(), what + ": the lobby")


func _end_by(page: Page) -> void:
	await press(page, "End")
	await press(page, "Yes")
	eq(party().phase, Party.Phase.END, "ended")


## Through game 1, so that there are points in the save.
func _to_the_board_with_a_save() -> Array[Page]:
	var both := await two_in_the_lobby()
	await start_short(both)
	await to_phase(Party.Phase.RESULTS)
	await push(big.results_page.next, "results' Next")
	check(not SavedJson.read(HostPage.default_save_path, PartySave.VERSION).is_empty(), "a save to lose")
	return both


func test_ended_on_the_big_screen_from_the_points() -> void:
	await _to_the_board_with_a_save()
	await press(big, "PauseBoard")
	await _end_by(big)
	await _opens_without_a_question(false, "closed")


func test_ended_by_the_leaders_phone_in_a_game_and_then_killed() -> void:
	var both := await _to_the_board_with_a_save()
	await push(big.board.next, "points' Next")
	await to_phase(Party.Phase.GAME)
	await press(both[0], "PausePhone")
	await _end_by(both[0])
	await _opens_without_a_question(true, "killed")


func test_ended_after_going_on_with_a_saved_party() -> void:
	await _to_the_board_with_a_save()
	HostPage.default_port = big.host.server.port()
	close_big(true)
	await open_big()
	await press(big, "GoOn")
	await press(big, "PauseBoard")
	await _end_by(big)
	await _opens_without_a_question(true, "gone on, then ended")
