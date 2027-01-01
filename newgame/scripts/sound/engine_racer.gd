## What the engines need to know of one racer; whoever reads the race keeps it up to date from picture to picture.
extends RefCounted

var id: String
var animal: String
## Its speed over its cruise speed.
var share := 0.0
## At the goal, or the race is over: its engine goes.
var done := false
## It is another screen's: not heard here at all.
var elsewhere := false


func _init(racer_id: String, its_animal: String) -> void:
	id = racer_id
	animal = its_animal
