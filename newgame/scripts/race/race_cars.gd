## The four cars with their drivers, wheels, wind-up keys and ground shadows, placed from the rules' cars. The meshes
## are the speed scene's.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")

## How far a jump rises above the straight line from the lip to the ground, in units (the speed scene's).
const JUMP_RISE := 2.2
## Nose up at takeoff and down at landing.
const JUMP_PITCH_RAD := 0.3
## Smaller than in the speed scene, which looks from far off: from close behind, a big head hides the road ahead.
const DRIVER_SCALE := 0.95
## Above the tallest driver's hat.
const MARKER_HEIGHT := 4.8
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
var _scale: float


## car_scale is the car size picture setting: 1 is the model as drawn.
func _init(kit: Kit, car_scale: float, parent: Node) -> void:
	_scale = car_scale
	var meshes := SpeedCars.new(kit)
	var blank: Array[Transform3D] = []
	blank.resize(RaceSession.GRID.size() * 4)
	blank.fill(Transform3D.IDENTITY)
	wheels = kit.multi(meshes.wheel_mesh(), "Wheels", blank, false, parent)
	_keys = kit.multi(meshes.key_mesh(), "Keys", blank.slice(0, RaceSession.GRID.size()), false, parent)
	var shade := Models.Mesher.new()
	shade.disc(Vector3.ZERO, Vector2(1.5, 1.8), Kit.ROAD.darkened(0.4))
	var shade_mesh := shade.mesh(kit.material)
	for id: String in RaceSession.GRID:
		var color := Kit.COLORS[COLOR_OF_CAR[id]]
		var body := kit.instance(meshes.body_mesh(color), id, false, parent)
		var driver := kit.instance(meshes.driver_mesh(color, SpeedCars.HATS[COLOR_OF_CAR[id]]), "Driver", false, body)
		# Seen from behind, the driver looks where the car goes.
		driver.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * DRIVER_SCALE), SpeedCars.DRIVER_AT)
		bodies[id] = body
		shadows[id] = kit.instance(shade_mesh, id + "Shadow", false, parent)
	_mark(kit, bodies[RaceSession.PLAYER_ID])


## A new car size, from the next place() on.
func resize(car_scale: float) -> void:
	_scale = car_scale


func place(sim: RallySim) -> void:
	for i in RaceSession.GRID.size():
		_place_car(i, sim)


# A pointer over the player's car.
func _mark(kit: Kit, body: Node3D) -> void:
	var m := Models.Mesher.new()
	m.cylinder(Vector3.ZERO, Vector3(0.0, 0.55, 0.8), Color("#ffd23f"), 8)
	m.cylinder(Vector3(0, 0.48, 0), Vector3(0.6, 0.6, 0.16), Kit.WHITE, 8)
	kit.instance(m.mesh(kit.material), "Marker", false, body).position = Vector3(0, MARKER_HEIGHT, 0)


func _place_car(i: int, sim: RallySim) -> void:
	var id := RaceSession.GRID[i]
	var car: RallyCar = sim.cars[id]
	var height := 0.0
	var pitch := 0.0
	if car.airborne():
		var t := car.jump_progress()
		height = Scenery.RAMP_HEIGHT * (1.0 - t) + 4.0 * JUMP_RISE * t * (1.0 - t)
		pitch = JUMP_PITCH_RAD * (1.0 - 2.0 * t)
	else:
		height = _ramp_height(sim, car)
		if height > 0.0:
			pitch = atan(Scenery.RAMP_HEIGHT / (Scenery.RAMP_TILES * Map.UNITS_PER_TILE))
	var yaw := car.heading + (car.drift_nose_offset_rad() if car.drifting() else 0.0)
	var basis := Basis.looking_at(Map.heading(yaw)) * Basis(Vector3.RIGHT, pitch)
	var body := bodies[id]
	body.transform = Transform3D(basis.scaled_local(Vector3.ONE * _scale), Map.to_world(car.x, car.y, height))
	var shadow := shadows[id]
	shadow.transform = Transform3D(Basis.looking_at(Map.heading(yaw)).scaled_local(
		Vector3.ONE * _scale * clampf(1.0 - height * 0.1, 0.5, 1.0)), Map.to_world(car.x, car.y, SHADOW_HEIGHT))
	var rolled := car.race_distance(sim.track) * Map.UNITS_PER_TILE / SpeedCars.WHEEL_RADIUS
	var spin := Basis(Vector3.RIGHT, -fposmod(rolled, TAU))
	for w in 4:
		wheels.multimesh.set_instance_transform(i * 4 + w,
			body.transform * Transform3D(spin, SpeedCars.WHEEL_AT[w]))
	var wind := Basis(Vector3.BACK, fposmod(sim.time_s * KEY_TURN_RAD_PER_S + i, TAU))
	_keys.multimesh.set_instance_transform(i, body.transform * Transform3D(wind, KEY_AT))


# How high a car on the ground stands because it is on a ramp.
func _ramp_height(sim: RallySim, car: RallyCar) -> float:
	var progress := sim.track.nearest_progress(car.x, car.y)
	for ramp: RampSpec in sim.track.ramps:
		var to_lip := fposmod(ramp.lip_progress - progress, sim.track.length())
		if to_lip < Scenery.RAMP_TILES and sim.track.lateral_offset(car.x, car.y) * ramp.side > 0.0:
			return Scenery.RAMP_HEIGHT * (1.0 - to_lip / Scenery.RAMP_TILES)
	return 0.0
