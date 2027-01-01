## A party of three in which the winner's phone goes away: during a game, then during the moment after one, and comes
## back each time. Every page is checked while it is gone.
extends "res://tests/party_evening_trouble_case.gd"


func test_the_winner_goes_away_during_a_game_and_during_a_moment() -> void:
	await open_big()
	# The first car home goes away for the 4 s after which a phone counts as gone, and the others must still drive.
	whole_races(big.host)
	for wanted: String in ["Leo", "Mia", "Sam"]:
		await add_phone(wanted)
	await setup_page("leaver")
	await _gone_during_game_1()
	await _gone_during_the_moment_of_game_2()
	await finish_race(places_of(3))
	await results_page("leaver game 3")
	await moment_page("leaver game 3")
	await end_page("leaver")
	eq(held_rewards().size(), 3, "three games, three rewards")


## The first car in goes away while the others still drive, and is back before game 2.
func _gone_during_game_1() -> void:
	await card_page("leaver game 1", 1)
	if not await to_phase(Party.Phase.GAME):
		return
	for slower: Page in phones.slice(1):
		_hold_left(slower)
	var number := first_player_in()
	var phone := phone_of(number)
	var gone := await leave(phone)
	check(not big.host.party_host.race.session.race_over(), "the others still drive as the phone counts as gone")
	await results_page("leaver game 1")
	check(party().rewarded.has(number), "the win of the gone player is kept")
	await moment_page("leaver game 1")
	eq(gone.rewards.size(), 1, "the gone player has the trophy")
	await board_page("leaver game 1")
	await come_back(phone, gone)


## A finger that stays on the left half of this phone's race: its car scrapes round and is home long after one that is
## left to go straight, which the help turns along the road.
func _hold_left(phone: Page) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(PHONE_SIZE) * Vector2(0.25, 0.5)
	touch.pressed = true
	phone.get_viewport().push_input(touch)
	check(joining(phone).phone.player.race.x() < 0.0, "the phone steers left")


## The winner goes away while the moment shows, and is back while game 3 runs.
func _gone_during_the_moment_of_game_2() -> void:
	await card_page("leaver game 2", 2)
	await race_page("leaver game 2")
	await finish_race(places_of(2))
	await results_page("leaver game 2")
	await moment_start("leaver game 2")
	var winner: int = party().rewarded[0]
	var winner_phone := phone_of(winner)
	var winner_player := await leave(winner_phone)
	left_in_moment = winner_player
	await check_moment("leaver game 2, winner gone")
	left_in_moment = null
	await press(big, "GoOn")
	await rebuilt()
	await board_page("leaver game 2")
	await card_page("leaver game 3", 3)
	await race_page("leaver game 3")
	await come_back(winner_phone, winner_player)
