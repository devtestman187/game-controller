## Every puzzle of the library has a finished model of its own that fits it, so no round ends on the plain version.
extends "res://tests/case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")


func test_every_puzzle_of_the_library_has_a_model_that_fits_it() -> void:
	var loader := Loader.new()
	var ids := loader.library_ids()
	check(not ids.is_empty(), "puzzles in the index: got none (%s)" % loader.error)
	for id in ids:
		var puzzle := loader.load_puzzle(id)
		if puzzle == null:
			check(false, "%s does not load: %s" % [id, loader.error])
			continue
		var pieces: Array[String] = []
		for piece in puzzle.pieces:
			pieces.append(piece.id)
		var data := FinishedModels.load_data(id)
		check(data != null and data.fits(pieces), "%s: got %s, want a model with parts for %s" % [id, data, pieces])
