## One player of a race: whose car it is and in which color.
extends RefCounted

## The car's id in the rules; the host uses the seat's.
var id: String
## The seat's color index.
var color: int


func _init(player_id: String, color_index := 0) -> void:
	id = player_id
	color = color_index
