## Seeds the contact was not tuned on first (test_rally_contact_shape.gd holds seed 100): six races from each of 200 to
## 700, every car's bumps and the longest overlap. A bump every couple of seconds is as much as a child can follow.
extends "res://tests/case.gd"

const Field := preload("res://tests/rally/contact_field.gd")

const MOST_BUMPS := 45
const LONGEST_S := 0.35


func _check(first_seeds: Array[int]) -> void:
	for first in first_seeds:
		var got := Field.run(6, first, false)
		check(got.steps > 6 * 1000, "seed %d: races cut short: %d steps" % [first, got.steps])
		check(got.bumps_most <= MOST_BUMPS, "seed %d: %d bumps in a race" % [first, got.bumps_most])
		check(got.longest_s <= LONGEST_S, "seed %d: an overlap lasted %.3f s" % [first, got.longest_s])
		check(got.stuck == 0, "seed %d: %d times stuck over 1 s" % [first, got.stuck])


func test_bumps_and_overlaps_stay_short_on_seeds_200_to_400() -> void:
	_check([200, 300, 400] as Array[int])


func test_bumps_and_overlaps_stay_short_on_seeds_500_to_700() -> void:
	_check([500, 600, 700] as Array[int])
