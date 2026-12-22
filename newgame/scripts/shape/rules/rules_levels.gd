## The level and turned rules of the puzzle checker (the port of puzzle_rule_levels.dart). The messages are the Dart
## ones, word for word. The checker runs level, then turned.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")

## An Easy puzzle's limits: its pieces, how many may start turned, and no two pieces of one shape and size.
const EASY_MIN_PIECES := 4
const EASY_MAX_PIECES := 5
const EASY_MAX_TURNED_PIECES := 2

## Every puzzle starts at least this many pieces turned, so there is always turning to do. A circle never counts.
const MIN_TURNED_PIECES := 2

## A Medium puzzle's limits: the owner found the old 6 to 8 pieces too easy.
const MEDIUM_MIN_PIECES := 8
const MEDIUM_MAX_PIECES := 10
const MEDIUM_MIN_TURNED_PIECES := 4
const MEDIUM_MIN_BIG_PIECES := 1
const MEDIUM_MAX_BIG_PIECES := 2
const MEDIUM_MAX_REPEATED_PAIRS := 1

## A Hard puzzle's limits: the turning is what makes it hard, since the clock never changes.
const HARD_MIN_PIECES := 10
const HARD_MAX_PIECES := 12
const HARD_MIN_BIG_PIECES := 3
const HARD_MAX_BIG_PIECES := 4
const HARD_MIN_TURNED_PIECES := 6
const HARD_MAX_REPEATED_PAIRS := 2


static func level(puzzle: Puzzle) -> Array[RuleIssue]:
	match puzzle.level:
		"easy":
			return _easy(puzzle)
		"medium":
			return _medium(puzzle)
		"hard":
			return _hard(puzzle)
	push_error("unknown level: " + puzzle.level)
	return []


static func turned(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var count := _turnable_turned(puzzle)
	if count >= MIN_TURNED_PIECES:
		return issues
	issues.append(RuleIssue.new("turned", "",
		("%s: every puzzle starts at least %d pieces turned, this one starts %d "
		+ "(a circle looks the same at any angle, so it never counts). Set \"rotated\" on a piece that is not a circle.")
		% [puzzle.id, MIN_TURNED_PIECES, count]))
	return issues


static func _easy(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var pieces := puzzle.pieces.size()
	if pieces < EASY_MIN_PIECES or pieces > EASY_MAX_PIECES:
		issues.append(_level_issue(puzzle,
			"an Easy puzzle has %d to %d pieces, this one has %d. Add or remove a piece, or make it Medium."
			% [EASY_MIN_PIECES, EASY_MAX_PIECES, pieces]))
	# Easy counts every turned piece, circles too, as the Dart rule does.
	var rotated := 0
	for piece: Piece in puzzle.pieces:
		if piece.rotated:
			rotated += 1
	if rotated > EASY_MAX_TURNED_PIECES:
		issues.append(_level_issue(puzzle,
			"an Easy puzzle starts at most %d pieces turned, this one starts %d. Clear \"rotated\" on one."
			% [EASY_MAX_TURNED_PIECES, rotated]))
	issues.append_array(_repeated_shapes(puzzle, "an Easy puzzle", 0))
	return issues


static func _medium(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues := _counts(puzzle, "a Medium puzzle", Vector2i(MEDIUM_MIN_PIECES, MEDIUM_MAX_PIECES),
		Vector2i(MEDIUM_MIN_BIG_PIECES, MEDIUM_MAX_BIG_PIECES))
	var count := _turnable_turned(puzzle)
	if count < MEDIUM_MIN_TURNED_PIECES:
		issues.append(_level_issue(puzzle,
			"a Medium puzzle starts at least %d pieces turned, this one starts %d. Set \"rotated\" on more pieces."
			% [MEDIUM_MIN_TURNED_PIECES, count]))
	issues.append_array(_repeated_shapes(puzzle, "a Medium puzzle", MEDIUM_MAX_REPEATED_PAIRS))
	return issues


static func _hard(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues := _counts(puzzle, "a Hard puzzle", Vector2i(HARD_MIN_PIECES, HARD_MAX_PIECES),
		Vector2i(HARD_MIN_BIG_PIECES, HARD_MAX_BIG_PIECES))
	issues.append_array(_hard_turned(puzzle))
	issues.append_array(_repeated_shapes(puzzle, "a Hard puzzle", HARD_MAX_REPEATED_PAIRS))
	return issues


## The piece and big-piece counts, one issue each when outside them. Each range is (fewest, most).
static func _counts(puzzle: Puzzle, level_name: String, piece_range: Vector2i, big_range: Vector2i) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var pieces := puzzle.pieces.size()
	if pieces < piece_range.x or pieces > piece_range.y:
		issues.append(_level_issue(puzzle,
			"%s has %d to %d pieces, this one has %d. Add or remove a piece, or move it to another level."
			% [level_name, piece_range.x, piece_range.y, pieces]))
	var big := 0
	for piece: Piece in puzzle.pieces:
		if piece.big:
			big += 1
	if big < big_range.x or big > big_range.y:
		issues.append(_level_issue(puzzle,
			"%s has %d or %d big pieces, this one has %d. Mark %d or %d pieces \"big\"."
			% [level_name, big_range.x, big_range.y, big, big_range.x, big_range.y]))
	return issues


## Every non-circle piece of a Hard puzzle starts turned, and at least HARD_MIN_TURNED_PIECES of them do.
static func _hard_turned(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for piece: Piece in puzzle.pieces:
		if piece.rotated or piece.outline.symmetry_deg() == 0:
			continue
		issues.append(RuleIssue.new("level", piece.id,
			("%s/%s: it does not start turned, and every piece of a Hard puzzle that is not a circle does. "
			+ "Set \"rotated\" on it, or make it a circle.") % [puzzle.id, piece.id]))
	var count := _turnable_turned(puzzle)
	if count < HARD_MIN_TURNED_PIECES:
		issues.append(_level_issue(puzzle,
			"a Hard puzzle starts at least %d pieces turned, this one starts %d. Set \"rotated\" on more pieces."
			% [HARD_MIN_TURNED_PIECES, count]))
	return issues


## The turned pieces that are not circles.
static func _turnable_turned(puzzle: Puzzle) -> int:
	var count := 0
	for piece: Piece in puzzle.pieces:
		if piece.rotated and piece.outline.symmetry_deg() != 0:
			count += 1
	return count


static func _level_issue(puzzle: Puzzle, message: String) -> RuleIssue:
	return RuleIssue.new("level", "", "%s: %s" % [puzzle.id, message])


## "allowed" pairs of pieces with the same shape and size are fine; each pair after that is an issue.
static func _repeated_shapes(puzzle: Puzzle, level_name: String, allowed: int) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var first_of: Dictionary[String, String] = {}
	var repeated := 0
	for piece: Piece in puzzle.pieces:
		var key := piece.outline.key()
		if not first_of.has(key):
			first_of[key] = piece.id
		# Compared by id as in Dart, so a twin id is not also a repeated shape.
		var first: String = first_of[key]
		if first == piece.id:
			continue
		repeated += 1
		if repeated <= allowed:
			continue
		issues.append(RuleIssue.new("level", piece.id,
			('%s/%s: "%s" and "%s" share a shape and size, and %s has at most %d such pair%s. '
			+ "Use another shape, or make one of them bigger or smaller.")
			% [puzzle.id, piece.id, first, piece.id, level_name, allowed, "" if allowed == 1 else "s"]))
	return issues
