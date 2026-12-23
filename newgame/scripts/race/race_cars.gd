## The race's cars with their drivers, wheels, wind-up keys and ground shadows, placed from the rules' cars. The
## meshes are the speed scene's.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Pose := preload("res://scripts/race/race_pose.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")
const RampEase := preload("res://scripts/race/race_ramp_ease.gd")
const NoseEase := preload("res://scripts/race/race_nose_ease.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")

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
## Empty when grounds draw what lies under the cars.
var shadows: Dictionary[String, Node3D] = {}
var wheels: MultiMeshInstance3D

var _grounds: Grounds
var _keys: MultiMeshInstance3D
var _marker: MeshInstance3D
var _scale: float
var _eases: Dictionary[String, RampEase] = {}
var _noses: Dictionary[String, NoseEase] = {}
## How far the nose of the car being placed points into its corner.
var _nose_rad := 0.0
var _looks: Array[CarLook]
## The race's time of the picture being placed.
var _time_s := 0.0


## car_scale is the car size picture setting: 1 is the model as drawn. With no looks named, the cars are those of
## the race for one. With grounds named, they draw what lies under the cars; else each car has a shadow of its own.
func _init(kit: Kit, car_scale: float, parent: Node, looks: Array[CarLook] = [], grounds: Grounds = null) -> void:
	_grounds = grounds
	_scale = car_scale
	_looks = looks if not looks.is_empty() else _grid_looks()
	var meshes := SpeedCars.new(kit)
	var blank: Array[Transform3D] = []
	blank.resize(_looks.size() * 4)
	blank.fill(Transform3D.IDENTITY)
	wheels = kit.multi(meshes.wheel_mesh(), "Wheels", blank, false, parent)
	_keys = kit.multi(meshes.key_mesh(), "Keys", blank.slice(0, _looks.size()), false, parent)
	var shade_mesh := Grounds.shade_mesh(kit.material)
	for look in _looks:
		var color := Kit.COLORS[look.color]
		var body := kit.instance(meshes.body_mesh(color), look.id, false, parent)
		var driver := kit.instance(meshes.driver_mesh(color, look.hat), "Driver", false, body)
		# Seen from behind, the driver looks where the car goes.
		driver.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * DRIVER_SCALE), SpeedCars.DRIVER_AT)
		bodies[look.id] = body
		_eases[look.id] = RampEase.new()
		_noses[look.id] = NoseEase.new()
		if _grounds == null:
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


## Each car's color and hat, in the order they were built.
func car_looks() -> Array[CarLook]:
	return _looks


## A new car size, from the next place() on.
func resize(car_scale: float) -> void:
	_scale = car_scale


## Draws every car between the ends of the race's last step, by the time not used yet.
func place(session: RaceSession) -> void:
	var share := session.draw_share()
	var time_s := session.blend.time_s(session.sim, share)
	_time_s = time_s
	for i in _looks.size():
		var id := _looks[i].id
		var to := session.blend.to_of(id, session.sim)
		_place_car(i, session.sim.track, session.blend.from_of(id, to), to, share)


## Moves one car's whole picture along the ground, until the next place(). The rules' car stays where it is.
func shift(id: String, by: Vector3) -> void:
	var i := bodies.keys().find(id)
	bodies[id].position += by
	if _grounds != null:
		_grounds.shift(i, by)
	else:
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


func _place_car(i: int, track: RallyTrack, from: Pose, to: Pose, share: float) -> void:
	var id := _looks[i].id
	_nose_rad = _noses[id].offset(lerpf(from.nose, to.nose, share), _time_s, lerp_angle(from.heading, to.heading, share))
	var flat := Basis.looking_at(Map.heading(_yaw(from, to, share)))
	var at := from.at.lerp(to.at, share)
	var ride := _ride(id, track, from, to, share)
	var body := bodies[id]
	body.transform = Transform3D((flat * Basis(Vector3.RIGHT, ride.y)).scaled_local(Vector3.ONE * _scale),
		Map.to_world(track, at.x, at.y, ride.x))
	if _looks[i].marked:
		_stand_marker(ride.y)
	# The shadow lies on what is under the car: the ramp's slope, or in a jump the ground, smaller the higher it flies.
	var shrink := lerpf(_shrink(from), _shrink(to), share)
	var ground := Transform3D((flat * Basis(Vector3.RIGHT, ride.w)).scaled_local(Vector3.ONE * _scale * shrink),
		Map.to_world(track, at.x, at.y, ride.z + SHADOW_HEIGHT))
	if _grounds != null:
		_grounds.place(i, ground)
	else:
		shadows[id].transform = ground
	var rolled := lerpf(from.distance, to.distance, share) * Map.UNITS_PER_TILE / SpeedCars.WHEEL_RADIUS
	var spin := Basis(Vector3.RIGHT, -fposmod(rolled, TAU))
	for w in 4:
		wheels.multimesh.set_instance_transform(i * 4 + w,
			body.transform * Transform3D(spin, SpeedCars.WHEEL_AT[w]))
	var wind := Basis(Vector3.BACK, fposmod(_time_s * KEY_TURN_RAD_PER_S + i, TAU))
	_keys.multimesh.set_instance_transform(i, body.transform * Transform3D(wind, KEY_AT))


func _yaw(from: Pose, to: Pose, share: float) -> float:
	return lerp_angle(from.heading, to.heading, share) + _nose_rad


# How the car stands, as (height, pitch, shadow's height, shadow's pitch). On the ground at both ends it stands on the
# slope under where it is drawn; with an end in the air it is between the two ends.
func _ride(id: String, track: RallyTrack, from: Pose, to: Pose, share: float) -> Vector4:
	if not from.airborne and not to.airborne:
		var at := from.at.lerp(to.at, share)
		var stance := _stance(track, at, _yaw(from, to, share))
		var height := _eases[id].height(stance.x, at, _time_s)
		# The nose comes up with the car.
		var pitch := stance.y * (height / stance.x if stance.x > 0.0 else 1.0)
		return Vector4(height, pitch, height, pitch)
	# A car in the air is on no slope: the ramp's easing starts over when it is down.
	_eases[id].forget()
	return _end_of(track, from).lerp(_end_of(track, to), share)


# The same four for one end of a step that has a jump in it.
func _end_of(track: RallyTrack, pose: Pose) -> Vector4:
	if pose.airborne:
		var t := pose.jump_progress
		return Vector4(_air_height(t), JUMP_PITCH_RAD * (1.0 - 2.0 * t), 0.0, 0.0)
	var stance := _stance(track, pose.at, pose.heading + _nose_rad)
	return Vector4(stance.x, stance.y, stance.x, stance.y)


func _stance(track: RallyTrack, at: Vector2, yaw: float) -> Vector2:
	return Ramps.stance(track, at, yaw, absf(SpeedCars.WHEEL_AT[0].z) * _scale)


static func _air_height(t: float) -> float:
	return Ramps.HEIGHT * (1.0 - t) + 4.0 * JUMP_RISE * t * (1.0 - t)


static func _shrink(pose: Pose) -> float:
	return clampf(1.0 - _air_height(pose.jump_progress) * 0.1, 0.5, 1.0) if pose.airborne else 1.0
