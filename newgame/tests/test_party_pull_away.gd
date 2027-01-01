## The phone app left for 5 s and for 60 s, by the app's own notifications, through the real pages: back on the page the
## party is on, with its seat, name and points.
extends "res://tests/party_pull_case.gd"

## Pictures of 100 ms: past the big screen's 4 s of silence, and past the lobby's 30 s for a player who is away.
const FIVE_SECONDS := 50
const ONE_MINUTE := 600


## Leo's app goes to the back and returns. A phone runs no frames for an app at the back, and the first frame after it
## carries the whole time away.
func _left_for(leo: Page, frames: int) -> void:
	leo.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	away.append(leo)
	pictures(frames)
	await settle()
	check(mine(leo) == null or not mine(leo).here, "the big screen has given up on the line")
	leo.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	away.erase(leo)
	joining(leo).phone.player.picture(frames * FRAME_MS)
	await until_back(leo)


func test_five_seconds_in_the_lobby_and_in_a_game_change_nothing() -> void:
	var both := await two_in_the_lobby()
	var leo := both[1]
	var before := who()
	await _left_for(leo, FIVE_SECONDS)
	eq(who(), before, "lobby")
	check_lands(leo, "lobby")
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	before = who()
	await _left_for(leo, FIVE_SECONDS)
	eq(who(), before, "game")
	eq([party().phase, party().paused], [Party.Phase.GAME, false], "the game went on")
	check_lands(leo, "game")


func test_the_question_to_end_the_party_is_gone_after_a_lost_line() -> void:
	var both := await two_in_the_lobby()
	var mia := both[0]
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	await press(mia, "PausePhone")
	await press(mia, "End")
	eq(words(mia, "Title"), "End this party?", "asked")
	await drop(mia)
	await come_back(mia)
	eq(words(mia, "Title"), "Mia paused", "the plain page of the moment")
	check(seen(mia, "Yes") == null and seen(mia, "End") != null, "no question, End party as before")


func test_a_minute_in_the_lobby_keeps_the_seat_and_name() -> void:
	var both := await two_in_the_lobby()
	var leo := both[1]
	var seat := client(leo).seat()
	await _left_for(leo, ONE_MINUTE)
	eq([mine(leo).seat, mine(leo).name, party().players.size()], [seat, "Leo", 2], "the same seat and name")
	check_lands(leo, "lobby")


func test_a_minute_in_a_game_and_on_the_points_keeps_everything() -> void:
	var both := await two_in_the_lobby()
	var leo := both[1]
	# One quick lap is over within the minute.
	whole_races(big.host)
	await start_short(both)
	await to_phase(Party.Phase.GAME)
	var seat := client(leo).seat()
	await _left_for(leo, ONE_MINUTE)
	eq([mine(leo).seat, mine(leo).name], [seat, "Leo"], "the same seat and name")
	var race := big.host.party_host.race.session
	check(not race.race_over(), "back while the race is on")
	check_lands(leo, "after a minute from a game")
	# Nobody ends it: the cars drive home, the one that was given back too.
	await to_phase(Party.Phase.RESULTS)
	eq(race.sim.finish_ticks.size(), race.sim.cars.size(), "cars over the line")
	await push(big.results_page.next, "results' Next")
	var before := who()
	check(mine(leo).points > 0, "points to keep")
	await _left_for(leo, ONE_MINUTE)
	eq(who(), before, "numbers, seats, names and points")
	eq(party().phase, Party.Phase.BOARD, "the points wait")
	check_lands(leo, "after a minute on the points")
