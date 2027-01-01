## The views of the race for one from above, Near and Far. The camera keeps one heading and one height: it looks down
## at a fixed tilt at the car's place on the ground plus an eased way ahead along the road, so that steering, bumps and
## jumps never shake it. It also leans the pointer over the player's car back to face it.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Pointer := preload("res://scripts/race/race_car_pointer.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## BEHIND is race_camera.gd's view; this file only stands the camera for the other two.
enum View { NEAR, FAR, BEHIND }

## 90 degrees would be straight down.
const TILT_START_DEG := 50.0
const TILT_LEAST_DEG := 45.0
const TILT_MOST_DEG := 80.0
const FOV_DEG := 30.0
## Ground seen from the screen's top edge to its bottom edge, at every tilt.
const NEAR_TILES := 7.0
const FAR_TILES := 9.0
## The camera looks this far along the road past the car, and eases to it over about this time.
const AHEAD_TILES := 1.75
## The road this far ahead of the car stays on the screen: a move made for the car itself stops short of losing it.
const ROAD_SEEN_TILES := 2.5
## And stays this many units inside the bottom edge.
const ROAD_IN := 1.0
## A car this near the followed place of the road is on it: half the road, and what a picture stands behind.
const ON_ROAD_TILES := 1.5
const EASE_S := 0.45
## The car stays in view before the look ahead: looking farther down the screen (+z) than this would push the car and
## its pointer off the top edge.
const AHEAD_MOST_DOWN_TILES := 0.8
## To a side the look ahead is short, so that the car keeps near the middle of the screen's width and the HUD has both
## sides. The screen is wider than high, so the road ahead stays in view without it.
const AHEAD_MOST_ASIDE_TILES := 0.65
## Up the screen (-z) the look ahead pushes the car toward the bottom edge, which is nearer the car the flatter the
## tilt: it stops where this much ground, in units at full car size, is left for the wind-up key and the wheels.
const CAR_REACH_DOWN := 2.5
## A car flying off a ramp shows far up the screen, the flatter the tilt the farther: this is how high its pointer then
## counts, in units. The look ahead moves up the screen by the road's ramps, never by the jump, so nothing shakes. It
## reaches from before the lip to past the longest jump, and stops short of losing the road ahead.
const AIR_HIGH := 9.0
const RAMP_BEFORE_TILES := 3.5
const RAMP_AFTER_TILES := Rules.JUMP_TILES_MAX
## The leaned pointer: larger than as built, and lifted up the screen and toward the camera, in units at full car size.
const POINTER_SCALE := 1.25
const POINTER_UP := 0.75
const POINTER_TOWARD := 1.0

var view := View.BEHIND
var tilt_deg := TILT_START_DEG

var _offset := Vector3.ZERO
## 0 away from the ramps, 1 by one; eased as the offset is.
var _by_ramp := 0.0
## Where the road ROAD_SEEN_TILES ahead lies down the screen.
var _road_z := 0.0
## The followed place of the road.
var _here := Vector2.ZERO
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
	var ramp_want := 1.0 if _ramp_near(track, progress) else 0.0
	var seen: RallyVec = track.point_at(progress + ROAD_SEEN_TILES)
	_road_z = Map.to_world(track, seen.x, seen.y).z
	var at := Map.to_world(track, here.x, here.y)
	_here = Vector2(at.x, at.z)
	var passed := time_s - _time_s
	if passed < 0.0:
		_offset = want
		_by_ramp = ramp_want
	else:
		# By the time passed, so that any number of pictures a second looks the same.
		var share := 1.0 - exp(-passed / EASE_S)
		_offset = _offset.lerp(want, share)
		_by_ramp = lerpf(_by_ramp, ramp_want, share)
	_time_s = time_s


static func _ramp_near(track: RallyTrack, progress: float) -> bool:
	for ramp in track.ramps:
		var past := fposmod(progress - ramp.lip_progress + RAMP_BEFORE_TILES, track.length())
		if past <= RAMP_BEFORE_TILES + RAMP_AFTER_TILES:
			return true
	return false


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
	# How far down the screen from the aim the ground at the bottom edge lies.
	var bottom := far * sin(half) / sin(tilt + half)
	# The car's room is cut here, not in follow(): the tilt and view can change behind a panel while the race stands.
	var top := far * sin(half) / sin(tilt - half)
	# By what the room above falls short; 0 at the steeper tilts and in Far.
	var short := maxf(AIR_HIGH / tan(tilt - half) - top, 0.0)
	# For the road ahead it may look as far down as it ever does, though the eased look ahead is not there yet: a car
	# in an outer lane has the road farther from it. Only a car by the followed road has one ahead to keep in view.
	var most := _offset.z
	if Vector2(car_at.x, car_at.z).distance_to(_here) <= ON_ROAD_TILES * Map.UNITS_PER_TILE:
		most = AHEAD_MOST_DOWN_TILES * Map.UNITS_PER_TILE
	var for_road := minf(most, _road_z - car_at.z - bottom + ROAD_IN)
	var z := maxf(maxf(_offset.z - short * _by_ramp, for_road), CAR_REACH_DOWN - bottom)
	var aim := Vector3(car_at.x, 0.0, car_at.z) + Vector3(_offset.x, _offset.y, z)
	camera.fov = FOV_DEG
	camera.transform = Transform3D(basis, aim + basis.z * far)


## Seen from above, the upright pointer would be only its white cap: it is turned to face the view, over the crown of
## the driver's head. `car` and `marker`, its child, keep the car's size.
static func lean(marker: Node3D, car: Node3D, facing: Basis) -> void:
	var size := car.transform.basis.get_scale().x
	var lift := facing.y * (Pointer.MARKER_OVER + POINTER_UP) + facing.z * POINTER_TOWARD
	var at := car.transform * Pointer.crown_of(car) + lift * size
	var wanted := Transform3D(facing.scaled_local(Vector3.ONE * POINTER_SCALE * size), at)
	marker.transform = car.transform.affine_inverse() * wanted
