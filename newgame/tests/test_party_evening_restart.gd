## The big screen's app is killed in the moment after a game and started again: the board stands, the reward is there
## once, and the party goes on to the next game and its moment.
extends "res://tests/party_evening_trouble_case.gd"


func test_a_restart_in_the_moment_goes_on_to_the_board() -> void:
	await open_big()
	for wanted: String in ["Leo", "Mia"]:
		await add_phone(wanted)
	await setup_page("restart")
	await card_page("restart game 1", 1)
	await race_page("restart game 1")
	await finish_race(places_of(1))
	await results_page("restart game 1")
	await moment_start("restart game 1")
	var won := held_rewards()
	# A Rally gives one reward.
	eq(won.size(), 1, "one reward before")
	var points := party().players.map(func(player: Party.Player) -> int: return player.points)
	await restart_big()
	eq(party().phase, Party.Phase.BOARD, "the board stands")
	eq(held_rewards(), won, "the same player has it, once")
	eq(party().players.map(func(player: Party.Player) -> int: return player.points), points, "the points")
	await board_page("restart")
	await card_page("restart game 2", 2)
	# Driven to the line: a race after a restart must end by itself.
	await race_page("restart game 2")
	await results_page("restart game 2")
	await moment_page("restart game 2")
	eq(held_rewards().size(), 2, "the next game gives one more")
