## The 3D picture of a Shape Race round: a board node (shape_board_node.gd) with its light and the fixed camera that
## looks straight down, so that a field point shows exactly where the layout says.
extends "res://scripts/shape/shape_board_node.gd"

const Layout := preload("res://scripts/shape/shape_layout.gd")
const Light := preload("res://scripts/speed_view.gd")

## The pale sky of the picture guide.
const BACKGROUND := Color("#cfe8f7")
## In world units above the field; the far plane and the shadows reach a little past the plates.
const CAMERA_HEIGHT := 100.0
const SHADOW_REACH := 130.0
## How much of the safe area's height or width the board fills when the ending's camera is closest (the plan's 92%).
const CLOSE_FILLS := 0.92

var camera: Camera3D
## The shelf's marks and its small pieces; on the tray's plate, so that they are hidden with it.
var shelf := ShelfView.new()

var _light := Light.new()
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
	super()
	camera = stand_light(_light, self, shadows)
	shelf.material = _kit.material
	tray.add_child(shelf)


## The board's light, sky and straight-down camera, added to the parent. Returns the camera: the one the light's
## helper makes, so that none is left over.
static func stand_light(light: Light, parent: Node, shadows: bool) -> Camera3D:
	light.build_light(parent, shadows)
	light.env.background_color = BACKGROUND
	light.sun.directional_shadow_max_distance = SHADOW_REACH
	var eye := light.camera
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.near = 1.0
	eye.far = SHADOW_REACH
	eye.rotation = Vector3(-PI / 2.0, 0, 0)
	parent.add_child(eye)
	return eye


## Builds the puzzle's board and pieces; the pieces stand on their targets until they are placed elsewhere.
func show_puzzle(puzzle: Puzzle, frames: Frames = null) -> void:
	_frame = Constants.BOARD if frames == null else frames.board_frame
	super(puzzle, frames)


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


## The sun and what surrounds the board (sky light and background), which the ending's evening changes.
func sun_light() -> DirectionalLight3D:
	return _light.sun


func surroundings() -> Environment:
	return _light.env
