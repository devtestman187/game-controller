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
var _scenery: Scenery
var _cars: Cars
var _pieces: Pieces
var _camera: RaceCamera


## car_scale is the car size picture setting: 1 is the model as drawn.
func _init(car_scale := 1.0) -> void:
	var track: RallyTrack = RallyTrack.by_id(RaceSession.TRACK_ID)
	_scenery = Scenery.new(_kit, track)
	ramps = _scenery.build(self)
	_cars = Cars.new(_kit, car_scale, self)
	cars = _cars.bodies
	shadows = _cars.shadows
	wheels = _cars.wheels
	_pieces = Pieces.new(_kit, track, self)
	bolts = _pieces.bolts
	rabbit = _pieces.rabbit
	sign_post = _pieces.sign_post
	_camera = RaceCamera.new(self)
	camera = _camera.camera
	_light()


func _ready() -> void:
	camera.make_current()


## The car size picture setting, from the next update on.
func set_car_scale(car_scale: float) -> void:
	_cars.resize(car_scale)


## Places everything as the session's race stands now.
func update(session: RaceSession) -> void:
	_cars.place(session)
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


# The speed scene's sun and sky. No sun shadows: they would draw everything twice, and shade is baked or a blob under
# a car.
func _light() -> void:
	var view := View.new()
	view.build_light(self, false)
	# The speed scene's own camera is not used here.
	view.camera.free()
