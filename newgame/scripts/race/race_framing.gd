## The big screen's framing of a party race: the camera stands so that a car anywhere on the loop, with its driver, hat
## and disc, on a ramp or in a jump, stays clear of every screen edge; and it says how far a car's picture may be drawn
## aside before it leaves that frame.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const View := preload("res://scripts/speed_view.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")

## Many TVs cut up to this share of the screen's height off each edge; nothing of a car comes nearer to an edge.
const MARGIN := 0.05
## A little more, for places and headings between those the frame is worked out from.
const SPARE := 0.004
## Places round the loop and headings of a car that the frame is worked out from.
const PLACES := 192
const HEADINGS := 16
## A car's nose is level, up in a jump or on a ramp, or down at landing.
const PITCHES_RAD: Array[float] = [-Cars.JUMP_PITCH_RAD, 0.0, 0.5]

var _track: RallyTrack
## The points of a car round its place on the ground: its body and disc at every heading, and its drivers.
var _turning := PackedVector3Array()
var _drivers := PackedVector3Array()
var _car_scale: float
# The camera's four sides, set by frame(): each a world direction out of the picture, and the car's point furthest
# that way.
var _out: Array[Vector3] = []
var _reach: Array[Vector3] = []
var _tans := Vector2.ZERO
var _eye: Camera3D


## disc is the half widths of the disc under a car; face the way every driver's head is turned.
func _init(track: RallyTrack, car_scale: float, driver_scale: float, disc: Vector2, face: Basis) -> void:
	_track = track
	_car_scale = car_scale
	var meshes := SpeedCars.new(Kit.new())
	var flat := _points(meshes.body_mesh(Color.WHITE))
	for i in 24:
		var a := TAU * i / 24.0
		flat.append(Vector3(cos(a) * disc.x, Cars.SHADOW_HEIGHT, sin(a) * disc.y) / cos(PI / 24.0))
	for heading in HEADINGS:
		for pitch in PITCHES_RAD:
			var basis := Basis(Vector3.UP, TAU * heading / HEADINGS) * Basis(Vector3.RIGHT, pitch)
			for p in flat:
				_turning.append(basis * p * car_scale)
	for seat in 4:
		for p in _points(meshes.driver_mesh(Color.WHITE, SpeedCars.HATS[seat])):
			_drivers.append(face * p * driver_scale * car_scale)


## Puts the camera for a screen of that size and returns how far off the loop it stands.
func frame(eye: Camera3D, size: Vector2) -> float:
	_eye = eye
	var share := 2.0 * (MARGIN + SPARE)
	_tans = tan(deg_to_rad(View.FOV) * 0.5) * Vector2(size.x / size.y - share, 1.0 - share)
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-View.TILT))
	_out.clear()
	_reach.clear()
	for side: Vector3 in [Vector3(1, 0, _tans.x), Vector3(-1, 0, _tans.x), Vector3(0, 1, _tans.y),
			Vector3(0, -1, _tans.y)]:
		var out := (basis * side).normalized()
		_out.append(out)
		_reach.append(_furthest(out))
	return View.hold(eye, _loop_points(), _tans)


## How far the picture of the car standing at `at` may be moved on the screen's plane (x to the right, y up), in units,
## and stay in the frame. It will never be asked to move more than `most`.
func room(at: Vector3, most: float) -> Rect2:
	var slack: Array[float] = []
	for i in _out.size():
		var lowest := Vector3(at.x, 0.0, at.z)
		var over := maxf(_out[i].dot(at + _reach[i] - _eye.position), _out[i].dot(lowest + _reach[i] - _eye.position))
		# The distance to the side's plane, turned into units across or up the picture.
		var flat := (_eye.basis.inverse() * _out[i])
		slack.append(-over / Vector2(flat.x, flat.y).length())
	# A picture is moved along the ground: up the screen is also away from the camera, down is toward it.
	var cot := 1.0 / tan(deg_to_rad(View.TILT))
	var down := maxf(0.0, slack[3] / (1.0 + _tans.y * cot))
	var up := maxf(0.0, slack[2] / (1.0 - _tans.y * cot))
	var closer := _tans.x * cot * minf(down, most)
	var right := maxf(0.0, slack[0] - closer)
	var left := maxf(0.0, slack[1] - closer)
	return Rect2(-left, -down, left + right, down + up)


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points


# The point of a car that reaches furthest the way `out` points.
func _furthest(out: Vector3) -> Vector3:
	var body := _turning[0]
	for p in _turning:
		if out.dot(p) > out.dot(body):
			body = p
	var head := _drivers[0]
	for p in _drivers:
		if out.dot(p) > out.dot(head):
			head = p
	# The driver sits off the car's middle and turns about it with the car.
	var seat := Vector3.ZERO
	for i in HEADINGS:
		var at := Basis(Vector3.UP, TAU * i / HEADINGS) * SpeedCars.DRIVER_AT * _car_scale
		if i == 0 or out.dot(at) > out.dot(seat):
			seat = at
	head += seat
	return head if out.dot(head) > out.dot(body) else body


# The furthest points of a car at places all round both edges of the road: on the ground, and as high as it gets there.
func _loop_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var half := _track.road_width / 2.0
	for i in PLACES:
		var progress := _track.length() * i / PLACES
		var high := _highest(progress)
		for side: float in [-half, half]:
			var p: RallyVec = _track.point_beside(progress, side)
			var at := Map.to_world(p.x, p.y)
			for reach in _reach:
				out.append(at + reach)
				if high > 0.0:
					out.append(at + reach + Vector3.UP * high)
	return out


# The most a car's middle is over the road here: up a ramp, or in the flight after its lip.
func _highest(progress: float) -> float:
	var high := 0.0
	for ramp in _track.ramps:
		var past := fposmod(progress - ramp.lip_progress, _track.length())
		if past >= _track.length() - Ramps.LONG_TILES - 0.5:
			high = maxf(high, Ramps.HEIGHT)
		for tenth in range(5, 21):
			var length := ramp.jump_length(tenth / 10.0)
			if past < length:
				high = maxf(high, Cars.flight_height(past / length))
	return high
