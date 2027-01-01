## The ended Rally against the driven one (party_rally_end_case.gd) for three and four phones, with a phone that goes
## away in the race, and for one device alone.
extends "res://tests/party_rally_end_case.gd"


func test_three_phones_ended_race_is_the_driven_one() -> void:
	await check_ended_is_driven(["Leo", "Mia", "Sam"])


func test_four_phones_ended_race_is_the_driven_one() -> void:
	await check_ended_is_driven(["Leo", "Mia", "Sam", "Ada"])


func test_the_ended_race_is_the_driven_one_when_a_phone_goes_away() -> void:
	await check_ended_is_driven(["Leo", "Mia", "Sam"], true)


func test_one_device_alones_ended_race_is_the_driven_one() -> void:
	await check_ended_is_driven([])
