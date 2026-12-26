## One layer of one puzzle piece as wood: its shade, dark edge, side or face. It is drawn once, when it enters the tree,
## and after that only moved.
extends Node2D

const Style := preload("res://scripts/style.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Piece := preload("res://scripts/title/title_piece.gd")
const Pieces := preload("res://scripts/title/title_pieces.gd")

## From the bottom up: every piece's one layer lies under every piece's next one, so no edge lies across a neighbor.
enum { SHADE, INK, SIDE, FACE, LAYERS }

const WOOD_SIDE := Color("#b9824a")
const WOOD_DARK := Color("#8f5f34")
const WOOD_RIM := Color("#ffe3ae")
const SHADE_PAINT := Color(0.1, 0.08, 0.2, 0.22)

var piece: Piece
var layer := SHADE


func _init(of: Piece, which: int) -> void:
	piece = of
	layer = which


func _draw() -> void:
	var px := Pieces.PX
	_work_out()
	if layer == SHADE:
		_fill(piece.wide, piece.wide_triangles, SHADE_PAINT)
	elif layer == INK:
		for drop: float in [Pieces.DEPTH, Pieces.DEPTH * 0.5, 0.0]:
			draw_set_transform(Vector2(0, drop * px).rotated(-piece.tilt))
			_fill(piece.wide, piece.wide_triangles, Style.INK)
	elif layer == SIDE:
		var deep := roundi(px * Pieces.DEPTH)
		for d in range(deep, 0, -2):
			draw_set_transform(Vector2(0, d).rotated(-piece.tilt))
			_fill(piece.shape, piece.triangles, WOOD_DARK if d > deep * 0.6 else WOOD_SIDE)
	elif layer == FACE:
		_face()


## The dark edge and its round joins as one shape, and both shapes cut into triangles: once for all the piece's tiles.
func _work_out() -> void:
	if not piece.triangles.is_empty():
		return
	piece.triangles = Geometry2D.triangulate_polygon(piece.shape)
	var grown := Geometry2D.offset_polygon(piece.shape, Pieces.PX * Pieces.EDGE * 0.5, Geometry2D.JOIN_ROUND)
	if not grown.is_empty():
		piece.wide = grown[0]
		piece.wide_triangles = Geometry2D.triangulate_polygon(piece.wide)


## draw_colored_polygon() without cutting the polygon into triangles again.
func _fill(points: PackedVector2Array, triangles: PackedInt32Array, color: Color) -> void:
	if not triangles.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangles, points, PackedColorArray([color]))


func _face() -> void:
	_fill(piece.shape, piece.triangles, PlayerColors.of(piece.color_number))
	if not piece.rim.is_empty():
		draw_polyline(piece.rim, Color(WOOD_RIM, 0.6), Pieces.PX * 0.013, true)
	var ring := piece.shape.duplicate()
	ring.append(ring[0])
	draw_polyline(ring, Color(Style.INK, 0.55), Pieces.PX * 0.012, true)
