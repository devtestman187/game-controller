## What a vehicle is besides its body: its plain name and where the parts that the race places are.
extends RefCounted

## A car's node carries its vehicle under this name, for what is drawn where its wheels are.
const META := "vehicle"
const CarParts := preload("res://scripts/car_hats_and_places.gd")
## Dirt, smoke and sparks come off this high, just above the foot of a rear wheel.
const THROWN_UP := 0.25

## The plain name, as it is said to a child.
var label: String
## Each wheel as the shared wheel mesh scaled and set in the car's space: its width and radius are the scale.
var wheels: Array[Transform3D] = []
## The wind-up key's middle.
var key_at: Vector3
## The driver's neck.
var driver_at: Vector3
## How far the front and rear axles are ahead of and behind the car's place.
var front_units := 0.0
var back_units := 0.0
## The two rear wheels' middles, the left one first, and their radius.
var rear_hubs: Array[Vector3] = []
var rear_radius := 0.0
## Where the wheels of a third axle are along the car (+Z is back); NAN for a car with two axles.
var middle_z := NAN


func _init(called: String, wheel_places: Array[Transform3D], key: Vector3, driver: Vector3) -> void:
	label = called
	wheels = wheel_places
	key_at = key
	driver_at = driver
	var front := INF
	var back := -INF
	for at in wheels:
		front = minf(front, at.origin.z)
		back = maxf(back, at.origin.z)
	front_units = -front
	back_units = back
	for at in wheels:
		if at.origin.z == back:
			rear_hubs.append(at.origin)
			rear_radius = CarParts.WHEEL_RADIUS * at.basis.get_scale().y
		elif at.origin.z != front:
			middle_z = at.origin.z


## Where a rear wheel throws from, in the car's space: `which` 0 is the left one, and `short` how far ahead of the
## wheel's hind edge.
func behind(which: int, short: float) -> Vector3:
	var hub := rear_hubs[which]
	return Vector3(hub.x, THROWN_UP, hub.z + rear_radius - short)
