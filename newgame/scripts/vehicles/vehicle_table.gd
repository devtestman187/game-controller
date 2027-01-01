## Which vehicle an animal drives, and where its parts are. The bodies are in the *_bodies.gd files.
extends RefCounted

const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

## The wind-up key's middle, as on today's car.
const KEY_AT := Vector3(0, 1.0, 2.25)
## The jet's key sits on a post on its nozzle, high enough that the flame shows under it.
const JET_KEY_AT := Vector3(0, 1.62, 1.62)

## Each animal's vehicle as [plain name, its wheels, its key]; a wheel is (x, z, width, radius), the last two against
## today's wheel.
const _OWN: Dictionary[String, Array] = {
	"bear": ["Semi truck", [Vector4(0.97, -1.38, 1.0, 0.86), Vector4(0.97, 0.55, 1.0, 0.86),
		Vector4(0.97, 1.5, 1.0, 0.86)], KEY_AT],
	"cat": ["Electric car", [Vector4(0.97, -1.25, 1.0, 0.95), Vector4(0.97, 1.25, 1.0, 0.95)], KEY_AT],
	"bunny": ["F1 car", [Vector4(0.91, -1.15, 1.1, 0.95), Vector4(0.85, 1.15, 1.4, 1.15)], KEY_AT],
	"dog": ["Car", [Vector4(0.97, -1.25, 1.0, 1.0), Vector4(0.97, 1.25, 1.0, 1.0)], KEY_AT],
	"frog": ["Outboard boat", [Vector4(0.97, -0.35, 0.9, 0.78), Vector4(0.97, 1.0, 0.9, 0.78)], KEY_AT],
	"elephant": ["Tractor", [Vector4(0.78, -1.5, 0.75, 0.75), Vector4(0.91, 0.98, 1.35, 1.75)], KEY_AT],
	"lion": ["Motorcycle", [Vector4(0.0, -1.15, 1.3, 1.55), Vector4(0.76, 1.25, 1.1, 0.95)], KEY_AT],
	"dino": ["Jet car", [Vector4(0.97, -1.05, 0.9, 0.82), Vector4(0.97, 1.15, 0.9, 0.82)], JET_KEY_AT]}


## Whether the animal has a vehicle of its own.
static func has(animal: String) -> bool:
	return _OWN.has(animal)


## The animal's vehicle; today's car for an animal that has none.
static func of(animal: String) -> Vehicle:
	if not has(animal):
		var today: Array[Transform3D] = []
		for at in CarParts.WHEEL_AT:
			today.append(Transform3D(Basis.IDENTITY, at))
		return Vehicle.new("Car", today, KEY_AT, CarParts.DRIVER_AT)
	var row: Array = _OWN[animal]
	var wheels: Array[Transform3D] = []
	var places: Array = row[1]
	for place: Vector4 in places:
		# A place beside the middle is a pair, one each side.
		for x: float in ([0.0] if place.x == 0.0 else [-place.x, place.x]):
			wheels.append(_wheel(x, place))
	var label: String = row[0]
	var key: Vector3 = row[2]
	return Vehicle.new(label, wheels, key, CarParts.DRIVER_AT)


static func _wheel(x: float, place: Vector4) -> Transform3D:
	var radius := place.w
	return Transform3D(Basis.from_scale(Vector3(place.z, radius, radius)),
		Vector3(x, CarParts.WHEEL_RADIUS * radius, place.y))
