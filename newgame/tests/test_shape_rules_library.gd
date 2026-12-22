## The 18 puzzles through the whole checker on the new game's own board colors and screens, starts drawn.
extends "res://tests/case.gd"

const Checker := preload("res://scripts/shape/rules/checker.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const Listing := preload("res://scripts/shape/rules/rules_listing.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const Layout := preload("res://scripts/shape/rules/screen_layout.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const FOLDER := "res://data/shape"
## OPEN FOR THE OWNER, not an allowance: on the new game's narrowest phone these 16 puzzles draw their smallest piece
## under 8.5 mm. No puzzle, limit or layout was changed. Any change in this set fails the test. Each entry is
## "puzzle/smallest piece mm", worked out from the files: diameter x 3.35397 px / (160 / 25.4).
const OPEN_SIZE: Array[String] = ["house/sun 7.45", "rocket/window 6.39", "sun/smile 7.75", "fish/eye 7.45",
	"snowman/nose 7.03", "boat/flag 7.13", "car/headlight 6.39", "robot/eye left 7.45", "train/window 6.02",
	"castle/flag 7.13", "butterfly/antenna right 6.16", "dragon/horn 7.45", "windmill/door 8.42",
	"lighthouse/gallery 8.33", "dinosaur/plate front 7.45", "tractor/grille 6.82"]


func _index() -> Array[String]:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "/index.json"))
	var out: Array[String] = []
	for id: String in data["puzzles"]:
		out.append(id)
	return out


func _files() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".json"):
			out.append(file.trim_suffix(".json"))
	return out


## Worked from the layout's rules at 640 x 356: the unit is 640 x 390 / 844 = 295.73; the field goes above the band,
## (356 - 0.30 x 295.73 - 0.06 x 295.73) = 249.536 high for 74.4 field units: 3.35397 px per unit.
func test_the_new_game_checks_the_narrowest_phone() -> void:
	var layouts := Checker.new_game_layouts()
	eq(layouts.size(), 1, "layouts")
	if layouts.size() != 1:
		return
	eq(layouts[0].screen, Vector2i(640, 356), "screen")
	check(absf(layouts[0].px_per_unit - 3.35397) < 0.0001, "px per unit %f" % layouts[0].px_per_unit)
	eq(layouts[0].split_scale, Layout.NO_SPLIT, "no split screen yet")


func test_the_library_fails_only_the_open_sizes() -> void:
	var loader := Loader.new()
	var puzzles: Array[Puzzle] = []
	var facts: Array[Facts] = []
	for id in _index():
		puzzles.append(loader.load_puzzle(id))
		eq(loader.error, "", id + " loads")
		var one := Facts.new()
		one.boards = Colors.BOARD_COLORS
		one.layouts = Checker.new_game_layouts()
		facts.append(one)
	eq(puzzles.size(), 18, "library puzzles")
	var sizes: Array[String] = []
	var others: Array[String] = []
	for issue in Checker.check_library(puzzles, facts, _index(), _files()):
		print("library: ", issue.rule, ": ", issue.message)
		if issue.rule == "size":
			var name := issue.message.get_slice(":", 0).get_slice("/", 0)
			var mm := issue.message.get_slice(": ", 1).get_slice(" mm", 0)
			sizes.append("%s/%s %s" % [name, issue.part, mm])
		else:
			others.append(issue.message)
	eq(others, [] as Array[String], "every other rule")
	eq(sizes, OPEN_SIZE, "open size failures")
	eq(Listing.level_ids(_files()).size(), 18, "puzzle files")
