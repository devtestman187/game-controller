## Something that happened in one step, for sound and effects.
extends RefCounted

enum Kind { PICKUP, SNAP, WRONG }

var kind: Kind
## The index of the piece in the puzzle.
var piece: int


func _init(event_kind: Kind, piece_index: int) -> void:
	kind = event_kind
	piece = piece_index
