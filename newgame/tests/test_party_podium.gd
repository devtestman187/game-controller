## The Rally's ending in the party's flow: between the race being over and the party's points, with exactly one result
## and the same points as without it, whatever happens in the middle.
extends "res://tests/party_host_case.gd"

const PodiumClock := preload("res://scripts/race/race_podium_clock.gd")

## The brief's 6 s, in pictures of 100 ms, and its 1.2 s.
const ENDING_PICTURES := 60
const SKIP_PICTURES := 12


func _open(count: int, podium_ms := PodiumClock.LENGTH_MS) -> void:
	open_room(count)
	hosting.podium_ms = podium_ms
	to_game()


# Pictures until the race is over; the party must still be in the game then.
func _to_the_line() -> bool:
	for i in MOST_PICTURES:
		if hosting.race.session == null or hosting.race.session.race_over():
			break
		picture()
	var over: bool = hosting.race.session != null and hosting.race.session.race_over()
	check(over, "the race is over")
	return over


func _run_on(count: int) -> void:
	for i in count:
		picture()


# The points a party of `count` has after this race with no ending.
func _plain_points(count: int) -> Array[int]:
	_open(count, 0)
	check(pictures_to(Party.Phase.RESULTS), "results without an ending")
	var out := _points()
	drop_host()
	return out


func _points() -> Array[int]:
	var out: Array[int] = []
	for player in hosting.party.players:
		out.append(player.points)
	return out


func _counted(want: Array[int], what: String) -> void:
	eq(_points(), want, what + ": the points of the race")
	eq(hosting.party.games_played, 1, what + ": one game")


func test_the_clock_runs_six_seconds_and_skips_only_from_1200_ms() -> void:
	var clock := PodiumClock.new()
	clock.step(1100)
	eq([clock.press(), clock.over()], [false, false], "a press at 1.1 s")
	clock.step(100)
	eq([clock.press(), clock.over()], [true, true], "a press at 1.2 s")
	var whole := PodiumClock.new()
	whole.step(5900)
	check(not whole.over(), "5.9 s")
	whole.step(100)
	check(whole.over(), "6.0 s")


func test_the_party_waits_for_the_ending_and_then_gets_one_result() -> void:
	var want := _plain_points(2)
	_open(2)
	if not _to_the_line():
		return
	_run_on(ENDING_PICTURES - 2)
	eq([hosting.party.phase, hosting.party.games_played], [Party.Phase.GAME, 0], "the ending runs")
	_run_on(3)
	eq(hosting.party.phase, Party.Phase.RESULTS, "then the results")
	_run_on(PING_EVERY)
	_counted(want, "time ran out")


func test_a_press_skips_only_after_1200_ms() -> void:
	var want := _plain_points(2)
	_open(2)
	if not _to_the_line():
		return
	_run_on(SKIP_PICTURES - 4)
	check(hosting.podium != null and not hosting.podium.press(), "an early press does nothing")
	picture()
	eq(hosting.party.phase, Party.Phase.GAME, "still the ending")
	_run_on(6)
	check(hosting.podium != null and hosting.podium.press(), "a later press skips")
	picture()
	eq(hosting.party.phase, Party.Phase.RESULTS, "the results at once")
	_counted(want, "skipped")


func test_a_pause_in_the_middle_holds_it_and_going_on_brings_no_count() -> void:
	var want := _plain_points(2)
	_open(2)
	if not _to_the_line():
		return
	_run_on(30)
	check(screen(Asks.What.PAUSE), "paused")
	_run_on(ENDING_PICTURES * 2)
	eq([hosting.party.phase, hosting.party.games_played], [Party.Phase.GAME, 0], "nothing while paused")
	check(screen(Asks.What.GO_ON), "go on")
	eq(hosting.resume_left_ms, 0, "no 3-2-1 after the race")
	_run_on(20)
	eq(hosting.party.phase, Party.Phase.GAME, "some of it was left")
	_run_on(12)
	eq(hosting.party.phase, Party.Phase.RESULTS, "only what was left")
	_counted(want, "paused")


func test_skip_game_in_the_middle_counts_the_race_first() -> void:
	var want := _plain_points(2)
	_open(2)
	if not _to_the_line():
		return
	_run_on(10)
	check(screen(Asks.What.PAUSE), "paused")
	picture()
	eq(hosting.party.phase, Party.Phase.GAME, "still in the game before the skip")
	check(screen(Asks.What.SKIP), "skip game")
	_run_on(3)
	eq(hosting.party.phase, Party.Phase.RESULTS, "the results")
	check(hosting.podium != null and hosting.podium.over(), "its ending is over")
	_counted(want, "skip game")


func test_a_phones_skip_counts_the_race_first() -> void:
	var want := _plain_points(1)
	_open(1)
	if not _to_the_line():
		return
	_run_on(10)
	say_ask(clients[0], "skip")
	_run_on(3)
	eq(hosting.party.phase, Party.Phase.RESULTS, "the results")
	_counted(want, "a phone's skip")


func test_end_party_in_the_middle_counts_the_race_first() -> void:
	var want := _plain_points(2)
	_open(2)
	if not _to_the_line():
		return
	_run_on(10)
	check(screen(Asks.What.END), "end party")
	_run_on(3)
	eq(hosting.party.phase, Party.Phase.END, "the end")
	_counted(want, "end party")


func test_a_player_who_is_away_in_the_middle_changes_nothing() -> void:
	var want := _plain_points(3)
	_open(3)
	if not _to_the_line():
		return
	_run_on(10)
	eq(hosting.party.phase, Party.Phase.GAME, "still in the game before the drop")
	drop(clients[1], 2)
	eq(hosting.party.phase, Party.Phase.GAME, "one away ends nothing")
	_run_on(ENDING_PICTURES)
	eq(hosting.party.phase, Party.Phase.RESULTS, "the results")
	_counted(want, "one away")


func test_a_lone_player_gets_the_ending_too() -> void:
	var want := _plain_points(1)
	_open(1)
	if not _to_the_line():
		return
	_run_on(ENDING_PICTURES - 2)
	eq(hosting.party.phase, Party.Phase.GAME, "the ending runs")
	_run_on(4)
	eq(hosting.party.phase, Party.Phase.RESULTS, "the results")
	_counted(want, "alone")


func test_with_nobody_here_in_the_middle_it_moves_on() -> void:
	var want := _plain_points(1)
	_open(1)
	if not _to_the_line():
		return
	_run_on(10)
	eq(hosting.party.phase, Party.Phase.GAME, "still in the game before the drop")
	drop(clients[0], 1)
	_run_on(3)
	eq([hosting.party.phase, hosting.party.paused], [Party.Phase.RESULTS, false], "moved on")
	check(hosting.podium != null and hosting.podium.over(), "its ending is over")
	_counted(want, "nobody here")
