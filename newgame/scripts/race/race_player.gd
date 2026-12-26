## One player of a race: whose car it is and how their toy looks.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")

## The car's id in the rules; the host uses the seat's.
var id: String
## The player's look, part by part.
var color: int
var hat: String
var animal: String
var face: String


## With no hat, animal or face named it is the color's own.
func _init(player_id: String, color_index := 0, hat_name := "", animal_name := "", face_name := "") -> void:
	id = player_id
	color = color_index
	var own := PlayerLook.of_color(color_index)
	hat = hat_name if hat_name != "" else own.hat
	animal = animal_name if animal_name != "" else own.animal
	face = face_name if face_name != "" else own.face


func look() -> PlayerLook:
	return PlayerLook.new(color, hat, animal, face)
