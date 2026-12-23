## The views of the race for one from above, Near and Far. The camera keeps one heading and one height: it looks down
## at a fixed tilt at the car's place on the ground plus an eased way ahead along the road, so that steering, bumps and
## jumps never shake it. It also leans the pointer over the player's car back to face it.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Cars := preload("res://scripts/race/race_cars.gd")

## BEHIND is race_camera.gd's view; this file only stands the camera for the other two.
enum View { NEAR, FAR, BEHIND }

## 90 degrees would be straight down.
const TILT_START_DEG := 50.0
const TILT_LEAST_DEG := 40.0
const TILT_MOST_DEG := 80.0
const FOV_DEG := 30.0
## Ground seen from the screen's top edge to its bottom edge, at every tilt.
const NEAR_TILES := 7.0
const FAR_TILES := 9.0
## The camera looks this far along the road past the car, and eases to it over about this time.
const AHEAD_TILES := 1.75
const EASE_S := 0.45
## The car stays in view before the look ahead: looking farther down the screen (+z) than this would push the car and
## its pointer off the top edge, and farther to a side would push it off a 4:3 screen.
const AHEAD_MOST_DOWN_TILES := 0.8
const AHEAD_MOST_ASIDE_TILES := 1.5
## The leaned pointer: larger than as built, and lifted up the screen and toward the camera, in units at full car size.
const POINTER_SCALE := 1.25
const POINTER_UP := 0.75
const POINTER_TOWARD := 1.0

var view := View.BEHIND
var tilt_deg := TILT_START_DEG

var _offset := Vector3.ZERO
var _time_s := INF


## `progress` is how far the drawn car is along the road, in tiles, and `time_s` the race's time of that picture; the
## first call, a call after restart() and a time that went back start without easing.
func follow(track: RallyTrack, progress: float, time_s: float) -> void:
	var here: RallyVec = track.point_at(progress)
	var there: RallyVec = track.point_at(progress + AHEAD_TILES)
	var want := Map.to_world(track, there.x, there.y) - Map.to_world(track, here.x, here.y)
	var aside := AHEAD_MOST_ASIDE_TILES * Map.UNITS_PER_TILE
	want.x = clampf(want.x, -aside, aside)
	want.z = minf(want.z, AHEAD_MOST_DOWN_TILES * Map.UNITS_PER_TILE)
	var passed := time_s - _time_s
	if passed < 0.0:
		_offset = want
	else:
		# By the time passed, so that any number of pictures a second looks the same.
		_offset = _offset.lerp(want, 1.0 - exp(-passed / EASE_S))
	_time_s = time_s


func restart() -> void:
	_time_s = INF


## Puts the camera where `view`, Near or Far, sees the car standing at `car_at`.
func stand(camera: Camera3D, car_at: Vector3) -> void:
	var tiles := FAR_TILES if view == View.FAR else NEAR_TILES
	var tilt := deg_to_rad(tilt_deg)
	var half := deg_to_rad(FOV_DEG * 0.5)
	# The ground between the top and bottom rays of a camera this far off along its view is exactly the tiles asked.
	var far := tiles * Map.UNITS_PER_TILE * sin(tilt - half) * sin(tilt + half) / (sin(tilt) * sin(2.0 * half))
	var basis := Basis(Vector3.RIGHT, -tilt)
	var aim := Vector3(car_at.x, 0.0, car_at.z) + _offset
	camera.fov = FOV_DEG
	camera.transform = Transform3D(basis, aim + basis.z * far)


## Seen from above, the upright pointer would be only its white cap: it is turned to face the view, over the crown of
## the driver's head. `car` and `marker`, its child, keep the car's size.
static func lean(marker: Node3D, car: Node3D, facing: Basis) -> void:
	var size := car.transform.basis.get_scale().x
	var lift := facing.y * (Cars.MARKER_OVER + POINTER_UP) + facing.z * POINTER_TOWARD
	var at := car.transform * Cars.MARKER_CROWN + lift * size
	var wanted := Transform3D(facing.scaled_local(Vector3.ONE * POINTER_SCALE * size), at)
	marker.transform = car.transform.affine_inverse() * wanted
