## The small car of Rally's prize in the town (alone, and riding the gold cup) is the winner's own vehicle.
extends "res://tests/case.gd"

const Cup := preload("res://scripts/town/town_cup.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## Corners are matched to this, in the race's car units.
const GRID := 0.01


func _points(mesh: ArrayMesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _set_of(points: PackedVector3Array) -> Dictionary:
	var out := {}
	for p in points:
		out[Vector3i((p / GRID).round())] = true
	return out


func _missing(all: Dictionary, points: PackedVector3Array) -> int:
	var out := 0
	for p in points:
		var at := Vector3i((p / GRID).round())
		var found := false
		# A corner on the edge of a cell may round to the next one.
		for x: int in [-1, 0, 1]:
			for y: int in [-1, 0, 1]:
				for z: int in [-1, 0, 1]:
					found = found or all.has(at + Vector3i(x, y, z))
		out += int(not found)
	return out


func test_each_animals_car_has_its_vehicles_body_and_wheels() -> void:
	var cup := Cup.new(Kit.new())
	var wheel := _points(SpeedCars.new(Kit.new()).wheel_mesh())
	for i in PlayerLook.ANIMALS.size():
		var animal: String = PlayerLook.ANIMALS[i]
		var look := PlayerLook.new(i, "none", animal)
		var car := _set_of(_points(cup.car(look)))
		eq(_missing(car, _points(Meshes.body_mesh(animal, look.ink()))), 0, animal + ": body corners missing")
		for at in Table.of(animal).wheels:
			eq(_missing(car, at * wheel), 0, "%s: wheel at %s missing" % [animal, at.origin])


# The town's car has no light of its own: a part drawn black to shine in the race would stay black here.
func test_the_jets_flame_in_town_is_yellow_and_orange() -> void:
	var look := PlayerLook.new(7, "none", "dino")
	var mesh := Cup.new(Kit.new()).car(look)
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var found := {}
	var black := 0
	for color in colors:
		found[color.to_html(false)] = true
		black += int(color == Color.BLACK)
	check(found.has("ffe03a") and found.has("ff8a1c"), "no yellow and orange flame")
	eq(black, 0, "black corners")
