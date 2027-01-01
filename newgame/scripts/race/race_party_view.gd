## The big screen's picture of a party race: the whole loop, always in view, and every car in a color of its own with
## its driver's hat. The page gives it a race with show_session and calls update after the race has moved.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const View := preload("res://scripts/speed_view.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Board := preload("res://scripts/race/race_party_board.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const Spread := preload("res://scripts/race/race_spread.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Effects := preload("res://scripts/race/race_effects.gd")
const Drift := preload("res://scripts/race/race_drift.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Dirt := preload("res://scripts/race/race_dirt.gd")
const DirtWarmUp := preload("res://scripts/race/race_dirt_warm_up.gd")
const RaceTimers := preload("res://scripts/race/race_timers.gd")
const Light := preload("res://scripts/race/race_party_light.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")

## Cars and drivers are drawn bigger than on the race for one, to be read from a sofa; the rules' size is unchanged.
const CAR_SCALE := 1.15 * Cars.SMALLER
const DRIVER_SCALE := 1.4
## The chin is a little up, so that the camera above still sees the face.
const CHIN_UP_RAD := 0.35
## The head is a ball in the driver's mesh: its middle over the neck and its height, in the driver's units.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const HEAD_UNITS := 1.9
## How fast a bunched car's picture moves aside and back, in head widths a second: faster than cars close in on each
## other, slow enough to be seen as a slide.
const ASIDE_WIDTHS_PER_S := 4.0
## The time between two pictures when the page names none.
const FRAME_S := 1.0 / 60.0
## The pushing apart ends once no car would move further than this on a screen this tall, whatever the screen is.
const STILL_PX := 0.25
const STILL_SCREEN_HEIGHT_PX := 1080.0

var camera := Camera3D.new()
## The cars by car id, in the grid's order.
var cars: Dictionary[String, Node3D] = {}
## Where each car shows on the screen, in the grid's order, kept from picture to picture.
var car_boxes: Array[Rect2] = []
## The corner the ranking covers on the screen, as the page last saw it: no effect goes there.
var keep_off := Rect2()
## Times the parts of each picture; null unless the page was started with --timers.
var speed: RaceTimers

var _effects: Effects
var _dirt: Dirt
var _drift: Drift
var _warm_up := DirtWarmUp.new()
var _session: RaceSession
var _kit := Kit.new()
## The track shown, and the node that holds what stands on it, so that another track's can replace it.
var _track: RallyTrack
var _board: Board
var _pieces: Pieces
var _cars: Cars
## What lies under the cars.
var _grounds: Grounds
var _spread := Spread.new()
## What each driver shows in this race.
var _poses: Poses
## Holds the cars of one race, so that the next race can replace them.
var _field: Node3D
## Holds one race's dirt and leaves, apart from the cars: what they throw up is not part of what lies under them.
var _thrown_up: Node3D
## Each car's furthest points and its ground's, each in its own units.
var _outlines: Dictionary[String, Array] = {}
## By car id: how far the car and its driver reach from the car's place, and its ground from the ground's, in units.
var _reach: Dictionary[String, Vector2] = {}
## What plan() queued for one race and step() has not run (the board's pieces come first), and that race's key.
var _todo: Array[Callable] = []
var _planned: Array = []
## The driver by car id and by car, looked up once, since every picture asks.
var _drivers: Dictionary[String, MeshInstance3D] = {}
var _driver_on: Dictionary[Node3D, MeshInstance3D] = {}
## By car id: where each head is and the room it has, in head widths, written over each picture.
var _heads: Dictionary[String, Vector2] = {}
var _room: Dictionary[String, Rect2] = {}
## How a driver sits before they tip or dip.
var _face := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -CHIN_UP_RAD).scaled_local(Vector3.ONE * DRIVER_SCALE)


## With `built` off the view stands empty until step() or show_session() builds it.
func _init(built := true) -> void:
	_plan_board(RallyTrack.by_id(RaceSession.TRACK_ID))
	camera.fov = View.FOV
	camera.near = 5.0
	camera.far = 500.0
	add_child(camera)
	add_child(_warm_up)
	Light.add(self)
	if built:
		_finish()


func _ready() -> void:
	camera.make_current()


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_fit)


## Queues what show_session() would build for this race before its first picture, a short piece for each step(). Any
## race with the same track, cars and looks may then be shown: who starts where is read when it is.
func plan(session: RaceSession) -> void:
	if session.sim.track != _track:
		_plan_board(session.sim.track)
		if is_inside_tree():
			_fit()
	var looks := looks_of(session)
	_planned = _key_of(session, looks)
	_todo.clear()
	for look in looks:
		_todo.append_array(Meshes.body_pieces(look.animal, look.ink()))
	_todo.append_array([_new_field.bind(session, looks), _new_cars.bind(looks), _new_poses.bind(session, looks)])
	for look in looks:
		_todo.append(_outline_car.bind(look.id))
	_todo.append_array([_new_effects, _new_dirt])


## One piece of what is queued; nothing once all are done.
func step() -> void:
	if _board.left() > 0:
		_board.step()
		_pieces = _board.pieces
	elif not _todo.is_empty():
		var piece: Callable = _todo.pop_front()
		piece.call()


## The pieces queued and not yet run; a piece may queue more.
func left() -> int:
	return _board.left() + _todo.size()


## Puts this race's cars on the track, in place of any before.
func show_session(session: RaceSession) -> void:
	var ahead := not _planned.is_empty() and _planned == _key_of(session, looks_of(session))
	if not ahead:
		plan(session)
	_finish()
	_planned = []
	_session = session
	if ahead:
		# Built for a stand-in: the drivers now react to this race.
		_poses.restart(session)
	_spread.forget()
	# A new race finds the whale at rest.
	_move_whale(0.0)
	# The first picture has nothing to slide from: bunched cars stand apart in it at once.
	_draw(INF)


## Places everything as the race stands now, `step_s` after the last picture.
func update(step_s := FRAME_S) -> void:
	if _session != null:
		_move_whale(step_s)
		if speed != null:
			speed.done(RaceTimers.Part.WHALE)
		_poses.update(step_s, _session)
		_draw(ASIDE_WIDTHS_PER_S * step_s)
		if speed != null:
			speed.done(RaceTimers.Part.CARS)
		# Last, round the drivers as this picture has them.
		_effects.update(step_s, _poses, camera, keep_off)
		_dirt.update(_session, step_s)
		_drift.update(_session, step_s)
		_warm_up.picture(_session.countdown_left_s() > 0.0, camera.transform)
		if speed != null:
			speed.done(RaceTimers.Part.EFFECTS)


## What that car's driver shows in this picture, the same object for the whole race.
func reaction_of(id: String) -> DriverState:
	return _poses.of(id)


func _move_whale(step_s: float) -> void:
	if _board.whale != null:
		_board.whale.update(step_s, _session, _cars.car_looks())


func _draw(max_aside_step: float) -> void:
	_cars.place(_session)
	for body: Node3D in cars.values():
		_turn_face(body)
	_part_cars(max_aside_step)
	_cars.write()
	_box_cars()
	var alone := _session.players.size() == 1
	_pieces.place(_session.sim, _session.players[0].id if alone else "",
		_session.blend.time_s(_session.sim, _session.draw_share()))


## Each car's color and hat, in grid order (race_cars.gd says who gets which).
static func looks_of(session: RaceSession) -> Array[CarLook]:
	var ids: Array[String] = []
	ids.assign(session.sim.cars.keys())
	var looks: Array[CarLook] = []
	for look in Cars.looks_for(ids, session.players):
		looks.append(look_of(look))
	return looks


## The look of a car as this picture shows it: the hat as it is worn.
static func look_of(look: CarLook) -> CarLook:
	var out := CarLook.of(look.id, look)
	out.hat = CarParts.worn(look.hat)
	return out


# Each car's box on the screen, from a few furthest points of the car, the driver as shown and the ground. The points
# are brought into the camera's space in whole lists, so that the camera is asked nothing point by point.
func _box_cars() -> void:
	var at := 0
	var eye := camera.transform.affine_inverse()
	var size := get_viewport().get_visible_rect().size
	for id: String in cars:
		var body := cars[id]
		var whole := eye * body.transform
		var own: PackedVector3Array = _outlines[id][0]
		var ground: PackedVector3Array = _outlines[id][1]
		var seen := whole * own
		# The driver's box goes by the pose shown.
		seen.append_array(whole * _drivers[id].transform * _poses.shown_outline(id))
		seen.append_array(eye * _grounds.drawn_of(id) * ground)
		seen.append(eye * body.position)
		car_boxes[at] = Frame.box_seen(size, seen)
		at += 1


# Draws bunched cars apart. It works out where the heads are on the screen's plane, asks for their offsets there, and
# finds the move along the ground that shows as that offset.
func _part_cars(max_aside_step: float) -> void:
	var right := camera.basis.x
	var up := camera.basis.y
	var width := HEAD_UNITS * CAR_SCALE * DRIVER_SCALE
	# No picture leaves the screen: at an edge it is held, and the cars it bunches with give way instead.
	var size := get_viewport().get_visible_rect().size
	# How far ahead of the camera the nearest head is: a step there covers the most pixels.
	var nearest := INF
	for id: String in cars:
		var head := cars[id].transform * _drivers[id].transform * HEAD_MIDDLE
		_heads[id] = Vector2(right.dot(head), up.dot(head)) / width
		nearest = minf(nearest, camera.basis.z.dot(camera.position - head))
		var free := _room_of(id, size, Spread.MOST * width)
		_room[id] = Rect2(free.position / width, free.size / width)
	# Most pictures have nobody to move.
	if _spread.rests(_heads, _room):
		return
	var widest_px := width / nearest * STILL_SCREEN_HEIGHT_PX / 2.0 / tan(deg_to_rad(camera.fov) / 2.0)
	_spread.still_widths = STILL_PX / widest_px
	var offsets := _spread.offsets(_heads, max_aside_step, _room)
	var det := right.x * up.z - right.z * up.x
	for id in offsets:
		if offsets[id] == Vector2.ZERO:
			continue
		var by := offsets[id] * width
		_cars.shift(id, Vector3(by.x * up.z - right.z * by.y, 0.0, right.x * by.y - by.x * up.x) / det)


func _room_of(id: String, size: Vector2, most: float) -> Rect2:
	var at := cars[id].position
	var reach := maxf(_reach[id].x, at.distance_to(_grounds.place_of(id).origin) + _reach[id].y)
	var broad := Frame.wide_board(_track)
	# Far from every edge the outline, which costs the most of all this, can only say the same.
	if Frame.clear(camera.transform, size, at, reach, most + (Frame.WIDE_CLEAR_EXTRA if broad else 0.0)):
		return Rect2(-most, -most, 2.0 * most, 2.0 * most)
	return _outlined_room(id, size, most)


# The room is made from the car, its ground, and the driver's head and hat, which a wide board keeps off its wider free
# edge. Hands never move a car: the screen's edge may cut one for a moment.
func _outlined_room(id: String, size: Vector2, most: float) -> Rect2:
	return Frame.room(camera.transform, size, _drawn_outline(id), most,
		Frame.WIDE_FREE_SHARE if Frame.wide_board(_track) else 0.0)


# The driver looks where the car goes, tipped and dipped by what they show. The face is built toward +Z and the car
# drives toward -Z.
func _turn_face(body: Node3D) -> void:
	var driver := _driver_on[body]
	var motion := _poses.motion_on(driver)
	if motion.shown:
		return
	motion.shown = true
	driver.basis = motion.tip() * _face
	driver.position = CarParts.DRIVER_AT + Vector3(0, motion.lift, 0)


func _finish() -> void:
	while left() > 0:
		step()


# What is built for a race: two races that agree in this are built alike.
func _key_of(session: RaceSession, looks: Array[CarLook]) -> Array:
	var out: Array = [session.sim.track, PlayerColors.active()]
	for look in looks:
		out.append_array([look.id, look.color, look.hat, look.animal, look.face])
	for player in session.players:
		out.append(player.id)
	return out


# The cars' own node, in place of any before, and what lies under them.
func _new_field(session: RaceSession, looks: Array[CarLook]) -> void:
	if _field != null:
		remove_child(_field)
		_field.queue_free()
		remove_child(_thrown_up)
		_thrown_up.queue_free()
	_field = Node3D.new()
	add_child(_field)
	_thrown_up = Node3D.new()
	add_child(_thrown_up)
	_grounds = Grounds.new(_kit, looks, session.players, _field)


func _new_cars(looks: Array[CarLook]) -> void:
	_cars = Cars.new(_kit, CAR_SCALE, _field, looks, _grounds)
	cars = _cars.bodies
	_drivers.clear()
	_driver_on.clear()
	_heads.clear()
	_room.clear()
	for id: String in cars:
		_drivers[id] = cars[id].get_node("Driver") as MeshInstance3D
		_driver_on[cars[id]] = _drivers[id]
	_outlines.clear()
	car_boxes.resize(cars.size())


# Every pose's mesh is built here, before the race, and the outlines need them.
func _new_poses(session: RaceSession, looks: Array[CarLook]) -> void:
	_poses = Poses.new(DriverMesh.new(_kit, looks), session, _drivers)


func _outline_car(id: String) -> void:
	var body := cars[id] as MeshInstance3D
	var own := Frame.outline(body.mesh)
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	own.append_array(Frame.fittings(vehicle))
	var driver := _drivers[id]
	_outlines[id] = [own, Frame.outline(_grounds.mesh_of(id))]
	# The driver turns about their own place, so they reach no further than that place and their length.
	var sat := driver.position.length() + _poses.longest(id) * DRIVER_SCALE
	_reach[id] = Vector2(maxf(Frame.longest(own), sat), Frame.longest(_outlines[id][1])) * CAR_SCALE


func _new_effects() -> void:
	_effects = Effects.new(_kit, _field, cars, _drivers)


func _new_dirt() -> void:
	_dirt = Dirt.new(_kit, _thrown_up, cars)
	_drift = Drift.new(_kit, _thrown_up, cars)
	_warm_up.make(_dirt.pools() + _drift.pools())


# The furthest points of the car, the head and hat and the ground, where they are drawn now.
func _drawn_outline(id: String) -> PackedVector3Array:
	var body := cars[id]
	var own: PackedVector3Array = _outlines[id][0]
	var head: PackedVector3Array = _poses.head_outline(id)
	var ground: PackedVector3Array = _outlines[id][1]
	var out := body.transform * own
	out.append_array(body.transform * _drivers[id].transform * head)
	out.append_array(_grounds.drawn_of(id) * ground)
	return out


func _plan_board(track: RallyTrack) -> void:
	if _board != null:
		remove_child(_board.node)
		_board.node.queue_free()
	_track = track
	_board = Board.new(_kit, track)
	add_child(_board.node)


func _fit() -> void:
	camera.transform = Frame.camera_at(_track, get_viewport().get_visible_rect().size)
