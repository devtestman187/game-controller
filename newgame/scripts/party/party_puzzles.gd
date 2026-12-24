## Which puzzle the next Shape Race takes: one of the level chosen in More, never the one just played.
extends RefCounted

const Loader := preload("res://scripts/shape/shape_loader.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")


## choice: one of SetupFile.PUZZLES; "mixed" takes every level. last: the puzzle before, "" for none.
static func pick(choice: String, last: String, rng: RandomNumberGenerator) -> String:
	var loader := Loader.new()
	var offered: Array[String] = []
	for id in loader.library_ids():
		var fits := choice == SetupFile.PUZZLES_START or loader.load_puzzle(id).level == choice
		if fits and id != last:
			offered.append(id)
	return offered[rng.randi_range(0, offered.size() - 1)]
