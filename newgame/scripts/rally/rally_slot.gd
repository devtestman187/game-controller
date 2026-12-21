## One seat on the grid: who it is and whether a phone or the computer drives it.
extends RefCounted

enum Kind { PHONE, CPU }

var id: String
var kind: Kind


func _init(seat_id: String, driven_by := Kind.PHONE) -> void:
	id = seat_id
	kind = driven_by
