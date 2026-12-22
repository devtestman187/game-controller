## Something that happened in one step, for sound and effects.
extends RefCounted

## TICK is each new second inside the warning time.
enum Kind { PICKUP, SNAP, WRONG, TICK, TIME_UP, FINISHED }

var kind: Kind
## The index of the piece in the puzzle, or -1 for the clock and the end of the round.
var piece: int


func _init(event_kind: Kind, piece_index: int = -1) -> void:
	kind = event_kind
	piece = piece_index
