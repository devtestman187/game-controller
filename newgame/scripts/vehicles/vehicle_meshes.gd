## The vehicles' bodies, each one surface colored by vertex, made once and kept with the race's other meshes. Their
## wheels are the race's one wheel mesh, set and scaled by vehicle_table.gd.
extends RefCounted

const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")
const Road := preload("res://scripts/vehicles/road_bodies.gd")
const Fast := preload("res://scripts/vehicles/fast_bodies.gd")
const Odd := preload("res://scripts/vehicles/odd_bodies.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")


## The body of this animal's vehicle in this color; today's car, the very mesh the race keeps, for an unknown animal.
static func body_mesh(animal: String, ink: Color) -> ArrayMesh:
	if not Table.has(animal):
		return Kept.mesh([&"car", ink], func() -> ArrayMesh: return SpeedCars.new(Kept.kit()).body_mesh(ink))
	return Kept.mesh([&"vehicle", animal, ink], func() -> ArrayMesh: return _build(animal, ink))


static func _build(animal: String, ink: Color) -> ArrayMesh:
	var m := Pen.new()
	draw(m, animal, ink)
	return m.mesh(Kept.kit().material)


## Adds the animal's body to a pen, for a picture that builds it with other parts; nothing for an unknown animal.
static func draw(m: Pen, animal: String, ink: Color) -> void:
	match animal:
		"bear":
			Road.truck(m, ink)
		"cat":
			Fast.electric(m, ink)
		"bunny":
			Fast.f1(m, ink)
		"dog":
			Road.car(m, ink)
		"frog":
			Odd.boat(m, ink)
		"elephant":
			Road.tractor(m, ink)
		"lion":
			Fast.motorcycle(m, ink)
		"dino":
			Odd.jet(m, ink)
