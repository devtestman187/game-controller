## The small shapes round a driver on the big screen: the arrow of a gain, the stars of a knock taken and of a win, and
## the puffs of a knock given. They are placed on the screen's plane, so that each stands upright toward the camera, and
## a car's shapes of one kind move together to stay on the screen and off the ranking. Three MultiMeshes, made before
## the race, serve all cars; a picture only places what is out.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Meshes := preload("res://scripts/race/race_effect_meshes.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Reaction := preload("res://scripts/race/race_reaction.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const WinStars := preload("res://scripts/race/race_win_stars.gd")

enum Shape { ARROW, KNOCK_STARS, WIN_STARS, PUFFS }

## The draws, in the order they are made: both kinds of stars are one.
const ARROW_DRAW := 0
const STAR_DRAW := 1
const PUFF_DRAW := 2
## A place in a MultiMesh's buffer.
const PLACE_NUMBERS := 12

## The reaction each shape stands for, by Shape.
const REACTION: Array[DriverState.Kind] = [DriverState.Kind.GAIN, DriverState.Kind.BUMPED, DriverState.Kind.WIN,
	DriverState.Kind.BUMP]
## Where a driver's head is in the driver's mesh, and its half width: everything round a head is measured by it.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const HEAD_HALF := 0.95
## From the head's middle, in head half widths, x to the right and y up on the screen (from the sketch).
const ARROW_AT: Array[Vector2] = [Vector2(1.85, 0.35)]
const KNOCK_AT: Array[Vector2] = [Vector2(-1.35, 0.95), Vector2(0.0, 1.45), Vector2(1.35, 0.95)]
## The winner's stars' places with no hand in the way; race_win_stars.gd moves them along their arc.
const WIN_AT: Array[Vector2] = [Vector2(-1.58, 1.06), Vector2(-0.56, 1.82), Vector2(1.37, 1.32), Vector2(1.87, -0.33),
	Vector2(-1.87, -0.33)]
## The puffs low at the front bumper, in the car's units.
const PUFF_AT: Array[Vector3] = [Vector3(-1.2, 0.3, -2.2), Vector3(0.0, 0.35, -2.8), Vector3(1.2, 0.3, -2.2)]
## Each shape's size (its mesh's unit) in head half widths, by Shape; the middle puff is the largest.
const SIZE: Array[float] = [0.78, 0.55, 0.45, 0.62]
const SIDE_PUFF := 0.8
## The room a shape takes round its middle, in sizes: more than its pop, pulse and rocking reach.
const ROOM := 1.5
## A shape grows in, or shrinks away, in this time, and overshoots a little on the way.
const POP_S := 0.12
const OVERSHOOT := 1.2
## How far toward the camera a head's shapes stand, in head half widths: in front of its own head and of any car that
## drives nearer, so that none is cut or hidden.
const LIFT := 6.0
## The bob of the arrow and the stars, in head half widths, and the arrow's and stars' beats a second.
const BOB := 0.14
const ARROW_BEATS := 2.0
const KNOCK_BEATS := 1.4
const WIN_BEATS := 1.1
const ROCK_RAD := 0.22
const PULSE := 0.12
## A puff's way from the bumper in the car's units a second (sideways by its own place), and its growth.
const PUFF_DRIFT := Vector3(0.7, 0.15, -0.9)
const PUFF_START := 0.7
const PUFF_GROW_S := 0.4

var arrows: MultiMeshInstance3D
var stars: MultiMeshInstance3D
var puffs: MultiMeshInstance3D

var _cars: Array[Node3D] = []
var _drivers: Array[MeshInstance3D] = []
var _ids: Array[String] = []
## By car and Shape: how far out, 0..1, and for how long it has been.
var _levels := PackedFloat32Array()
var _ages := PackedFloat32Array()
## By car: the side of the head the arrow took as it came out, 1 right and -1 left.
var _sides := PackedFloat32Array()
## By car: 1 while any shape of theirs is out. A driver with nothing out and nothing new is passed over.
var _out := PackedByteArray()
## The arrows', stars' and puffs' draws, how many of each are placed in this picture, and each draw's whole buffer: it
## is written at once, which the headless renderer keeps too, so that the tests read what is drawn.
var _draws: Array[MultiMeshInstance3D] = []
var _counts := PackedInt32Array()
var _buffers: Array[PackedFloat32Array] = []
# The picture being placed: its camera, the screen's size, the ranking's corner, and the pixels of one unit at depth 1.
var _camera: Camera3D
var _view := Transform3D.IDENTITY
var _screen := Vector2.ZERO
var _keep_off := Rect2()
var _focal := 0.0
# The shapes being placed: their places on the screen, their depths, and one size in pixels and in units.
var _px := PackedVector2Array()
var _depths := PackedFloat32Array()
var _unit_px := 0.0
var _unit := 0.0
var _win := WinStars.new(WIN_AT, DriverMesh.WIN_HANDS.size())


func _init(kit: Kit, parent: Node, cars: Dictionary[String, Node3D], drivers: Dictionary[String, MeshInstance3D]) -> void:
	for id in cars:
		_ids.append(id)
		_cars.append(cars[id])
		_drivers.append(drivers[id])
	_levels.resize(_ids.size() * Shape.size())
	_ages.resize(_levels.size())
	_sides.resize(_ids.size())
	_out.resize(_ids.size())
	_px.resize(WIN_AT.size())
	_depths.resize(WIN_AT.size())
	arrows = _multi(kit, Meshes.kept_arrow(), "Arrows", ARROW_AT.size(), parent)
	# A winner's stars grow while those of a knock before the win still shrink: room for both at once.
	stars = _multi(kit, Meshes.kept_star(), "Stars", KNOCK_AT.size() + WIN_AT.size(), parent)
	puffs = _multi(kit, Meshes.kept_puff(), "Puffs", PUFF_AT.size(), parent)
	_counts.resize(_draws.size())


## One picture, `step_s` after the last. `keep_off` is the screen's corner that stays free of shapes.
func update(step_s: float, poses: Poses, camera: Camera3D, keep_off: Rect2) -> void:
	_camera = camera
	_view = camera.global_transform.orthonormalized()
	_keep_off = keep_off
	_screen = camera.get_viewport().get_visible_rect().size
	_focal = _screen.y / 2.0 / tan(deg_to_rad(camera.fov) / 2.0)
	_counts.fill(0)
	for car in _ids.size():
		var state := poses.of(_ids[car])
		# A lean or nothing has no shape, and one that has gone needs no more work.
		if state.kind <= DriverState.Kind.TURN and _out[car] == 0:
			continue
		_out[car] = 0
		for shape in Shape.size():
			var at := car * Shape.size() + shape
			_advance(at, REACTION[shape], state, step_s)
			if _levels[at] > 0.0:
				_out[car] = 1
				_place(car, shape as Shape, at)
	for i in _draws.size():
		_show(_draws[i], _counts[i])
		if _counts[i] > 0:
			_draws[i].multimesh.buffer = _buffers[i]


func _multi(kit: Kit, mesh: Mesh, node_name: String, per_car: int, parent: Node) -> MultiMeshInstance3D:
	var blank: Array[Transform3D] = []
	blank.resize(per_car * _ids.size())
	blank.fill(Transform3D.IDENTITY)
	var out := kit.multi(mesh, node_name, blank, false, parent)
	_show(out, 0)
	_draws.append(out)
	var buffer := PackedFloat32Array()
	buffer.resize(blank.size() * PLACE_NUMBERS)
	_buffers.append(buffer)
	return out


static func _show(many: MultiMeshInstance3D, count: int) -> void:
	many.multimesh.visible_instance_count = count
	many.visible = count > 0


# The next shape of a draw: a buffer holds three rows of four numbers for each place.
func _put(draw: int, at: Transform3D) -> void:
	var from := _counts[draw] * PLACE_NUMBERS
	var x := at.basis.x
	var y := at.basis.y
	var z := at.basis.z
	var to := at.origin
	_buffers[draw][from] = x.x
	_buffers[draw][from + 1] = y.x
	_buffers[draw][from + 2] = z.x
	_buffers[draw][from + 3] = to.x
	_buffers[draw][from + 4] = x.y
	_buffers[draw][from + 5] = y.y
	_buffers[draw][from + 6] = z.y
	_buffers[draw][from + 7] = to.y
	_buffers[draw][from + 8] = x.z
	_buffers[draw][from + 9] = y.z
	_buffers[draw][from + 10] = z.z
	_buffers[draw][from + 11] = to.z
	_counts[draw] += 1


# Out while its reaction shows, and gone by the time that ends: a timed one starts to shrink just before.
func _advance(at: int, reaction: DriverState.Kind, state: DriverState, step_s: float) -> void:
	var wanted := state.kind == reaction
	if wanted and Reaction.SHOWN_S.has(reaction):
		wanted = state.since_s < Reaction.SHOWN_S[reaction] - POP_S
	if wanted and _levels[at] <= 0.0:
		_ages[at] = 0.0
	else:
		_ages[at] += step_s
	_levels[at] = move_toward(_levels[at], 1.0 if wanted else 0.0, step_s / POP_S)


func _place(car: int, shape: Shape, at: int) -> void:
	var driver := _drivers[car].global_transform
	var head := driver * HEAD_MIDDLE
	var depth := _depth(head)
	_unit = HEAD_HALF * driver.basis.get_scale().x
	_unit_px = _unit * _focal / depth
	var age := _ages[at]
	if shape == Shape.PUFFS:
		_lay_puffs(car, age)
		_emit_puffs(age, _levels[at])
		return
	var offsets := ARROW_AT if shape == Shape.ARROW else (KNOCK_AT if shape == Shape.KNOCK_STARS else WIN_AT)
	var middle := _camera.unproject_position(head)
	var side := 1.0
	if shape == Shape.ARROW:
		# Chosen as it comes out, so that it does not jump across the face later.
		if age == 0.0:
			_sides[car] = _side_for(middle)
		side = _sides[car]
	for i in offsets.size():
		_px[i] = middle + Vector2(offsets[i].x * side, -offsets[i].y) * _unit_px
		_depths[i] = depth
	if shape == Shape.WIN_STARS:
		if age == 0.0:
			_win.forget()
		_lay_win_stars(driver, middle)
	_emit_flat(shape, offsets.size(), age, _levels[at])


func _lay_win_stars(driver: Transform3D, middle: Vector2) -> void:
	var scale := driver.basis.get_scale().x
	for i in DriverMesh.WIN_HANDS.size():
		var hand := driver * DriverMesh.WIN_HANDS[i]
		var spot := _camera.unproject_position(hand)
		_win.hands[i] = Vector3(spot.x, spot.y, DriverMesh.HAND_RADIUS * scale * _focal / _depth(hand))
	_win.screen = _screen
	_win.keep_off = _keep_off
	var size := SIZE[Shape.WIN_STARS]
	_win.lay(middle, Vector3(_unit_px, size * (1.0 + PULSE) * _unit_px, (size * ROOM + BOB) * _unit_px))
	var reach := (size * ROOM + BOB) * _unit_px
	for i in WIN_AT.size():
		# Nothing for a star that found a place; one with none left is at least brought onto the screen.
		_px[i] = _win.at[i] + _into(Rect2(_win.at[i] - Vector2.ONE * reach, Vector2.ONE * reach * 2.0))


func _lay_puffs(car: int, age: float) -> void:
	var body := _cars[car].global_transform
	for i in PUFF_AT.size():
		var drift := PUFF_DRIFT * Vector3(PUFF_AT[i].x, 1.0, 1.0) * age
		var point := body * (PUFF_AT[i] + drift)
		_px[i] = _camera.unproject_position(point)
		_depths[i] = _depth(point)


func _depth(point: Vector3) -> float:
	return (_view.origin - point).dot(_view.basis.z)


# The right of the head, unless the arrow has no room there.
func _side_for(middle: Vector2) -> float:
	var reach := SIZE[Shape.ARROW] * ROOM * _unit_px
	var spot := middle + Vector2(ARROW_AT[0].x, -ARROW_AT[0].y) * _unit_px
	var box := Rect2(spot - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)
	return 1.0 if _into(box) == Vector2.ZERO else -1.0


# How far the shapes laid out in _px move together to be wholly on the screen and off the ranking.
func _shift(count: int, size: float) -> Vector2:
	var reach := (size * ROOM + BOB) * _unit_px
	var box := Rect2(_px[0], Vector2.ZERO)
	for i in count:
		box = box.expand(_px[i])
	return _into(box.grow(reach))


func _into(box: Rect2) -> Vector2:
	var move := Vector2(clampf(0.0, -box.position.x, _screen.x - box.end.x),
		clampf(0.0, -box.position.y, _screen.y - box.end.y))
	var moved := Rect2(box.position + move, box.size)
	if not _keep_off.has_area() or not moved.intersects(_keep_off):
		return move
	# The ranking is at the top right: out to its left or under it, whichever is nearer.
	var left := moved.end.x - _keep_off.position.x
	var down := _keep_off.end.y - moved.position.y
	return move + (Vector2(-left, 0.0) if left <= down and left <= moved.position.x else Vector2(0.0, down))


# The size by how far out: from nothing, a little past full, then full.
static func _pop(level: float) -> float:
	var left := level - 1.0
	return 1.0 + (OVERSHOOT + 1.0) * left * left * left + OVERSHOOT * left * left


func _emit_flat(shape: Shape, count: int, age: float, level: float) -> void:
	# A winner's stars have their own places: moved together, they would come before the face.
	var shift := Vector2.ZERO if shape == Shape.WIN_STARS else _shift(count, SIZE[shape])
	for i in count:
		var beat := age + i / float(count)
		var bob := 0.0
		var rock := 0.0
		var size := SIZE[shape] * _unit * _pop(level)
		if shape == Shape.ARROW:
			bob = absf(sin(PI * age * ARROW_BEATS)) * BOB
		elif shape == Shape.KNOCK_STARS:
			bob = sin(TAU * beat * KNOCK_BEATS) * BOB
			rock = sin(TAU * beat * KNOCK_BEATS) * ROCK_RAD
		else:
			rock = sin(TAU * beat * WIN_BEATS) * ROCK_RAD
			size *= 1.0 + sin(TAU * beat * WIN_BEATS) * PULSE
		var depth := _depths[i] - LIFT * _unit
		var spot := _camera.project_position(_px[i] + shift + Vector2(0.0, -bob * _unit_px), depth)
		# Nearer the camera, smaller by as much, so that it shows as large as at the head.
		var face := Basis(_view.basis.z, rock) * _view.basis
		var placed := Transform3D(face.scaled_local(Vector3.ONE * size * depth / _depths[i]), spot)
		_put(ARROW_DRAW if shape == Shape.ARROW else STAR_DRAW, placed)


func _emit_puffs(age: float, level: float) -> void:
	var shift := _shift(PUFF_AT.size(), SIZE[Shape.PUFFS])
	var grown := lerpf(PUFF_START, 1.0, minf(age / PUFF_GROW_S, 1.0))
	for i in PUFF_AT.size():
		var size := SIZE[Shape.PUFFS] * _unit * _pop(level) * grown * (1.0 if i == 1 else SIDE_PUFF)
		var spot := _camera.project_position(_px[i] + shift, _depths[i])
		_put(PUFF_DRAW, Transform3D(_view.basis.scaled_local(Vector3.ONE * size), spot))
