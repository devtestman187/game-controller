## One thing that happened to one car in one step.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")

var id: String
var kind: RallyCar.Event


func _init(car_id: String, what: RallyCar.Event) -> void:
	id = car_id
	kind = what
