## The race's 3D world and its camera. It builds the loop once; `update` places what moves from a race session.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const View := preload("res://scripts/speed_view.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const RaceCamera := preload("res://scripts/race/race_camera.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Dirt := preload("res://scripts/race/race_dirt.gd")
const DirtWarmUp := preload("res://scripts/race/race_dirt_warm_up.gd")
const Drift := preload("res://scripts/race/race_drift.gd")
const Sparks := preload("res://scripts/race/race_sparks.gd")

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
var _dirt: Dirt
var _drift: Drift
var _sparks: Sparks
var _warm_up := DirtWarmUp.new()
var _pieces: Pieces
var _whale: Whale
var _camera: RaceCamera
var _above := CameraAbove.new()
## Where Behind last stood the camera, and the pointer as the cars stood it: what a view from above changes.
var _behind: Transform3D
var _marker_stood: Transform3D
var _drivers: Dictionary[String, MeshInstance3D] = {}
var _poses: Poses
## The race whose drivers are shown.
var _session: RaceSession
## The player's car in the rules: the camera follows it.
var _mine: String


## car_scale is the car size picture setting: 1 is the model as drawn. `players` gives the player's look.
func _init(car_scale := 1.0, player_id := RaceSession.PLAYER_ID, players: Array[RacePlayer] = []) -> void:
	_mine = player_id
	_cars = Cars.new(_kit, car_scale * Cars.SMALLER, self, Cars.grid_looks(player_id, players))
	cars = _cars.bodies
	shadows = _cars.shadows
	wheels = _cars.wheels
	for id: String in cars:
		_drivers[id] = cars[id].get_node("Driver") as MeshInstance3D
	add_child(_warm_up)
	_build_board(RallyTrack.by_id(RaceSession.TRACK_ID))
	_camera = RaceCamera.new(self)
	camera = _camera.camera
	_light()
	_sparks = Sparks.new(_kit, self)


func _ready() -> void:
	camera.make_current()


## Near, Far or Behind, and the tilt of the two from above (kept from 45 to 80 degrees). It shows at once, also while
## the race stands behind a panel.
func set_camera_view(view: CameraAbove.View, tilt_deg: float) -> void:
	_above.view = view
	_above.tilt_deg = clampf(tilt_deg, CameraAbove.TILT_LEAST_DEG, CameraAbove.TILT_MOST_DEG)
	if _session != null:
		_stand_camera()


func camera_view() -> CameraAbove.View:
	return _above.view


func camera_tilt_deg() -> float:
	return _above.tilt_deg


## The car size picture setting, from the next update on.
func set_car_scale(car_scale: float) -> void:
	_cars.resize(car_scale * Cars.SMALLER)


## Places everything as the session's race stands now, `step_s` after the last picture.
func update(session: RaceSession, step_s := 0.0) -> void:
	if session.sim.track != _track:
		_build_board(session.sim.track)
	if _whale != null:
		_whale.update(step_s, session, _cars.car_looks())
	_cars.place(session)
	_marker_stood = _marker().transform
	if session != _session:
		_above.restart()
		if _dirt != null:
			_dirt.clear()
			_drift.clear()
	if _dirt != null:
		_dirt.update(session, step_s)
		_drift.update(session, step_s)
	_pose_drivers(session, step_s)
	# After the drivers take the race's events, so the picture that shows a hit shows its look.
	_cars.press(_poses.hits())
	_cars.write()
	var share := session.draw_share()
	var time_s := session.blend.time_s(session.sim, share)
	_pieces.place(session.sim, _mine, time_s)
	# The camera goes by the same place and time as the drawn car, or the car would slide against it.
	var to := session.blend.to_of(_mine, session.sim)
	var from := session.blend.from_of(_mine, to)
	var car: RallyCar = session.sim.cars[_mine]
	var progress := lerpf(from.distance, to.distance, share)
	_camera.follow(session.sim.track, progress, car.cruise, time_s)
	_behind = camera.transform
	_above.follow(session.sim.track, progress, time_s)
	_stand_camera()
	_warm_up.picture(session.countdown_left_s() > 0.0, camera.transform)


func _marker() -> Node3D:
	return cars[_mine].get_node("Marker") as Node3D


# The camera and the pointer for the view that is on, from where the cars were last placed.
func _stand_camera() -> void:
	var car := cars[_mine]
	if _above.view == CameraAbove.View.BEHIND:
		camera.fov = RaceCamera.FOV_DEG
		camera.transform = _behind
		_marker().transform = _marker_stood
	else:
		_above.stand(camera, car.position)
		CameraAbove.lean(_marker(), car, camera.transform.basis)
	if _poses != null:
		_sparks.update(_poses.hits(), cars, camera)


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
			CarParts.DRIVER_AT +Vector3(0, motion.lift, 0))


func _build_board(track: RallyTrack) -> void:
	if _board != null:
		remove_child(_board)
		_board.queue_free()
	_track = track
	_board = Node3D.new()
	add_child(_board)
	_scenery = Scenery.new(_kit, track)
	ramps = _scenery.build(_board)
	_pieces = Pieces.new(_kit, track, _board, true)
	bolts = _pieces.bolts
	rabbit = _pieces.rabbit
	sign_post = _pieces.sign_post
	_whale = Whale.for_track(_kit, track, _board)
	# Only a track with soft edges and walls can throw dirt or leaves; another is not made to carry their pools, nor the
	# drift's.
	var soft := track.edges != null
	_dirt = Dirt.new(_kit, _board, cars) if soft else null
	_drift = Drift.new(_kit, _board, cars) if soft else null
	var shapes: Array[MultiMeshInstance3D] = []
	if soft:
		shapes = _dirt.pools() + _drift.pools()
	_warm_up.make(shapes)


# The speed scene's sun and sky. No sun shadows: they would draw everything twice, and shade is baked or a blob under
# a car.
func _light() -> void:
	var view := View.new()
	view.build_light(self, false)
	# The speed scene's own camera is not used here.
	view.camera.free()
