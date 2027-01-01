## Which kind of game is on the screen. The result counts the game as played, so from the results on party.kind() is the
## next game's: there the last result says whose they are.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")

## No game is on the screen.
const NONE := -1


## Its Result.Game number, in the game and under its results; NONE anywhere else.
static func kind(party: Party) -> int:
	if party.phase == Party.Phase.GAME:
		return party.kind()
	if party.phase == Party.Phase.RESULTS and party.last_result != null:
		return party.last_result.kind
	return NONE
