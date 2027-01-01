## The vehicles in few triangles, for the small cars on the prizes: the same outlines and colors as the full bodies
## (road_bodies.gd, fast_bodies.gd, odd_bodies.gd), with wheels of their own. Loaded by name: the title's houses
## bring house_cups.gd but show no car.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")
const Road := preload("res://scripts/vehicles/light_road.gd")
const Odd := preload("res://scripts/vehicles/light_odd.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## A light wheel's width against its scale, in the race's car units, and its corners: more for a big wheel, which
## would show them.
const WHEEL_WIDE := 0.5
const SIDES := 7
const SIDES_BIG := 9
const BIG_RADIUS := 0.7
## The tractor's back wheels on a prize, against its full ones: at full size they reach into the toy's larger ears.
const REAR_TRACTOR := 0.78


## The animal's body and its wheels, placed as vehicle_table.gd says, in the race's car units.
static func add(m: Models.Mesher, animal: String, ink: Color) -> void:
	body(m, animal, ink)
	var p := Pen.new()
	for at in Table.of(animal).wheels:
		_wheel(p, _smaller(at) if animal == "elephant" and at.origin.z > 0.0 else at)
	m.add_shifted(p)


## An animal without a vehicle of its own gets the round car.
static func body(m: Models.Mesher, animal: String, ink: Color) -> void:
	var p := Pen.new()
	match animal:
		"bear":
			Road.truck(p, ink)
		"cat":
			Road.electric(p, ink)
		"bunny":
			Road.f1(p, ink)
		"frog":
			Odd.boat(p, ink)
		"elephant":
			Odd.tractor(p, ink)
		"lion":
			Odd.motorcycle(p, ink)
		"dino":
			Odd.jet(p, ink)
		_:
			Road.car(p, ink)
	m.add_shifted(p)


# A wheel shrunk about the point where it meets the road, so that it still stands on it.
static func _smaller(at: Transform3D) -> Transform3D:
	var size := at.basis.get_scale() * Vector3(1, REAR_TRACTOR, REAR_TRACTOR)
	return Transform3D(Basis.from_scale(size), Vector3(at.origin.x, at.origin.y * REAR_TRACTOR, at.origin.z))


# A dark tire, closed at both ends as the far wheels are seen from inside, with a pale hub on its outer side; a wheel
# in the middle has one on each side.
static func _wheel(m: Pen, at: Transform3D) -> void:
	var size := at.basis.get_scale()
	var radius := CarParts.WHEEL_RADIUS * size.y
	var half := Vector3(WHEEL_WIDE * size.x * 0.5, 0, 0)
	var sides := SIDES_BIG if radius > BIG_RADIUS else SIDES
	var middle := at.origin
	Road.tube(m, [middle - half, middle + half], Vector2(radius, radius), Kit.INK, sides)
	for side: float in [-1.0, 1.0]:
		var face := middle + half * side
		Road.cap(m, face, Vector3(side, 0, 0), Vector2(radius, sides), Kit.INK)
		if is_zero_approx(middle.x) or side == signf(middle.x):
			Road.cap(m, face + Vector3(0.02 * side, 0, 0), Vector3(side, 0, 0), Vector2(radius * 0.52, 6), Kit.CREAM)
