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
const ScreenRoom := preload("res://scripts/race/race_screen_room.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Effects := preload("res://scripts/race/race_effects.gd")
const Sparks := preload("res://scripts/race/race_sparks.gd")
const Drift := preload("res://scripts/race/race_drift.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Dirt := preload("res://scripts/race/race_dirt.gd")
const DirtWarmUp := preload("res://scripts/race/race_dirt_warm_up.gd")
const RaceTimers := preload("res://scripts/race/race_timers.gd")
const Light := preload("res://scripts/race/race_party_light.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const StepQueue := preload("res://scripts/step_queue.gd")

## Cars and drivers are drawn bigger than on the race for one, to be read from a sofa; the rules' size is unchanged.
const CAR_SCALE := 1.15 * Cars.SMALLER
const DRIVER_SCALE := 1.4
## The chin is a little up, so that the camera above still sees the face.
const CHIN_UP_RAD := 0.35
## How fast a bunched car's picture moves aside and back, in head widths a second: faster than cars close in on each
## other, slow enough to be seen as a slide.
const ASIDE_WIDTHS_PER_S := 4.0
## The time between two pictures when the page names none.
const FRAME_S := 1.0 / 60.0

var camera := Camera3D.new()
## The cars by car id, in the grid's order.
var cars: Dictionary[String, Node3D] = {}
## Where each car shows on the screen, in the grid's order, kept from picture to picture.
var car_boxes: Array[Rect2]:
	get:
		return _screen.boxes
## The corner the ranking covers on the screen, as the page last saw it: no effect goes there.
var keep_off := Rect2()
## Times the parts of each picture; null unless the page was started with --timers.
var speed: RaceTimers

var _effects: Effects
var _sparks: Sparks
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
## Where the cars show on the screen and how bunched ones part there.
var _screen := ScreenRoom.new(CAR_SCALE, DRIVER_SCALE)
## What each driver shows in this race.
var _poses: Poses
## Holds the cars of one race, so that the next race can replace them.
var _field: Node3D
## Holds one race's dirt and leaves, apart from the cars: what they throw up is not part of what lies under them.
var _thrown_up: Node3D
## What plan() queued for one race and step() has not run (the board's pieces come first), and that race's key.
var _todo := StepQueue.new()
var _planned: Array = []
## The driver by car id and by car, looked up once, since every picture asks.
var _drivers: Dictionary[String, MeshInstance3D] = {}
var _driver_on: Dictionary[Node3D, MeshInstance3D] = {}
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
		_todo.add_all(Meshes.body_pieces(look.animal, look.ink()))
	_todo.add_all([_new_field.bind(session, looks), _new_cars.bind(looks), _new_poses.bind(session, looks)])
	for look in looks:
		_todo.add(_screen.outline_car.bind(look.id))
	_todo.add_all([_new_effects, _new_dirt])


## One piece of what is queued; nothing once all are done.
func step() -> void:
	if _board.left() > 0:
		_board.step()
		_pieces = _board.pieces
	else:
		_todo.step()


## The pieces queued and not yet run; a piece may queue more.
func left() -> int:
	return _board.left() + _todo.left()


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
	_screen.spread.forget()
	# A new race finds the whale at rest.
	_move_whale(0.0)
	# The first picture has nothing to slide from: bunched cars stand apart in it at once.
	_draw(INF)
	_sparks.update(_poses.hits(), cars, camera)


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
		_sparks.update(_poses.hits(), cars, camera)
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
	var moves := _screen.moves(max_aside_step)
	for id in moves:
		_cars.shift(id, moves[id])
	_screen.box_cars()
	_cars.press(_poses.hits())
	_cars.write()
	var alone := _session.players.size() == 1
	_pieces.place(_session.sim, _session.players[0].id if alone else "",
		_session.blend.time_s(_session.sim, _session.draw_share()))


## Each car's color and hat, in grid order (race_cars.gd says who gets which).
static func looks_of(session: RaceSession) -> Array[CarLook]:
	var looks: Array[CarLook] = []
	for look in Cars.looks_in(session):
		looks.append(look_of(look))
	return looks


## The look of a car as this picture shows it: the hat as it is worn.
static func look_of(look: CarLook) -> CarLook:
	var out := CarLook.of(look.id, look)
	out.hat = CarParts.worn(look.hat)
	return out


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
	for id: String in cars:
		_drivers[id] = cars[id].get_node("Driver") as MeshInstance3D
		_driver_on[cars[id]] = _drivers[id]


# Every pose's mesh is built here, before the race, and the outlines need them.
func _new_poses(session: RaceSession, looks: Array[CarLook]) -> void:
	_poses = Poses.new(DriverMesh.new(_kit, looks), session, _drivers)
	_screen.take_up(cars, _drivers, _grounds, _poses)


func _new_effects() -> void:
	_effects = Effects.new(_kit, _field, cars, _drivers)
	_sparks = Sparks.new(_kit, _field)


func _new_dirt() -> void:
	_dirt = Dirt.new(_kit, _thrown_up, cars)
	_drift = Drift.new(_kit, _thrown_up, cars)
	_warm_up.make(_dirt.pools() + _drift.pools())


func _plan_board(track: RallyTrack) -> void:
	if _board != null:
		remove_child(_board.node)
		_board.node.queue_free()
	_track = track
	_board = Board.new(_kit, track)
	add_child(_board.node)


func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	camera.transform = Frame.camera_at(_track, size)
	_screen.look(camera.transform, camera.fov, size, Frame.wide_board(_track))
