## Who is given a reward for a game, and which. Pure: a result goes in, rewards by player number come out.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")


## What one game earned, by player number. A player who was away earns nothing, computer cars never do, and the last
## game earns no more than any other.
static func earned(result: Result) -> Dictionary[int, Reward]:
	var won: Dictionary[int, Reward] = {}
	if result.skipped:
		return won
	if Kinds.has_places(result.kind):
		_add_rally(result, won)
	else:
		_add_statues(result, won)
	return won


## Adds one game's rewards to the players; the numbers of those who got one.
static func give(players: Array[Player], result: Result) -> Array[int]:
	var won := earned(result)
	var given: Array[int] = []
	for player in players:
		if won.has(player.number):
			player.rewards.append(won[player.number])
			given.append(player.number)
	return given


## One reward, for the first player who was not away: the cup for place 1, the small car behind a computer car.
static func _add_rally(result: Result, won: Dictionary[int, Reward]) -> void:
	var behind_computer := false
	for number in result.places:
		if number == Player.COMPUTER:
			behind_computer = true
		elif not result.away.has(number):
			won[number] = Reward.new(Message.REWARD_CAR if behind_computer else Message.REWARD_CUP)
			return


## A statue for each winner: of the winning side, or with no sides everybody who finished the puzzle.
static func _add_statues(result: Result, won: Dictionary[int, Reward]) -> void:
	var winners: Array[int] = []
	if result.teams == Result.Teams.SIDES:
		if result.winner != Result.DRAW:
			winners.assign(result.sides[result.winner])
	elif result.finished and result.teams == Result.Teams.TOGETHER:
		for side in result.sides:
			for number in side:
				winners.append(number)
	elif result.finished:
		winners.assign(result.places)
	for number in winners:
		if not result.away.has(number):
			won[number] = Reward.new(Message.REWARD_STATUE, Kinds.prize_word(result))
