## The drawings of one start, in the order they were drawn: a deal in another tray takes the same ones again and
## draws further only when it needs more.
extends RefCounted

const Try := preload("res://scripts/shape/shape_try.gd")

var rng: RandomNumberGenerator
var tries: Array[Try] = []


func _init(from: RandomNumberGenerator) -> void:
	rng = from
