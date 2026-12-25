## Which puzzle the next Shape Race takes: one of the level chosen in More, never the one just played.
extends RefCounted

const Loader := preload("res://scripts/shape/shape_loader.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")


## choice: one of SetupFile.PUZZLES; "mixed" takes every level. last: the puzzle before, "" for none. A puzzle that
## does not load is not offered. With nothing offered it is the last one again, or before any, the game's first.
static func pick(choice: String, last: String, rng: RandomNumberGenerator, loader := Loader.new()) -> String:
	var offered: Array[String] = []
	for id in loader.library_ids():
		var puzzle := loader.load_puzzle(id)
		if puzzle != null and (choice == SetupFile.PUZZLES_START or puzzle.level == choice) and id != last:
			offered.append(id)
	if offered.is_empty():
		return Loader.PUZZLE_IDS[0] if last == "" else last
	return offered[rng.randi_range(0, offered.size() - 1)]
