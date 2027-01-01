## A Shape Race that is decided counts, also when "Skip this game" or "End party" cuts short the look at its boards: the
## points, the floor, the statue and the pages after it are those of a look that runs out by itself. Before it is
## decided, leaving it gives nobody anything.
extends "res://tests/party_shape_whole_case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const PartySave := preload("res://scripts/party/party_save.gd")

## The Rally before gives these for its places, in the party's player order.
const RALLY_POINTS: Array[int] = [3, 2, 1]
## Pictures of the look before somebody skips: 0.5 s, inside the short look of 1.5 s too.
const INTO_LOOK := 5
## 3 s into the look at a finished picture, where its evening is dark.
const TO_DUSK := 30
## Pictures of the moment before its words are read: 2 s.
const INTO_MOMENT := 20

## The picture of the match that was decided, kept as the match itself goes with the game.
var _puzzle := ""


# --- Ways out of the game.


func _screen_skips() -> void:
	page.go_back()
	go()
	page.pause.skip.pressed.emit()
	go()


func _leader_skips() -> void:
	tap(0, "pause")
	phones[0].pages.pause.skip.pressed.emit()
	go()


func _screen_ends() -> void:
	page.go_back()
	go()
	page.pause.end.pressed.emit()
	page.pause.yes.pressed.emit()
	go()


func _leader_ends() -> void:
	tap(0, "pause")
	phones[0].pages.pause.end.pressed.emit()
	phones[0].pages.pause.yes.pressed.emit()
	go()


func _nobody_skips() -> void:
	pictures_to(Party.Phase.RESULTS)


# --- Ways to decide the match.


## The side of phone 0 finishes the picture, and the look at it has begun.
func _won() -> void:
	var side := side_of(0)
	fill(side, game_match().boards[side].lies.size())
	_look_begins()


func _time_up() -> void:
	game_match().time_left_s = 0.01
	_look_begins()


func _look_begins() -> void:
	_puzzle = game_match().boards[0].puzzle.id
	for i in INTO_LOOK:
		picture()
	eq(game_match().phase, Match.Phase.OVER, "the match is decided")
	eq(party().phase, Party.Phase.GAME, "its boards are still looked at")


# --- What the party gave.


## `stars` and `statues` by phone: each tower has one more floor, of this picture, and the points are added once.
func _counted(stars: Array[int], statues: Array[int], what: String) -> void:
	eq(party().games_played, 2, what + ": games played")
	for at in phones.size():
		var player := player_at(at)
		var who := "%s: phone %d" % [what, at]
		eq(player.points, RALLY_POINTS[place_of(at)] + stars[at], who + " has points")
		eq(player.entries.size(), 2, who + " has floors")
		var floor_of := player.entries[-1]
		eq([floor_of.puzzle, floor_of.stars, floor_of.double], [_puzzle, stars[at], false], who + "'s new floor")
		var won := player.rewards.filter(func(reward: RefCounted) -> bool: return str(reward.get("puzzle")) == _puzzle)
		eq(won.size(), statues[at], who + "'s statues")


## Nobody has more than the Rally gave.
func _gave_nothing(what: String) -> void:
	for i in party().players.size():
		var player := party().players[i]
		eq([player.points, player.entries.size()], [RALLY_POINTS[i], 1], "%s: player %d" % [what, i])


# --- The tests.


func test_skipped_by_the_big_screen_inside_the_look_a_won_race_counts() -> void:
	await to_shape_match(2)
	_won()
	_screen_skips()
	eq([party().phase, party().paused], [Party.Phase.RESULTS, false], "its results")
	shows(["shape", "results"], ["results"], "after the skip")
	_counted([3, 1], [1, 0],"skipped")


func test_skipped_by_the_leaders_phone_inside_the_look_a_won_race_counts() -> void:
	await to_shape_match(2)
	_won()
	_leader_skips()
	eq(party().phase, Party.Phase.RESULTS, "its results")
	_counted([3, 1], [1, 0],"skipped")


func test_party_ended_inside_the_look_keeps_what_the_race_gave() -> void:
	for ends: Callable in [_screen_ends, _leader_ends]:
		await to_shape_match(2)
		_won()
		ends.call()
		eq(party().phase, Party.Phase.END, "the end")
		_counted([3, 1], [1, 0], str(ends.get_method()))
		unmount()


func test_a_draw_skipped_inside_its_look_gives_two_each_and_no_statue() -> void:
	await to_shape_match(2)
	fill(0, 1)
	fill(1, 1)
	_time_up()
	_screen_skips()
	eq(party().phase, Party.Phase.RESULTS, "its results")
	says(page.results_page, "Draw!", "big screen")
	_counted([2, 2], [0, 0],"a draw")


## Together: 3 each and a statue each for the finished picture, 1 each and none for an unfinished one.
func test_one_team_skipped_inside_the_look_gets_what_it_built() -> void:
	for finished: bool in [true, false]:
		SetupFile.new().set_one_team(true)
		await to_shape_match(3)
		eq(game_match().boards.size(), 1, "one board")
		if finished:
			_won()
		else:
			_time_up()
		_screen_skips()
		eq(party().phase, Party.Phase.RESULTS, "its results")
		if finished:
			_counted([3, 3, 3], [1, 1, 1], "finished")
		else:
			_counted([1, 1, 1], [0, 0, 0], "not finished")
		unmount()


func test_left_before_it_is_decided_the_race_gives_nobody_anything() -> void:
	for leaves: Callable in [_screen_skips, _leader_skips, _screen_ends]:
		await to_shape_match(2)
		# One piece short of the whole picture.
		var side := side_of(0)
		fill(side, game_match().boards[side].lies.size() - 1)
		picture()
		eq(game_match().phase, Match.Phase.PLAYING, "not decided")
		leaves.call()
		var to := Party.Phase.END if leaves == _screen_ends else Party.Phase.BOARD
		eq(party().phase, to, str(leaves.get_method()))
		_gave_nothing(str(leaves.get_method()))
		unmount()


func test_a_look_that_runs_out_by_itself_counts_once() -> void:
	await to_shape_match(2)
	_won()
	var saves: Array[int] = [0]
	party().save_due.connect(func() -> void: saves[0] += 1)
	_nobody_skips()
	go(INTO_MOMENT)
	eq(saves[0], 1, "saved once")
	_counted([3, 1], [1, 0],"by itself")


## The big screen and the leader press in the same turn: the later press finds the results, which are not skipped.
func test_two_skips_at_once_count_once() -> void:
	await to_shape_match(2)
	_won()
	var turn := party().turn
	check(page.host.party_host.ask(Asks.What.SKIP, turn), "the first is taken")
	check(not page.host.party_host.ask(Asks.What.SKIP, turn), "the second is late")
	check(not page.host.party_host.ask(Asks.What.SKIP, party().turn), "and the results take none")
	go()
	eq(party().phase, Party.Phase.RESULTS, "its results")
	_counted([3, 1], [1, 0],"twice")


## Nobody is left to go on after a pause, so the party takes the result at once, as it does in the Rally's ending. Who
## leaves during the look was there for the whole race.
func test_everybody_gone_inside_the_look_the_race_counts() -> void:
	await to_shape_match(2)
	_won()
	leave(0)
	leave(1)
	eq([party().phase, party().paused], [Party.Phase.RESULTS, false], "its results")
	back(0)
	back(1)
	_counted([3, 1], [1, 0], "all gone")


## The system may close the big screen's app there, so the race is counted and saved first. Back again, the results are
## there, paused until somebody goes on.
func test_the_host_in_the_background_inside_the_look_counts_and_saves_the_race_once() -> void:
	await to_shape_match(2)
	_won()
	var saves: Array[int] = [0]
	party().save_due.connect(func() -> void: saves[0] += 1)
	page.host.party_host.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	eq([party().phase, party().paused, saves[0]], [Party.Phase.RESULTS, true, 1], "counted, waiting and saved")
	page.host.party_host.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	go()
	check(party().paused, "still waits")
	screen(Asks.What.GO_ON)
	shows(["shape", "results"], ["results"], "back again")
	_counted([3, 1], [1, 0], "in the background")
	eq(saves[0], 1, "saved once")


## Not only asked for: the file itself holds the race when the notification returns, as no picture may follow it.
func test_the_saved_file_holds_the_race_before_the_system_may_close_the_app() -> void:
	await to_shape_match(2)
	_won()
	eq(_in_file(), [1, RALLY_POINTS[0] + RALLY_POINTS[1]], "in the look: the Rally alone")
	page.host.party_host.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	# The Shape Race gives 3 and 1.
	eq(_in_file(), [2, RALLY_POINTS[0] + RALLY_POINTS[1] + 3 + 1], "both games")


## The saved file's games played and everybody's points together; empty when there is no whole file.
func _in_file() -> Array[int]:
	var data := SavedJson.read(page.host.party_host.save_path, PartySave.VERSION)
	if data.is_empty():
		return []
	var points := 0
	var saved: Array = data["players"]
	for player: Dictionary in saved:
		points += int(player["points"])
	return [int(data["played"]), points]


## The evening of the finished picture is over under the results, as when nobody skips.
func test_skipped_at_dusk_the_results_stand_over_the_day() -> void:
	await to_shape_match(2)
	var day := _sky()
	_won()
	for i in TO_DUSK - INTO_LOOK:
		picture()
	check(_sky().is_equal_approx(Evening.SKY_DUSK), "dusk at 3 s: %s" % _sky())
	_screen_skips()
	shows(["shape", "results"], ["results"], "after the skip")
	check(_sky().is_equal_approx(day), "the day is back: %s" % _sky())


func _sky() -> Color:
	var found := child("ShapePlace").find_children("*", "WorldEnvironment", true, false)
	return (found[0] as WorldEnvironment).environment.background_color


func test_the_pages_after_a_skip_are_those_without_it() -> void:
	var seen: Array[Dictionary] = []
	for leaves: Callable in [_nobody_skips, _screen_skips]:
		await to_shape_match(2)
		_won()
		leaves.call()
		go()
		seen.append(_seen_to_the_board())
		unmount()
	for what: String in seen[0]:
		eq(seen[1][what], seen[0][what], what)


## What the rules and every page say from the results to the board.
func _seen_to_the_board() -> Dictionary:
	eq(party().phase, Party.Phase.RESULTS, "at the results")
	var out := {"gains": party().gains.duplicate(), "rewarded": party().rewarded.duplicate(), "results": _all_words()}
	go(FRESH_PICTURES)
	screen(Asks.What.NEXT)
	shows(["reward"], ["reward"], "the moment")
	go(INTO_MOMENT)
	out["moment"] = _all_words()
	pictures_to(Party.Phase.BOARD)
	out["board"] = _all_words()
	return out


func _all_words() -> Array:
	var out: Array = [words(page)]
	for phone in phones:
		out.append(words(phone))
	return out
