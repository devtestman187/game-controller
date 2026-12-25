## How one car of a race is told apart: its color and hat, and whether a pointer stands over it.
extends "res://scripts/player_look.gd"

## The car's id in the rules.
var id: String
var marked: bool


func _init(car_id: String, color_index: int, hat_name: String, pointed_at := false) -> void:
	super(color_index, hat_name)
	id = car_id
	marked = pointed_at
