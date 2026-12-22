## The piece rules of the puzzle checker (the port of puzzle_rule_pieces.dart): ids, kinds and held. The messages are the Dart ones, word for word.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")


## Every issue the three rules find on one puzzle, in the checker's order. [library] is the set the twin-id check reads.
static func check(puzzle: Puzzle, library: Array[Puzzle]) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = ids(puzzle, library)
	issues.append_array(kinds(puzzle))
	issues.append_array(held(puzzle))
	return issues


static func ids(puzzle: Puzzle, library: Array[Puzzle]) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var seen: Array[String] = []
	for piece: Piece in puzzle.pieces:
		if seen.has(piece.id):
			issues.append(RuleIssue.new("id", piece.id,
				"%s/%s: two pieces have this id. Give each piece its own id." % [puzzle.id, piece.id]))
		else:
			seen.append(piece.id)
	var twins := 0
	for other: Puzzle in library:
		if not is_same(other, puzzle) and other.id == puzzle.id:
			twins += 1
	if twins > 0:
		issues.append(RuleIssue.new("id", "",
			"%s: %d puzzles have this id. Give each file its own id and index line." % [puzzle.id, twins + 1]))
	return issues


## One issue at most: the first piece whose shape differs from the first piece of its kind.
static func kinds(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var first_of: Dictionary[String, Piece] = {}
	for piece: Piece in puzzle.pieces:
		if not first_of.has(piece.kind):
			first_of[piece.kind] = piece
			continue
		var first: Piece = first_of[piece.kind]
		if first.outline.key() == piece.outline.key():
			continue
		issues.append(RuleIssue.new("kind", piece.id,
			('%s/%s: pieces of kind "%s" must have the same shape, but "%s" and "%s" differ. '
			+ 'Give one another kind, or draw them alike.') % [puzzle.id, piece.id, piece.kind, first.id, piece.id]))
		return issues
	return issues


static func held(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for piece: Piece in puzzle.pieces:
		if piece.outline.origin_margin() > 0:
			continue
		issues.append(RuleIssue.new("held", piece.id,
			("%s/%s: the point it is held and turned by (the shape's origin) is on or outside its shape, "
			+ "so the worker pushes empty space. Move the shape so (0, 0) is inside it.") % [puzzle.id, piece.id]))
	return issues
