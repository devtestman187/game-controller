## Every points table of the party, and who wins it. Points are only ever added.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")

## Points for the first four places of a Rally; alone, computer cars hold places too.
const PLACE_POINTS: Array[int] = [3, 2, 1, 1]
## Every place after the fourth: the table has four places and a party may have eight.
const LATER_PLACE_POINTS := 1
## Shape Race alone, and one team together: the puzzle finished, or not.
const FINISHED_POINTS := 3
const UNFINISHED_POINTS := 1
## Sides: each player of the winning side, of another side, and of every side in a draw.
const WIN_POINTS := 3
const LOSS_POINTS := 1
const DRAW_POINTS := 2
const AWAY_POINTS := 1
## The last game counts this many times over, the away point too.
const LAST_GAME_TIMES := 2


## What each player gets for one game, by player number. Computer cars get no entry.
static func gains(result: Result, last_game: bool) -> Dictionary[int, int]:
	var gained: Dictionary[int, int] = {}
	if result.skipped:
		return gained
	if result.teams == Result.Teams.SIDES:
		_add_sides(result, gained)
	elif result.teams == Result.Teams.TOGETHER:
		_add_together(result, gained)
	elif result.kind == Result.Game.RALLY:
		_add_places(result, gained)
	else:
		for number in result.places:
			gained[number] = FINISHED_POINTS if result.finished else UNFINISHED_POINTS
	for number in result.away:
		gained[number] = AWAY_POINTS
	if last_game:
		for number: int in gained:
			gained[number] *= LAST_GAME_TIMES
	return gained


## Adds one game's points to the players and returns what was gained.
static func award(players: Array[Player], result: Result, last_game: bool) -> Dictionary[int, int]:
	var gained := gains(result, last_game)
	for player in players:
		if gained.has(player.number):
			player.points += gained[player.number]
	return gained


## The numbers of everybody with the most points: equal points share the win.
static func champions(players: Array[Player]) -> Array[int]:
	var best := 0
	for player in players:
		best = maxi(best, player.points)
	var numbers: Array[int] = []
	for player in players:
		if player.points == best:
			numbers.append(player.number)
	return numbers


## An away player has no place, so whoever came after them moves up.
static func _add_places(result: Result, gained: Dictionary[int, int]) -> void:
	var placed: Array[int] = []
	for number in result.places:
		if not result.away.has(number):
			placed.append(number)
	for place in placed.size():
		if placed[place] != Player.COMPUTER:
			gained[placed[place]] = PLACE_POINTS[place] if place < PLACE_POINTS.size() else LATER_PLACE_POINTS


static func _add_sides(result: Result, gained: Dictionary[int, int]) -> void:
	for side in result.sides.size():
		var points := LOSS_POINTS
		if result.winner == Result.DRAW:
			points = DRAW_POINTS
		elif result.winner == side:
			points = WIN_POINTS
		for number in result.sides[side]:
			gained[number] = points


static func _add_together(result: Result, gained: Dictionary[int, int]) -> void:
	for side in result.sides:
		for number in side:
			gained[number] = FINISHED_POINTS if result.finished else UNFINISHED_POINTS
