## The outlines on the empty cells of one shelf (shape_shelf_view.gd), all in one draw: every piece's outline is worked
## out once, as triangles round its cell's middle, and each is one triangle mesh laid where it belongs. A turning piece
## only moves its own; a cell that is filled has them at no size. Nothing is built after build().
extends MultiMeshInstance3D

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const Models := preload("res://scripts/models.gd")

const EMPTY_LINE := Color("#a98f6c")
## The outline's top over the wood, in field units, and its width as a share of a cell.
const LINE_TOP := 0.2
const LINE_SHARE := 0.02
## The angle of a cell that shows no outline.
const HIDDEN_DEG := INF

## Where each triangle is, as the graphics card was last told.
var places: Array[Transform3D] = []

## By cell: its triangles unturned round its middle, its first place, its middle and the angle last shown.
var _locals: Array[Array] = []
var _first := PackedInt32Array()
var _middles := PackedVector3Array()
var _shown := PackedFloat64Array()


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The outlines of this shelf's pieces, all hidden; "scales" is each piece's size in its cell, by piece.
func build(shelf: Shelf, puzzle: Puzzle, scales: PackedFloat64Array, material: Material) -> void:
	_locals.clear()
	_first.clear()
	_middles.clear()
	places.clear()
	for cell in shelf.cells.size():
		var piece := shelf.pieces[cell]
		var rim := Transform2D.IDENTITY.scaled(Vector2.ONE * scales[piece]) \
			* PieceModels.rim_of(puzzle.pieces[piece].outline)
		var locals: Array[Transform3D] = []
		for quad in Shapes.quads(rim, Vector2(shelf.cell * LINE_SHARE, LINE_TOP)):
			locals.append(_onto(quad[0], quad[1], quad[2]))
			locals.append(_onto(quad[0], quad[2], quad[3]))
		_locals.append(locals)
		_first.append(places.size())
		var middle := shelf.cells[cell].get_center()
		_middles.append(Vector3(middle.x, 0, middle.y))
		for i in locals.size():
			places.append(Transform3D(Basis.from_scale(Vector3.ZERO), _middles[cell]))
	_shown.resize(shelf.cells.size())
	_shown.fill(HIDDEN_DEG)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _triangle(material)
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	multimesh = many
	# Never worked out again from where the triangles are.
	custom_aabb = AABB(Vector3(shelf.rect.position.x, 0, shelf.rect.position.y),
		Vector3(shelf.rect.size.x, 2.0 * LINE_TOP, shelf.rect.size.y))


## This cell's outline at its piece's angle, clockwise on screen; HIDDEN_DEG for none.
func show_cell(cell: int, angle_deg: float) -> void:
	if _shown[cell] == angle_deg:
		return
	_shown[cell] = angle_deg
	var hidden := angle_deg == HIDDEN_DEG
	var turn := Transform3D(Basis.from_scale(Vector3.ZERO) if hidden else Basis(Vector3.UP, -deg_to_rad(angle_deg)),
		_middles[cell])
	var locals: Array[Transform3D] = []
	locals.assign(_locals[cell])
	for i in locals.size():
		places[_first[cell] + i] = turn * locals[i]
		multimesh.set_instance_transform(_first[cell] + i, places[_first[cell] + i])


## What lays the triangle of _triangle() on these three corners, still facing up.
static func _onto(a: Vector3, b: Vector3, c: Vector3) -> Transform3D:
	var out := Transform3D(Basis(b - a, Vector3.UP, c - a), a)
	# The other way round it would be seen from below only.
	return out if out.basis.determinant() >= 0.0 else Transform3D(Basis(c - a, Vector3.UP, b - a), a)


## The triangle every part of an outline is a copy of: a corner at the middle, one a unit along x and one along z.
static func _triangle(material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.tri([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK], EMPTY_LINE, [Vector3.UP, Vector3.UP, Vector3.UP])
	return m.mesh(material)
