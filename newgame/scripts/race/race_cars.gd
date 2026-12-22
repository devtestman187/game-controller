## The race's cars with their drivers, wheels, wind-up keys and ground shadows, placed from the rules' cars. The
## meshes are the speed scene's.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")
const RampEase := preload("res://scripts/race/race_ramp_ease.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")

## How far a jump rises above the straight line from the lip to the ground, in units (the speed scene's).
const JUMP_RISE := 2.2
## Nose up at takeoff and down at landing.
const JUMP_PITCH_RAD := 0.3
## Smaller than in the speed scene, which looks from far off: from close behind, a big head hides the road ahead.
const DRIVER_SCALE := 0.95
## The pointer over the player's car: the crown of their driver's head, and how far over it the pointer's middle is.
## Its point hangs between the ears, 0.16 over the crown: higher up it looks like a thing on the road ahead.
const MARKER_CROWN := Vector3(0, 3.14, SpeedCars.DRIVER_AT.z)
const MARKER_OVER := 0.485
const SHADOW_HEIGHT := 0.11
const KEY_AT := Vector3(0, 1.0, 2.25)
const KEY_TURN_RAD_PER_S := 4.0
## Each car's place in the kit's colors: the player is blue, the computer cars take the next ones. The HUD's map and
## the places card read it too, so a car has one color everywhere.
const COLOR_OF_CAR: Dictionary[String, int] = {RaceSession.PLAYER_ID: 0, "cpu1": 1, "cpu2": 2, "cpu3": 3}

var bodies: Dictionary[String, Node3D] = {}
var shadows: Dictionary[String, Node3D] = {}
var wheels: MultiMeshInstance3D

var _keys: MultiMeshInstance3D
var _marker: MeshInstance3D
var _scale: float
var _eases: Dictionary[String, RampEase] = {}
var _looks: Array[CarLook]


## car_scale is the car size picture setting: 1 is the model as drawn. With no looks named, the cars are those of
## the race for one.
func _init(kit: Kit, car_scale: float, parent: Node, looks: Array[CarLook] = []) -> void:
	_scale = car_scale
	_looks = looks if not looks.is_empty() else _grid_looks()
	var meshes := SpeedCars.new(kit)
	var blank: Array[Transform3D] = []
	blank.resize(_looks.size() * 4)
	blank.fill(Transform3D.IDENTITY)
	wheels = kit.multi(meshes.wheel_mesh(), "Wheels", blank, false, parent)
	_keys = kit.multi(meshes.key_mesh(), "Keys", blank.slice(0, _looks.size()), false, parent)
	var shade := Models.Mesher.new()
	shade.disc(Vector3.ZERO, Vector2(1.5, 1.8), Kit.ROAD.darkened(0.4))
	var shade_mesh := shade.mesh(kit.material)
	for look in _looks:
		var color := Kit.COLORS[look.color]
		var body := kit.instance(meshes.body_mesh(color), look.id, false, parent)
		var driver := kit.instance(meshes.driver_mesh(color, look.hat), "Driver", false, body)
		# Seen from behind, the driver looks where the car goes.
		driver.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * DRIVER_SCALE), SpeedCars.DRIVER_AT)
		bodies[look.id] = body
		_eases[look.id] = RampEase.new()
		shadows[look.id] = kit.instance(shade_mesh, look.id + "Shadow", false, parent)
		if look.marked:
			_mark(kit, body)


# The race for one: the player's car is pointed at.
static func _grid_looks() -> Array[CarLook]:
	var out: Array[CarLook] = []
	for id: String in RaceSession.GRID:
		var color := COLOR_OF_CAR[id]
		out.append(CarLook.new(id, color, SpeedCars.HATS[color], id == RaceSession.PLAYER_ID))
	return out


## How high a car is a share t through its jump, from the lip's height to the ground.
static func flight_height(t: float) -> float:
	return Ramps.HEIGHT * (1.0 - t) + 4.0 * JUMP_RISE * t * (1.0 - t)


## A new car size, from the next place() on.
func resize(car_scale: float) -> void:
	_scale = car_scale


func place(sim: RallySim) -> void:
	for i in _looks.size():
		_place_car(i, sim)


## Moves one car's whole picture along the ground, until the next place(). The rules' car stays where it is.
func shift(id: String, by: Vector3) -> void:
	var i := bodies.keys().find(id)
	bodies[id].position += by
	shadows[id].position += by
	for w in 4:
		_shift_instance(wheels.multimesh, i * 4 + w, by)
	_shift_instance(_keys.multimesh, i, by)


static func _shift_instance(multi: MultiMesh, index: int, by: Vector3) -> void:
	var at := multi.get_instance_transform(index)
	at.origin += by
	multi.set_instance_transform(index, at)


# A pointer over the player's car.
func _mark(kit: Kit, body: Node3D) -> void:
	var m := Models.Mesher.new()
	m.cylinder(Vector3.ZERO, Vector3(0.0, 0.38, 0.65), Color("#ffd23f"), 8)
	m.cylinder(Vector3(0, 0.355, 0), Vector3(0.38, 0.38, 0.06), Kit.WHITE, 8)
	_marker = kit.instance(m.mesh(kit.material), "Marker", false, body)
	_stand_marker(0.0)


# Upright over the head however far the car's nose is up: tipped back, it shows only its cap and looks like a hat.
func _stand_marker(pitch: float) -> void:
	var upright := Basis(Vector3.RIGHT, -pitch)
	_marker.transform = Transform3D(upright, MARKER_CROWN + upright * Vector3(0, MARKER_OVER, 0))


func _place_car(i: int, sim: RallySim) -> void:
	var id := _looks[i].id
	var car: RallyCar = sim.cars[id]
	var yaw := car.heading + (car.drift_nose_offset_rad() if car.drifting() else 0.0)
	var flat := Basis.looking_at(Map.heading(yaw))
	var height := 0.0
	var pitch := 0.0
	if car.airborne():
		var t := car.jump_progress()
		height = flight_height(t)
		pitch = JUMP_PITCH_RAD * (1.0 - 2.0 * t)
		_eases[id].forget()
	else:
		var at := Vector2(car.x, car.y)
		var stance := Ramps.stance(sim.track, at, yaw, absf(SpeedCars.WHEEL_AT[0].z) * _scale)
		height = _eases[id].height(stance.x, at, sim.time_s)
		# The nose comes up with the car.
		pitch = stance.y * (height / stance.x if stance.x > 0.0 else 1.0)
	var basis := flat * Basis(Vector3.RIGHT, pitch)
	var body := bodies[id]
	body.transform = Transform3D(basis.scaled_local(Vector3.ONE * _scale), Map.to_world(car.x, car.y, height))
	if _looks[i].marked:
		_stand_marker(pitch)
	# The shadow lies on what is under the car: the ramp's slope, or in a jump the ground, smaller the higher it flies.
	var shadow := shadows[id]
	var under := 0.0 if car.airborne() else height
	var shrink := clampf(1.0 - height * 0.1, 0.5, 1.0) if car.airborne() else 1.0
	shadow.transform = Transform3D((flat if car.airborne() else basis).scaled_local(Vector3.ONE * _scale * shrink),
		Map.to_world(car.x, car.y, under + SHADOW_HEIGHT))
	var rolled := car.race_distance(sim.track) * Map.UNITS_PER_TILE / SpeedCars.WHEEL_RADIUS
	var spin := Basis(Vector3.RIGHT, -fposmod(rolled, TAU))
	for w in 4:
		wheels.multimesh.set_instance_transform(i * 4 + w,
			body.transform * Transform3D(spin, SpeedCars.WHEEL_AT[w]))
	var wind := Basis(Vector3.BACK, fposmod(sim.time_s * KEY_TURN_RAD_PER_S + i, TAU))
	_keys.multimesh.set_instance_transform(i, body.transform * Transform3D(wind, KEY_AT))
