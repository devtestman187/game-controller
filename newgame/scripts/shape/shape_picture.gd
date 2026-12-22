## A puzzle's finished picture, drawn flat from the same outlines the board uses, as large as this node allows.
extends Control

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Style := preload("res://scripts/style.gd")

const EDGE_PX := 1.5
const CIRCLE_CORNERS := 32

var puzzle: Puzzle


func _init(of_puzzle: Puzzle) -> void:
	puzzle = of_puzzle
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var shapes: Array[PackedVector2Array] = []
	var box := Rect2()
	for piece in puzzle.pieces:
		var corners := piece.outline.placed(piece.target, piece.target_angle_deg)
		if piece.outline.kind == Outline.Kind.CIRCLE:
			corners = PackedVector2Array()
			for i in CIRCLE_CORNERS:
				corners.append(piece.target + Vector2.from_angle(TAU * i / CIRCLE_CORNERS) * piece.outline.radius)
		if shapes.is_empty():
			box = Rect2(corners[0], Vector2.ZERO)
		for corner in corners:
			box = box.expand(corner)
		shapes.append(corners)
	var scale_by := minf(size.x / box.size.x, size.y / box.size.y)
	var fit := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, size / 2.0 - box.get_center() * scale_by)
	for i in shapes.size():
		var placed := fit * shapes[i]
		draw_colored_polygon(placed, puzzle.pieces[i].color)
		placed.append(placed[0])
		draw_polyline(placed, Style.INK, EDGE_PX, true)
