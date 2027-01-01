## No part of any vehicle is inside a driver's head, hat or ears, or a winner's raised arms: all 8 animals by the 6
## hats, sat as the phone's race and as the TV's race sit them. Both surfaces are sampled and looked up in one grid.
extends "res://tests/case.gd"

const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")

## The side of a grid cell and the samples' spacing, in car units: nearer than a cell counts as touching.
const CELL := 0.1
const STEP := 0.08
## In the driver's units: under this height is the neck and the seat's room; ears that hang lower reach further out
## from the head's upright middle than the skull's radius 1.
const NECK := 0.7
const PAST_SKULL := 1.05
## Arms and hands reach out past the shoulders.
const PAST_SHOULDERS := 1.1
## Under this height, in car units, is the seat's room: today's car is 1.35 high under its driver, and behind a TV
## driver a lion's mane already hangs down to 0.96, into today's car as into any other.
const LOWEST := 1.5

static var _taken: Array[Dictionary] = []


# The two ways the game sits a driver.
func _seats() -> Array[Transform3D]:
	var face := Basis(Vector3.UP, PI)
	return [Transform3D(face.scaled(Vector3.ONE * Cars.DRIVER_SCALE), CarParts.DRIVER_AT),
		Transform3D(face * Basis(Vector3.RIGHT, -View.CHIN_UP_RAD).scaled_local(Vector3.ONE * View.DRIVER_SCALE),
			CarParts.DRIVER_AT)]


# Sample points over a mesh's triangles, in the mesh's own units.
static func _samples(mesh: ArrayMesh, spacing: float) -> PackedVector3Array:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	for first in range(0, points.size(), 3):
		var a := points[first]
		var b := points[first + 1]
		var c := points[first + 2]
		var n := maxi(1, ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / spacing))
		for i in n + 1:
			for j in n + 1 - i:
				out.append(a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n))
	return out


static func _is_head(p: Vector3) -> bool:
	return p.y > NECK or Vector2(p.x, p.z).length() > PAST_SKULL


static func _is_arm(p: Vector3) -> bool:
	return absf(p.x) > PAST_SHOULDERS


# Marks the cells that the part of a driver's mesh that `keep` accepts takes, sat at `seat`.
static func _take(cells: Dictionary, mesh: ArrayMesh, seat: Transform3D, part: Array) -> void:
	var keep: Callable = part[0]
	var who: String = part[1]
	# The spacing is the grid's in car units.
	for p in _samples(mesh, STEP / seat.basis.get_scale().x):
		if keep.call(p):
			cells[Vector3i((seat * p / CELL).floor())] = who


# The cells every driver takes, one grid a way of sitting, each cell saying whose it is. Made once for both tests.
func _drivers() -> Array[Dictionary]:
	if not _taken.is_empty():
		return _taken
	var none: Array[CarLook] = []
	var maker := DriverMesh.new(Kit.new(), none)
	for seat in _seats():
		var cells := {}
		for i in PlayerLook.ANIMALS.size():
			for hat: String in CarParts.PICKABLE_HATS:
				var who := "%s with %s" % [PlayerLook.ANIMALS[i], hat]
				var look := CarLook.new("c", i, CarParts.worn(hat))
				_take(cells, maker.mesh_in(look, DriverState.Kind.PLAIN), seat, [_is_head, who])
			var bare := CarLook.new("c", i, CarParts.NO_HAT)
			for pose: DriverState.Kind in [DriverState.Kind.GAIN, DriverState.Kind.WIN]:
				var mesh := maker.mesh_in(bare, DriverMesh.slot_of(pose, 0))
				_take(cells, mesh, seat, [_is_arm, "%s's raised arms" % bare.animal])
		_taken.append(cells)
	return _taken


# The skull itself, whole: a part all inside it would cross no surface. The TV's head is the bigger one.
func _in_skull(p: Vector3, seat: Transform3D) -> bool:
	var own := seat.affine_inverse() * p
	return p.y > LOWEST and own.y > NECK and (own - SpeedCars.HEAD_AT).length() < 0.9


func _clear(animal: String) -> void:
	var mesh := Meshes.body_mesh(animal, PlayerColors.of(0))
	var body := PackedVector3Array()
	for p in _samples(mesh, STEP):
		if p.y > LOWEST:
			body.append(p)
	var seats := _seats()
	for s in seats.size():
		var cells: Dictionary = _drivers()[s]
		var hits := {}
		var first: Dictionary[String, Vector3] = {}
		for p in body:
			var cell := Vector3i((p / CELL).floor())
			var who := String(cells.get(cell, "the skull" if _in_skull(p, seats[s]) else ""))
			if who != "":
				hits[who] = int(hits.get(who, 0)) + 1
				first[who] = p
		var said: Array[String] = []
		for who: String in hits.keys().slice(0, 4):
			said.append("%s at %s" % [who, first[who].snappedf(0.01)])
		check(hits.is_empty(), "%s, seat %d: %d met, as %s" % [animal, s, hits.size(), ", ".join(said)])


func test_the_truck_and_the_electric_car_leave_the_driver_room() -> void:
	_clear("bear")
	_clear("cat")


func test_the_f1_car_and_the_car_leave_the_driver_room() -> void:
	_clear("bunny")
	_clear("dog")


func test_the_boat_and_the_tractor_leave_the_driver_room() -> void:
	_clear("frog")
	_clear("elephant")


func test_the_motorcycle_and_the_jet_car_leave_the_driver_room() -> void:
	_clear("lion")
	_clear("dino")
