## "Play here" plays the puzzle it picked, for the first half of the library.
extends "res://tests/puzzle_party_case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")


func test_the_library_is_the_one_these_rounds_walk() -> void:
	eq(Loader.new().library_ids(), LIBRARY, "index.json")


func test_each_of_the_first_nine_puzzles_is_played_and_rewarded() -> void:
	await _rounds(0, 9)
