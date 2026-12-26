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


## For a party: a picture of at least least_pieces pieces that no tower shows yet, of the chosen level if one is left,
## else of any level; with every one of them shown, one of the chosen level again. "" when no picture will do.
## used: the puzzles of the floors so far, the newest last.
static func pick_unused(choice: String, used: Array[String], least_pieces: int, rng: RandomNumberGenerator,
		loader := Loader.new()) -> String:
	var enough: Array[String] = []
	var fresh: Array[String] = []
	var of_level: Array[String] = []
	var fresh_of_level: Array[String] = []
	for id in loader.library_ids():
		var puzzle := loader.load_puzzle(id)
		if puzzle == null or puzzle.pieces.size() < least_pieces:
			continue
		var chosen := choice == SetupFile.PUZZLES_START or puzzle.level == choice
		enough.append(id)
		if chosen:
			of_level.append(id)
		if not used.has(id):
			fresh.append(id)
			if chosen:
				fresh_of_level.append(id)
	# Again, but not the one just played where there is another.
	if not used.is_empty() and of_level.size() > 1:
		of_level.erase(used.back())
	for offered: Array[String] in [fresh_of_level, fresh, of_level, enough]:
		if not offered.is_empty():
			return offered[rng.randi_range(0, offered.size() - 1)]
	return ""
