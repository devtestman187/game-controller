## The big screen closed during game 1 and again after game 2, through the real pages: "Go on" brings back numbers,
## seats, names and points, the phones come back without a code, and a new phone gets in at the next lobby only.
extends "res://tests/party_pull_case.gd"

## Two seconds of pictures for a goodbye, or a lost line, to reach the phones.
const NOTICE_PICTURES := 20


func _close_and_wait(killed: bool) -> int:
	var port := big.host.server.port()
	close_big(killed)
	for i in NOTICE_PICTURES:
		tick(FRAME_MS)
		OS.delay_msec(2)
	await settle()
	return port


## Opened again on the same port, asked, and "Go on" pressed.
func _go_on(port: int) -> void:
	HostPage.default_port = port
	await open_big()
	await press(big, "GoOn")
	quick_races()


func _back_to_the_board(both: Array[Page], saved: Dictionary) -> void:
	eq(party().phase, Party.Phase.BOARD, "goes on at the points")
	for phone in both:
		await until_back(phone)
		check_lands(phone, _names[phone])
	eq(who(), saved, "numbers, seats, names and points")


## Records every phone that is asked for the code from here on.
func _watch_for_a_code(phone: Page, asked: Array[String]) -> void:
	client(phone).state_changed.connect(func(state: JoinClient.State) -> void:
		if state == JoinClient.State.NEEDS_CODE:
			asked.append(_names[phone]))


func test_closed_during_game_1_and_after_game_2_it_goes_on() -> void:
	var both := await two_in_the_lobby()
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	var saved := who()
	var asked: Array[String] = []
	for phone in both:
		_watch_for_a_code(phone, asked)
	var port := await _close_and_wait(true)
	for phone in both:
		eq(shown(phone), ["lost"] as Array[String], _names[phone] + " looks for the screen")
	await _go_on(port)
	eq(party().games_played, 0, "game 1 did not count")
	await _back_to_the_board(both, saved)
	eq(asked, [] as Array[String], "nobody was asked for a code")
	await push(big.board.next, "points' Next")
	for game_number in 2:
		await to_phase(Party.Phase.RESULTS)
		if game_number == 0:
			await push(big.results_page.next, "results' Next")
			await push(big.board.next, "points' Next")
	eq(party().games_played, 2, "two games")
	saved = who()
	check(saved.values().all(func(row: Array) -> bool: return row[2] > 0), "points to keep: %s" % [saved])
	port = await _close_and_wait(false)
	for phone in both:
		eq(str(seen(phone, "Words").get("text")), "The big screen went away", _names[phone] + " is told")
	await _go_on(port)
	eq(party().games_played, 2, "two games still")
	for phone in both:
		await push(seen(phone, "Back") as Button, "Back on the words")
		_keep_as(_names[phone], _secrets[phone])
		# The fresh page has a new client, watched from the moment the press makes it.
		(seen(phone, "Join") as Button).pressed.connect(_watch_for_a_code.bind(phone, asked), CONNECT_ONE_SHOT)
		await press(phone, "Join")
		phone.joining.phone.player.set_process(false)
	await _back_to_the_board(both, saved)
	eq(asked, [] as Array[String], "nobody was asked for a code from the fresh page")
	await _a_new_phone_waits_for_the_lobby(saved)


func _a_new_phone_waits_for_the_lobby(saved: Dictionary) -> void:
	var zoe := await knock("Zoe")
	pictures(NOTICE_PICTURES)
	await heard()
	eq([client(zoe).state(), who()], [JoinClient.State.WAITING, saved], "Zoe waits, nothing changed")
	await push(big.board.next, "points' Next")
	await to_phase(Party.Phase.RESULTS)
	eq(mine(zoe), null, "not in the last game")
	await push(big.results_page.next, "results' Next")
	eq(party().phase, Party.Phase.END, "the end")
	eq(mine(zoe), null, "not at the end")
	await press(big, "NewParty")
	for i in MOST_PICTURES:
		if mine(zoe) != null:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	await heard()
	check(mine(zoe) != null, "Zoe is in the next lobby")
	await press(zoe, "Done")
	check_lands(zoe, "Zoe")
