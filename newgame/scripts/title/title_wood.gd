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
	# The dark edge and its round joins as one shape.
	var wide := Geometry2D.offset_polygon(piece.shape, px * Pieces.EDGE * 0.5, Geometry2D.JOIN_ROUND)
	if layer == SHADE and not wide.is_empty():
		draw_colored_polygon(wide[0], SHADE_PAINT)
	elif layer == INK and not wide.is_empty():
		for drop: float in [Pieces.DEPTH, Pieces.DEPTH * 0.5, 0.0]:
			draw_set_transform(Vector2(0, drop * px).rotated(-piece.tilt))
			draw_colored_polygon(wide[0], Style.INK)
	elif layer == SIDE:
		var deep := roundi(px * Pieces.DEPTH)
		for d in range(deep, 0, -2):
			draw_set_transform(Vector2(0, d).rotated(-piece.tilt))
			draw_colored_polygon(piece.shape, WOOD_DARK if d > deep * 0.6 else WOOD_SIDE)
	elif layer == FACE:
		_face()


func _face() -> void:
	draw_colored_polygon(piece.shape, PlayerColors.of(piece.color_number))
	if not piece.rim.is_empty():
		draw_polyline(piece.rim, Color(WOOD_RIM, 0.6), Pieces.PX * 0.013, true)
	var ring := piece.shape.duplicate()
	ring.append(ring[0])
	draw_polyline(ring, Color(Style.INK, 0.55), Pieces.PX * 0.012, true)
