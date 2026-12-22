## Rebuilds the puzzles and recorded issues of the checker fixture (rules_today.json) for the rule tests. A helper, not a test: the runner reads only test_*.gd.
extends RefCounted

const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const FIXTURE := "res://tests/fixtures/rules_today.json"

var error: String = ""


## The fixture's parsed JSON, or an empty dictionary with "error" set.
func fixture() -> Dictionary:
	error = ""
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(FIXTURE)) != OK or not json.data is Dictionary:
		error = "cannot read " + FIXTURE
		return {}
	var data: Dictionary = json.data
	return data


## The puzzle a fixture case holds. A library id loads from data/shape; a broken case is parsed from its stored text,
## where two equal piece ids load, because the checker is the one that reports them.
func case_puzzle(entry: Dictionary) -> Puzzle:
	var loader := Loader.new()
	if entry.has("id"):
		var id: String = entry["id"]
		var library_puzzle := loader.load_puzzle(id)
		error = loader.error
		return library_puzzle
	var text: String = entry["json"]
	var parsed: Dictionary = JSON.parse_string(text)
	var want_id: String = parsed["id"]
	loader.allow_duplicate_ids = true
	var broken_puzzle := loader.parse(text, want_id)
	error = loader.error
	return broken_puzzle


## The library the checker sees: every fixture case that is a library id.
func library_puzzles(data: Dictionary) -> Array[Puzzle]:
	var entries: Array = data["cases"]
	var out: Array[Puzzle] = []
	for entry: Dictionary in entries:
		if entry.has("id"):
			var puzzle := case_puzzle(entry)
			if puzzle != null:
				out.append(puzzle)
	return out


## The puzzles of the named cases, in the order named (a library lists its cases by name or id).
func puzzles_named(data: Dictionary, names: Array) -> Array[Puzzle]:
	var entries: Array = data["cases"]
	var out: Array[Puzzle] = []
	for wanted: String in names:
		var entry := _entry_named(entries, wanted)
		if entry.is_empty():
			error = "no fixture case named " + wanted
			continue
		var puzzle := case_puzzle(entry)
		if puzzle != null:
			out.append(puzzle)
	return out


## The recorded issues whose rule is in [rules], as RuleIssue objects in the fixture's order. The record is the Dart
## checker's words; the new game spells "color" the American way.
func recorded(issues: Array, rules: Array[String]) -> Array[RuleIssue]:
	var out: Array[RuleIssue] = []
	for item: Array in issues:
		var rule: String = item[0]
		if not rules.has(rule):
			continue
		var part := ""
		if item[1] != null:
			part = item[1]
		var message: String = item[2]
		message = message.replace("another colour.", "another color.")
		out.append(RuleIssue.new(rule, part, message))
	return out


## A JSON list of strings, typed.
func strings(values: Array) -> Array[String]:
	var out: Array[String] = []
	for value: String in values:
		out.append(value)
	return out


func _entry_named(entries: Array, wanted: String) -> Dictionary:
	for entry: Dictionary in entries:
		if str(entry.get("id", entry.get("name"))) == wanted:
			return entry
	return {}
