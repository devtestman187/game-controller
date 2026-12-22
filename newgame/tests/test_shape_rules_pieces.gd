## The piece rules (ids, kinds, held) and the listing check give the issues today's checker records: the same rule, part, message and order, for every fixture case and every library.
extends "res://tests/case.gd"

const Cases := preload("res://tests/rules_cases.gd")
const Pieces := preload("res://scripts/shape/rules/rules_pieces.gd")
const Listing := preload("res://scripts/shape/rules/rules_listing.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const GROUP: Array[String] = ["id", "kind", "held", "listing"]


func _same(label: String, got: Array[RuleIssue], want: Array[RuleIssue]) -> void:
	eq(got.size(), want.size(), label + " issue count")
	for i in mini(got.size(), want.size()):
		eq(got[i].rule, want[i].rule, "%s issue %d rule" % [label, i])
		eq(got[i].part, want[i].part, "%s issue %d part" % [label, i])
		eq(got[i].message, want[i].message, "%s issue %d message" % [label, i])


func _in_library(library: Array[Puzzle], id: String) -> Puzzle:
	for puzzle: Puzzle in library:
		if puzzle.id == id:
			return puzzle
	return null


func test_every_case_gives_the_recorded_piece_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	eq(cases.error, "", "fixture")
	var library := cases.library_puzzles(data)
	var entries: Array = data["cases"]
	for entry: Dictionary in entries:
		var label := str(entry.get("id", entry.get("name")))
		var shared: Array[Puzzle] = []
		var puzzle: Puzzle = null
		if entry.has("id"):
			# The same objects as the library, so a puzzle is not its own twin.
			shared = library
			puzzle = _in_library(library, label)
		else:
			puzzle = cases.case_puzzle(entry)
			eq(cases.error, "", label + " loads")
		check(puzzle != null, label + " is in the checked set")
		if puzzle == null:
			continue
		_same(label, Pieces.check(puzzle, shared), cases.recorded(entry["issues"], GROUP))


func test_every_library_gives_the_recorded_piece_and_listing_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	var libraries: Array = data["libraries"]
	for entry: Dictionary in libraries:
		var label: String = entry["name"]
		var names: Array = entry["cases"]
		var puzzles := cases.puzzles_named(data, names)
		eq(cases.error, "", label + " loads")
		eq(puzzles.size(), names.size(), label + " puzzle count")
		var got: Array[RuleIssue] = []
		for puzzle: Puzzle in puzzles:
			got.append_array(Pieces.check(puzzle, puzzles))
		got.append_array(Listing.check(cases.strings(entry["index"]), cases.strings(entry["files"])))
		_same(label, got, cases.recorded(entry["issues"], GROUP))
