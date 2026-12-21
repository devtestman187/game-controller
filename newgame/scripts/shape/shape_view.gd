## The 3D picture of a Shape Race round: the board, the tray, one node a piece, the light and the fixed camera that
## looks straight down, so that a field point shows exactly where the layout says.
extends Node3D

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Light := preload("res://scripts/speed_view.gd")

## The pale sky of the picture guide.
const BACKGROUND := Color("#cfe8f7")
## In world units above the field; the far plane and the shadows reach a little past the plates.
const CAMERA_HEIGHT := 100.0
const SHADOW_REACH := 130.0
## A later piece of the picture lies this much higher, so that it is seen over an earlier one.
const LAYER_STEP := 0.15

var camera: Camera3D
var board := MeshInstance3D.new()
var tray := MeshInstance3D.new()
var pieces: Array[MeshInstance3D] = []

var _kit := Kit.new()
var _light := Light.new()


func _init() -> void:
	# The light's helper makes a camera of its own: it is the one used here, so that none is left over.
	camera = _light.camera
	_light.build_light(self, true)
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
func show_puzzle(puzzle: Puzzle) -> void:
	for old in pieces:
		old.queue_free()
	pieces.clear()
	board.mesh = Models.board_mesh(puzzle, _kit.material)
	for piece in puzzle.pieces:
		var node := _kit.instance(Models.piece_mesh(piece, _kit.material), "Piece%d" % pieces.size(), true, self)
		pieces.append(node)
		place_piece(pieces.size() - 1, Constants.BOARD.position + piece.target, piece.target_angle_deg)


func fit(view: Vector2, layout: Layout) -> void:
	camera.make_current()
	camera.size = view.y / layout.px_per_unit
	var middle := (view / 2.0 - layout.origin) / layout.px_per_unit
	camera.position = world_at(middle, CAMERA_HEIGHT)


## at is a field point and the angle is clockwise on screen, as the rules count it.
func place_piece(index: int, at: Vector2, angle_deg: float) -> void:
	var turn := Basis(Vector3.UP, -deg_to_rad(angle_deg))
	pieces[index].transform = Transform3D(turn, world_at(at, index * LAYER_STEP))


static func world_at(field: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(field.x, height, field.y)
