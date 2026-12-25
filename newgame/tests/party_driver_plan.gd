## The plan's "Points" for one game's result, worked out apart from party_points.gd, with the plan's table of places.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
## The plan's tables, written out again so that the scripts' own constants are not the expected values.
const PLACES: Array[int] = [3, 2, 1, 1]


static func gains(result: Result, last_game: bool) -> Dictionary[int, int]:
	var due: Dictionary[int, int] = {}
	if result.teams == Result.Teams.SIDES:
		for side in 2:
			for number in result.sides[side]:
				due[number] = 2 if result.winner == Result.DRAW else (3 if result.winner == side else 1)
	elif result.teams == Result.Teams.TOGETHER:
		for number in result.sides[0]:
			due[number] = 3 if result.finished else 1
	elif result.kind == Result.Game.RALLY:
		var place := 0
		for number in result.places:
			if result.away.has(number):
				continue
			if number != Player.COMPUTER:
				due[number] = PLACES[place] if place < PLACES.size() else 1
			place += 1
	else:
		due[result.places[0]] = 3 if result.finished else 1
	for number in result.away:
		due[number] = 1
	if last_game:
		for number: int in due:
			due[number] *= 2
	return due
