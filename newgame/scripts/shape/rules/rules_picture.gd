## The picture rules of the puzzle checker: the "past the board's edge" half of fit, and span (the port of parts of
## puzzle_rule_fit.dart). The messages are the Dart ones, word for word. The checker runs the edge before the span.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## How far past the edge, in board units, still counts as on the board: rounding of turned corners.
const EDGE_SLACK := 0.01
## The finished picture fills at least this share of the board's width or of its height, not one corner.
const SPAN_SHARE := 0.6


## One issue for each piece whose outline, at its target, goes past the board's edge.
static func edge(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var board := Constants.BOARD.size
	for piece: Piece in puzzle.pieces:
		var box := _box(piece)
		var past := PackedStringArray()
		if box.position.x < -EDGE_SLACK:
			past.append("%.1f left" % -box.position.x)
		if box.position.y < -EDGE_SLACK:
			past.append("%.1f up" % -box.position.y)
		if box.end.x > board.x + EDGE_SLACK:
			past.append("%.1f right" % (box.end.x - board.x))
		if box.end.y > board.y + EDGE_SLACK:
			past.append("%.1f down" % (box.end.y - board.y))
		if past.is_empty():
			continue
		issues.append(RuleIssue.new("fit", piece.id,
			"%s/%s: its outline goes %s past the board's edge. Move it inside, or make it smaller."
			% [puzzle.id, piece.id, ", ".join(past)]))
	return issues


static func span(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var picture := _box(puzzle.pieces[0])
	for piece: Piece in puzzle.pieces:
		picture = picture.merge(_box(piece))
	# Not a Vector2 division: its 32-bit result turns 47.5% into 47.49999 and rounds it the other way from Dart.
	var width_share := float(picture.size.x) / Constants.BOARD.size.x
	var height_share := float(picture.size.y) / Constants.BOARD.size.y
	if width_share >= SPAN_SHARE or height_share >= SPAN_SHARE:
		return issues
	issues.append(RuleIssue.new("span", "",
		("%s: the finished picture spans %d%% of the board's width and %d%% of its height; it needs %d%% of one side. "
		+ "Spread the pieces out, or make them bigger.")
		% [puzzle.id, roundi(width_share * 100), roundi(height_share * 100), roundi(SPAN_SHARE * 100)]))
	return issues


## The box around a piece at its target angle and place, in board units.
static func _box(piece: Piece) -> Rect2:
	var box := piece.outline.bounds(piece.target_angle_deg)
	box.position += piece.target
	return box
