## Where a party race's cars show on the big screen: each car's box there, and how far the pictures of bunched cars move
## apart without leaving the screen. It is told where the camera stands and moves nothing itself.
extends RefCounted

const Frame := preload("res://scripts/race/race_party_frame.gd")
const Spread := preload("res://scripts/race/race_spread.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")

## A head's middle over the neck and its whole width, in the driver's units.
const HEAD_MIDDLE := DriverMesh.HEAD_MIDDLE
const HEAD_UNITS := DriverMesh.HEAD_HALF * 2.0
## The pushing apart ends once no car would move further than this on a screen this tall, whatever the screen is.
const STILL_PX := 0.25
const STILL_SCREEN_HEIGHT_PX := 1080.0

## Where each car shows on the screen, in the grid's order, kept from picture to picture.
var boxes: Array[Rect2] = []
var spread := Spread.new()
## Each car's furthest points and its ground's, each in its own units.
var outlines: Dictionary[String, Array] = {}
## By car id: how far the car and its driver reach from the car's place, and its ground from the ground's, in units.
var reach: Dictionary[String, Vector2] = {}
## By car id: where each head is and the room it has, in head widths, written over each picture.
var heads: Dictionary[String, Vector2] = {}
var rooms: Dictionary[String, Rect2] = {}

var _car_scale: float
var _driver_scale: float
var _cars: Dictionary[String, Node3D] = {}
var _drivers: Dictionary[String, MeshInstance3D] = {}
var _grounds: Grounds
var _poses: Poses
## By car id: how far each picture moves along the ground, written over each picture.
var _moves: Dictionary[String, Vector3] = {}
# What only changes with the camera and the screen; see look().
var _eye := Transform3D.IDENTITY
var _from_eye := Transform3D.IDENTITY
var _size := Vector2.ONE
var _fov_rad := 0.0
## The screen's edges as they are, and with the free share that a wide board keeps inside them.
var _edges := Vector4.ZERO
var _free_edges := Vector4.ZERO
var _clear_extra := 0.0


func _init(car_scale: float, driver_scale: float) -> void:
	_car_scale = car_scale
	_driver_scale = driver_scale


## The camera's place and opening, the screen's size, and whether the board is a wide one.
func look(eye: Transform3D, fov_deg: float, size: Vector2, broad: bool) -> void:
	_eye = eye
	_from_eye = eye.affine_inverse()
	_fov_rad = deg_to_rad(fov_deg)
	_size = size
	_edges = Frame.edges(size)
	_free_edges = Frame.edges(size, Frame.WIDE_FREE_SHARE if broad else 0.0)
	_clear_extra = Frame.WIDE_CLEAR_EXTRA if broad else 0.0


## The cars of a race, with what they stand on and how their drivers sit. Each car is then to be outlined.
func take_up(cars: Dictionary[String, Node3D], drivers: Dictionary[String, MeshInstance3D], grounds: Grounds,
		poses: Poses) -> void:
	_cars = cars
	_drivers = drivers
	_grounds = grounds
	_poses = poses
	outlines.clear()
	heads.clear()
	rooms.clear()
	boxes.resize(cars.size())


func outline_car(id: String) -> void:
	var body := _cars[id] as MeshInstance3D
	var own := Frame.outline(body.mesh)
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	own.append_array(Frame.fittings(vehicle))
	outlines[id] = [own, Frame.outline(_grounds.mesh_of(id))]
	# The driver turns about their own place, so they reach no further than that place and their length.
	var sat := _drivers[id].position.length() + _poses.longest(id) * _driver_scale
	reach[id] = Vector2(maxf(Frame.longest(own), sat), Frame.longest(outlines[id][1])) * _car_scale


## Each car's box on the screen, from a few furthest points of the car, the driver as shown and the ground. The points
## are brought into the camera's space in whole lists, so that the camera is asked nothing point by point.
func box_cars() -> void:
	var at := 0
	for id: String in _cars:
		var body := _cars[id]
		var whole := _from_eye * body.transform
		var own: PackedVector3Array = outlines[id][0]
		var ground: PackedVector3Array = outlines[id][1]
		var seen := whole * own
		# The driver's box goes by the pose shown.
		seen.append_array(whole * _drivers[id].transform * _poses.shown_outline(id))
		seen.append_array(_from_eye * _grounds.drawn_of(id) * ground)
		seen.append(_from_eye * body.position)
		boxes[at] = Frame.box_seen(_size, seen)
		at += 1


## How far along the ground each bunched car's picture moves, so that the heads are apart; the list is good until the
## next ask. It works out where the heads are on the screen's plane, asks for their offsets there, and finds the move
## along the ground that shows as that offset. No offset grows by more than `max_aside_step` head widths.
func moves(max_aside_step: float) -> Dictionary[String, Vector3]:
	var right := _eye.basis.x
	var up := _eye.basis.y
	var width := HEAD_UNITS * _car_scale * _driver_scale
	_moves.clear()
	# How far ahead of the camera the nearest head is: a step there covers the most pixels.
	var nearest := INF
	for id: String in _cars:
		var head := _cars[id].transform * _drivers[id].transform * HEAD_MIDDLE
		heads[id] = Vector2(right.dot(head), up.dot(head)) / width
		nearest = minf(nearest, _eye.basis.z.dot(_eye.origin - head))
		# No picture leaves the screen: at an edge it is held, and the cars it bunches with give way instead.
		var free := room_of(id, Spread.MOST * width)
		rooms[id] = Rect2(free.position / width, free.size / width)
	# Most pictures have nobody to move.
	if spread.rests(heads, rooms):
		return _moves
	var widest_px := width / nearest * STILL_SCREEN_HEIGHT_PX / 2.0 / tan(_fov_rad / 2.0)
	spread.still_widths = STILL_PX / widest_px
	var offsets := spread.offsets(heads, max_aside_step, rooms)
	var det := right.x * up.z - right.z * up.x
	for id in offsets:
		if offsets[id] == Vector2.ZERO:
			continue
		var by := offsets[id] * width
		_moves[id] = Vector3(by.x * up.z - right.z * by.y, 0.0, right.x * by.y - by.x * up.x) / det
	return _moves


## How far that car's picture may move on the screen, at most `most` units each way.
func room_of(id: String, most: float) -> Rect2:
	var at := _cars[id].position
	var far := maxf(reach[id].x, at.distance_to(_grounds.place_of(id).origin) + reach[id].y)
	# Far from every edge the outline, which costs the most of all this, can only say the same.
	if Frame.clear(_from_eye, _edges, at, far, most + _clear_extra):
		return Rect2(-most, -most, 2.0 * most, 2.0 * most)
	return _outlined_room(id, most)


# The room is made from the car, its ground, and the driver's head and hat, which a wide board keeps off its wider free
# edge. Hands never move a car: the screen's edge may cut one for a moment.
func _outlined_room(id: String, most: float) -> Rect2:
	return Frame.room(_from_eye, _free_edges, _drawn_outline(id), most)


# The furthest points of the car, the head and hat and the ground, where they are drawn now.
func _drawn_outline(id: String) -> PackedVector3Array:
	var body := _cars[id]
	var own: PackedVector3Array = outlines[id][0]
	var head: PackedVector3Array = _poses.head_outline(id)
	var ground: PackedVector3Array = outlines[id][1]
	var out := body.transform * own
	out.append_array(body.transform * _drivers[id].transform * head)
	out.append_array(_grounds.drawn_of(id) * ground)
	return out
