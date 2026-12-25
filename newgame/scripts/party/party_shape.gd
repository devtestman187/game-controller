## What a Shape Race for one player gives the party: the puzzle was finished in time, or not. No scene.
extends RefCounted

const Result := preload("res://scripts/party/party_result.gd")


## puzzle: the id of the puzzle played, which a statue shows.
static func result(number: int, finished: bool, puzzle := "") -> Result:
	var out := Result.new()
	out.puzzle = puzzle
	out.kind = Result.Game.SHAPE_RACE
	out.places.append(number)
	out.finished = finished
	return out
