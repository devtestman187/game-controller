## The camera behind and above the player's car. It follows the direction of the road a little ahead, not the car's
## nose, so steering and wall bumps never swing it; it eases, and never turns quickly.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")

const FOV_DEG := 50.0
## Behind the car's place on the road, above the ground and the point looked at ahead of it, in units.
const BACK := 12.0
const HEIGHT := 12.0
const LOOK_ON := 8.0
## The camera looks the way from the car's place to the road this far ahead, or as far as the car gets in this time
## where that is farther: a fast race needs the turn to start sooner.
const AHEAD_TILES := 2.5
const AHEAD_S := 0.8
## Calm for a child: the camera never turns faster, and eases into a turn over about this time.
const MOST_TURN_DEG_PER_S := 75.0
const EASE_S := 0.25

var camera := Camera3D.new()

var _yaw := 0.0
var _time_s := INF


func _init(parent: Node) -> void:
	camera.fov = FOV_DEG
	camera.near = 1.0
	camera.far = 300.0
	parent.add_child(camera)


## `progress` is how far the drawn car is along the road, in tiles, and `time_s` the race's time of that picture; the
## first call, and a time that went back (a new race), start without easing.
func follow(track: RallyTrack, progress: float, cruise: float, time_s: float) -> void:
	# The car's place along the road only: where it is across the road does not move the camera.
	var here: RallyVec = track.point_at(progress)
	# The cruise speed, not the speed of the moment, so that a boost or a bump does not move the aim.
	var there: RallyVec = track.point_at(progress + maxf(AHEAD_TILES, cruise * AHEAD_S))
	var want := atan2(there.y - here.y, there.x - here.x)
	var passed := time_s - _time_s
	if passed < 0.0:
		_yaw = want
	else:
		var most := deg_to_rad(MOST_TURN_DEG_PER_S) * passed
		_yaw += clampf(angle_difference(_yaw, want) * (1.0 - exp(-passed / EASE_S)), -most, most)
	_time_s = time_s
	var way := Map.heading(_yaw)
	var anchor := Map.to_world(track, here.x, here.y)
	var from := anchor - way * BACK + Vector3.UP * HEIGHT
	camera.transform = Transform3D(Basis.looking_at(anchor + way * LOOK_ON - from), from)
