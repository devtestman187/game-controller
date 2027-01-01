## The puzzle loader of a host's Shape Race: every puzzle and the index are read once and kept as long as the host is, so
## that picking a picture reads no file but the first time. Nobody changes a puzzle that was loaded.
extends "res://scripts/shape/shape_loader.gd"

var _kept: Dictionary[String, Puzzle] = {}
var _ids: Array[String] = []


## A puzzle that does not load is looked for again the next time.
func load_puzzle(id: String) -> Puzzle:
	var kept: Puzzle = _kept.get(id)
	if kept != null:
		error = ""
		return kept
	var puzzle := super(id)
	if puzzle != null:
		_kept[id] = puzzle
	return puzzle


func library_ids() -> Array[String]:
	if _ids.is_empty():
		_ids = super()
	else:
		error = ""
	return _ids
