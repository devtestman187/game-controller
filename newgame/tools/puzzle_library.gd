## A puzzle library folder read for the checker: the index, the files, the listed puzzles and why any did not load.
## The tool's check and the pinned library test both read through this.
extends RefCounted

const Checker := preload("res://scripts/shape/rules/checker.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const Listing := preload("res://scripts/shape/rules/rules_listing.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Same := preload("res://tools/puzzle_library.gd")
## The rule name of a file that did not load; the checker has none for it.
const LOAD_RULE := "load"

var folder: String
var index: Array[String] = []
## The .json names in the folder, without the ending.
var files: Array[String] = []
var puzzles: Array[Puzzle] = []
var load_errors: Array[RuleIssue] = []


## Reads every listed puzzle that has a file; a missing one is the listing rule's to report.
static func read(of_folder: String) -> Same:
	var out := Same.new()
	out.folder = of_folder
	for file in DirAccess.get_files_at(of_folder):
		if file.ends_with(".json"):
			out.files.append(file.trim_suffix(".json"))
	var loader := Loader.new()
	# The checker reports two pieces with one id itself.
	loader.allow_duplicate_ids = true
	out.index = loader.parse_index(FileAccess.get_file_as_string(of_folder.path_join(Loader.INDEX_FILE)))
	if loader.error != "":
		out.load_errors.append(RuleIssue.new(LOAD_RULE, "", loader.error))
		return out
	for id in out.index:
		if not out.files.has(id):
			continue
		var puzzle := loader.parse(FileAccess.get_file_as_string(of_folder.path_join(id + ".json")), id)
		if loader.error == "":
			out.puzzles.append(puzzle)
		else:
			out.load_errors.append(RuleIssue.new(LOAD_RULE, "", "%s: %s" % [id, loader.error]))
	return out


## Load errors first, then what the checker finds on the new game's board colors and screens, starts drawn.
func issues() -> Array[RuleIssue]:
	var out := load_errors.duplicate()
	# Without an index, every file would read as unlisted.
	if index.is_empty():
		return out
	var facts: Array[Facts] = []
	for puzzle in puzzles:
		facts.append(_facts(puzzle))
	out.append_array(Checker.check_library(puzzles, facts, index, files))
	return out


## The issues of one puzzle: its file's load error or its own rules, and its place in the index.
func issues_of(id: String) -> Array[RuleIssue]:
	if index.is_empty():
		return load_errors.duplicate()
	var out: Array[RuleIssue] = []
	var loader := Loader.new()
	loader.allow_duplicate_ids = true
	# The library's own copy when it has one: the checker counts any other object with this id as a second puzzle.
	var puzzle: Puzzle = null
	for one in puzzles:
		if one.id == id:
			puzzle = one
	if puzzle == null:
		puzzle = loader.parse(FileAccess.get_file_as_string(folder.path_join(id + ".json")), id)
	if puzzle == null:
		out.append(RuleIssue.new(LOAD_RULE, "", "%s: %s" % [id, loader.error]))
	else:
		out.append_array(Checker.check_puzzle(puzzle, _facts(puzzle), puzzles))
	for issue in Listing.check(index, files):
		if issue.message.contains("%s/%s.json" % [Listing.FOLDER, id]):
			out.append(issue)
	return out


## The screens depend on the puzzle: each one has its own zoom.
static func _facts(puzzle: Puzzle) -> Facts:
	var facts := Facts.new()
	facts.boards = Colors.BOARD_COLORS
	facts.layouts = Checker.new_game_layouts(puzzle)
	return facts
