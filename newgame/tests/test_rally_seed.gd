## The seed, with the pinned numbers of today's rally_seed_test.dart. The hashes outside that file are worked out from
## the published FNV-1a 32-bit algorithm (offset 0x811c9dc5, prime 0x01000193).
extends "res://tests/rally/rally_case.gd"

const Seed := preload("res://scripts/rally/rally_seed.gd")


func test_the_hash_matches_the_published_fnv_1a_vectors() -> void:
	eq(Seed.rally_hash("a"), 3826002220, "a")
	eq(Seed.rally_hash("foobar"), 3214735720, "foobar")
	eq(Seed.rally_hash(""), 2166136261, "empty text gives the offset")


func test_the_hash_runs_over_utf_16_code_units() -> void:
	# U+1F600 is the two units d83d de00; over the single code point the hash would be 105948959.
	eq(Seed.rally_hash(char(0x1F600)), 3409036472, "surrogate pair")


func test_the_seed_is_pinned_for_a_track_and_round() -> void:
	eq(Seed.race_seed("loop_a", 1), 3727621506, "round 1")
	eq(Seed.race_seed("loop_a", 2), 3710843887, "round 2")
