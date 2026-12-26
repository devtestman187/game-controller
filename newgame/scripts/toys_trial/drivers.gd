## An animal toy as a driver in Rally's car, for the trial's picture only: the car and torso of today, the animal's
## head and face. The first, today's bear, is Rally's own driver.
extends RefCounted

const Stand := preload("res://scripts/toys_trial/stand.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The driver leans back to face the camera, as in the race.
const LEAN := -0.6


static func car(look: PlayerLook, animal: String, face_name: String) -> Node3D:
	var out := Node3D.new()
	var cars := SpeedCars.new(Kit.new())
	Stand.part(out, cars.body_mesh(look.ink()))
	for at in CarParts.WHEEL_AT:
		Stand.part(out, cars.wheel_mesh(), Transform3D(Basis.IDENTITY, at))
	var seat := Transform3D(Basis(Vector3.RIGHT, LEAN).scaled_local(Vector3.ONE * SpeedCars.DRIVER_SCALE),
		CarParts.DRIVER_AT)
	if animal == "bear":
		Stand.part(out, cars.driver_mesh(look.ink(), look.hat), seat)
		return out
	var torso := Inked.new()
	SpeedCars.add_torso(torso, look.ink())
	Stand.part(out, torso.mesh(Stand.Meshes.material()), seat)
	var head := Stand.head(look, animal, face_name == "angel", Faces.mesh(animal, face_name))
	head.transform = seat * Transform3D(Basis.IDENTITY, SpeedCars.HEAD_AT)
	out.add_child(head)
	return out
