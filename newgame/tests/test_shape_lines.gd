## The target lines are about as wide on the screen for every puzzle, the width the tower has on a 956 x 440 phone,
## and circles are smooth at the largest scale they are drawn at.
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Library := preload("res://tools/puzzle_library.gd")

const Kit := preload("res://scripts/speed_kit.gd")
## The tower's lines before this change: 0.7 units at 5.74 px a unit on a view 440 px high (measured).
const TOWER_PX := 4.02
const PHONE := Vector2(956, 440)
const TV := Vector2(1920, 1080)


func _fit(id: String, view: Vector2) -> Fit:
	return Fit.of(Loader.new().load_puzzle(id), view, Rect2(Vector2.ZERO, view), true)


func test_the_lines_are_as_wide_on_the_screen_for_every_puzzle() -> void:
	for id: String in ["tower", "train", "sun", "house"]:
		for view: Vector2 in [PHONE, TV]:
			var fit := _fit(id, view)
			var px := fit.line_width * fit.layout.px_per_unit
			var want := TOWER_PX * view.y / PHONE.y
			check(absf(px - want) < 0.03 * want, "%s at %s: %.2f px, want %.2f" % [id, view, px, want])


## The ink of a board that holds one circle of radius r lies between r - width / 2 and r + width / 2 of its middle.
func test_the_board_is_built_with_the_frames_line_width() -> void:
	var circle: Piece = null
	for piece in Loader.new().load_puzzle("sun").pieces:
		if piece.outline.kind == Outline.Kind.CIRCLE:
			circle = piece
	var puzzle := Puzzle.new()
	puzzle.pieces.append(circle)
	var frames := Frames.new()
	frames.line_width = 2.0
	var node := BoardNode.new()
	node.show_puzzle(puzzle, frames)
	var arrays := node.board.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var middle := BoardNode.Constants.BOARD.position + circle.target
	var least := INF
	var most := 0.0
	for i in points.size():
		var c := colors[i]
		if Vector3(c.r - Kit.INK.r, c.g - Kit.INK.g, c.b - Kit.INK.b).length() > 0.02:
			continue
		var far := Vector2(points[i].x, points[i].z).distance_to(middle)
		least = minf(least, far)
		most = maxf(most, far)
	var radius := circle.outline.radius
	check(absf(least - (radius - 1.0)) < 0.1, "inner edge %.2f, want %.2f" % [least, radius - 1.0])
	check(absf(most - (radius + 1.0)) < 0.1, "outer edge %.2f, want %.2f" % [most, radius + 1.0])
	node.free()


## The straight sides of a circle's outline leave the true circle by under half a pixel: r (1 - cos(pi / n)).
func test_circles_are_smooth_at_the_largest_scale() -> void:
	var seen := 0
	for puzzle: Puzzle in Library.read("res://data/shape").puzzles:
		var fit := Fit.of(puzzle, TV, Rect2(Vector2.ZERO, TV), false)
		for piece in puzzle.pieces:
			if piece.outline.kind != Outline.Kind.CIRCLE:
				continue
			seen += 1
			var sides := Models.rim_of(piece.outline).size()
			var off := piece.outline.radius * (1.0 - cos(PI / sides)) * fit.layout.px_per_unit
			check(off < 0.5, "%s, radius %.1f: %.2f px off" % [puzzle.id, piece.outline.radius, off])
	check(seen > 0, "circles seen")
