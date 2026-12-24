## What the row of players is told about one of them.
extends RefCounted

## What stands under the name: nothing, a ready tick, the points, the points with this game's gain, or a crown.
enum Mark { NONE, READY, POINTS, GAIN, CROWN }

var seat: int
## Empty for a car without a name.
var player_name: String
var mark: Mark
var points := 0
var gain := 0
## Gone for now: the face is grey.
var away := false


func _init(at_seat: int, called: String, shows: Mark = Mark.NONE) -> void:
	seat = at_seat
	player_name = called
	mark = shows
