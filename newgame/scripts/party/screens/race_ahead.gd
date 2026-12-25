## What a party race needs that can be made before it starts: every car color's two faces and its driver in each pose.
## A rally has one car of each color, whoever plays, so all of it is known on the get-ready card. step() makes one
## small piece, so that a picture that makes one stays short; what was made before is taken as it is.
## Made with `before_card`, it is for an earlier page that stands still: the town, then each car's driver with its
## outlines, one longer step each.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

var _jobs: Array[Callable] = []
## Builds the drivers. Held here: a job bound to it does not keep it alive.
var _drivers := DriverMesh.new(Kit.new(), [] as Array[CarLook])


func _init(before_card := false) -> void:
	if before_card:
		_jobs.append(_town)
	for color in PartyView.SEAT_COLORS:
		var look := PartyView.look_of("", color)
		if before_card:
			_jobs.append(_outlines.bind(look))
			continue
		for happy: bool in [false, true]:
			_jobs.append(Face.paint.bind(Kit.COLORS[color], look.hat, happy))
		for slot in DriverMesh.SLOTS:
			_jobs.append(_drivers.mesh_in.bind(look, slot))


## The pieces still to do.
func left() -> int:
	return _jobs.size()


## One piece; nothing once all are done.
func step() -> void:
	if not _jobs.is_empty():
		var job: Callable = _jobs.pop_front()
		job.call()


static func _town() -> void:
	Scenery.new(Kit.new(), RallyTrack.by_id(RaceSession.TRACK_ID)).keep()


static func _outlines(look: CarLook) -> void:
	Poses.keep(DriverMesh.new(Kit.new(), [look] as Array[CarLook]), look.id)
