## Every script of the town is reached by something the game opens: a page, a game or the title names it, or a town
## script that is itself reached does. One that only tests read is old code that still costs reading and looking after.
extends "res://tests/case.gd"

const Rules := preload("res://tests/code_rules.gd")

const TOWN := "res://scripts/town"


## The town's scripts named in `text`.
func _named(text: String, town: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for path in town:
		if text.contains(path):
			out.append(path)
	return out


## The town's scripts that the `outside` ones reach, over others of the town or not.
func _reached(outside: Array[String], town: Array[String]) -> Array[String]:
	var open: Array[String] = outside.duplicate()
	var seen: Array[String] = []
	while not open.is_empty():
		for path in _named(FileAccess.get_file_as_string(open.pop_back()), town):
			if not seen.has(path):
				seen.append(path)
				open.append(path)
	return seen


func test_every_script_of_the_town_is_reached_from_outside_it() -> void:
	var town := Rules.scripts(TOWN)
	var outside: Array[String] = []
	for path in Rules.scripts("res://scripts"):
		if not town.has(path):
			outside.append(path)
	check(town.size() > 5 and outside.size() > 100, "%d of the town, %d outside" % [town.size(), outside.size()])
	var reached := _reached(outside, town)
	var left: Array[String] = []
	for path in town:
		if not reached.has(path):
			left.append(path.get_file())
	eq(left, [] as Array[String], "scripts nothing in the game reaches")
