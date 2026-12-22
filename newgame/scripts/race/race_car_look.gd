## How one car of a race is told apart: its color and hat, and whether a pointer stands over it.
extends RefCounted

## The car's id in the rules.
var id: String
## The car's place in the kit's colors.
var color: int
var hat: String
var marked: bool


func _init(car_id: String, color_index: int, hat_name: String, pointed_at := false) -> void:
	id = car_id
	color = color_index
	hat = hat_name
	marked = pointed_at
