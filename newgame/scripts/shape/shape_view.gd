## The 3D picture of a Shape Race round: the board, the tray, one node a piece, the light and the fixed camera that
## looks straight down, so that a field point shows exactly where the layout says.
extends Node3D

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Light := preload("res://scripts/speed_view.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")

## The pale sky of the picture guide.
const BACKGROUND := Color("#cfe8f7")
## In world units above the field; the far plane and the shadows reach a little past the plates.
const CAMERA_HEIGHT := 100.0
const SHADOW_REACH := 130.0
## A later piece of the picture lies this much higher, so that it is seen over an earlier one.
const LAYER_STEP := 0.15
## The piece in hand: this much higher, so that its shadow moves away from it, and a little bigger.
const HELD_LIFT := 6.0
const HELD_SIZE := 1.08
## How much of the safe area's height or width the board fills when the ending's camera is closest (the plan's 92%).
const CLOSE_FILLS := 0.92

var camera: Camera3D
var board := MeshInstance3D.new()
var tray := MeshInstance3D.new()
var pieces: Array[MeshInstance3D] = []

var _kit := Kit.new()
var _light := Light.new()
## The board with its target lines and without.
var _lined: ArrayMesh
var _plain: ArrayMesh
## The lines alone, and their color on the way while they fade; the node over the plain board is there only then.
var _lines: ArrayMesh
var _ink: StandardMaterial3D = _kit.material.duplicate()
var _fading: MeshInstance3D
## The part of the field the board's plate covers.
var _frame := Constants.BOARD
## The layout's view and the closest one, and how far the camera is from the first to the second.
var _home_size := 1.0
var _home_at := Vector3.ZERO
var _close_size := 1.0
var _close_at := Vector3.ZERO
var _close_shows := Rect2()
var _closeness := 0.0


func _init(shadows: bool = true) -> void:
	# The light's helper makes a camera of its own: it is the one used here, so that none is left over.
	camera = _light.camera
	_light.build_light(self, shadows)
	var worlds := find_children("*", "WorldEnvironment", false, false)
	(worlds[0] as WorldEnvironment).environment.background_color = BACKGROUND
	_light.sun.directional_shadow_max_distance = SHADOW_REACH
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1.0
	camera.far = SHADOW_REACH
	camera.rotation = Vector3(-PI / 2.0, 0, 0)
	add_child(camera)
	for plate: MeshInstance3D in [board, tray]:
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plate)
	tray.mesh = Models.tray_mesh(_kit.material)


## Builds the puzzle's board and pieces; the pieces stand on their targets until they are placed elsewhere.
func show_puzzle(puzzle: Puzzle, frames: Frames = null) -> void:
	for old in pieces:
		old.queue_free()
	pieces.clear()
	var parts := Frames.new() if frames == null else frames
	_lined = Models.board_mesh(puzzle, _kit.material, Kit.CREAM, parts.board_frame)
	_plain = Models.plate_mesh(_kit.material, Kit.CREAM, parts.board_frame)
	_lines = Models.lines_mesh(puzzle, _kit.material)
	show_lines(true)
	_frame = parts.board_frame
	tray.mesh = Models.tray_mesh(_kit.material, parts.tray_frame)
	for piece in puzzle.pieces:
		var node := _kit.instance(Models.piece_mesh(piece, _kit.material), "Piece%d" % pieces.size(), true, self)
		pieces.append(node)
		place_piece(pieces.size() - 1, Constants.BOARD.position + piece.target, piece.target_angle_deg)


## safe: the part of the screen nothing covers, where the closest view stands; without one, the whole screen.
func fit(view: Vector2, layout: Layout, safe: Rect2 = Rect2()) -> void:
	camera.make_current()
	_home_size = view.y / layout.px_per_unit
	_home_at = world_at((view / 2.0 - layout.origin) / layout.px_per_unit, CAMERA_HEIGHT)
	var area := safe if safe.has_area() else Rect2(Vector2.ZERO, view)
	var px := CLOSE_FILLS * minf(area.size.x / _frame.size.x, area.size.y / _frame.size.y)
	var middle := _frame.get_center() - (area.get_center() - view / 2.0) / px
	_close_size = view.y / px
	_close_at = world_at(middle, CAMERA_HEIGHT)
	_close_shows = Rect2(middle - view / 2.0 / px, view / px)
	_place_camera()


## 0 is the layout's view to the last number, 1 the closest. Only the size and the place change.
func come_closer(closeness: float) -> void:
	_closeness = closeness
	_place_camera()


## The part of the field on the screen at the closest.
func close_shows() -> Rect2:
	return _close_shows


## Applied to a thing in the world, it keeps its place and size on the screen as at the closest, wherever the view is.
func held_from_close() -> Transform3D:
	var grown := camera.size / _close_size
	var moved := camera.position - _close_at * grown
	return Transform3D(Basis.from_scale(Vector3.ONE * grown), Vector3(moved.x, 0.0, moved.z))


func _place_camera() -> void:
	camera.size = lerpf(_home_size, _close_size, _closeness)
	camera.position = _home_at.lerp(_close_at, _closeness)


## Stands every piece where the board has it. Placed pieces keep the picture's order; the others lie over them, the
## one put down last on top; the one in hand is lifted over all.
func show_lies(board_state: Board) -> void:
	var lies := board_state.lies
	for i in lies.size():
		var lie := lies[i]
		var height := i * LAYER_STEP
		var size := 1.0
		if lie.state == Lie.State.HELD:
			height = held_height(lies.size())
			size = HELD_SIZE
		elif lie.state != Lie.State.LOCKED:
			# The rank, not the layer itself: layers grow with every drop.
			var below := lies.filter(func(other: Lie) -> bool: return other.layer < lie.layer).size()
			height = (lies.size() + below) * LAYER_STEP
		place_piece(i, lie.pos, lie.angle_deg, height)
		pieces[i].scale = Vector3(size, 1.0, size)


## The base of the piece in hand, over every piece that lies.
static func held_height(count: int) -> float:
	return 2 * count * LAYER_STEP + HELD_LIFT


## The sun and what surrounds the board (sky light and background), which the ending's evening changes.
func sun_light() -> DirectionalLight3D:
	return _light.sun


func surroundings() -> Environment:
	return _light.env


## The board's target lines, shown or left out. Both boards are built with the puzzle, so this builds nothing.
func show_lines(shown: bool) -> void:
	board.mesh = _lined if shown else _plain
	if _fading != null:
		remove_child(_fading)
		_fading.queue_free()
		_fading = null


## gone 0 is the board with its lines, 1 without. In between the lines lie over the plain board as one mesh more, their
## color on the way to the board's. It is the board's own kind of material, so nothing new is compiled.
func fade_lines(gone: float) -> void:
	if gone <= 0.0 or gone >= 1.0:
		show_lines(gone <= 0.0)
		return
	board.mesh = _plain
	if _fading == null:
		_fading = MeshInstance3D.new()
		_fading.mesh = _lines
		_fading.material_override = _ink
		_fading.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_fading)
	_ink.albedo_color = Kit.INK.lerp(Kit.CREAM, gone)


## at is a field point and the angle is clockwise on screen, as the rules count it.
func place_piece(index: int, at: Vector2, angle_deg: float, height: float = -1.0) -> void:
	var turn := Basis(Vector3.UP, -deg_to_rad(angle_deg))
	pieces[index].transform = Transform3D(turn, world_at(at, index * LAYER_STEP if height < 0 else height))


static func world_at(field: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(field.x, height, field.y)
