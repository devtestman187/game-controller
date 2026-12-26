## A page of the party that has just come up takes no press for half a second: real presses, by finger and by the OK
## key, through the big screen's viewport, so that a press the page swallows is seen.
extends "res://tests/party_whole_case.gd"

const Result := preload("res://scripts/party/party_result.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
## 0.6 s of pictures of 100 ms, past a page's half second; the end's 1.5 s takes 16.
const CALM := 6
const END_CALM := 16


func _lobby_of_one() -> void:
	await open_big()
	party().join(1, 1)
	party().player(1).name = "Leo"
	big.lobby.refresh()


## The results of a game, the last of the party when `last`.
func _to_results(last: bool) -> void:
	await _lobby_of_one()
	await start_three_games()
	await to_phase(Party.Phase.GAME)
	if last:
		party().games_played = party().length - 1
	var result := Result.new()
	var places: Array[int] = [1]
	result.places = places
	check(party().game_done(result), "the game is over")
	await heard()


## Lets the page in front grow old.
func _calm(count := CALM) -> void:
	pictures(count)
	await settle()


## A finger or the OK key on the button that was at `at` when the first press was made.
func _again(at: Vector2, by_key: bool) -> void:
	pictures(1)
	await settle()
	if by_key:
		_ok()
	else:
		finger(big.get_viewport(), at)
	await settle()


func _ok() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.physical_keycode = KEY_ENTER
		key.pressed = down
		big.get_viewport().push_input(key)


func _mouse(at: Vector2, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = down
	big.get_viewport().push_input(click)


func _centre(button: Button) -> Vector2:
	return button.get_global_rect().get_center()


## The moment after the game, as a player: past its first deaf time, a press on "Go on". Returns where that was.
func _go_on_after(by_key := false) -> Vector2:
	eq(party().phase, Party.Phase.REWARD, "the moment")
	pictures(MOMENT_DEAF_PICTURES)
	await heard()
	var go_on := seen(big, "GoOn") as Button
	check(go_on != null, "Go on is there")
	if go_on == null:
		return Vector2.ZERO
	var at := _centre(go_on)
	if by_key:
		_ok()
	else:
		finger(big.get_viewport(), at)
	await settle()
	return at


func _check_champion(points: int, what: String) -> void:
	eq(party().phase, Party.Phase.END, what + ": the end stays")
	check(big.ending != null, what + ": the champion page is there")
	eq(party().player(1).points, points, what + ": the points")


func _last_next_twice(by_key: bool) -> void:
	await _to_results(true)
	await _calm()
	var at := _centre(big.results_page.next)
	var points := party().player(1).points
	check(points > 0, "the winner has points")
	if by_key:
		_ok()
	else:
		finger(big.get_viewport(), at)
	await settle()
	await _again(at, by_key)
	eq(party().phase, Party.Phase.REWARD, "a second press: the moment stays")
	var go_on_at: Vector2 = await _go_on_after(by_key)
	await _again(go_on_at, by_key)
	_check_champion(points, "a second press")


func test_the_last_next_game_twice_by_ok_leaves_the_champion() -> void:
	await _last_next_twice(true)


func test_the_last_next_game_twice_by_finger_leaves_the_champion() -> void:
	await _last_next_twice(false)


func test_ten_presses_from_the_last_results_leave_the_champion() -> void:
	await _to_results(true)
	await _calm()
	var at := _centre(big.results_page.next)
	var points := party().player(1).points
	for i in 10:
		finger(big.get_viewport(), at)
		tick(150)
		await settle()
	if party().phase == Party.Phase.REWARD:
		await _go_on_after()
	_check_champion(points, "after ten presses")


func test_one_calm_press_works_at_once() -> void:
	await _to_results(true)
	await _calm()
	finger(big.get_viewport(), _centre(big.results_page.next))
	await settle()
	await _go_on_after()
	await _calm(END_CALM)
	finger(big.get_viewport(), _centre(big.ending.again))
	await settle()
	eq(party().phase, Party.Phase.GOAL, "Play again")


func test_results_then_board_a_second_press_stays_on_the_board() -> void:
	await _to_results(false)
	await _calm()
	var at := _centre(big.results_page.next)
	finger(big.get_viewport(), at)
	await settle()
	await _again(at, false)
	eq(party().phase, Party.Phase.REWARD, "a second press: the moment stays")
	var go_on_at: Vector2 = await _go_on_after()
	eq(party().phase, Party.Phase.BOARD, "Go on")
	await _again(go_on_at, false)
	eq(party().phase, Party.Phase.BOARD, "the second press")


func test_new_party_then_back_keeps_the_lobby() -> void:
	await _to_results(true)
	await _calm()
	finger(big.get_viewport(), _centre(big.results_page.next))
	await settle()
	await _go_on_after()
	await _calm(END_CALM)
	var corner := _centre(big.ending.new_party)
	finger(big.get_viewport(), corner)
	await settle()
	eq(party().phase, Party.Phase.LOBBY, "New party")
	await _again(corner, false)
	check(big.host != null and big.lobby != null and not big.title.visible, "the lobby's Back did nothing")


func test_start_on_the_lobby_does_not_press_setups_start() -> void:
	await _lobby_of_one()
	await _calm()
	var at := _centre(seen(big, "Start") as Button)
	finger(big.get_viewport(), at)
	await settle()
	check(big.setup != null, "setup is open")
	await _again(at, false)
	check(big.setup != null, "setup is still open")
	eq(party().phase, Party.Phase.LOBBY, "the party has not started")


func test_more_uncovering_setup_starts_its_wait_again() -> void:
	await _lobby_of_one()
	await press(big, "Start")
	await _calm()
	finger(big.get_viewport(), _centre(seen(big, "More") as Button))
	await settle()
	check(big.more != null, "More is open")
	await _calm()
	finger(big.get_viewport(), _centre(big.more.find_child("Back", true, false) as Button))
	await settle()
	check(big.more == null and big.setup != null, "back on setup")
	finger(big.get_viewport(), _centre(big.setup.find_child("Start", true, false) as Button))
	await settle()
	eq(party().phase, Party.Phase.LOBBY, "Start was swallowed")


func test_keep_playing_twice_does_not_press_next_game() -> void:
	await _to_results(false)
	await _calm()
	party().pause(Party.SCREEN)
	await _calm()
	check(big.pause != null, "paused")
	if big.pause == null:
		return
	var at := _centre(big.pause.keep)
	finger(big.get_viewport(), at)
	await settle()
	check(big.pause == null, "Keep playing")
	await _again(at, false)
	eq(party().phase, Party.Phase.RESULTS, "the results stay")


func test_end_this_party_is_a_new_page() -> void:
	await _to_results(false)
	await _calm()
	party().pause(Party.SCREEN)
	await _calm()
	finger(big.get_viewport(), _centre(big.pause.end))
	await settle()
	check(big.pause.questioning, "the question")
	pictures(1)
	_ok()
	await settle()
	check(big.pause.questioning, "a quick OK did not answer No")
	await _calm()
	_ok()
	await settle()
	check(big.pause != null and not big.pause.questioning, "a calm OK does")


func test_back_on_the_lobby_does_not_press_the_titles_host() -> void:
	await _lobby_of_one()
	await _calm()
	finger(big.get_viewport(), _centre(seen(big, "Back") as Button))
	await settle()
	check(big.host == null and big.title.visible, "on the title")
	finger(big.get_viewport(), _centre(big.title.main))
	await settle()
	check(big.host == null, "Host was swallowed")


func test_a_press_begun_on_the_old_page_does_nothing_on_the_new_one() -> void:
	await _to_results(true)
	await _calm()
	var at := _centre(big.results_page.next)
	_mouse(at, true)
	party().player(1).here = true
	big.host.party_host.ask(Asks.What.NEXT, party().turn)
	await _calm(END_CALM)
	eq(party().phase, Party.Phase.REWARD, "the party moved on")
	_mouse(at, false)
	await settle()
	eq(party().phase, Party.Phase.REWARD, "the release did nothing")


## The press is swallowed ahead of the GUI: the button neither takes it nor gets the focus.
func test_the_guard_comes_before_the_gui() -> void:
	await _to_results(true)
	await _calm()
	finger(big.get_viewport(), _centre(big.results_page.next))
	await settle()
	await _go_on_after()
	pictures(1)
	var heard_it: Array[bool] = [false]
	big.ending.new_party.pressed.connect(func() -> void: heard_it[0] = true)
	finger(big.get_viewport(), _centre(big.ending.new_party))
	check(not heard_it[0], "not pressed")
	check(big.ending.again.has_focus(), "the focus stays")


func test_the_running_race_takes_a_press_at_once() -> void:
	await _lobby_of_one()
	await start_three_games()
	await to_phase(Party.Phase.GAME)
	finger(big.get_viewport(), _centre(big.rally.corner))
	await heard()
	check(big.pause != null, "the race's Pause worked at once")
