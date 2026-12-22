## The one puzzle checker (the port of puzzle_rules.dart): every rule, in the Dart checker's order.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const Layout := preload("res://scripts/shape/rules/screen_layout.gd")
const Pieces := preload("res://scripts/shape/rules/rules_pieces.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const Levels := preload("res://scripts/shape/rules/rules_levels.gd")
const Picture := preload("res://scripts/shape/rules/rules_picture.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Screen := preload("res://scripts/shape/rules/rules_screen.gd")
const Listing := preload("res://scripts/shape/rules/rules_listing.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")

## The smallest phone screen this game is checked on, in px.
const NARROWEST_PHONE_PX := Vector2i(640, 356)


## The screens this game is checked on: the narrowest phone with one board, at the puzzle's own zoom. Two-board
## screens (TV, tablet) join when the game has them.
static func new_game_layouts(puzzle: Puzzle) -> Array[Layout]:
	var view := Vector2(NARROWEST_PHONE_PX)
	# The game's own layout code: one scale for every start, since the zoom is searched over all of them.
	var fit := Fit.of(puzzle, view, Rect2(Vector2.ZERO, view), true)
	var layout := Layout.new("the narrowest phone", NARROWEST_PHONE_PX, fit.layout.px_per_unit)
	layout.holds_every_deal = fit.is_zoomed()
	return [layout]


## Every issue a puzzle has on its own. [library] adds the rule that a puzzle id is used once.
static func check_puzzle(puzzle: Puzzle, facts: Facts, library: Array[Puzzle] = []) -> Array[RuleIssue]:
	var issues := Pieces.check(puzzle, library)
	issues.append_array(Colors.check(puzzle, facts.boards))
	issues.append_array(Levels.level(puzzle))
	issues.append_array(Levels.turned(puzzle))
	issues.append_array(Picture.edge(puzzle))
	issues.append_array(Tray.overflow(puzzle, facts))
	issues.append_array(Screen.split(puzzle, facts))
	issues.append_array(Screen.zoom(puzzle, facts))
	issues.append_array(Tray.starts(puzzle, facts))
	issues.append_array(Picture.span(puzzle))
	issues.append_array(Screen.size(puzzle, facts))
	return issues


## Every issue of a library: each puzzle's own, then whether the index and the files name the same puzzles.
## [facts] has one entry for each puzzle, in the same order.
static func check_library(puzzles: Array[Puzzle], facts: Array[Facts], index: Array[String],
		files: Array[String]) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for i in puzzles.size():
		issues.append_array(check_puzzle(puzzles[i], facts[i], puzzles))
	issues.append_array(Listing.check(index, files))
	return issues
