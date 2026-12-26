## The 18 puzzles through the whole checker on the new game's own board colors and screens, starts drawn.
extends "res://tests/case.gd"

const Checker := preload("res://scripts/shape/rules/checker.gd")
const Listing := preload("res://scripts/shape/rules/rules_listing.gd")
const Layout := preload("res://scripts/shape/rules/screen_layout.gd")
const Library := preload("res://tools/puzzle_library.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const FOLDER := "res://data/shape"
## No puzzle draws a piece under 8.5 mm on the narrowest phone. Each entry would be "puzzle/smallest piece mm".
const OPEN_SIZE: Array[String] = []


## Each puzzle is measured at its own zoom. Worked for one 40 x 20 piece that is never turned, as in
## test_shape_fit.gd: the picture and the tray take 86 units of 464.038 px, 5.3958 px per unit.
## Then the two boards on a TV and a tablet, each as a share of playing alone there: 10.2233 and 7.8907 px a unit
## (worked in test_shape_big_layout.gd).
func test_the_new_game_checks_the_narrowest_phone_and_two_boards() -> void:
	var plank := Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": [{"id": "plank", "shape": {"rect": [40, 20]}, "color": "blue", "at": [40, 36]}]}), "x")
	var layouts := Checker.new_game_layouts(plank)
	eq(layouts.size(), 3, "layouts")
	if layouts.size() != 3:
		return
	eq(layouts[0].screen, Vector2i(640, 356), "screen")
	check(absf(layouts[0].px_per_unit - 5.3958) < 0.01, "px per unit %f" % layouts[0].px_per_unit)
	eq(layouts[0].split_scale, Layout.NO_SPLIT, "one board on a phone")
	for row: Array in [[layouts[1], Vector2i(1920, 1080), 10.2233], [layouts[2], Vector2i(1280, 800), 7.8907]]:
		var layout: Layout = row[0]
		var alone: float = row[2]
		eq(layout.screen, row[1], "screen")
		check(layout.holds_every_deal, "%s holds the pieces" % layout.name)
		check(layout.split_scale >= 0.85, "%s: %f of playing alone" % [layout.name, layout.split_scale])
		check(absf(layout.px_per_unit - layout.split_scale * alone) < 0.01, "%s: px %f" % [layout.name, layout.px_per_unit])


func test_the_library_fails_only_the_open_sizes() -> void:
	var library := Library.read(FOLDER)
	eq(library.puzzles.size(), 18, "library puzzles")
	var sizes: Array[String] = []
	var others: Array[String] = []
	# A file that did not load is an issue here too.
	for issue in library.issues():
		print("library: ", issue.rule, ": ", issue.message)
		if issue.rule == "size":
			var name := issue.message.get_slice(":", 0).get_slice("/", 0)
			var mm := issue.message.get_slice(": ", 1).get_slice(" mm", 0)
			sizes.append("%s/%s %s" % [name, issue.part, mm])
		else:
			others.append(issue.message)
	eq(others, [] as Array[String], "every other rule")
	eq(sizes, OPEN_SIZE, "open size failures")
	eq(Listing.level_ids(library.files).size(), 18, "puzzle files")


## Every rule of the checker by name, so a failure says which one. "load" is a file that did not load, and "fit"
## covers the tray at the starts 0 to 199 and the phone's zoom.
const RULES: Array[String] = ["load", "id", "pair", "kind", "held", "board", "level", "turned", "span", "fit", "size"]


## What puzzle.sh check runs: no recorded angles, so every start from 0 to 199 is drawn.
func test_each_of_the_18_passes_each_rule() -> void:
	var library := Library.read(FOLDER)
	eq(Tray.TRAY_START_COUNT, 200, "starts checked")
	eq(library.puzzles.size(), 18, "library puzzles")
	var failed: Dictionary[String, Array] = {}
	for puzzle in library.puzzles:
		for issue in library.issues_of(puzzle.id):
			if not failed.has(issue.rule):
				failed[issue.rule] = []
			failed[issue.rule].append(issue.message)
	for rule: String in failed:
		check(RULES.has(rule), "unknown rule " + rule)
	for rule in RULES:
		eq(failed.get(rule, []), [], rule)
