## One seat on the grid: who it is and whether a phone or the computer drives it.
extends RefCounted

enum Kind { PHONE, CPU }

## The start_row of a seat on the usual grid: two cars a row, by seat.
const IN_PAIRS := -1

var id: String
var kind: Kind
## On a grid of one car a row, this car's row, 0 in front.
var start_row := IN_PAIRS


func _init(seat_id: String, driven_by := Kind.PHONE) -> void:
	id = seat_id
	kind = driven_by
