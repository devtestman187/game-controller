## A Shape Race won by nothing but fingers on the phones' own stick, Grab, Turn and Drop: no piece is set by hand.
extends "res://tests/party_shape_whole_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

## The 6 s of the finished picture, in pictures of 100 ms.
const ALIVE_PICTURES := 60


func test_two_phones_one_side_builds_its_picture_and_wins() -> void:
	await _play_and_win(2, 41)


func test_four_phones_two_hands_build_one_picture_and_win() -> void:
	await _play_and_win(4, 7)


func _play_and_win(count: int, seed_value: int) -> void:
	await open_party(count)
	page.host.rng.seed = seed_value
	start_party()
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	rally_to_results()
	past_results(Party.Phase.BOARD)
	screen(Asks.What.NEXT)
	all_ready()
	to_match()
	var side := side_of(0)
	var builders: Array[int] = []
	for at in count:
		if side_of(at) == side:
			builders.append(at)
	var board := game_match().boards[side]
	var puzzle := board.puzzle.id
	# The team takes turns, piece after piece.
	for piece in board.lies.size():
		var at := builders[piece % builders.size()]
		if not carry(at, piece):
			return
		tap_grab(at)
		eq(board.lies[piece].state, Lie.State.LOCKED, "piece %d is in" % piece)
	eq(game_match().phase, Match.Phase.OVER, "the match is over")
	eq([game_match().winner, game_match().why], [side, Match.Why.FULL_BOARD], "this side won with a full board")
	var taken := pictures_taken(Party.Phase.RESULTS)
	# The last drop's own picture already counted the first 100 ms.
	check(taken >= ALIVE_PICTURES - 2 and taken <= ALIVE_PICTURES, "results after 6 s, took %d pictures" % taken)
	go()
	_judge(count, side, puzzle)


func _judge(count: int, side: int, puzzle: String) -> void:
	for at in count:
		var won := side_of(at) == side
		var player := player_at(at)
		eq(party().gains[player.number], 3 if won else 1, "points of phone %d" % at)
		var floor_made: Entry = player.entries[player.entries.size() - 1]
		eq([floor_made.puzzle, floor_made.stars], [puzzle, 3 if won else 1], "floor of phone %d" % at)
		says(phones[at].pages.results, "You won!" if won else "They won", "phone %d" % at)
		var rewards := player.rewards.filter(func(reward: Reward) -> bool: return reward.puzzle == puzzle)
		eq(rewards.size(), 1 if won else 0, "statue of phone %d" % at)
		if won and not rewards.is_empty():
			var statue: Reward = rewards[0]
			eq(statue.kind, Message.REWARD_STATUE, "a statue")
	says(page.results_page, "Left wins!" if side == 0 else "Right wins!", "big screen")
