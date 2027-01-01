## What a vehicle is besides its body: its plain name and where the parts that the race places are.
extends RefCounted

## The plain name, as it is said to a child.
var label: String
## Each wheel as the shared wheel mesh scaled and set in the car's space: its width and radius are the scale.
var wheels: Array[Transform3D] = []
## The wind-up key's middle.
var key_at: Vector3
## The driver's neck.
var driver_at: Vector3


func _init(called: String, wheel_places: Array[Transform3D], key: Vector3, driver: Vector3) -> void:
	label = called
	wheels = wheel_places
	key_at = key
	driver_at = driver
