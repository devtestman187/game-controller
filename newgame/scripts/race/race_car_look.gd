## How one car of a race is told apart: its player's look, and whether a pointer stands over it.
extends "res://scripts/player_look.gd"

const CarLook := preload("res://scripts/race/race_car_look.gd")

## The car's id in the rules.
var id: String
var marked: bool


## With no animal or face named they are the color's own.
func _init(car_id: String, color_index: int, hat_name: String, pointed_at := false) -> void:
	super(color_index, hat_name)
	id = car_id
	marked = pointed_at


## The car of a player who looks like this.
static func of(car_id: String, look: PlayerLook, pointed_at := false) -> CarLook:
	var out := CarLook.new(car_id, look.color, look.hat, pointed_at)
	out.animal = look.animal
	out.face = look.face
	return out
