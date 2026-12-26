## What a Shape Race gives the party, for one player alone or between the sides of a match. No scene.
extends RefCounted

const Result := preload("res://scripts/party/party_result.gd")
const SideResult := preload("res://scripts/party/party_side_result.gd")
const Match := preload("res://scripts/shape/shape_match.gd")


## Alone. puzzle: the id of the puzzle played, which a statue shows.
static func result(number: int, finished: bool, puzzle := "") -> Result:
	var out := Result.new()
	out.puzzle = puzzle
	out.kind = Result.Game.SHAPE_RACE
	out.places.append(number)
	out.finished = finished
	return out


## A match that is over. numbers: the players' numbers in the match's order; side_of: their sides in the same order;
## away: those who are not here now.
static func side_result(numbers: Array[int], side_of: PackedInt32Array, of_match: Match, away: Array[int]) -> SideResult:
	var out := SideResult.new()
	out.kind = Result.Game.SHAPE_RACE
	out.puzzle = of_match.boards[0].puzzle.id
	out.teams = Result.Teams.SIDES if of_match.boards.size() == 2 else Result.Teams.TOGETHER
	for side in of_match.boards.size():
		var of_side := PackedInt32Array()
		for i in numbers.size():
			if side_of[i] == side:
				of_side.append(numbers[i])
		out.sides.append(of_side)
		out.placed.append(of_match.boards[side].placed_count())
	out.pieces = of_match.boards[0].lies.size()
	out.winner = of_match.winner
	out.finished = of_match.why == Match.Why.FULL_BOARD
	out.away = away.duplicate()
	return out
