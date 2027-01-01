## The toy meshes of Shape Race, built in code. One field unit is one world unit: the field's x is the world's x, the
## field's y (down the screen) is the world's z, and up is toward the camera.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")

## In field units: low enough to read as a flat puzzle piece, high enough to throw a shadow.
const PIECE_HEIGHT := 2.0
## The soft edge: how far the top is drawn in and how far the wall stops under it.
const BEVEL := 0.6
## Enough that a circle drawn as large as any puzzle draws it on a TV leaves the true one by under half a pixel.
const CIRCLE_CORNERS := 64
## The plates lie under the field's surface (y = 0), with rounded corners.
const PLATE_DEPTH := 2.0
const PLATE_EDGE := Vector2(2.0, 0.4)
## The target lines where no layout says (the puzzle tools); just clear of the plate.
const LINE_WIDTH := 0.7
const LINE_Y := 0.05
## The tray's rim, so that it reads as a box of pieces and not as a second board.
const RIM_WIDTH := 0.8
const RIM_HEIGHT := 0.8


## The plate's color is the day board's; the puzzle tool's night picture passes another. "frame" is the part of the
## board that is drawn.
static func board_mesh(puzzle: Puzzle, material: Material, plate_color: Color = Kit.CREAM,
		frame: Rect2 = Constants.BOARD, width: float = LINE_WIDTH) -> ArrayMesh:
	var m := Models.Mesher.new()
	_plate(m, frame, plate_color)
	_target_lines(m, puzzle, Kit.INK, width)
	return m.mesh(material)


## The target lines alone, white, for the material to give them their color as they fade.
static func lines_mesh(puzzle: Puzzle, material: Material, width: float = LINE_WIDTH) -> ArrayMesh:
	var m := Models.Mesher.new()
	_target_lines(m, puzzle, Color.WHITE, width)
	return m.mesh(material)


## The board without its target lines, for the ending.
static func plate_mesh(material: Material, plate_color: Color = Kit.CREAM,
		frame: Rect2 = Constants.BOARD) -> ArrayMesh:
	var m := Models.Mesher.new()
	_plate(m, frame, plate_color)
	return m.mesh(material)


static func tray_mesh(material: Material, tray: Rect2 = Constants.TRAY) -> ArrayMesh:
	var m := Models.Mesher.new()
	_plate(m, tray, Kit.PLAZA)
	var center := tray.get_center()
	var inset := (tray.size - Vector2.ONE * RIM_WIDTH) / 2.0
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(center.x, RIM_HEIGHT / 2.0, center.y + side * inset.y),
			Vector3(tray.size.x, RIM_HEIGHT, RIM_WIDTH), Kit.WOOD)
		m.box(Vector3(center.x + side * inset.x, RIM_HEIGHT / 2.0, center.y),
			Vector3(RIM_WIDTH, RIM_HEIGHT, tray.size.y), Kit.WOOD)
	return m.mesh(material)


## The piece around its own center, unturned: a wall, a slanted bevel and a flat top. The underside is never seen.
static func piece_mesh(piece: Piece, material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	var rim := rim_of(piece.outline)
	var top := _drawn_in(rim, BEVEL)
	for i in rim.size():
		var j := (i + 1) % rim.size()
		var out := _outward(rim, i)
		var low := [Vector3(rim[i].x, 0, rim[i].y), Vector3(rim[j].x, 0, rim[j].y)]
		var mid := [low[0] + Vector3.UP * (PIECE_HEIGHT - BEVEL), low[1] + Vector3.UP * (PIECE_HEIGHT - BEVEL)]
		var high := [Vector3(top[i].x, PIECE_HEIGHT, top[i].y), Vector3(top[j].x, PIECE_HEIGHT, top[j].y)]
		m.quad([low[0], low[1], mid[1], mid[0]], piece.color, out)
		# Normals from sideways at the bottom to up at the top make the edge look round.
		m.tri([mid[0], mid[1], high[1]], piece.color, [out, out, Vector3.UP])
		m.tri([mid[0], high[1], high[0]], piece.color, [out, Vector3.UP, Vector3.UP])
	var faces := Geometry2D.triangulate_polygon(top)
	for i in range(0, faces.size(), 3):
		var corners: Array[Vector3] = []
		for k in 3:
			corners.append(Vector3(top[faces[i + k]].x, PIECE_HEIGHT, top[faces[i + k]].y))
		m.flat(corners[0], corners[1], corners[2], piece.color, Vector3.UP)
	return m.mesh(material)


## The corners around the outline's center, unturned; a circle gets as many as its mesh has.
static func rim_of(outline: Outline) -> PackedVector2Array:
	return outline.rim(CIRCLE_CORNERS)


## 1 when the corners go clockwise on screen (y down), -1 the other way round.
static func _winding(corners: PackedVector2Array) -> float:
	var twice_area := 0.0
	for i in corners.size():
		twice_area += corners[i].cross(corners[(i + 1) % corners.size()])
	return signf(twice_area)


## The unit normal of the side from corner i, into the shape.
static func _inward(corners: PackedVector2Array, i: int) -> Vector2:
	var along := (corners[(i + 1) % corners.size()] - corners[i]).normalized()
	return along.orthogonal() * -_winding(corners)


static func _outward(corners: PackedVector2Array, i: int) -> Vector3:
	var inward := _inward(corners, i)
	return Vector3(-inward.x, 0, -inward.y)


## Every side moved "by" into the shape; each new corner is where two moved sides meet, concave ones included.
static func _drawn_in(corners: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners.size():
		var before := _inward(corners, (i + corners.size() - 1) % corners.size())
		var after := _inward(corners, i)
		out.append(corners[i] + (before + after) * by / (1.0 + before.dot(after)))
	return out


static func _plate(m: Models.Mesher, place: Rect2, color: Color) -> void:
	var center := place.get_center()
	m.block(Vector3(center.x, 0, center.y), place.size, Vector2(-PLATE_DEPTH, 0), PLATE_EDGE, color)


## A flat ribbon along every side; each runs half a width past its ends so that the corners close.
static func _target_lines(m: Models.Mesher, puzzle: Puzzle, color: Color, width: float) -> void:
	for piece in puzzle.pieces:
		var at := Constants.BOARD.position + piece.target
		_line(m, Transform2D(deg_to_rad(piece.target_angle_deg), at) * rim_of(piece.outline), Vector2(width, LINE_Y), color)


static func _line(m: Models.Mesher, corners: PackedVector2Array, look: Vector2, color: Color) -> void:
	for i in corners.size():
		Shapes.stroke(m, corners[i], corners[(i + 1) % corners.size()], look, color)


## A small box, which never throws a shadow, for a first draw under the board that gets its material's shader compiled.
## The caller owns it.
static func warm_up_box(node_name: String, material: Material, color: Color) -> MeshInstance3D:
	var mesher := Models.Mesher.new()
	mesher.box(Vector3.ZERO, Vector3.ONE, color)
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = mesher.mesh(material)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
