## What a race needs that can be made before it starts: the town, then every car color's two faces, its driver in each
## pose and their outlines. A rally has one car of each color, whoever plays, so all of it is known on the get-ready
## card. step() makes one small piece, so that a picture that makes one stays short; what was made before is taken as
## it is.
## Made with `before_card`, it is for the pictures with no game on the screen: all of that but the faces.
## Made with `for_one`, it is for the card before the race for one: its cars' drivers in each pose, hats as that race
## wears them, and their outlines.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

var _town := Scenery.new(Kit.new(), RallyTrack.by_id(RaceSession.TRACK_ID))
var _jobs: Array[Callable] = []
## Builds the drivers. Held here: a job bound to it does not keep it alive.
var _drivers := DriverMesh.new(Kit.new(), [] as Array[CarLook])


func _init(before_card := false, for_one := false) -> void:
	var looks: Array[CarLook] = []
	if for_one:
		looks = Cars.grid_looks()
	else:
		for color in PartyView.SEAT_COLORS:
			looks.append(PartyView.look_of("", color))
	for look in looks:
		if not (before_card or for_one):
			for happy: bool in [false, true]:
				_jobs.append(Face.paint.bind(PlayerColors.COLORS[look.color], look.hat, happy))
		for slot in DriverMesh.SLOTS:
			_jobs.append(_drivers.mesh_in.bind(look, slot))
		# After its driver's meshes, which they then only read: a piece each pose, then the car's own.
		for pose in Poses.POSES:
			_jobs.append(_outline.bind(look, pose))
		_jobs.append(_outlines.bind(look))


## The pieces still to do.
func left() -> int:
	return _town.pieces_left() + _jobs.size()


## One piece; nothing once all are done.
func step() -> void:
	if _town.pieces_left() > 0:
		_town.keep_piece()
	elif not _jobs.is_empty():
		var job: Callable = _jobs.pop_front()
		job.call()


static func _outline(look: CarLook, pose: Vector2i) -> void:
	Poses.keep_pose(DriverMesh.new(Kit.new(), [look] as Array[CarLook]), look.id, pose)


static func _outlines(look: CarLook) -> void:
	Poses.keep(DriverMesh.new(Kit.new(), [look] as Array[CarLook]), look.id)
