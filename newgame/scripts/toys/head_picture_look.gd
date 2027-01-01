## Which animal, face and hat a flat head shows. A name that is not a player's to pick becomes the plain one, so a look
## from a newer or broken message still paints.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

var animal: String
var face: String
var hat: String


func _init(look_animal := "bear", look_face := "smile", look_hat := "none") -> void:
	animal = look_animal if PlayerLook.ANIMALS.has(look_animal) else "bear"
	face = look_face if PlayerLook.FACES.has(look_face) else "smile"
	hat = look_hat if CarParts.PICKABLE_HATS.has(look_hat) else CarParts.NO_HAT
