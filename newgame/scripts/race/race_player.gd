## One player of a race: whose car it is and in which color.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")

## The car's id in the rules; the host uses the seat's.
var id: String
## The color's index, and the hat: the player's look.
var color: int
var hat: String


## With no hat named it is the color's own.
func _init(player_id: String, color_index := 0, hat_name := "") -> void:
	id = player_id
	color = color_index
	hat = hat_name if hat_name != "" else PlayerLook.of_color(color_index).hat
