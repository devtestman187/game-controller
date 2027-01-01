## The computer cars' drivers on the title: the animal of their color, with no hat, laughing as a winner does. Their
## code is not preloaded: title_cars.gd reads it when the cars are built, so that the title's code is in sooner.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const Models := preload("res://scripts/models.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
## The toys on the towers wear these heads (town_toy.gd): read with the drivers, in one go, on the thread.
const DollHead := preload("res://scripts/toys/doll_head.gd")
## The cars themselves come with the drivers: nothing the title preloads may bring them.
const Vehicles := preload("res://scripts/vehicles/vehicle_meshes.gd")
const VehicleTable := preload("res://scripts/vehicles/vehicle_table.gd")
const VehiclePen := preload("res://scripts/vehicles/vehicle_pen.gd")

## Corners round the skull and rings from front to back: the cars are small on the picture, which holds its triangles
## for the animals' ears.
const SKULL_DETAIL := Vector2i(10, 6)


## A pen that holds the body of the vehicle of this color number's animal, for the rest of its car.
static func vehicle(color_index: int) -> Models.Mesher:
	var look := PlayerLook.of_color(color_index)
	var m := VehiclePen.new()
	Vehicles.draw(m, look.animal, look.ink())
	return m


## Where the wheels of that vehicle are, each the shared wheel scaled and set in the car's space.
static func wheels(color_index: int) -> Array[Transform3D]:
	return VehicleTable.of(PlayerLook.of_color(color_index).animal).wheels


## The driver of the car in this color number, its neck as SpeedCars places a driver's.
static func mesh(color_index: int, paint: Material) -> ArrayMesh:
	var look := PlayerLook.of_color(color_index)
	var head := Heads.of(look.animal)
	var color := look.ink()
	var m := Inked.new()
	SpeedCars.add_torso(m, color)
	var from := m.corners()
	m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), SKULL_DETAIL)
	HeadMesh.add(m, head, color)
	HeadMesh.add_details(m, head, color)
	var pen := Pen.new(head)
	Faces.draw(pen, look.face, Today.Face.DELIGHTED)
	m.take(pen)
	m.move(from, Transform3D(Basis.IDENTITY, SpeedCars.HEAD_AT))
	return m.mesh(paint)
