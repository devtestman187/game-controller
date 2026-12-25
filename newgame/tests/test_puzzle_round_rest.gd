## "Play here" plays the puzzle it picked, for the second half of the library.
extends "res://tests/puzzle_party_case.gd"


func test_each_of_the_other_puzzles_is_played_and_rewarded() -> void:
	await _rounds(9, LIBRARY.size())
