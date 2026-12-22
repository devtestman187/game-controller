## The rules that depend on a screen (the port of parts of puzzle_rule_fit.dart): the split screen's board scale, the
## phone's zoom and the smallest piece's size. One issue at most for each layout; the messages are the Dart ones, word
## for word, but for the zoom's, which only the new game has.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const Layout := preload("res://scripts/shape/rules/screen_layout.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")

## A split screen's smallest board scale, against the one-board layout.
const SPLIT_MIN_SCALE := 0.85
## The smallest a piece may be drawn, as its diameter on the screen (today's minPieceMm).
const MIN_PIECE_MM := 8.5
## Px per millimeter of a phone's screen: a px is 1/160 inch.
const PHONE_PX_PER_MM := 160.0 / 25.4


static func split(puzzle: Puzzle, facts: Facts) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for layout: Layout in facts.layouts:
		if layout.split_scale == Layout.NO_SPLIT or layout.split_scale >= SPLIT_MIN_SCALE:
			continue
		issues.append(RuleIssue.new("fit", "",
			("%s: the split screen draws it at %.2f of the board's size, and it needs %.2f. "
			+ "Make the pieces smaller or use fewer.") % [puzzle.id, layout.split_scale, SPLIT_MIN_SCALE]))
	return issues


## Without a zoom the size rule would measure the whole board's smaller scale and could still pass.
static func zoom(puzzle: Puzzle, facts: Facts) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for layout: Layout in facts.layouts:
		if layout.holds_every_deal:
			continue
		issues.append(RuleIssue.new("fit", "",
			("%s: on %s (%d x %d px) no zoom holds the picture and every deal at the starts 0 to %d, "
			+ "so the game would draw the whole board. Make a piece smaller, or fewer pieces big.")
			% [puzzle.id, layout.name, layout.screen.x, layout.screen.y, Tray.TRAY_START_COUNT - 1]))
	return issues


static func size(puzzle: Puzzle, facts: Facts) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	if puzzle.pieces.is_empty():
		return issues
	var smallest := puzzle.pieces[0]
	for piece: Piece in puzzle.pieces:
		if piece.outline.radius < smallest.outline.radius:
			smallest = piece
	for layout: Layout in facts.layouts:
		var mm := layout.px_per_unit * (2.0 * smallest.outline.radius) / PHONE_PX_PER_MM
		if mm >= MIN_PIECE_MM:
			continue
		issues.append(RuleIssue.new("size", smallest.id,
			("%s/%s: %.2f mm across on %s (%d x %d px), under %.1f mm. Make it bigger, or the other pieces smaller.")
			% [puzzle.id, smallest.id, mm, layout.name, layout.screen.x, layout.screen.y, MIN_PIECE_MM]))
	return issues
