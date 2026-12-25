## A whole evening with 1 phone and with 2: two parties from the title to the end, then New party.
extends "res://tests/party_evening_case.gd"


func test_one_phone_evening() -> void:
	await evening(["Leo"])


func test_two_phones_evening() -> void:
	await evening(["Leo", "Mia"])
