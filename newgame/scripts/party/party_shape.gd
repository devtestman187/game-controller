## What a Shape Race for one player gives the party: the puzzle was finished in time, or not. No scene.
extends RefCounted

const Result := preload("res://scripts/party/party_result.gd")


static func result(number: int, finished: bool) -> Result:
	var out := Result.new()
	out.kind = Result.Game.SHAPE_RACE
	out.places.append(number)
	out.finished = finished
	return out
