## A whole evening with 4 phones; its own file, as it takes long.
extends "res://tests/party_evening_case.gd"


func test_four_phones_evening() -> void:
	await evening(["Leo", "Mia", "Sam", "Ada"])
