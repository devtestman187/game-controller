## The race's 3D world and its camera. It builds the loop once; `update` places what moves from a race session.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const View := preload("res://scripts/speed_view.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const RaceCamera := preload("res://scripts/race/race_camera.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")

## The cars and their shadows by car id.
var cars: Dictionary[String, Node3D] = {}
var shadows: Dictionary[String, Node3D] = {}
var wheels: MultiMeshInstance3D
## Bolts by their place in the track's item list.
var bolts: Dictionary[int, MeshInstance3D] = {}
var rabbit: MeshInstance3D
var sign_post: MeshInstance3D
var ramps: MeshInstance3D
var camera: Camera3D

var _kit := Kit.new()
## The track shown, and the node that holds what stands on it, so that another track's can replace it.
var _track: RallyTrack
var _board: Node3D
var _scenery: Scenery
var _cars: Cars
var _pieces: Pieces
var _whale: Whale
var _camera: RaceCamera
var _drivers: Dictionary[String, MeshInstance3D] = {}
var _poses: Poses
## The race whose drivers are shown.
var _session: RaceSession


## car_scale is the car size picture setting: 1 is the model as drawn.
func _init(car_scale := 1.0) -> void:
	_cars = Cars.new(_kit, car_scale, self)
	cars = _cars.bodies
	shadows = _cars.shadows
	wheels = _cars.wheels
	for id: String in cars:
		_drivers[id] = cars[id].get_node("Driver") as MeshInstance3D
	_build_board(RallyTrack.by_id(RaceSession.TRACK_ID))
	_camera = RaceCamera.new(self)
	camera = _camera.camera
	_light()


func _ready() -> void:
	camera.make_current()


## The car size picture setting, from the next update on.
func set_car_scale(car_scale: float) -> void:
	_cars.resize(car_scale)


## Places everything as the session's race stands now, `step_s` after the last picture.
func update(session: RaceSession, step_s := 0.0) -> void:
	if session.sim.track != _track:
		_build_board(session.sim.track)
	if _whale != null:
		_whale.update(step_s, session, _cars.car_looks())
	_cars.place(session)
	_cars.write()
	_pose_drivers(session, step_s)
	var share := session.draw_share()
	var time_s := session.blend.time_s(session.sim, share)
	_pieces.place(session.sim, RaceSession.PLAYER_ID, time_s)
	# The camera goes by the same place and time as the drawn car, or the car would slide against it.
	var to := session.blend.to_of(RaceSession.PLAYER_ID, session.sim)
	var from := session.blend.from_of(RaceSession.PLAYER_ID, to)
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	_camera.follow(session.sim.track, lerpf(from.distance, to.distance, share), car.cruise, time_s)


## Where the things of the town stand, in tiles.
func scenery_spots() -> Array[Vector2]:
	return _scenery.spots


# Each driver's pose, and the tip and lift that give it life. The first race, shown before its start, builds every
# pose's mesh; a later race only starts plain. A driver looks where the car goes: the face is built toward +Z and the
# car drives toward -Z.
func _pose_drivers(session: RaceSession, step_s: float) -> void:
	if _poses == null:
		_poses = Poses.new(DriverMesh.new(_kit, _cars.car_looks()), session, _drivers)
	elif session != _session:
		_poses.restart(session)
	_session = session
	_poses.update(step_s, session)
	var face := Basis(Vector3.UP, PI).scaled(Vector3.ONE * Cars.DRIVER_SCALE)
	for id in _drivers:
		var motion := _poses.motion_on(_drivers[id])
		_drivers[id].transform = Transform3D(motion.tip() * face,
			SpeedCars.DRIVER_AT + Vector3(0, motion.lift, 0))


func _build_board(track: RallyTrack) -> void:
	if _board != null:
		remove_child(_board)
		_board.queue_free()
	_track = track
	_board = Node3D.new()
	add_child(_board)
	_scenery = Scenery.new(_kit, track)
	ramps = _scenery.build(_board)
	_pieces = Pieces.new(_kit, track, _board)
	bolts = _pieces.bolts
	rabbit = _pieces.rabbit
	sign_post = _pieces.sign_post
	_whale = Whale.for_track(_kit, track, _board)


# The speed scene's sun and sky. No sun shadows: they would draw everything twice, and shade is baked or a blob under
# a car.
func _light() -> void:
	var view := View.new()
	view.build_light(self, false)
	# The speed scene's own camera is not used here.
	view.camera.free()
