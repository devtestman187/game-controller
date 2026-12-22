## The arguments of new and check, what they print and the exit code; the same as tools/level.sh's for a puzzle.
## render needs a window and is puzzle.gd's to run.
extends RefCounted

const Library := preload("res://tools/puzzle_library.gd")
const NewPuzzle := preload("res://tools/puzzle_new.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")
const NO_MODEL_NOTE := "note: no finished model of their own, a plain one is made from the pieces: "
const OK_CODE := 0
## An issue, or a refusal by new.
const FAILED := 1
## Wrong arguments of check or render, or an id with no file.
const NO_SUCH := 2
## Wrong arguments of new, as level_new.dart exits.
const BAD_NEW := 64
const USAGE := """usage: newgame/tools/puzzle.sh new <id> --level easy|medium|hard [--name "Name"]
       newgame/tools/puzzle.sh check [id]
       newgame/tools/puzzle.sh render <id>"""


## Runs "new" or "check" on the folder, adding what to print to out.
static func run(args: PackedStringArray, folder: String, out: Array[String]) -> int:
	if args.size() >= 2 and args[0] == "new":
		return _new(args.slice(1), folder, out)
	if args.size() >= 1 and args.size() <= 2 and args[0] == "check":
		return _check(folder, args[1] if args.size() == 2 else "", out)
	out.append(USAGE)
	return NO_SUCH


## The folder as a person knows it, from the repository's root.
static func label(folder: String) -> String:
	return folder.replace("res://", "newgame/")


static func no_puzzle(folder: String, id: String) -> String:
	return "No puzzle at %s/%s.json (see the list in %s/index.json)." % [label(folder), id, label(folder)]


static func _new(args: PackedStringArray, folder: String, out: Array[String]) -> int:
	var id := args[0]
	var options: Dictionary[String, String] = {}
	var i := 1
	while i < args.size():
		var key := args[i].get_slice("=", 0)
		var joined := args[i].contains("=")
		if not (key == "--level" or key == "--name") or (not joined and i + 1 >= args.size()):
			out.append("Unknown argument \"%s\"." % args[i])
			out.append(USAGE)
			return BAD_NEW
		options[key] = args[i].substr(key.length() + 1) if joined else args[i + 1]
		i += 1 if joined else 2
	if not options.has("--level"):
		out.append("A new puzzle needs --level easy, --level medium or --level hard.")
		out.append(USAGE)
		return BAD_NEW
	var level := options["--level"]
	var title: String = options.get("--name", NewPuzzle.name_from_id(id))
	var refusal := NewPuzzle.create(folder, id, level, title)
	if refusal != "":
		out.append(label(refusal))
		return FAILED
	out.append("Wrote %s/%s.json and added \"%s\" after the last %s puzzle in index.json."
		% [label(folder), id, id, level])
	out.append("Edit its pieces, then run: newgame/tools/puzzle.sh check %s" % id)
	return OK_CODE


## No id checks the whole library.
static func _check(folder: String, id: String, out: Array[String]) -> int:
	if id != "" and not FileAccess.file_exists(folder.path_join(id + ".json")):
		out.append(no_puzzle(folder, id))
		return NO_SUCH
	var library := Library.read(folder)
	var issues: Array[RuleIssue] = library.issues() if id == "" else library.issues_of(id)
	for issue in issues:
		out.append(issue.message)
	_note_models(library, id, out)
	var checked := "%d puzzles" % library.puzzles.size() if id == "" else id
	if issues.is_empty():
		out.append("PASS: %s, no issues" % checked)
		return OK_CODE
	out.append("FAIL: %s, %d issues" % [checked, issues.size()])
	return FAILED


## A note, never an issue: a puzzle without its own finished model still plays.
static func _note_models(library: Library, id: String, out: Array[String]) -> void:
	var ids: Array[String] = []
	if id == "":
		for puzzle in library.puzzles:
			ids.append(puzzle.id)
	else:
		ids.append(id)
	var without := FinishedModels.missing(ids)
	if not without.is_empty():
		out.append(NO_MODEL_NOTE + ", ".join(without))
