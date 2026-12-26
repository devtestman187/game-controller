## A toy of Shape Race shown with a named animal and face whatever its look says, for the trial's pictures. Set animal
## and face_name before configure().
extends "res://scripts/shape/worker_toy.gd"

var animal := "bear"
var face_name := "smile"


func configure(look: PlayerLook) -> void:
	var dressed := look.copy()
	dressed.animal = animal
	dressed.face = face_name
	super(dressed)
